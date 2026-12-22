# frozen_string_literal: true

module RecordingStudioFollowable
  class Error < StandardError; end
  class NotAuthorized < Error; end
  class InvalidFollow < Error; end

  # A host gate denied listing followers. Carries the GateDecision unchanged.
  # Callers must not treat this as NotAuthorized.
  class GateDeniedError < Error
    attr_reader :decision

    def initialize(decision)
      @decision = decision
      super(decision.reason.to_s)
    end
  end
end
