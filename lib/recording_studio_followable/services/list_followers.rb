# frozen_string_literal: true

module RecordingStudioFollowable
  module Services
    class ListFollowers
      def self.call(...)
        new(...).call
      end

      def initialize(recording:, actor:, limit: nil, cursor: nil)
        @recording = RecordingIdentity.recording_for(recording)
        @actor = actor
        @limit = limit
        @cursor = cursor
      end

      def call
        Authorization.assert_view!(actor: @actor, recording: @recording)
        assert_followers_gate!
        return FollowQuery.for_target(@recording) if @limit.blank? && @cursor.blank?

        records, next_cursor = FollowQuery.page_for_target(
          @recording,
          limit: @limit.presence || RecordingStudioFollowable.configuration.page_size,
          cursor: @cursor
        )
        FollowsPage.new(records: records, next_cursor: next_cursor)
      end

      private

      def assert_followers_gate!
        decision = RecordingStudio.check_gate(
          FollowersGate::NAME,
          actor: @actor,
          recording: @recording
        )
        return if decision.allowed?

        raise GateDeniedError, decision
      end
    end
  end
end
