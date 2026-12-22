# frozen_string_literal: true

require "test_helper"
require "yaml"

class NewFollowerNotificationTest < Minitest::Test
  def setup
    @previous = RecordingStudioFollowable.configuration.notify_on_follow
  end

  def teardown
    RecordingStudioFollowable.configuration.notify_on_follow = @previous
  end

  def test_default_copy_stays_generic
    copy = YAML.load_file(File.expand_path("../config/locales/en.yml", __dir__))
               .dig("en", "recording_studio_followable", "notifications", "new_follower")

    assert_equal "New follower", copy.fetch("title")
    assert_equal "Someone started following %{target}.", copy.fetch("body") # rubocop:disable Style/FormatStringToken
    assert_equal "this", copy.fetch("fallback_target")
    refute_match(/workspace|actor|follower name/i, copy.fetch("title"))
    refute_match(/workspace|actor/i, copy.fetch("body"))
  end

  def test_followers_url_falls_back_when_routes_are_missing
    engine_routes = RecordingStudioFollowable::Engine.routes
    engine_routes.stub(:url_helpers, exploding_helpers) do
      assert_equal "/follows?tab=followers", RecordingStudioFollowable::NewFollowerNotification.followers_url
    end
  end

  def test_register_does_not_clobber_a_host_type
    types = RecordingStudioNotifications.notification_types
    original = types[RecordingStudioFollowable::NewFollowerNotification::TYPE]
    types.register(
      :new_follower,
      label_key: "host.notifications.new_follower.label",
      description_key: "host.notifications.new_follower.description",
      title_key: "host.notifications.new_follower.title",
      body_key: "host.notifications.new_follower.body",
      trigger_key: "host.notifications.new_follower.trigger",
      params: [:target],
      sample_params: { target: "Kit" },
      scope: :root,
      default_channels: [:in_app],
      available_channels: [:in_app]
    )

    RecordingStudioFollowable::NewFollowerNotification.register!

    type = types.fetch(:new_follower)
    assert_equal "host.notifications.new_follower.title", type.title_key
  ensure
    types.register(:new_follower, **RecordingStudioFollowable::NewFollowerNotification.register_options) if original
    types.register(:new_follower, **RecordingStudioFollowable::NewFollowerNotification.register_options) unless original
  end

  def test_notify_on_follow_false_skips_the_send
    RecordingStudioFollowable.configuration.notify_on_follow = false
    sent = []
    RecordingStudioNotifications.stub(:notify, ->(**attrs) { sent << attrs }) do
      result = RecordingStudioFollowable::Services::NotifyNewFollower.call(
        follow: fake_follow,
        target: fake_target,
        root: fake_root,
        actor: fake_actor
      )

      assert_equal [], result
    end
    assert_empty sent
  end

  private

  def exploding_helpers
    Object.new.tap do |helpers|
      helpers.define_singleton_method(:follows_path) { |**| raise "routes missing" }
    end
  end

  def fake_follow
    Struct.new(:id).new("follow-1")
  end

  def fake_root
    Struct.new(:id).new("root-a")
  end

  def fake_target
    root = Struct.new(:id).new("root-b")
    Struct.new(:id, :root_recording, :recordable).new("target-1", root, Struct.new(:title).new("Kit"))
  end

  def fake_actor
    Struct.new(:id).new("actor-1")
  end
end
