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

    assert_includes error.message, "title_key:"
    assert_includes error.message, "body_key:"
    assert_includes error.message, "params:"
    assert_includes error.message, "title:"
    assert_includes error.message, "body:"
  end

  def test_title_is_rejected_when_title_key_is_present
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable::Services::NotifyFollowers.call(
        Object.new,
        title: "New kit",
        title_key: "dummy.notifications.followed_page.title",
        url: "/kits/1",
        event_key: "kit-1"
      )
    end

    assert_includes error.message, "title:"
    assert_includes error.message, "title_key:"
  end

  def test_body_alone_is_rejected
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.notify_followers(
        Object.new,
        body: "A kit is up.",
        url: "/kits/1",
        event_key: "kit-1",
        title_key: "dummy.notifications.followed_page.title"
      )
    end

    assert_includes error.message, "body:"
    refute_includes error.message, "title:"
  end
end
