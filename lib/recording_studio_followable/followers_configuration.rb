# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowersConfiguration
    def followers_tab
      @followers_tab.nil? || @followers_tab
    end

    def followers_empty_state_title
      @followers_empty_state_title || Configuration::DEFAULT_FOLLOWERS_EMPTY_STATE_TITLE
    end

    def followers_tab=(value)
      @followers_tab = value.nil? ? nil : ActiveModel::Type::Boolean.new.cast(value)
    end

    def followers_empty_state_title=(value)
      @followers_empty_state_title = copy_text(
        value,
        "followers_empty_state_title",
        fallback: Configuration::DEFAULT_FOLLOWERS_EMPTY_STATE_TITLE
      )
    end

    def follower_label=(value)
      @follower_label = optional_callable(value, "follower_label")
    end

    def follower_url=(value)
      @follower_url = optional_callable(value, "follower_url")
    end

    def resolve_followers_recording(context)
      source = followers_recording
      return resolve_current_root(context) if source.nil?
      return source.call(context) if source.respond_to?(:call)

      source
    end

    private

    def optional_callable(value, name)
      return if value.nil?
      raise ArgumentError, "#{name} must be a callable" unless value.respond_to?(:call)

      value
    end
  end
end
