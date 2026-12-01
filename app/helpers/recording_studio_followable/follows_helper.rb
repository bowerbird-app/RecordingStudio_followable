# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowsHelper
    def follows_empty_state
      config = RecordingStudioFollowable.configuration
      render FlatPack::EmptyState::Component.new(
        title: config.empty_state_title,
        description: config.empty_state_description,
        icon: config.empty_state_icon
      )
    end
  end
end
