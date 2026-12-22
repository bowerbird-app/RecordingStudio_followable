# frozen_string_literal: true

module RecordingStudioFollowable
  module NewFollowerNotification
    TYPE = :new_follower
    FALLBACK_URL = "/follows?tab=followers"
    KEY_PREFIX = "recording_studio_followable.notifications.new_follower"

    module_function

    def register!
      return unless defined?(RecordingStudioNotifications)
      return if RecordingStudioNotifications.notification_types.registered?(TYPE)

      RecordingStudioNotifications.notification_types.register(TYPE, **register_options)
    end

    def register_options
      translation_keys.merge(register_settings)
    end

    def translation_keys
      {
        label_key: "#{KEY_PREFIX}.label",
        description_key: "#{KEY_PREFIX}.description",
        title_key: "#{KEY_PREFIX}.title",
        body_key: "#{KEY_PREFIX}.body",
        trigger_key: "#{KEY_PREFIX}.trigger"
      }
    end

    def register_settings
      {
        category: :activity,
        params: [:target],
        sample_params: { target: "Getting started" },
        icon: :bell,
        default_channels: [:in_app], available_channels: [:in_app],
        allowed_cadences: [:individual], default_cadence: :individual, scope: :root
      }
    end

    def followers_url
      RecordingStudioFollowable::Engine.routes.url_helpers.follows_path(tab: "followers")
    rescue StandardError
      FALLBACK_URL
    end

    def target_label(recording)
      recordable = recording.recordable
      titled = recordable.title if recordable.respond_to?(:title)
      named = recordable.name if recordable.respond_to?(:name)
      titled.to_s.strip.presence || named.to_s.strip.presence || fallback_target
    end

    def fallback_target
      I18n.t("#{KEY_PREFIX}.fallback_target")
    end
  end
end
