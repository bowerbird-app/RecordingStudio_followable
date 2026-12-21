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

    def follow_row_link(url)
      link = { href: url }
      link[:data] = { turbo_frame: "_top" } if modal_screen?
      link
    end

    def follows_next_page_path(cursor:, tab: nil)
      query = { cursor: cursor }
      query[:tab] = tab if tab.present?
      query[:modal] = modal_screen_id if modal_screen?
      follows_path(query)
    end

    def follows_page_title
      source = RecordingStudioFollowable.configuration.title
      text = source.nil? ? default_follows_page_title : call_or_text(source)
      present_copy(text)
    end

    def follows_page_subtitle
      present_copy(call_or_text(RecordingStudioFollowable.configuration.subtitle))
    end

    def follows_tab_description
      config = RecordingStudioFollowable.configuration
      source = followers_page? ? config.followers_description : config.following_description
      present_copy(call_or_text(source))
    end

    def follower_row_label(follow_recording)
      custom = RecordingStudioFollowable.configuration.follower_label
      return custom.call(follow_recording).to_s if custom.respond_to?(:call)

      recordable = follow_recording.root_recording&.recordable
      return recordable.name if recordable.respond_to?(:name)
      return recordable.title if recordable.respond_to?(:title)

      "Follower"
    end

    def follow_page_targets(follows)
      RecordingStudioFollowable::FollowQuery.preload_targets(follows)
    end

    def follow_row_avatar(follow_recording, source:)
      attributes = RecordingStudioFollowable.configuration.avatar_attributes_for(follow_recording, source: source)
      return if attributes.blank?

      render FlatPack::Avatar::Component.new(size: :sm, **avatar_options(attributes))
    end

    def follower_row_url(follow_recording)
      custom = RecordingStudioFollowable.configuration.follower_url
      url = custom.respond_to?(:call) ? custom.call(follow_recording) : default_follower_url(follow_recording)
      url.presence
    end

    private

    def default_follows_page_title
      return t("recording_studio_followable.follows.followers_title") if followers_page?

      t("recording_studio_followable.follows.title")
    end

    def call_or_text(source)
      source.respond_to?(:call) ? source.call(controller) : source
    end

    def avatar_options(attributes)
      return { src: attributes } if attributes.is_a?(String)

      attributes
    end

    def present_copy(text)
      copy = String.new(text.to_s).strip
      copy.empty? ? nil : copy
    end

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
