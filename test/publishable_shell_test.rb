# frozen_string_literal: true

require "test_helper"

class PublishableShellTest < Minitest::Test
  def test_register_is_a_noop_when_publishable_is_not_loaded
    refute defined?(RecordingStudioPublishable)

    assert_nil RecordingStudioFollowable::PublishableShell.register!
  end

  def test_slot_name_is_followable_button
    assert_equal "followable_button", RecordingStudioFollowable::PublishableShell::SLOT_NAME
  end

  def test_active_is_false_without_publishable
    view = Struct.new(:request).new(Struct.new(:env).new({}))

    refute RecordingStudioFollowable::PublishableShell.active?(view)
  end
end
