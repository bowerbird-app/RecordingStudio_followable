# frozen_string_literal: true

module RecordingStudioFollowable
  module Services
    class NotifyNewFollower
      def self.call(...)
        new(...).call
      end

      def initialize(follow:, target:, root:, actor:)
        @follow = follow
        @target = target
        @root = root
        @actor = actor
      end

      def call
        return [] unless RecordingStudioFollowable.configuration.notify_on_follow

        target_root = target_root_recording
        return [] if target_root.blank? || target_root.id == @root.id

        recipients_for(target_root).filter_map do |recipient|
          next if same_person?(recipient, @actor)

          notify_without_actor(notification_attributes(target_root, recipient))
        end
      end

      private

      def target_root_recording
        @target.root_recording || @target
      end

      def recipients_for(target_root)
        return [] unless defined?(RecordingStudioAccessible::AccessGrantList)

        RecordingStudioAccessible::AccessGrantList.rows_for(target_root)
                                                  .reject(&:inherited)
                                                  .map(&:actor)
                                                  .compact
                                                  .uniq { |actor| [actor.class.name, actor.id] }
      end

      def same_person?(recipient, actor)
        return false if recipient.blank? || actor.blank?

        recipient.instance_of?(actor.class) && recipient.id.to_s == actor.id.to_s
      end

      def notify_without_actor(attributes)
        unless defined?(Current) && Current.respond_to?(:actor) && Current.respond_to?(:actor=)
          return RecordingStudioNotifications.notify(**attributes)
        end

        previous = Current.actor
        Current.actor = nil
        begin
          RecordingStudioNotifications.notify(**attributes)
        ensure
          Current.actor = previous
        end
      end

      def notification_attributes(target_root, recipient)
        {
          notification_type: NewFollowerNotification::TYPE, recipient: recipient, actor: nil,
          params: { target: NewFollowerNotification.target_label(@target) },
          url: NewFollowerNotification.followers_url, notifiable: target_root.recordable,
          recording: @target, root_recording: target_root,
          idempotency_key: "followable/new_follower/#{@follow.id}"
        }
      end
    end
  end
end
