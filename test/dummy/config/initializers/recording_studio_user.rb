# frozen_string_literal: true

module RecordingStudioFollowableDummy
  RETIRED_NOTIFY_KEYS = %i[title body title_key body_key].freeze

  module OtpTypeKeys
    COPY = {
      registration_otp: {
        title_key: "recording_studio_user.otp.verify_your_email",
        body_key: "recording_studio_user.otp.use_this_code",
        trigger_key: "dummy.notifications.otp.registration_trigger"
      },
      login_otp: {
        title_key: "recording_studio_user.otp.your_sign_in_code",
        body_key: "recording_studio_user.otp.use_this_code",
        trigger_key: "dummy.notifications.otp.login_trigger"
      },
      sign_in_lockout: {
        title_key: "recording_studio_user.auth.lockout.otp.title",
        body_key: "recording_studio_user.auth.lockout.otp.body",
        trigger_key: "dummy.notifications.otp.lockout_trigger"
      },
      sign_in_link: {
        title_key: "recording_studio_user.auth.sign_in_link.title",
        body_key: "dummy.notifications.otp.link_body",
        trigger_key: "dummy.notifications.otp.link_trigger"
      }
    }.freeze

    def register_type!(key, label_key:, **options)
      RecordingStudioNotifications.register_notification_type(
        key,
        **RecordingStudioUser::OtpNotifications::SHARED_TYPE_OPTIONS,
        **options,
        label_key: label_key,
        **COPY.fetch(key),
        params: [],
        sample_params: {}
      )
    end
  end

  module DropCallerCopy
    def notify(**attributes)
      super(**attributes.except(*RETIRED_NOTIFY_KEYS))
    end
  end
end

RecordingStudioUser.configure do |config|
  config.otp_enabled = true
  config.otp_registration_channels = %i[email]
  config.otp_login_channels = %i[email]
  config.minimum_password_length = 6
end

Rails.application.config.to_prepare do
  otp_types = RecordingStudioUser::OtpNotifications.singleton_class
  unless otp_types.ancestors.include?(RecordingStudioFollowableDummy::OtpTypeKeys)
    otp_types.prepend(RecordingStudioFollowableDummy::OtpTypeKeys)
  end

  notifications = RecordingStudioNotifications.singleton_class
  unless notifications.ancestors.include?(RecordingStudioFollowableDummy::DropCallerCopy)
    notifications.prepend(RecordingStudioFollowableDummy::DropCallerCopy)
  end

  RecordingStudioUser::Engine.apply_otp_setup!(User)
end
