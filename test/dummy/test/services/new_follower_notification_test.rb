# frozen_string_literal: true

require "test_helper"

class NewFollowerNotificationServiceTest < ActiveSupport::TestCase
  setup do
    @admin = users("admin@admin.com")
    @alice = users("alice@example.com")
    @bob = users("bob@example.com")
    @charlie = users("charlie@example.com")
    @stranger = users("stranger@example.com")

    Current.actor = @admin
    @studio = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Studio #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    @client = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Client #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    bootstrap(@studio, @admin)
    bootstrap(@client, @admin)
    grant(@studio, @alice, :view)
    grant(@studio, @bob, :edit)
    grant(@client, @alice, :admin)
    grant(@client, @charlie, :view)

    @page = Page.create!(title: "Kit #{SecureRandom.hex(4)}")
    @page_recording = RecordingStudio.record!(
      action: "created",
      recordable: @page,
      root_recording: @studio,
      parent_recording: @studio
    ).recording
    @previous_notify = RecordingStudioFollowable.configuration.notify_on_follow
  end

  teardown do
    Current.actor = nil
    RecordingStudioFollowable.configuration.notify_on_follow = @previous_notify
    restore_default_new_follower_type
  end

  test "a new follow notifies direct members of the followed root with generic copy" do
    follow = RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)
    notices = new_follower_notices

    recipients = notices.map(&:recipient)
    assert_includes recipients, @admin
    assert_includes recipients, @bob
    refute_includes recipients, @alice
    refute_includes recipients, @charlie
    refute_includes recipients, @stranger

    sample = notices.find { |row| row.recipient == @admin }
    rendered = [sample.title, sample.body, sample.params.to_s, sample.url].join(" ")
    refute_includes rendered, @client.recordable.name
    refute_includes rendered, actor_label(@alice)
    assert_equal "New follower", sample.title
    assert_equal "Someone started following #{@page.title}.", sample.body
    assert_equal RecordingStudioFollowable::NewFollowerNotification.followers_url, sample.url
    assert_includes sample.url, "tab=followers"
    assert_equal @studio, sample.root_recording
    assert_equal @page_recording.id, sample.recording_id
    assert_equal @studio.recordable_id, sample.notifiable_id
    assert_equal "followable/new_follower/#{follow.id}", sample.idempotency_key
    assert_nil sample.actor
  end

  test "returning an existing follow does not send a duplicate notification" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)
    first_count = new_follower_notices.size

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)

    assert_equal first_count, new_follower_notices.size
  end

  test "self follow on the same root does not notify" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @studio, actor: @admin)

    assert_empty new_follower_notices
  end

  test "notify_on_follow false suppresses the notification" do
    RecordingStudioFollowable.configuration.notify_on_follow = false

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)

    assert_empty new_follower_notices
  end

  test "host override of the notification type copy works" do
    I18n.backend.store_translations(
      :en,
      host: {
        notifications: {
          new_follower: {
            title: "A follow landed",
            body: "Open followers to see %{target}."
          }
        }
      }
    )
    RecordingStudioNotifications.notification_types.register(
      :new_follower,
      label_key: "recording_studio_followable.notifications.new_follower.label",
      description_key: "recording_studio_followable.notifications.new_follower.description",
      title_key: "host.notifications.new_follower.title",
      body_key: "host.notifications.new_follower.body",
      trigger_key: "recording_studio_followable.notifications.new_follower.trigger",
      params: [:target],
      sample_params: { target: "Kit" },
      scope: :root,
      default_channels: [:in_app],
      available_channels: [:in_app]
    )

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @alice)
    sample = new_follower_notices.find { |row| row.recipient == @admin }

    assert_equal "A follow landed", sample.title
    assert_equal "Open followers to see #{@page.title}.", sample.body
  end

  test "a target with no title or name uses the fallback word" do
    untitled = Page.create!(title: "")
    untitled_recording = RecordingStudio.record!(
      action: "created",
      recordable: untitled,
      root_recording: @studio,
      parent_recording: @studio
    ).recording

    RecordingStudioFollowable.follow(target: untitled_recording, root: @client, actor: @alice)
    sample = new_follower_notices(untitled_recording).find { |row| row.recipient == @admin }

    assert_equal "Someone started following this.", sample.body
  end

  private

  def new_follower_notices(recording = @page_recording)
    RecordingStudioNotifications::Notification.where(
      notification_type: "new_follower",
      recording_id: recording.id
    ).to_a
  end

  def restore_default_new_follower_type
    RecordingStudioNotifications.notification_types.register(
      :new_follower,
      **RecordingStudioFollowable::NewFollowerNotification.register_options
    )
  end

  def actor_label(actor)
    actor.try(:name).presence || actor.try(:email).to_s
  end

  def users(email)
    user = User.find_or_create_by!(email: email) do |record|
      record.password = "Password"
      record.password_confirmation = "Password"
    end
    user.confirm_for_password_sign_in!
    user
  end

  def bootstrap(recording, actor)
    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
    raise result.error if result.failure?
  end

  def grant(recording, actor, role)
    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: @admin
    )
    raise result.error if result.failure?
  end
end
