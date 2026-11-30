# frozen_string_literal: true

require "test_helper"

class AdminRegistrationTest < Minitest::Test
  ADMIN_ROOT = File.expand_path("../lib/recording_studio_followable/admin", __dir__)

  def test_section_registers_only_when_admin_is_loaded
    require "recording_studio_admin"

    without_admin do
      assert_nil defined?(::RecordingStudioAdmin)
      assert_nil RecordingStudioFollowable::Admin.register!
    end

    RecordingStudioFollowable::Admin.register!
    section = RecordingStudioAdmin.section_for("follows")
    screen = RecordingStudioAdmin.screen_for("follows_table")

    assert section
    assert screen
    assert_equal :site, section.blast_radius
    assert_equal :site, screen.blast_radius
    %w[
      widgets.follows.recent
      widgets.follows.recent_list
      widgets.follows.over_time
      widgets.follows.most_followed
    ].each do |key|
      widget = RecordingStudioAdmin.widget_for(key)
      assert widget, key
      assert_equal :site, widget.blast_radius
    end
  end

  def without_admin
    admin = RecordingStudioAdmin
    Object.send(:remove_const, :RecordingStudioAdmin)
    yield
  ensure
    Object.const_set(:RecordingStudioAdmin, admin) unless Object.const_defined?(:RecordingStudioAdmin)
  end

  def test_admin_sources_do_not_notify_or_list_follows
    sources = [File.expand_path("../lib/recording_studio_followable/admin.rb", __dir__)]
    sources.concat(Dir["#{ADMIN_ROOT}/**/*.rb"])
    text = sources.map { |path| File.read(path) }.join("\n")

    refute_match(/notify_followers/, text)
    refute_match(/ListFollowers/, text)
    refute_match(/ListFollows/, text)
  end

  def test_engine_registers_admin_from_to_prepare
    engine = File.read(File.expand_path("../lib/recording_studio_followable/engine.rb", __dir__))

    assert_includes engine, 'initializer "recording_studio_followable.register_admin"'
    assert_includes engine, "RecordingStudioFollowable::Admin.register!"
    assert_includes engine, "config.to_prepare do\n        RecordingStudioFollowable::Admin.register!"
  end
end
