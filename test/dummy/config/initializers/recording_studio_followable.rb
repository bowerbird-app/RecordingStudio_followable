# frozen_string_literal: true

RecordingStudioFollowable.configure do |config|
  config.allowed_parent_types = [ "Workspace" ]
  config.current_root = lambda do |context|
    context.current_root_recording if context.respond_to?(:current_root_recording)
  end
  # Page heading. Unset title uses the gem locale ("Follow" / "Followers"). Unset subtitle stays blank.
  config.title = lambda do |controller|
    controller.params[:tab].to_s == "followers" ? "People who follow you" : "Pages you follow"
  end
  config.subtitle = "Newest first"
end
