# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class PublicFollowSignInTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  FRAME = RecordingStudioUser::OtpCodeForm::FRAME_ID

  setup do
    Rails.cache.clear
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @admin.confirm_for_password_sign_in!
    Current.actor = @admin
    load Rails.root.join("db/seeds.rb")
    @page = Page.find_by!(title: "Getting Started")
    @page_recording = RecordingStudio::Recording.find_by!(recordable: @page)
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    @alice = User.find_by!(email: "alice@example.com")
  end

  teardown do
    Current.actor = nil
    RecordingStudioFollowable.configuration.account_setup_url = nil
    Rails.cache.clear
  end

  test "a view-only member sees no follow control and an edit member does" do
    sign_in User.find_by!(email: "charlie@example.com")
    switch_to(@client)
    get public_sample_path

    assert_response :success
    refute_includes response.body, "follow-button-"
    refute_includes response.body, "follow_sign_in"

    sign_in User.find_by!(email: "bob@example.com")
    switch_to(@client)
    get public_sample_path

    assert_response :success
    assert_includes response.body, "follow-button-#{@page_recording.id}-#{@client.id}"
    assert_includes response.body, "Follow"
    refute_includes response.body, "follow_sign_in"
  end

  test "a new member with edit on their workspace finishes with a follow" do
    email = "owner-#{SecureRandom.hex(4)}@example.com"
    get public_sample_path
    return_to = return_to_from(response.body)
    intent = intent_from(return_to)

    post recording_studio_user_otp_start_path,
         params: { email: email, return_to: return_to },
         headers: { "Turbo-Frame" => FRAME }
    post code_form_action(response.body),
         params: { code: otp_code },
         headers: { "Turbo-Frame" => FRAME }

    user = User.find_by!(email: email)
    assert_no_difference -> { follows_for_page } do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent }
    end
    assert_redirected_to recording_studio_followable.follow_sign_in_setup_path

    Current.actor = user
    # Dummy current-root picks the first workspace by name. This one sorts first.
    workspace = Workspace.create!(name: "A owned studio #{SecureRandom.hex(4)}")
    root = RecordingStudio.create_root_recording!(workspace, actor: user)
    owner = RecordingStudioAccessible.bootstrap_owner_access!(recording: root, actor: user)
    assert owner.success?, owner.failure? ? owner.error.to_s : "owner grant failed"
    assert RecordingStudioAccessible.authorized?(actor: user, recording: root, role: :edit)

    assert_difference -> { follows_on(root) }, 1 do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent },
                                                            headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
    assert_includes response.body, "Following"
    assert RecordingStudioFollowable::FollowQuery.active_for(root: root, target: @page_recording)
  end

  test "signed-out visitors see Follow and an email step in a modal" do
    get public_sample_path

    assert_response :success
    assert_includes response.body, "Follow"
    assert_includes response.body, "M12 9v6m3-3H9m12"
    assert_includes response.body, "data-modal-id="
    assert_includes response.body, 'name="email"'
    assert_includes response.body, "follow_sign_in"
    assert_includes response.body, "authenticity_token"
  end

  test "the follow sign-in page supplies a CSRF token for the cached shell modal" do
    get public_sample_path
    return_to = return_to_from(response.body)
    previous = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true

    get return_to

    assert_response :success
    assert_select 'meta[name="csrf-token"]'
    assert_select 'meta[name="csrf-param"]'
    assert_select 'input[name="authenticity_token"]'
  ensure
    ActionController::Base.allow_forgery_protection = previous
  end

  test "an embedded public page opens sign-in in a new tab" do
    get public_sample_path, headers: { "Sec-Fetch-Dest" => "iframe" }

    assert_response :success
    assert_includes response.body, 'target="_blank"'
    assert_includes response.body, "follow_sign_in"
  end

  test "email code signs the visitor in and the finish post follows once" do
    get public_sample_path
    return_to = return_to_from(response.body)

    post recording_studio_user_otp_start_path,
         params: { email: @alice.email, return_to: return_to },
         headers: { "Turbo-Frame" => FRAME }
    assert_response :success
    assert_select "input[name=code]"
    assert_select "input[name=accept_terms]", count: 0

    post code_form_action(response.body),
         params: { code: otp_code },
         headers: { "Turbo-Frame" => FRAME }
    assert_response :success
    assert_includes response.body, "csrf_token"
    assert_includes response.body, "recording_studio_user:signed_in"

    assert_difference -> { follows_for_page }, 1 do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent_from(return_to) },
                                                            headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
    assert_includes response.body, %(target="follow-button-#{@page_recording.id}-guest")
    assert_includes response.body, "Following"

    assert_no_difference -> { follows_for_page } do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent_from(return_to) },
                                                            headers: { "Accept" => "text/vnd.turbo-stream.html" }
    end
    assert_response :success
  end

  test "a new address signs in and does not follow without a workspace" do
    email = "new-#{SecureRandom.hex(4)}@example.com"
    get public_sample_path
    return_to = return_to_from(response.body)

    post recording_studio_user_otp_start_path,
         params: { email: email, return_to: return_to },
         headers: { "Turbo-Frame" => FRAME }
    assert_response :success
    assert_select "input[name=code]"
    assert_select "input[name=accept_terms]", count: 0

    assert_no_difference -> { follows_for_page } do
      post code_form_action(response.body),
           params: { code: otp_code },
           headers: { "Turbo-Frame" => FRAME }
      assert_response :success
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent_from(return_to) }
    end

    assert_redirected_to recording_studio_followable.follow_sign_in_setup_path
    follow_redirect!
    assert_includes response.body, "Finish setting up your account first"
    assert User.find_by!(email: email).confirmed?
  end

  test "a host setup url redirects instead of the setup page" do
    RecordingStudioFollowable.configuration.account_setup_url = "/welcome"
    email = "setup-#{SecureRandom.hex(4)}@example.com"
    get public_sample_path
    return_to = return_to_from(response.body)

    post recording_studio_user_otp_start_path,
         params: { email: email, return_to: return_to },
         headers: { "Turbo-Frame" => FRAME }
    post code_form_action(response.body),
         params: { code: otp_code },
         headers: { "Turbo-Frame" => FRAME }

    assert_no_difference -> { follows_for_page } do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent_from(return_to) }
    end
    assert_redirected_to "/welcome"
  end

  test "finish does not follow a trashed page" do
    sign_in @alice
    intent = RecordingStudioFollowable::FollowIntent.issue(
      RecordingStudioFollowable::FollowIntent::Request.new(
        target_id: @page_recording.id,
        page: "/public_sample",
        parent_url: nil,
        button: {},
        host: "www.example.com",
        allowed_origins: []
      )
    )
    RecordingStudioTrashable.void_recording!(@page_recording)

    assert_no_difference -> { follows_for_page } do
      post recording_studio_followable.follow_sign_in_path, params: { intent: intent }
    end

    assert_redirected_to "/"
    assert_equal I18n.t("recording_studio_followable.sign_in.missing_page"), flash[:alert]
  end

  test "a forged intent does not follow" do
    sign_in @alice
    before = follows_for_page

    post recording_studio_followable.follow_sign_in_path, params: { intent: "not-a-token" }

    assert_redirected_to "/"
    assert_equal before, follows_for_page
  end

  private

  def follows_for_page
    follows_on(@client)
  end

  def follows_on(root)
    RecordingStudioFollowable::FollowQuery.active_for(root: root, target: @page_recording).present? ? 1 : 0
  end

  def switch_to(root)
    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: { root_recording_id: root.id, return_to: "/sample" }
    }
    assert_response :redirect
    follow_redirect!
  end

  def return_to_from(body)
    raw = body[/name="return_to" value="([^"]+)"/, 1]
    CGI.unescapeHTML(raw.to_s)
  end

  def intent_from(return_to)
    Rack::Utils.parse_query(URI.parse(return_to).query)["intent"]
  end

  def code_form_action(body)
    body[/action="([^"]*otp\/challenge)"/, 1]
  end

  def otp_code
    challenge = RecordingStudioUser::OtpChallenge.order(created_at: :desc).first
    RecordingStudioUser.otp_message(challenge.id).fetch(:body)[/\d{6}/]
  end
end
