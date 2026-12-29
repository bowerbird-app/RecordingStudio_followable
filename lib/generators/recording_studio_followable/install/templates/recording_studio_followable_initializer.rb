# frozen_string_literal: true

RecordingStudioFollowable.configure do |config|
  config.allowed_parent_types = ["Workspace"]
  # Notify members of the followed item's workspace. Default is true.
  # Copy stays generic so a followers paywall is not leaked.
  # config.notify_on_follow = true
  # Optional. Return a path for a followed recording. A present value wins.
  # When this is unset or blank, a publishable item uses its published path.
  # An unpublished publishable item has no link. Other items use polymorphic_path.
  # config.followed_url = ->(recording) { page_path(recording.recordable) }
  # The Following page and follow_button use this to find the open workspace.
  # config.current_root = ->(controller) {
  #   controller.current_root_recording if controller.respond_to?(:current_root_recording)
  # }
  # config.page_size = 25
  # Followers tab on /follows. Default recording is the open workspace.
  # config.followers_tab = false
  # config.followers_recording = ->(controller) { controller.current_press_center_recording }
  # config.follower_label = ->(follow_recording) { follow_recording.root_recording.recordable.name }
  # config.follower_url = ->(follow_recording) { workspace_path(follow_recording.root_recording.recordable) }
  # Avatar in front of each row. A callable receives the follow recording.
  # Return an image URL, a hash of src, alt, name, initials, or icon, or nil for none.
  # config.followed_avatar = ->(follow_recording) {
  #   { name: follow_recording.recordable.target_recording.recordable.title }
  # }
  # config.follower_avatar = ->(follow_recording) {
  #   { name: follow_recording.root_recording.recordable.name }
  # }
  # config.followers_empty_state_title = "Nobody is following yet."
  # Line under the tabs. Defaults are "What you follow" and "Who follows you".
  # A string or a callable that receives the controller. "" hides the line.
  # config.following_description = "Press centers you follow"
  # config.followers_description = ->(controller) { I18n.t("press.who_follows_you") }
  # Page heading. Unset title uses the locale: "Follow" on Following, "Followers" on Followers.
  # A string replaces both tabs. A callable receives the controller. params[:tab] is "followers" on that tab.
  # config.title = ->(controller) {
  #   controller.params[:tab].to_s == "followers" ? I18n.t("press.followers") : I18n.t("press.follow")
  # }
  # Subtitle sits under the heading. Unset or "" hides it. The locale default is blank.
  # config.subtitle = ->(_controller) { I18n.t("press.follows_subtitle") }
  # Empty list. The title defaults to "You haven't followed anything yet."
  # config.empty_state_title = "You haven't followed any press centers yet."
  # config.empty_state_description = "Open a press center and hit Follow."
  # config.empty_state_icon = :bell
  # config.empty_state_icon = false
  # Optional Follow and Following look. Defaults are style :default and style :secondary.
  # config.button = { follow: { style: :primary } }
  # Phase 2 published pages ignore per-call follow_button look and root.
  # Set this for the anonymous placeholder and the hydrated button. Unset uses config.button.
  # Featured In should set ghost for press centers.
  # config.viewer_fragment_appearance = { follow: { style: :ghost }, following: { style: :ghost } }
  # Audience action Accessible uses to decide a signed-out visitor can see the target.
  # Mark a public page with audience :public for this action. Default is below.
  # config.visibility_action = :"recording_studio_followable.see"
  # Where to send someone who has no workspace after the email code. A string or a proc.
  # config.account_setup_url = "/setup"
  # Extra hosts a follow sign-in may redirect to after an embedded page. Same host is always allowed.
  # config.allowed_return_origins = ["example.com"]
end
