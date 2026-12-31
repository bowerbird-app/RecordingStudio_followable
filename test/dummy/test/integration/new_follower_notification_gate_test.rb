# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class NewFollowerNotificationGateTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @alice = User.find_or_create_by!(email: "alice@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    @alice.confirm_for_password_sign_in!
    sign_in @admin
    Current.actor = @admin
    load Rails.root.join("db/seeds.rb")
    @studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    @page = Page.find_by!(title: "Getting Started")
    @page_recording = RecordingStudio::Recording.find_by!(recordable: @page)
  end

  teardown do
    Current.actor = nil
    RecordingStudio::Gates.reset!
  end

  test "following the notification url triggers the followers gate" do
    RecordingStudioFollowable.unfollow(target: @page_recording, root: @client, actor: @alice)
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)
    notice = RecordingStudioNotifications::Notification.find_by!(
      notification_type: "new_follower",
      recipient: @admin,
      recording_id: @page_recording.id
    )
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      RecordingStudio::GateDecision.deny(redirect_to: "/plans", reason: "Followers are for members")
    end
    switch_to_workspace(@studio)

    get notice.url

    assert_redirected_to "/plans"
  end

  private

  def switch_to_workspace(root)
    patch "/recording_studio_root_switchable/v1/root_switch", params: {
      scope: "all_workspaces",
      root_switch: { root_recording_id: root.id, return_to: "/" }
    }
    assert_response :redirect
    follow_redirect!
  end
end
