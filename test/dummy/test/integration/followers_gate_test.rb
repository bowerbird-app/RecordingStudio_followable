# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class FollowersGateIntegrationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  MODAL_ID = "follows-browser"
  MODAL_FRAME = "#{MODAL_ID}-screen"

  setup do
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    sign_in @admin
    Current.actor = @admin
    load Rails.root.join("db/seeds.rb")
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    switch_to_workspace(@client)
  end

  teardown do
    Current.actor = nil
    RecordingStudio::Gates.reset!
    Thread.current[:followers_gate_access_grant] = nil
  end

  test "full page followers redirects when the gate sets redirect_to" do
    deny_followers(redirect_to: "/plans", reason: "Followers are for members")

    get recording_studio_followable.follows_path(tab: "followers")

    assert_redirected_to "/plans"
    assert_nil flash[:alert]
  end

  test "full page followers returns forbidden when the gate has no redirect" do
    deny_followers(reason: "Followers are for members")

    get recording_studio_followable.follows_path(tab: "followers")

    assert_response :forbidden
  end

  test "followers tab stays on the following page when a gate is registered" do
    deny_followers(redirect_to: "/plans")

    get recording_studio_followable.follows_path

    assert_response :success
    assert_select "a[href=?]", recording_studio_followable.follows_path(tab: "followers"), text: "Followers"
  end

  test "modal followers request renders the core deny panel with the host details" do
    deny_followers(
      redirect_to: "/plans",
      reason: "Followers are for members",
      details: {
        title: "Members can see followers",
        subtitle: "Join to see who follows this.",
        button: "See plans"
      }
    )

    get recording_studio_followable.follows_path(tab: "followers"),
        headers: { "Turbo-Frame" => MODAL_FRAME }

    assert_response :success
    assert_select "turbo-frame##{MODAL_FRAME}" do
      assert_select "h3", text: "Members can see followers"
      assert_select "p", text: "Join to see who follows this."
      assert_select "a[href='/plans'][data-turbo-frame=_top]", text: "See plans"
    end
    refute_includes response.body, "data-recording-studio-default-layout"
  end

  test "infinite scroll followers request is denied" do
    deny_followers(redirect_to: "/plans", reason: "Followers are for members")

    get recording_studio_followable.follows_path(tab: "followers", cursor: "next"),
        headers: { "X-Requested-With" => "XMLHttpRequest" }

    assert_redirected_to "/plans"
    refute_includes response.body, "flat-pack--pagination-infinite"
  end

  test "api followers action is forbidden with the gate reason" do
    deny_followers(redirect_to: "/plans", reason: "Followers are for members")
    page = Page.find_by!(title: "Getting Started")
    page_recording = RecordingStudio::Recording.find_by!(recordable: page)
    install_followers_api_grant!

    get "/recording_studio_api/api/v1/pages/#{page_recording.id}/actions/followers",
        headers: { "Authorization" => "Bearer followers-gate-token" }

    assert_response :forbidden
    body = JSON.parse(response.body)
    assert_equal "forbidden", body.dig("error", "code")
    assert_equal "Followers are for members", body.dig("error", "message")
  end

  private

  def deny_followers(redirect_to: nil, reason: nil, details: nil)
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      RecordingStudio::GateDecision.deny(redirect_to: redirect_to, reason: reason, details: details)
    end
  end

  def switch_to_workspace(root)
    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: { root_recording_id: root.id, return_to: "/" }
    }
    assert_response :redirect
    follow_redirect!
  end

  def install_followers_api_grant!
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    access_recording = RecordingStudioAccessible.access_recordings_for_actor(recording: studio, actor: @admin).first
    client = FollowersGateClient.new(@admin)
    credential = FollowersGateCredential.new
    Thread.current[:followers_gate_access_grant] = RecordingStudioApi::AccessGrant.new(
      api_client: client,
      credential: credential,
      access_recording: access_recording,
      root_recording: studio,
      authorized_by: @admin
    )
    return if RecordingStudioApi::Api::V1::MemberActionsController < FollowersGateApiAuth

    RecordingStudioApi::Api::V1::MemberActionsController.prepend(FollowersGateApiAuth)
  end

  module FollowersGateApiAuth
    def authenticate_api_client!
      grant = Thread.current[:followers_gate_access_grant]
      return super if grant.nil?

      @current_api_client = grant.api_client
      @current_api_credential = grant.credential
      @current_access_recording = grant.access_recording
      @current_root_recording = grant.root_recording
      @current_access_grant = grant
      Current.actor = grant.actor if defined?(Current) && Current.respond_to?(:actor=)
    end
  end

  class FollowersGateCredential
    def oauth_authorization
      nil
    end
  end

  class FollowersGateClient
    def initialize(owner)
      @owner = owner
    end

    attr_reader :owner

    def api_key
      "public"
    end

    def registered_for_api?(*)
      true
    end
  end
end
