# frozen_string_literal: true

module RecordingStudioFollowable
  # Core gate for viewing who follows a recording.
  # Hosts register checks with RecordingStudio.register_gate. This gem does not.
  module FollowersGate
    NAME = "followable.followers"
  end
end
