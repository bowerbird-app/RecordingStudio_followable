# frozen_string_literal: true

# The same kept admin root gates the admin mount and Accessible's site-admin check.
# A zero-argument lambda suits both callers. The admin mount also uses it as the
# current root so a switched workspace does not hide site-wide screens.
kept_admin_root = lambda do
  recordable = AdminRoot.order(:created_at).first
  next if recordable.nil?

  recording = RecordingStudio.root_recording_for(recordable)
  next unless recording
  next unless recording.parent_recording_id.nil?
  next unless RecordingStudio::Recording.kept.where(id: recording.id).exists?

  recording
end

RecordingStudioAdmin.configure do |config|
  config.default_mount_path = "/admin"
  config.authentication_method = :authenticate_user!
  config.current_actor_method = :current_user
  config.access_recording_resolver = kept_admin_root
  config.current_root_recording_resolver = lambda { |_context = nil, **|
    kept_admin_root.call
  }
end

RecordingStudioAccessible.configure do |config|
  config.admin_root_resolver = kept_admin_root
end
