# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowersConfiguration
    FOLLOWING_DESCRIPTION_KEY = "recording_studio_followable.follows.following_description"
    FOLLOWERS_DESCRIPTION_KEY = "recording_studio_followable.follows.followers_description"
    SUBTITLE_KEY = "recording_studio_followable.follows.subtitle"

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

    def following_description
      stored_copy(@following_description, FOLLOWING_DESCRIPTION_KEY)
    end

    def followers_description
      stored_copy(@followers_description, FOLLOWERS_DESCRIPTION_KEY)
    end

    def following_description=(value)
      @following_description = text_or_callable(value, "following_description")
    end

    def followers_description=(value)
      @followers_description = text_or_callable(value, "followers_description")
    end

    def title
      @title
    end

    def subtitle
      stored_copy(@subtitle, SUBTITLE_KEY)
    end

    def title=(value)
      @title = text_or_callable(value, "title")
    end

    def subtitle=(value)
      @subtitle = text_or_callable(value, "subtitle")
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

    def stored_copy(stored, key)
      stored.nil? ? I18n.t(key) : stored
    end

    def text_or_callable(value, name)
      return if value.nil?
      return value if value.respond_to?(:call)
      raise ArgumentError, "#{name} must be text or a callable" unless value.is_a?(String)

      value.strip
    end
  end
end
