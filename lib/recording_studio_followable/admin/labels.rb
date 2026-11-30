# frozen_string_literal: true

module RecordingStudioFollowable
  module Admin
    module Labels
      module_function

      def workspace_label(follow_recording)
        recordable_name(follow_recording.root_recording&.recordable).presence || "Workspace"
      end

      def followed_label_for(follow_recording)
        follow = follow_recording.recordable
        return "Unavailable" unless follow.respond_to?(:target_recording_id)

        target = RecordingStudio::Recording.find_by(id: follow.target_recording_id)
        return "Unavailable" unless target

        followed_label(target)
      end

      def followed_label(recording)
        label = type_label(recording.recordable_type)
        name = recordable_name(recording.recordable)
        name.present? ? "#{label} · #{name}" : label
      end

      def type_label(type_name)
        declaration = RecordingStudio::RecordableDeclarations.declaration_for(type_name)
        declaration&.label.presence || type_name.to_s.demodulize.titleize
      end

      def followed_when(recording)
        recording.created_at.in_time_zone.strftime("%b %-d")
      end

      def recordable_name(recordable)
        return if recordable.nil?
        return recordable.title if recordable.respond_to?(:title) && recordable.title.present?
        return recordable.name if recordable.respond_to?(:name) && recordable.name.present?

        nil
      end
    end
  end
end
