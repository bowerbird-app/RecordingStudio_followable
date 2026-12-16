# frozen_string_literal: true

if defined?(RecordingStudioApi)
  RecordingStudioApi.configure do |config|
    config.admin_root_recordable_type_names = [ "AdminRoot" ]
    # Public keys belong to workspace roots. Every API must name its root type.
    config.root_type = "Workspace"
  end

  RecordingStudioApi.register_recordable_type_api(
    "Page",
    serializer: ->(page, **) { { title: page.title } },
    output_keys: { title: { type: :string } },
    operations: %i[index show]
  )

  RecordingStudioApi.register_recordable_type_api(
    "Workspace",
    serializer: ->(workspace, **) { { name: workspace.name } },
    output_keys: { name: { type: :string } },
    operations: %i[index show]
  )
end

# API registers AdminApi when an admin root type is configured. If core complains
# that AdminApi is listed without a declaration, declare it only in that case.
Rails.application.config.to_prepare do
  next unless defined?(RecordingStudioApi::Engine)

  names = RecordingStudioApi::Engine.admin_root_recordable_type_names
  next if names.empty?

  begin
    RecordingStudioApi::AdminApi.declare_recordable!
    RecordingStudioApi::Engine.register_recordable_types!
  rescue RecordingStudio::MissingRecordableDeclaration
    raise if RecordingStudioApi::Engine.admin_root_recordable_type_names.empty?

    RecordingStudioApi::AdminApi.declare_recordable!
    RecordingStudioApi::Engine.register_recordable_types!
  end
end
