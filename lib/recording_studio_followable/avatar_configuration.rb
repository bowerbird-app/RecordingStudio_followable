# frozen_string_literal: true

module RecordingStudioFollowable
  module AvatarConfiguration
    AVATAR_KEYS = %i[src alt name initials icon].freeze

    def followed_avatar
      @followed_avatar
    end

    def follower_avatar
      @follower_avatar
    end

    def followed_avatar=(value)
      @followed_avatar = avatar_callable(value, "followed_avatar")
    end

    def follower_avatar=(value)
      @follower_avatar = avatar_callable(value, "follower_avatar")
    end

    def avatar_attributes_for(follow_recording, source:)
      callable = avatar_source(source)
      return if callable.nil?

      cast_avatar(callable.call(follow_recording))
    rescue StandardError
      nil
    end

    def cast_avatar(value)
      return if value.nil? || value == false
      return cast_avatar_url(value) if value.is_a?(String)
      return cast_avatar_options(value) if value.is_a?(Hash)

      raise ArgumentError, "avatar must be a URL, an options hash, or blank"
    end

    private

    def avatar_callable(value, name)
      return if value.nil?
      raise ArgumentError, "#{name} must be a callable" unless value.respond_to?(:call)

      value
    end

    def avatar_source(source)
      case source
      when :followed then followed_avatar
      when :follower then follower_avatar
      else raise ArgumentError, "avatar source must be followed or follower"
      end
    end

    def cast_avatar_url(value)
      text = value.strip
      text.empty? ? nil : text
    end

    def cast_avatar_options(value)
      options = {}
      value.each do |key, entry|
        name = key.to_sym
        raise ArgumentError, "avatar option #{key} is not supported" unless AVATAR_KEYS.include?(name)

        text = cast_avatar_option(name, entry)
        options[name] = text if text
      end
      options.empty? ? nil : options
    end

    def cast_avatar_option(_name, entry)
      return if entry.nil?
      raise ArgumentError, "avatar option must be text" unless entry.is_a?(String) || entry.is_a?(Symbol)

      text = entry.to_s.strip
      text.empty? ? nil : text
    end
  end
end
