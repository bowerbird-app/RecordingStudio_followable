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

    def followers_empty_state
      config = RecordingStudioFollowable.configuration
      render FlatPack::EmptyState::Component.new(
        title: config.followers_empty_state_title,
        icon: config.empty_state_icon
      )
    end

    def show_followers_tab?
      RecordingStudioFollowable.configuration.followers_tab
    end

    def followers_page?
      @tab == "followers"
    end

    def follows_tab_description
      config = RecordingStudioFollowable.configuration
      source = followers_page? ? config.followers_description : config.following_description
      text = source.respond_to?(:call) ? source.call(controller) : source
      copy = String.new(text.to_s).strip
      copy.empty? ? nil : copy
    end

    def follower_row_label(follow_recording)
      custom = RecordingStudioFollowable.configuration.follower_label
      return custom.call(follow_recording).to_s if custom.respond_to?(:call)

      recordable = follow_recording.root_recording&.recordable
      return recordable.name if recordable.respond_to?(:name)
      return recordable.title if recordable.respond_to?(:title)

      "Follower"
    end

    def follower_row_url(follow_recording)
      custom = RecordingStudioFollowable.configuration.follower_url
      url = custom.respond_to?(:call) ? custom.call(follow_recording) : default_follower_url(follow_recording)
      url.presence
    end

    private

    def default_follower_url(follow_recording)
      recordable = follow_recording.root_recording&.recordable
      return if recordable.blank?

      if respond_to?(:main_app)
        main_app.polymorphic_path(recordable)
      else
        polymorphic_path(recordable)
      end
    rescue ArgumentError, NoMethodError, ActionController::UrlGenerationError
      nil
    end
  end
end
