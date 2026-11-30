PASSWORD = "Password"

find_or_record_child = lambda do |recordable, root_recording, parent_recording|
  RecordingStudio::Recording.kept.find_by(
    root_recording: root_recording,
    parent_recording: parent_recording,
    recordable: recordable
  ) || RecordingStudio.record!(
    action: "created",
    recordable: recordable,
    root_recording: root_recording,
    parent_recording: parent_recording
  ).recording
end

ensure_user = lambda do |email|
  User.find_or_create_by!(email: email) do |user|
    user.password = PASSWORD
    user.password_confirmation = PASSWORD
  end
end

admin = ensure_user.call("admin@admin.com")
alice = ensure_user.call("alice@example.com")
bob = ensure_user.call("bob@example.com")
charlie = ensure_user.call("charlie@example.com")
staff = ensure_user.call("staff@example.com")
[admin, alice, bob, charlie, staff].each(&:confirm_for_password_sign_in!)

workspace = Workspace.find_or_create_by!(name: "Studio Workspace")
accessible_workspace = Workspace.find_or_create_by!(name: "Client Workspace")
private_workspace = Workspace.find_or_create_by!(name: "Private Workspace")
folder = Folder.find_or_create_by!(name: "Product Docs")
page = Page.find_or_create_by!(title: "Getting Started")

previous_actor = Current.actor
Current.actor = admin

begin
  root_recording = RecordingStudio.create_root_recording!(workspace, actor: admin)
  accessible_root_recording = RecordingStudio.create_root_recording!(accessible_workspace, actor: admin)
  private_root_recording = RecordingStudio.create_root_recording!(private_workspace, actor: admin)

  [root_recording, accessible_root_recording, private_root_recording].each do |recording|
    next if RecordingStudioAccessible::AccessGrantList.rows_for(recording).any?

    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: admin)
    raise result.error if result.failure?
  end

  folder_recording = find_or_record_child.call(folder, root_recording, root_recording)
  page_recording = find_or_record_child.call(page, root_recording, folder_recording)
  RecordingStudioAccessible.set_audience!(
    recording: page_recording,
    action: :"recording_studio_followable.see",
    audience: :public,
    actor: admin
  )

  {
    alice => :admin,
    bob => :edit,
    charlie => :view
  }.each do |actor, role|
    result = RecordingStudioAccessible.grant_access(
      recording: accessible_root_recording,
      actor: actor,
      role: role,
      manager_actor: admin
    )
    raise result.error if result.failure?
  end

  studio_view = RecordingStudioAccessible.grant_access(
    recording: root_recording,
    actor: alice,
    role: :view,
    manager_actor: admin
  )
  raise studio_view.error if studio_view.failure?

  admin_root = AdminRoot.find_or_create_by!(name: "Site")
  admin_root_recording = RecordingStudio.create_root_recording!(admin_root, actor: admin)
  if RecordingStudioAccessible::AccessGrantList.rows_for(admin_root_recording).none?
    owner = RecordingStudioAccessible.bootstrap_owner_access!(recording: admin_root_recording, actor: admin)
    raise owner.error if owner.failure?
  end
  staff_grant = RecordingStudioAccessible.grant_access(
    recording: admin_root_recording,
    actor: staff,
    role: :view,
    manager_actor: admin
  )
  raise staff_grant.error if staff_grant.failure?

  if Rails.env.development? && ENV["CI"].blank?
    extra_roots = [root_recording, accessible_root_recording]
    30.times do |index|
      extra_page = Page.find_or_create_by!(title: "Followed page #{format('%02d', index + 1)}")
      extra_recording = find_or_record_child.call(extra_page, root_recording, folder_recording)
      extra_roots.each do |follow_root|
        RecordingStudioFollowable.follow(target: extra_recording, root: follow_root, actor: admin)
      end
    end
  end
ensure
  Current.actor = previous_actor
end

puts "Seeded: admin@admin.com / Password"
puts "Seeded: staff@example.com / Password"
puts "Seeded: alice@example.com, bob@example.com, charlie@example.com / Password"
puts "Seeded: Workspace '#{workspace.name}' with root recording ##{root_recording.id}"
puts "Seeded: Workspace '#{accessible_workspace.name}' with root recording ##{accessible_root_recording.id}"
puts "Seeded: Workspace '#{private_workspace.name}' with root recording ##{private_root_recording.id}"
puts "Seeded: Folder '#{folder.name}' and page '#{page.title}'"
if Rails.env.development? && ENV["CI"].blank?
  puts "Seeded: 30 extra pages followed from Studio and Client workspaces"
end
