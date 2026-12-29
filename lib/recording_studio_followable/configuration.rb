# frozen_string_literal: true

require "recording_studio/layout"
require "recording_studio_followable/button_appearance"
require "recording_studio_followable/button_configuration"
require "recording_studio_followable/followers_configuration"
require "recording_studio_followable/avatar_configuration"
require "recording_studio_followable/notifications_configuration"

module RecordingStudioFollowable
  class Configuration
    include FollowersConfiguration
    include AvatarConfiguration
    include NotificationsConfiguration
    include ButtonConfiguration

    DEFAULT_PAGE_SIZE = 25
    DEFAULT_EMPTY_STATE_TITLE = "You haven't followed anything yet."
    DEFAULT_FOLLOWERS_EMPTY_STATE_TITLE = "Nobody is following yet."
    DEFAULT_EMPTY_STATE_ICON = :bookmark
    ICON_NAME = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/

    attr_accessor :allowed_parent_types, :followed_url, :current_root, :account_setup_url,
                  :followers_recording
    attr_reader :hooks, :layout, :page_size, :visibility_action, :allowed_return_origins, :button,
                :viewer_fragment_appearance, :empty_state_description, :follower_label, :follower_url

    def initialize
      @allowed_parent_types = ["Workspace"]
      @followed_url = nil
      @current_root = nil
      @account_setup_url = nil
      @visibility_action = :"recording_studio_followable.see"
      @allowed_return_origins = []
      @layout = nil
      @page_size = DEFAULT_PAGE_SIZE
      @hooks = RecordingStudio::Hooks.new
      @button = @viewer_fragment_appearance = {}.freeze
    end

    def empty_state_title
      @empty_state_title || DEFAULT_EMPTY_STATE_TITLE
    end

    def empty_state_icon
      case @empty_state_icon
      when nil then DEFAULT_EMPTY_STATE_ICON
      when false then nil
      else @empty_state_icon
      end
    end

    def visibility_action=(value)
      @visibility_action = value.presence&.to_sym
    end

    def allowed_return_origins=(value)
      @allowed_return_origins = Array(value).filter_map { |origin| origin.to_s.downcase.presence }
    end

    def layout=(value)
      @layout = RecordingStudio::Layout.accept(value)
    end

    def page_size=(value)
      size = Integer(value)
      raise ArgumentError, "page_size must be at least 1" if size < 1

      @page_size = size
    end

    def empty_state_title=(value)
      @empty_state_title = copy_text(value, "empty_state_title", fallback: DEFAULT_EMPTY_STATE_TITLE)
    end

    def empty_state_description=(value)
      @empty_state_description = copy_text(value, "empty_state_description", fallback: nil)
    end

    def empty_state_icon=(value)
      @empty_state_icon = cast_empty_state_icon(value)
    end

    def resolve_current_root(context)
      current_root&.call(context)
    end

    def to_h
      {
        allowed_parent_types: allowed_parent_types,
        page_size: page_size,
        hooks_registered: hooks.instance_variable_get(:@registry).transform_values(&:size)
      }
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each do |k, v|
        key = k.to_s
        setter = "#{key}="
        public_send(setter, v) if respond_to?(setter)
      end
    end

    private

    def copy_text(value, name, fallback:)
      return fallback if value.nil?
      raise ArgumentError, "#{name} must be text" unless value.is_a?(String)

      text = value.strip
      raise ArgumentError, "#{name} is blank" if text.empty? && fallback

      text.empty? ? fallback : text
    end

    def cast_empty_state_icon(value)
      return false if blank_icon?(value)

      name = value.to_s.strip.tr("_", "-")
      raise ArgumentError, "empty_state_icon must be an icon name" unless icon_name?(value, name)

      name.to_sym
    end

    def blank_icon?(value)
      value.nil? || value == false || (value.is_a?(String) && value.strip.empty?)
    end

    def icon_name?(value, name)
      (value.is_a?(String) || value.is_a?(Symbol)) && name.match?(ICON_NAME)
    end
  end
end
