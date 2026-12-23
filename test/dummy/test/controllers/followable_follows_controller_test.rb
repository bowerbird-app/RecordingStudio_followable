# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class FollowableFollowsControllerTest < ActionDispatch::IntegrationTest
  EMPTY_STATE_ICON_MARK = {
    bookmark: "M17.593 3.322",
    bell: "M14.857 17.082"
  }.freeze
  FOLLOWS_MODAL_ID = "follows-browser"
  FOLLOWS_MODAL_FRAME = "#{FOLLOWS_MODAL_ID}-screen"
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @stranger = User.find_or_create_by!(email: "stranger@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    sign_in @admin
    Current.actor = @admin
    RecordingStudioFollowable.configuration.title = nil
    RecordingStudioFollowable.configuration.subtitle = nil
    RecordingStudioFollowable.configuration.followed_avatar = nil
    RecordingStudioFollowable.configuration.follower_avatar = nil
    load Rails.root.join("db/seeds.rb")
    @page = Page.find_by!(title: "Getting Started")
    @page_recording = RecordingStudio::Recording.find_by!(recordable: @page)
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
  end

  teardown do
    Current.actor = nil
    RecordingStudioFollowable.configuration.button = nil
    RecordingStudioFollowable.configuration.empty_state_title = nil
    RecordingStudioFollowable.configuration.empty_state_description = nil
    RecordingStudioFollowable.configuration.empty_state_icon = :bookmark
    RecordingStudioFollowable.configuration.followers_tab = nil
    RecordingStudioFollowable.configuration.followers_recording = nil
    RecordingStudioFollowable.configuration.follower_label = nil
    RecordingStudioFollowable.configuration.follower_url = nil
    RecordingStudioFollowable.configuration.followers_empty_state_title = nil
    RecordingStudioFollowable.configuration.following_description = nil
    RecordingStudioFollowable.configuration.followers_description = nil
    RecordingStudioFollowable.configuration.title = nil
    RecordingStudioFollowable.configuration.subtitle = nil
    RecordingStudioFollowable.configuration.followed_avatar = nil
    RecordingStudioFollowable.configuration.follower_avatar = nil
    RecordingStudioFollowable.configuration.page_size = RecordingStudioFollowable::Configuration::DEFAULT_PAGE_SIZE
  end

  test "html follow of a trashed page is refused" do
    RecordingStudioTrashable.void_recording!(@page_recording)

    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
    assert_nil RecordingStudioFollowable::FollowQuery.active_for(root: @client, target: @page_recording)
  end

  test "html follow under a trashed root is refused" do
    RecordingStudioTrashable.void_recording!(@client)

    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
  end

  test "index skips a follow whose target was trashed" do
    switch_to_client_workspace
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    RecordingStudioTrashable.void_recording!(@page_recording)

    get recording_studio_followable.follows_path

    assert_response :success
    refute_includes response.body, "Getting Started"
  end

  test "html follow creates a follow and redirects back" do
    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert RecordingStudioFollowable::FollowQuery.active_for(root: @client, target: @page_recording)
  end

  test "html unfollow removes the follow and redirects back" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    delete recording_studio_followable.follows_path,
           params: { target_id: @page_recording.id, root_id: @client.id },
           headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert_nil RecordingStudioFollowable::FollowQuery.active_for(root: @client, target: @page_recording)
  end

  test "unauthorized html follow redirects with an alert" do
    sign_in @stranger
    Current.actor = @stranger
    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
    assert_nil RecordingStudioFollowable::FollowQuery.active_for(root: @client, target: @page_recording)
  end

  test "unauthorized turbo_stream follow is forbidden" do
    sign_in @stranger
    Current.actor = @stranger
    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         as: :turbo_stream

    assert_response :forbidden
  end

  test "a view-only member is forbidden when follow writes require edit" do
    with_edit_required_follows do
      sign_in view_only_member
      Current.actor = view_only_member

      post recording_studio_followable.follows_path,
           params: { target_id: @page_recording.id, root_id: @client.id },
           as: :turbo_stream
      assert_response :forbidden
      assert_nil active_client_follow

      post recording_studio_followable.follows_path,
           params: { target_id: @page_recording.id, root_id: @client.id },
           headers: { "HTTP_REFERER" => "/" }
      assert_redirected_to "/"
      assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
      assert_nil active_client_follow

      Current.actor = @admin
      RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
      Current.actor = view_only_member

      delete recording_studio_followable.follows_path,
             params: { target_id: @page_recording.id, root_id: @client.id },
             as: :turbo_stream
      assert_response :forbidden
      assert active_client_follow

      delete recording_studio_followable.follows_path,
             params: { target_id: @page_recording.id, root_id: @client.id },
             headers: { "HTTP_REFERER" => "/" }
      assert_redirected_to "/"
      assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
      assert active_client_follow
    end
  end

  test "an edit member can follow and unfollow when follow writes require edit" do
    with_edit_required_follows do
      sign_in edit_member
      Current.actor = edit_member

      post recording_studio_followable.follows_path,
           params: { target_id: @page_recording.id, root_id: @client.id },
           as: :turbo_stream
      assert_response :success
      assert_includes response.body, "Following"
      assert active_client_follow

      delete recording_studio_followable.follows_path,
             params: { target_id: @page_recording.id, root_id: @client.id },
             as: :turbo_stream
      assert_response :success
      assert_includes response.body, "Follow"
      assert_nil active_client_follow
    end
  end

  test "turbo_stream follow replaces the button with Following" do
    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         as: :turbo_stream

    assert_response :success
    assert_equal Mime[:turbo_stream], response.media_type
    assert_includes response.body, 'action="replace"'
    assert_includes response.body, "Following"
    assert_includes response.body, "M9 12.75 11.25 15 15 9.75M21"
    assert_includes response.body, "Unfollow"
  end

  test "turbo_stream unfollow replaces the button with Follow" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    delete recording_studio_followable.follows_path,
           params: { target_id: @page_recording.id, root_id: @client.id },
           as: :turbo_stream

    assert_response :success
    assert_equal Mime[:turbo_stream], response.media_type
    assert_includes response.body, "Follow"
    assert_includes response.body, "M12 9v6m3-3H9m12"
    assert_includes response.body, 'data-fp-style="default"'
    refute_includes response.body, "Unfollow"
  end

  test "turbo_stream follow uses the configured following look" do
    RecordingStudioFollowable.configuration.button = { following: { label: "Tracked", style: :ghost } }
    post recording_studio_followable.follows_path,
         params: { target_id: @page_recording.id, root_id: @client.id },
         as: :turbo_stream

    assert_response :success
    assert_includes response.body, "Tracked"
    assert_includes response.body, 'data-fp-style="ghost"'
    assert_includes response.body, "M9 12.75 11.25 15 15 9.75M21"
  ensure
    RecordingStudioFollowable.unfollow(target: @page_recording, root: @client, actor: @admin)
  end

  test "turbo_stream re-render keeps per-call button overrides" do
    post recording_studio_followable.follows_path,
         params: {
           target_id: @page_recording.id,
           root_id: @client.id,
           follow_button: {
             follow: { style: "ghost", label: "Mark" },
             following: { label: "Kept", style: "secondary" }
           }
         },
         as: :turbo_stream

    assert_response :success
    assert_includes response.body, "Kept"
    assert_includes response.body, "M9 12.75 11.25 15 15 9.75M21"
    assert_includes response.body, 'data-fp-style="secondary"'
    assert_includes CGI.unescape(response.body), "follow_button[follow][label]=Mark"
    assert_includes CGI.unescape(response.body), "follow_button[follow][style]=ghost"

    delete recording_studio_followable.follows_path,
           params: {
             target_id: @page_recording.id,
             root_id: @client.id,
             follow_button: {
               follow: { style: "ghost", label: "Mark" },
               following: { label: "Kept" }
             }
           },
           as: :turbo_stream

    assert_response :success
    assert_includes response.body, ">Mark</span>"
    assert_includes response.body, "M12 9v6m3-3H9m12"
    assert_includes response.body, 'data-fp-style="ghost"'
    assert_includes response.body, 'name="follow_button[following][label]"'
    assert_includes response.body, 'value="Kept"'
  end

  test "following page query count does not grow with the number of rows" do
    # Home previews five follows, so a two-row list is already loaded.
    # Eight and twenty both miss that preview and have to load the page.
    small_root = build_followed_pages(8)
    large_root = build_followed_pages(20)
    small = follows_index_queries(small_root)
    large = follows_index_queries(large_root)

    assert_operator small.size, :>, 0
    assert_equal small.size, large.size,
                 "Following page queries grew with the row count.\n" \
                 "small (#{small.size}):\n#{small.join("\n")}\n\n" \
                 "large (#{large.size}):\n#{large.join("\n")}"
  end

  test "index lists follows for the current root" do
    switch_to_client_workspace
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)

    get recording_studio_followable.follows_path

    assert_response :success
    assert_includes response.body, "Following"
    assert_includes response.body, "Getting Started"
    assert_includes response.body, "/pages/#{@page.id}"
    assert_select "ul[data-pagination-content] a[href=?]", "/pages/#{@page.id}", text: "Getting Started" do |links|
      assert_equal 1, links.length
      assert_select links.first, "button", count: 0
      assert_select links.first, "form", count: 0
    end
    assert_includes response.body, "Unfollow"
    assert_includes response.body, "flat-pack-list-divided"
    assert_follows_list_card
    assert_follows_page_grid
    assert_follows_default_layout
    assert_select "turbo-frame##{FOLLOWS_MODAL_FRAME}", count: 0
    assert_select "[data-turbo-frame=_top]", count: 0
    refute_includes response.body, "flat_pack_modal_screen"
    refute_includes response.body, "Pages this workspace is watching."
    refute_includes response.body, "fp-empty-state"
    assert_equal 1, response.body.scan(/<h1[\s>]/i).length
  end

  test "index is empty when the current root follows nothing" do
    private_root = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Private Workspace"))
    switch_to_workspace(private_root)

    get recording_studio_followable.follows_path

    assert_response :success
    assert_empty_state "You haven't followed anything yet."
    assert_select ".fp-card", count: 0
    assert_follows_page_grid
    refute_includes response.body, "Nothing on the list yet"
    refute_includes response.body, "flat-pack--pagination-infinite"

    get "/"

    assert_response :success
    assert_empty_state "You haven't followed anything yet."
    refute_includes response.body, "Nothing on the list yet"
  end

  test "home and the following page share the host empty state copy" do
    title = "You haven't followed any press centers yet."
    description = "Open a press center and hit Follow."
    RecordingStudioFollowable.configuration.empty_state_title = title
    RecordingStudioFollowable.configuration.empty_state_description = description
    private_root = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Private Workspace"))
    switch_to_workspace(private_root)

    get recording_studio_followable.follows_path

    assert_response :success
    assert_empty_state title, description: description
    assert_select ".fp-empty-state h3", text: "You haven't followed anything yet.", count: 0

    get "/"

    assert_response :success
    assert_empty_state title, description: description
  end

  test "empty state icon can be replaced or hidden" do
    private_root = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Private Workspace"))
    switch_to_workspace(private_root)
    RecordingStudioFollowable.configuration.empty_state_icon = :bell

    get recording_studio_followable.follows_path

    assert_response :success
    assert_empty_state "You haven't followed anything yet.", icon: :bell

    RecordingStudioFollowable.configuration.empty_state_icon = false

    get recording_studio_followable.follows_path

    assert_response :success
    assert_empty_state "You haven't followed anything yet.", icon: nil
  end

  test "unauthorized html index redirects with an alert" do
    sign_in @stranger
    Current.actor = @stranger
    get recording_studio_followable.follows_path, headers: { "HTTP_REFERER" => "/" }

    assert_redirected_to "/"
    assert_equal I18n.t("recording_studio_followable.follows.unauthorized"), flash[:alert]
  end

  test "unauthorized turbo_stream index is forbidden" do
    sign_in @stranger
    Current.actor = @stranger
    get recording_studio_followable.follows_path, as: :turbo_stream

    assert_response :forbidden
  end

  test "follows rows omit an avatar until the host returns one" do
    switch_to_client_workspace
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    RecordingStudioFollowable.follow(target: @client, root: studio, actor: @admin)

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0

    RecordingStudioFollowable.configuration.followed_avatar = ->(_follow) { "   " }
    RecordingStudioFollowable.configuration.follower_avatar = ->(_follow) { {} }

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0

    RecordingStudioFollowable.configuration.followed_avatar = ->(_follow) { raise "no image" }
    RecordingStudioFollowable.configuration.follower_avatar = ->(_follow) { nil }

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "span[class*='avatar-background-color']", count: 0
  end

  test "index paginates newest first and the next xhr slice returns the rest" do
    list_root = RecordingStudio.create_root_recording!(Workspace.create!(name: "Follow list #{SecureRandom.hex(4)}"), actor: @admin)
    RecordingStudioAccessible.bootstrap_owner_access!(recording: list_root, actor: @admin)
    switch_to_workspace(list_root)
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    titles = %w[Alpha Bravo Charlie]
    titles.each do |title|
      page = Page.create!(title: title)
      recording = RecordingStudio.record!(
        action: "created",
        recordable: page,
        root_recording: studio,
        parent_recording: studio
      ).recording
      RecordingStudioFollowable.follow(target: recording, root: list_root, actor: @admin)
    end
    RecordingStudioFollowable.configuration.page_size = 2
    RecordingStudioFollowable.configuration.followed_avatar = lambda { |follow|
      { name: follow.recordable.target_recording.recordable.title }
    }

    get recording_studio_followable.follows_path

    assert_response :success
    assert_includes response.body, "Charlie"
    assert_includes response.body, "Bravo"
    refute_includes response.body, "Alpha"
    assert_select "span", text: "Ch"
    assert_select "span", text: "Br"
    assert_select "span", text: "Al", count: 0
    assert_includes response.body, "data-pagination-content"
    assert_includes response.body, "flat-pack-list-divided"
    assert_includes response.body, "flat-pack--pagination-infinite"
    assert_follows_list_card
    assert_follows_page_grid
    assert_select ".fp-grid__item [data-controller='flat-pack--pagination-infinite']", count: 1
    cursor = CGI.unescape(CGI.unescapeHTML(response.body[/cursor=([^"&]+)/, 1].to_s))
    assert cursor.present?

    get recording_studio_followable.follows_path(cursor: cursor),
        headers: { "X-Requested-With" => "XMLHttpRequest" }

    assert_response :success
    assert_includes response.body, "Alpha"
    refute_includes response.body, "Charlie"
    assert_select "span", text: "Al"
    assert_select "span", text: "Ch", count: 0
    assert_includes response.body, "flat-pack-list-divided"
    assert_follows_list_card
    refute_includes response.body, "md:grid-cols-2"
    refute_includes response.body, "data-recording-studio-default-layout"
    refute_includes response.body, "flat-pack--pagination-infinite"
    assert_select "[data-turbo-frame=_top]", count: 0
  ensure
    RecordingStudioFollowable.configuration.page_size = RecordingStudioFollowable::Configuration::DEFAULT_PAGE_SIZE
  end

  test "tab description uses the locale, an override, a callable, or nothing" do
    switch_to_client_workspace

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "p.fp-text", text: "What you follow"
    assert_select "p.fp-text", text: "Who follows you", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "p.fp-text", text: "Who follows you"
    assert_select "p.fp-text", text: "What you follow", count: 0

    RecordingStudioFollowable.configuration.following_description = "  Press centers you follow  "
    RecordingStudioFollowable.configuration.followers_description = lambda { |controller|
      "Workspaces that follow #{controller.class.name}"
    }

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "p.fp-text", text: "Press centers you follow"

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "p.fp-text", text: "Workspaces that follow RecordingStudioFollowable::FollowsController"

    RecordingStudioFollowable.configuration.following_description = ""
    RecordingStudioFollowable.configuration.followers_description = "   "

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "p.fp-text", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "p.fp-text", count: 0
  end

  test "follows page title and subtitle come from config" do
    switch_to_client_workspace

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Follow"
    assert_select "p.fp-type-body--lg", count: 0
    assert_select "p.fp-text", text: "What you follow"

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Followers"
    assert_select "p.fp-type-body--lg", count: 0

    RecordingStudioFollowable.configuration.title = "  Press follows  "
    RecordingStudioFollowable.configuration.subtitle = "  Newest first  "

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Press follows"
    assert_select "p.fp-type-body--lg", text: "Newest first"
    assert_select "p.fp-text", text: "What you follow"

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Press follows"
    assert_select "p.fp-type-body--lg", text: "Newest first"
    assert_select "p.fp-text", text: "Who follows you"

    RecordingStudioFollowable.configuration.title = lambda { |controller|
      controller.params[:tab].to_s == "followers" ? "Who follows #{controller.class.name}" : "Your follows"
    }
    RecordingStudioFollowable.configuration.subtitle = lambda { |controller|
      controller.params[:tab].to_s == "followers" ? "Follower line" : "Following line"
    }

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Your follows"
    assert_select "p.fp-type-body--lg", text: "Following line"

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Who follows RecordingStudioFollowable::FollowsController"
    assert_select "p.fp-type-body--lg", text: "Follower line"

    RecordingStudioFollowable.configuration.subtitle = ""

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Your follows"
    assert_select "p.fp-type-body--lg", count: 0

    RecordingStudioFollowable.configuration.subtitle = "   "

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "p.fp-type-body--lg", count: 0

    RecordingStudioFollowable.configuration.title = nil
    RecordingStudioFollowable.configuration.subtitle = nil

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Follow"
    assert_select "p.fp-type-body--lg", count: 0

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Followers"
    assert_select "p.fp-type-body--lg", count: 0
  end

  test "follows page links the Following and Followers tabs" do
    switch_to_client_workspace

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "h1", text: "Follow"
    assert_follows_default_layout
    assert_follows_tab_switcher(selected: "Following")
    assert_select "p.fp-text", text: "What you follow"

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_follows_tab_switcher(selected: "Followers")
    assert_select "p.fp-text", text: "Who follows you"

    get recording_studio_followable.follows_path(tab: "nope")

    assert_response :success
    assert_select "h1", text: "Follow"
  end

  test "followers tab lists who follows the current root without unfollow" do
    switch_to_client_workspace
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    RecordingStudioFollowable.follow(target: @client, root: studio, actor: @admin)

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Followers"
    assert_follows_default_layout
    assert_select "a[href=?][aria-current=page]", recording_studio_followable.follows_path(tab: "followers"), text: "Followers"
    assert_includes response.body, "Studio Workspace"
    assert_follows_list_card
    assert_follows_page_grid
    assert_select "[data-follower-row-sizer][aria-hidden=true] button[disabled]", minimum: 1
    refute_includes response.body, "Unfollow"
    refute_includes response.body, "flat-pack--pagination-infinite"
  end

  test "followers tab has its own empty state and reuses the empty icon" do
    private_root = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Private Workspace"))
    switch_to_workspace(private_root)
    RecordingStudioFollowable.configuration.empty_state_icon = :bell

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_empty_state "Nobody is following yet.", icon: :bell
    assert_select ".fp-card", count: 0
    assert_follows_page_grid
    refute_includes response.body, "You haven't followed anything yet."
    refute_includes response.body, "Unfollow"

    RecordingStudioFollowable.configuration.followers_empty_state_title = "No one is watching."

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_empty_state "No one is watching.", icon: :bell
  end

  test "followers_tab false keeps the following page and hides the followers tab" do
    switch_to_client_workspace
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    RecordingStudioFollowable.configuration.followers_tab = false

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_select "h1", text: "Follow"
    assert_includes response.body, "Getting Started"
    assert_includes response.body, "Unfollow"
    assert_select "a", text: "Followers", count: 0
    assert_select "nav.flat-pack-page-nav button[aria-label='Go back']", count: 1
    refute_includes response.body, "Nobody is following yet."
  end

  test "followers tab uses the configured recording, label, and url" do
    private_root = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Private Workspace"))
    switch_to_workspace(private_root)
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    RecordingStudioFollowable.configuration.followers_recording = ->(_context) { @page_recording }
    RecordingStudioFollowable.configuration.follower_label = lambda { |follow|
      "Fan #{follow.root_recording.recordable.name}"
    }
    RecordingStudioFollowable.configuration.follower_url = ->(_follow) { "/pages/#{@page.id}" }

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_includes response.body, "Fan Client Workspace"
    assert_includes response.body, "/pages/#{@page.id}"
    refute_includes response.body, "Unfollow"
    refute_includes response.body, "Getting Started"
  end

  test "followers tab paginates newest first and the next xhr slice returns the rest" do
    list_root = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Followed root #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    RecordingStudioAccessible.bootstrap_owner_access!(recording: list_root, actor: @admin)
    switch_to_workspace(list_root)
    names = %w[Alpha Bravo Charlie]
    names.each_with_index do |name, index|
      root = RecordingStudio.create_root_recording!(Workspace.create!(name: "#{name} #{SecureRandom.hex(2)}"), actor: @admin)
      RecordingStudioAccessible.bootstrap_owner_access!(recording: root, actor: @admin)
      follow = RecordingStudioFollowable.follow(target: list_root, root: root, actor: @admin)
      follow.update_columns(created_at: index.hours.ago)
    end
    RecordingStudioFollowable.configuration.page_size = 2
    RecordingStudioFollowable.configuration.follower_avatar = lambda { |follow|
      "https://cdn.example/#{follow.root_recording.recordable.name.split.first}.png"
    }

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :success
    assert_includes response.body, "Alpha"
    assert_includes response.body, "Bravo"
    refute_includes response.body, "Charlie"
    assert_select "img[src=?]", "https://cdn.example/Alpha.png"
    assert_select "img[src=?]", "https://cdn.example/Bravo.png"
    assert_select "img[src=?]", "https://cdn.example/Charlie.png", count: 0
    refute_includes response.body, "Unfollow"
    assert_includes response.body, "tab=followers"
    assert_includes response.body, "flat-pack--pagination-infinite"
    assert_follows_list_card
    assert_follows_page_grid
    assert_select ".fp-grid__item [data-controller='flat-pack--pagination-infinite']", count: 1
    cursor = CGI.unescape(CGI.unescapeHTML(response.body[/cursor=([^"&]+)/, 1].to_s))
    assert cursor.present?

    get recording_studio_followable.follows_path(tab: "followers", cursor: cursor),
        headers: { "X-Requested-With" => "XMLHttpRequest" }

    assert_response :success
    assert_includes response.body, "Charlie"
    refute_includes response.body, "Alpha"
    assert_select "img[src=?]", "https://cdn.example/Charlie.png"
    assert_select "img[src=?]", "https://cdn.example/Alpha.png", count: 0
    refute_includes response.body, "Unfollow"
    assert_follows_list_card
    refute_includes response.body, "md:grid-cols-2"
    refute_includes response.body, "flat-pack--pagination-infinite"
    assert_select "[data-turbo-frame=_top]", count: 0
  end

  test "modal frame renders following inside the screen without the page layout" do
    list_root = RecordingStudio.create_root_recording!(Workspace.create!(name: "Modal list #{SecureRandom.hex(4)}"), actor: @admin)
    RecordingStudioAccessible.bootstrap_owner_access!(recording: list_root, actor: @admin)
    switch_to_workspace(list_root)
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    %w[Alpha Bravo Charlie].each do |title|
      page = Page.create!(title: title)
      recording = RecordingStudio.record!(
        action: "created",
        recordable: page,
        root_recording: studio,
        parent_recording: studio
      ).recording
      RecordingStudioFollowable.follow(target: recording, root: list_root, actor: @admin)
    end
    RecordingStudioFollowable.configuration.page_size = 2

    get recording_studio_followable.follows_path, headers: follows_modal_headers

    assert_response :success
    assert_select "turbo-frame##{FOLLOWS_MODAL_FRAME}"
    assert_select "[data-fp-screen][data-title=?]", "Follow"
    assert_select "h1", count: 0
    assert_select "nav.flat-pack-page-nav", count: 0
    refute_includes response.body, "data-recording-studio-default-layout"
    refute_includes response.body, "md:grid-cols-2"
    refute_includes response.body, "What you follow"
    refute_includes response.body, "Newest first"
    assert_modal_tab_switcher(selected: "Following")
    assert_select "ul[data-pagination-content] a[data-turbo-frame=_top]", text: "Charlie"
    assert_select "ul[data-pagination-content] a[data-turbo-frame=_top]", text: "Bravo"
    assert_select "[data-turbo-frame=_top]", text: "Following", count: 0
    assert_select "[data-turbo-frame=_top]", text: "Followers", count: 0
    assert_includes response.body, "flat-pack--pagination-infinite"
    assert_includes response.body, "modal=#{FOLLOWS_MODAL_ID}"
    assert_includes response.body, "Unfollow"
  ensure
    RecordingStudioFollowable.configuration.page_size = RecordingStudioFollowable::Configuration::DEFAULT_PAGE_SIZE
  end

  test "modal frame followers rows link out of the frame" do
    switch_to_client_workspace
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    RecordingStudioFollowable.follow(target: @client, root: studio, actor: @admin)
    RecordingStudioFollowable.configuration.follower_url = ->(_follow) { "/pages/#{@page.id}" }

    get recording_studio_followable.follows_path(tab: "followers"), headers: follows_modal_headers

    assert_response :success
    assert_select "turbo-frame##{FOLLOWS_MODAL_FRAME}"
    assert_select "[data-fp-screen][data-title=?]", "Followers"
    assert_modal_tab_switcher(selected: "Followers")
    assert_select "ul[data-pagination-content] a[href=?][data-turbo-frame=_top]", "/pages/#{@page.id}", text: "Studio Workspace"
    assert_select "[data-follower-row-sizer][aria-hidden=true] button[disabled]", minimum: 1
    refute_includes response.body, "md:grid-cols-2"
    refute_includes response.body, "data-recording-studio-default-layout"
    refute_includes response.body, "Who follows you"
    refute_includes response.body, "Newest first"
    refute_includes response.body, "Unfollow"
    refute_includes response.body, "nav.flat-pack-page-nav"
  end

  test "modal xhr slice keeps row links on the top frame" do
    list_root = RecordingStudio.create_root_recording!(Workspace.create!(name: "Modal xhr #{SecureRandom.hex(4)}"), actor: @admin)
    RecordingStudioAccessible.bootstrap_owner_access!(recording: list_root, actor: @admin)
    switch_to_workspace(list_root)
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    pages = %w[Alpha Bravo Charlie].map do |title|
      page = Page.create!(title: title)
      recording = RecordingStudio.record!(
        action: "created",
        recordable: page,
        root_recording: studio,
        parent_recording: studio
      ).recording
      RecordingStudioFollowable.follow(target: recording, root: list_root, actor: @admin)
      page
    end
    RecordingStudioFollowable.configuration.page_size = 2

    get recording_studio_followable.follows_path, headers: follows_modal_headers

    cursor = CGI.unescape(CGI.unescapeHTML(response.body[/cursor=([^"&]+)/, 1].to_s))
    assert cursor.present?

    get recording_studio_followable.follows_path(cursor: cursor, modal: FOLLOWS_MODAL_ID),
        headers: { "X-Requested-With" => "XMLHttpRequest" }

    assert_response :success
    assert_includes response.body, "Alpha"
    assert_select "turbo-frame", count: 0
    refute_includes response.body, "md:grid-cols-2"
    alpha = pages.first
    assert_select "a[href=?][data-turbo-frame=_top]", "/pages/#{alpha.id}", text: "Alpha"
  ensure
    RecordingStudioFollowable.configuration.page_size = RecordingStudioFollowable::Configuration::DEFAULT_PAGE_SIZE
  end

  private

  def switch_to_client_workspace
    switch_to_workspace(@client)
  end

  def assert_follows_list_card
    assert_select ".fp-card.border[data-fp-card-padding=none] > ul[data-pagination-content].flat-pack-list-divided", count: 1
    assert_select ".fp-card [data-controller='flat-pack--pagination-infinite']", count: 0
  end

  def assert_follows_tab_switcher(selected:)
    following = recording_studio_followable.follows_path
    followers = recording_studio_followable.follows_path(tab: "followers")
    active = selected == "Followers" ? followers : following
    quiet = selected == "Followers" ? following : followers
    [".fp-button-group-menu__row", ".fp-button-group-menu__panel"].each do |slot|
      assert_select ".fp-top-nav__right #{slot} a[href=?]", following, text: "Following", count: 1
      assert_select ".fp-top-nav__right #{slot} a[href=?]", followers, text: "Followers", count: 1
      assert_select ".fp-top-nav__right #{slot} a[href=?][aria-current=page]", active, text: selected, count: 1
      assert_select ".fp-top-nav__right #{slot} a[href=?][aria-current=page]", quiet, count: 0
    end
    assert_select ".fp-top-nav__left a", text: "Followers", count: 0
    assert_select ".fp-top-nav__right a.fp-button-current", count: 0
    assert_select ".fp-top-nav__right a[href=?][data-turbo-frame]", following, count: 0
    assert_select ".fp-top-nav__right a[href=?][data-turbo-frame]", followers, count: 0
  end

  def follows_modal_headers
    { "Turbo-Frame" => FOLLOWS_MODAL_FRAME }
  end

  def assert_modal_tab_switcher(selected:)
    following = recording_studio_followable.follows_path
    followers = recording_studio_followable.follows_path(tab: "followers")
    active = selected == "Followers" ? followers : following
    quiet = selected == "Followers" ? following : followers
    header = "turbo-frame##{FOLLOWS_MODAL_FRAME} [data-fp-screen-header-actions]"
    [".fp-button-group-menu__row", ".fp-button-group-menu__panel"].each do |slot|
      assert_select "#{header} #{slot} a[href=?][data-turbo-frame=?]", following, FOLLOWS_MODAL_FRAME, text: "Following", count: 1
      assert_select "#{header} #{slot} a[href=?][data-turbo-frame=?]", followers, FOLLOWS_MODAL_FRAME, text: "Followers", count: 1
      assert_select "#{header} #{slot} a[href=?][aria-current=page]", active, text: selected, count: 1
      assert_select "#{header} #{slot} a[href=?][aria-current=page]", quiet, count: 0
    end
    refute_includes response.body, "SegmentedButtons"
  end

  def assert_follows_default_layout
    assert_select "body[data-recording-studio-default-layout=true]", count: 1
    assert_select "nav.flat-pack-page-nav[aria-label='Page navigation'][data-controller='flat-pack--page-nav']", count: 1
    assert_select "nav.flat-pack-page-nav button[aria-label='Go back']", count: 1
  end

  def assert_follows_page_grid
    assert_select ".grid.grid-cols-1" do |grids|
      assert_equal 1, grids.length
      assert_includes grids.first["class"], "md:grid-cols-2"
      assert_select grids.first, ".fp-grid__item", count: 1
    end
    assert_select ".grid h1", count: 0
    assert_select ".grid p.fp-text", count: 0
    assert_select ".grid a[href=?]", recording_studio_followable.follows_path, count: 0
    assert_select ".grid a[href=?]", recording_studio_followable.follows_path(tab: "followers"), count: 0
  end

  def assert_empty_state(title, description: nil, icon: :bookmark)
    states = css_select(".fp-empty-state").reject { |node| node.ancestors("#follows-browser").any? }
    assert_equal 1, states.length
    assert_equal title, states.first.at_css("h3")&.text
    paragraphs = states.first.css("p")
    if description
      assert_equal [description], paragraphs.map { |node| node.text }
    else
      assert_empty paragraphs
    end
    icons = states.first.css("svg")
    if icon
      assert_equal 1, icons.length
      assert_includes icons.first.to_html, EMPTY_STATE_ICON_MARK.fetch(icon)
    else
      assert_empty icons
    end
  end

  def view_only_member
    @view_only_member ||= User.find_by!(email: "charlie@example.com")
  end

  def edit_member
    @edit_member ||= User.find_by!(email: "bob@example.com")
  end

  def active_client_follow
    RecordingStudioFollowable::FollowQuery.active_for(root: @client, target: @page_recording)
  end

  def with_edit_required_follows
    studio = RecordingStudio.configuration
    trashable = RecordingStudioTrashable.configuration
    previous_write = studio.authorize_write
    previous_resolver = trashable.authorization_resolver
    studio.authorize_write = lambda do |actor:, root_recording: nil, parent_recording: nil, recording: nil, **|
      [root_recording, parent_recording, recording].any? do |candidate|
        candidate.present? && RecordingStudioAccessible.authorized?(actor: actor, recording: candidate, role: :edit)
      end
    end
    trashable.authorization_resolver = lambda do |actor:, recording:, role:, **|
      next unless recording&.recordable_type == "RecordingStudioFollowable::Follow"

      RecordingStudioAccessible.authorized?(actor: actor, recording: recording, role: role)
    end
    yield
  ensure
    studio.authorize_write = previous_write
    trashable.authorization_resolver = previous_resolver
  end

  def build_followed_pages(row_count)
    list_root = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Query list #{row_count} #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    RecordingStudioAccessible.bootstrap_owner_access!(recording: list_root, actor: @admin)
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    row_count.times do |index|
      page = Page.create!(title: "Query page #{row_count}-#{index}")
      recording = RecordingStudio.record!(
        action: "created",
        recordable: page,
        root_recording: studio,
        parent_recording: studio
      ).recording
      RecordingStudioFollowable.follow(target: recording, root: list_root, actor: @admin)
    end
    list_root
  end

  def follows_index_queries(list_root)
    switch_to_workspace(list_root)
    queries = []
    callback = lambda do |*, payload|
      sql = payload[:sql].to_s
      next if payload[:name] == "SCHEMA" || payload[:cached]
      next if sql.match?(/\A(?:BEGIN|COMMIT|ROLLBACK|SAVEPOINT|RELEASE SAVEPOINT)/i)

      queries << sql.squish
    end
    ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
      get recording_studio_followable.follows_path
    end
    assert_response :success
    row_count = list_root.recordable.name[/Query list (\d+)/, 1]
    assert_includes response.body, "Query page #{row_count}-0"
    queries
  end

  def switch_to_workspace(root)
    return unless defined?(RecordingStudioRootSwitchable)

    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: {
        root_recording_id: root.id,
        return_to: "/"
      }
    }
    assert_response :redirect
    follow_redirect!
  end
end
