# frozen_string_literal: true

module RecordingStudioFollowable
  module NotificationsConfiguration
    def notify_on_follow
      @notify_on_follow.nil? || @notify_on_follow
    end

    def notify_on_follow=(value)
      @notify_on_follow = ActiveModel::Type::Boolean.new.cast(value)
    end
  end
end
