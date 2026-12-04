# frozen_string_literal: true

require "test_helper"

class NotifyFollowersTest < Minitest::Test
  def test_title_and_body_are_rejected
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.notify_followers(
        Object.new,
        title: "New kit",
        body: "A kit is up.",
        url: "/kits/1",
        event_key: "kit-1"
      )
    end

    assert_includes error.message, "register"
    assert_includes error.message, "title:"
    assert_includes error.message, "body:"
  end

  def test_title_key_and_body_key_are_rejected
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable::Services::NotifyFollowers.call(
        Object.new,
        title_key: "press_centers.notifications.kit.title",
        body_key: "press_centers.notifications.kit.body",
        url: "/kits/1",
        event_key: "kit-1"
      )
    end

    assert_includes error.message, "register"
    assert_includes error.message, "title_key:"
    assert_includes error.message, "body_key:"
  end

  def test_body_key_alone_is_rejected
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.notify_followers(
        Object.new,
        body_key: "press_centers.notifications.kit.body",
        url: "/kits/1",
        event_key: "kit-1"
      )
    end

    assert_includes error.message, "register"
    assert_includes error.message, "body_key:"
    refute_includes error.message, "title_key:"
  end

  def test_missing_params_raise
    register_followed_update

    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.notify_followers(
        Object.new,
        url: "/kits/1",
        event_key: "kit-1",
        params: {}
      )
    end

    assert_includes error.message, "page"
  end

  def test_unknown_params_raise
    register_followed_update

    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.notify_followers(
        Object.new,
        url: "/kits/1",
        event_key: "kit-1",
        params: { page: "Kit", secret: "no" }
      )
    end

    assert_includes error.message, "secret"
  end

  private

  def register_followed_update
    RecordingStudioNotifications.notification_types.register(
      :followed_update,
      label_key: "recording_studio_followable.notifications.followed_update.label",
      description_key: "recording_studio_followable.notifications.followed_update.description",
      title_key: "recording_studio_followable.notifications.followed_update.title",
      body_key: "recording_studio_followable.notifications.followed_update.body",
      trigger_key: "recording_studio_followable.notifications.followed_update.trigger",
      params: [:page],
      sample_params: { page: "Kit" },
      scope: :root,
      default_channels: [:in_app],
      available_channels: [:in_app]
    )
  end
end
