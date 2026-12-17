# frozen_string_literal: true

module RecordingStudioFollowable
  class Follow < ActiveRecord::Base
    self.table_name = "recording_studio_follows"

    recording_studio_recordable label: "Follow",
                                plural_label: "Follows",
                                root: false,
                                allowed_parent_types: RecordingStudioFollowable.configuration.allowed_parent_types

    include RecordingStudio::Capabilities::Trashable.to

    def target_recording
      return @target_recording if defined?(@target_recording)

      @target_recording = RecordingStudio::Recording.kept.find_by(id: target_recording_id)
    end

    # The Following page loads the slice's targets in one query, then stores
    # each one here so a row (or a host avatar) does not look it up again.
    def remember_target_recording(recording)
      @target_recording = recording
    end
  end
end
