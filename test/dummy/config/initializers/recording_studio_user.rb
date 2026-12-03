# frozen_string_literal: true

module RecordingStudioFollowableDummy
  module OtpTypeKeys
    def register_type!(key, label_key:, **options)
      RecordingStudioNotifications.register_notification_type(
        key,
        **RecordingStudioUser::OtpNotifications::SHARED_TYPE_OPTIONS,
        **options,
        label_key: label_key
      )
    end
  end

  module OtpDeliveryKeys
    def notification_attributes(challenge)
      attributes = super
      attributes.delete(:title)
      attributes.delete(:body)
      attributes.merge(
        title_key: RecordingStudioUser::Services::IssueOtp::TITLE_KEYS.fetch(@purpose),
        body_key: nil,
        params: {}
      )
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

  issue_otp = RecordingStudioUser::Services::IssueOtp
  unless issue_otp.ancestors.include?(RecordingStudioFollowableDummy::OtpDeliveryKeys)
    issue_otp.prepend(RecordingStudioFollowableDummy::OtpDeliveryKeys)
  end

  RecordingStudioUser::Engine.apply_otp_setup!(User)
end
