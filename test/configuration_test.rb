# frozen_string_literal: true

require "test_helper"

class ConfigurationTest < Minitest::Test
  def setup
    @configuration = RecordingStudioFollowable::Configuration.new
  end

  def test_merge_updates_known_attributes
    @configuration.merge!(allowed_parent_types: ["Site"])

    assert_equal ["Site"], @configuration.allowed_parent_types
  end

  def test_merge_ignores_unknown_keys
    @configuration.merge!(unknown_key: "ignored", allowed_parent_types: ["Folder"])

    refute_respond_to @configuration, :unknown_key
    assert_equal ["Folder"], @configuration.allowed_parent_types
  end

  def test_merge_with_non_enumerable_is_noop
    original = @configuration.to_h

    @configuration.merge!(nil)

    assert_equal original[:allowed_parent_types], @configuration.allowed_parent_types
  end

  def test_initialize_defaults_parent_types_to_workspace
    configuration = RecordingStudioFollowable::Configuration.new

    assert_equal ["Workspace"], configuration.allowed_parent_types
    assert_nil configuration.followed_url
    assert_nil configuration.current_root
    assert_nil configuration.layout
    assert_equal 25, configuration.page_size
    assert_equal "You haven't followed anything yet.", configuration.empty_state_title
    assert_nil configuration.empty_state_description
    assert_equal :bookmark, configuration.empty_state_icon
    assert_equal true, configuration.followers_tab
    assert_equal true, configuration.notify_on_follow
    assert_equal "Nobody is following yet.", configuration.followers_empty_state_title
    assert_nil configuration.followers_recording
    assert_nil configuration.follower_label
    assert_nil configuration.follower_url
    assert_instance_of RecordingStudio::Hooks, configuration.hooks
  end

  def test_page_size_rejects_zero
    assert_raises(ArgumentError) { @configuration.page_size = 0 }
  end

  def test_notify_on_follow_can_be_turned_off
    @configuration.notify_on_follow = false

    assert_equal false, @configuration.notify_on_follow
  end

  def test_resolve_current_root_calls_configured_proc
    root = Object.new
    @configuration.current_root = ->(context) { context == :ctl ? root : nil }

    assert_equal root, @configuration.resolve_current_root(:ctl)
    assert_nil @configuration.resolve_current_root(:other)
  end

  def test_merge_updates_followed_url
    resolver = ->(recording) { "/items/#{recording.id}" }
    @configuration.merge!(followed_url: resolver)

    assert_equal resolver, @configuration.followed_url
  end

  def test_merge_accepts_string_keys
    @configuration.merge!("allowed_parent_types" => ["Account"])

    assert_equal ["Account"], @configuration.allowed_parent_types
  end

  def test_to_h_reports_registered_hook_counts
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.before_initialize { nil }
    @configuration.hooks.after_service { nil }

    result = @configuration.to_h

    assert_equal 2, result.fetch(:hooks_registered).fetch(:before_initialize)
    assert_equal 1, result.fetch(:hooks_registered).fetch(:after_service)
  end

  def test_configure_without_block_is_safe
    RecordingStudioFollowable.configure

    assert_kind_of RecordingStudioFollowable::Configuration, RecordingStudioFollowable.configuration
  end

  def test_button_defaults_to_an_empty_override
    assert_equal({}, @configuration.button)
  end

  def test_button_stores_a_partial_override
    @configuration.button = { follow: { style: :primary, label: "Watch" } }

    assert_equal({ follow: { style: :primary, label: "Watch" } }, @configuration.button)
  end

  def test_button_rejects_an_unknown_state
    error = assert_raises(ArgumentError) { @configuration.button = { unfollow: { style: :ghost } } }

    assert_includes error.message, "unknown button state"
  end

  def test_button_rejects_an_unknown_setting
    error = assert_raises(ArgumentError) { @configuration.button = { follow: { color: "red" } } }

    assert_includes error.message, "unknown follow button setting"
  end

  def test_merge_updates_button
    @configuration.merge!(button: { following: { icon: "check-circle" } })

    assert_equal({ following: { icon: "check-circle" } }, @configuration.button)
  end

  def test_button_nil_clears_overrides
    @configuration.button = { follow: { style: :primary } }
    @configuration.button = nil

    assert_equal({}, @configuration.button)
  end

  def test_viewer_fragment_appearance_defaults_to_an_empty_override
    assert_equal({}, @configuration.viewer_fragment_appearance)
    assert_equal({}, @configuration.viewer_fragment_button)
  end

  def test_viewer_fragment_appearance_stores_a_parsed_override
    @configuration.viewer_fragment_appearance = {
      follow: { style: :ghost },
      following: { style: :ghost }
    }

    assert_equal(
      { follow: { style: :ghost }, following: { style: :ghost } },
      @configuration.viewer_fragment_appearance
    )
    assert_equal @configuration.viewer_fragment_appearance, @configuration.viewer_fragment_button
  end

  def test_viewer_fragment_button_falls_back_to_button
    @configuration.button = { follow: { style: :primary } }

    assert_equal({ follow: { style: :primary } }, @configuration.viewer_fragment_button)
  end

  def test_viewer_fragment_appearance_rejects_an_unknown_style
    error = assert_raises(ArgumentError) do
      @configuration.viewer_fragment_appearance = { follow: { style: :nope } }
    end

    assert_includes error.message, "style"
  end

  def test_merge_updates_viewer_fragment_appearance
    @configuration.merge!(viewer_fragment_appearance: { following: { icon: "check-circle" } })

    assert_equal({ following: { icon: "check-circle" } }, @configuration.viewer_fragment_appearance)
  end

  def test_viewer_fragment_appearance_nil_clears_overrides
    @configuration.viewer_fragment_appearance = { follow: { style: :ghost } }
    @configuration.viewer_fragment_appearance = nil

    assert_equal({}, @configuration.viewer_fragment_appearance)
  end

  def test_empty_state_title_and_description_accept_a_host_override
    @configuration.empty_state_title = "  You haven't followed any press centers yet.  "
    @configuration.empty_state_description = "  Open a press center and hit Follow.  "

    assert_equal "You haven't followed any press centers yet.", @configuration.empty_state_title
    assert_equal "Open a press center and hit Follow.", @configuration.empty_state_description
  end

  def test_merge_updates_empty_state_copy
    @configuration.merge!(
      empty_state_title: "Saved pages",
      empty_state_description: "Follow a page to fill this list."
    )

    assert_equal "Saved pages", @configuration.empty_state_title
    assert_equal "Follow a page to fill this list.", @configuration.empty_state_description
  end

  def test_nil_empty_state_title_restores_the_default
    @configuration.empty_state_title = "Custom title"
    @configuration.empty_state_title = nil

    assert_equal "You haven't followed anything yet.", @configuration.empty_state_title
  end

  def test_blank_empty_state_title_is_rejected
    @configuration.empty_state_title = "Custom title"
    error = assert_raises(ArgumentError) { @configuration.empty_state_title = "  " }

    assert_includes error.message, "empty_state_title is blank"
    assert_equal "Custom title", @configuration.empty_state_title
  end

  def test_blank_empty_state_description_clears_it
    @configuration.empty_state_description = "A sentence."
    @configuration.empty_state_description = nil
    assert_nil @configuration.empty_state_description

    @configuration.empty_state_description = "A sentence."
    @configuration.empty_state_description = " "
    assert_nil @configuration.empty_state_description
  end

  def test_empty_state_copy_must_be_text
    assert_raises(ArgumentError) { @configuration.empty_state_title = 1 }
    assert_raises(ArgumentError) { @configuration.empty_state_description = :follow }
  end

  def test_empty_state_icon_defaults_to_bookmark
    assert_equal :bookmark, RecordingStudioFollowable::Configuration.new.empty_state_icon
  end

  def test_empty_state_icon_accepts_a_host_override
    @configuration.empty_state_icon = "bell"
    assert_equal :bell, @configuration.empty_state_icon

    @configuration.merge!(empty_state_icon: :star)
    assert_equal :star, @configuration.empty_state_icon
  end

  def test_empty_state_icon_nil_or_false_hides_it
    @configuration.empty_state_icon = :bell
    @configuration.empty_state_icon = nil
    assert_nil @configuration.empty_state_icon

    @configuration.empty_state_icon = false
    assert_nil @configuration.empty_state_icon

    @configuration.empty_state_icon = "  "
    assert_nil @configuration.empty_state_icon
  end

  def test_empty_state_icon_must_be_a_name
    error = assert_raises(ArgumentError) { @configuration.empty_state_icon = "not an icon" }

    assert_includes error.message, "empty_state_icon must be an icon name"
    assert_raises(ArgumentError) { @configuration.empty_state_icon = 1 }
    assert_equal :bookmark, @configuration.empty_state_icon
  end

  def test_followers_tab_defaults_on_and_can_be_hidden
    assert_equal true, @configuration.followers_tab

    @configuration.followers_tab = false
    assert_equal false, @configuration.followers_tab

    @configuration.merge!("followers_tab" => true)
    assert_equal true, @configuration.followers_tab

    @configuration.followers_tab = nil
    assert_equal true, @configuration.followers_tab
  end

  def test_followers_empty_state_title_accepts_text_and_restores_the_default
    @configuration.followers_empty_state_title = "  No one is watching.  "
    assert_equal "No one is watching.", @configuration.followers_empty_state_title

    @configuration.followers_empty_state_title = nil
    assert_equal "Nobody is following yet.", @configuration.followers_empty_state_title

    @configuration.followers_empty_state_title = "No one is watching."
    error = assert_raises(ArgumentError) { @configuration.followers_empty_state_title = "  " }
    assert_includes error.message, "followers_empty_state_title is blank"
    assert_equal "No one is watching.", @configuration.followers_empty_state_title
  end

  def test_follower_label_and_url_must_be_callables
    label = ->(follow_recording) { follow_recording }
    url = ->(_follow_recording) { "/workspaces/1" }
    @configuration.follower_label = label
    @configuration.follower_url = url

    assert_equal label, @configuration.follower_label
    assert_equal url, @configuration.follower_url

    assert_raises(ArgumentError) { @configuration.follower_label = "Workspace" }
    assert_raises(ArgumentError) { @configuration.follower_url = "/workspaces/1" }
    assert_equal label, @configuration.follower_label
    assert_equal url, @configuration.follower_url

    @configuration.follower_label = nil
    @configuration.follower_url = nil
    assert_nil @configuration.follower_label
    assert_nil @configuration.follower_url
  end

  def test_row_avatars_are_optional_callables_and_cast_url_or_options
    assert_nil @configuration.followed_avatar
    assert_nil @configuration.follower_avatar
    assert_nil @configuration.avatar_attributes_for(Object.new, source: :followed)
    assert_nil @configuration.avatar_attributes_for(Object.new, source: :follower)

    url = ->(follow_recording) { follow_recording }
    options = ->(follow_recording) { { name: follow_recording } }
    @configuration.followed_avatar = url
    @configuration.follower_avatar = options
    assert_equal url, @configuration.followed_avatar
    assert_equal options, @configuration.follower_avatar

    assert_raises(ArgumentError) { @configuration.followed_avatar = "https://cdn.example/a.png" }
    assert_equal url, @configuration.followed_avatar
    @configuration.followed_avatar = nil
    @configuration.follower_avatar = nil
    assert_nil @configuration.followed_avatar
    assert_nil @configuration.follower_avatar

    assert_equal "https://cdn.example/a.png", @configuration.cast_avatar("  https://cdn.example/a.png  ")
    assert_nil @configuration.cast_avatar("   ")
    assert_nil @configuration.cast_avatar(nil)
    assert_nil @configuration.cast_avatar(false)
    assert_equal(
      { name: "Ada Lovelace", icon: "user" },
      @configuration.cast_avatar({ name: " Ada Lovelace ", icon: :user })
    )
    assert_nil @configuration.cast_avatar({})
    assert_nil @configuration.cast_avatar({ name: "  " })

    error = assert_raises(ArgumentError) { @configuration.cast_avatar(1) }
    assert_includes error.message, "avatar must be a URL, an options hash, or blank"
    error = assert_raises(ArgumentError) { @configuration.cast_avatar({ size: :lg }) }
    assert_includes error.message, "avatar option size is not supported"
    error = assert_raises(ArgumentError) { @configuration.cast_avatar({ name: 1 }) }
    assert_includes error.message, "avatar option must be text"

    @configuration.followed_avatar = ->(_follow) { 1 }
    assert_nil @configuration.avatar_attributes_for(:row, source: :followed)
    @configuration.followed_avatar = ->(_follow) { raise "no image" }
    assert_nil @configuration.avatar_attributes_for(:row, source: :followed)
    @configuration.follower_avatar = ->(follow) { follow == :row ? "" : { name: "Ada" } }
    assert_nil @configuration.avatar_attributes_for(:row, source: :follower)
    assert_equal({ name: "Ada" }, @configuration.avatar_attributes_for(:other, source: :follower))
  end

  def test_tab_descriptions_default_from_the_locale_and_accept_text_or_a_callable
    I18n.backend.load_translations(File.expand_path("../config/locales/en.yml", __dir__))

    assert_equal "What you follow", @configuration.following_description
    assert_equal "Who follows you", @configuration.followers_description

    @configuration.following_description = "  Press centers you follow  "
    @configuration.followers_description = ->(controller) { "for #{controller}" }

    assert_equal "Press centers you follow", @configuration.following_description
    assert_equal "for page", @configuration.followers_description.call("page")

    @configuration.following_description = ""
    @configuration.followers_description = "   "
    assert_equal "", @configuration.following_description
    assert_equal "", @configuration.followers_description

    @configuration.following_description = "Press centers you follow"
    error = assert_raises(ArgumentError) { @configuration.following_description = 1 }
    assert_includes error.message, "following_description must be text or a callable"
    assert_equal "Press centers you follow", @configuration.following_description

    @configuration.following_description = nil
    @configuration.followers_description = nil
    assert_equal "What you follow", @configuration.following_description
    assert_equal "Who follows you", @configuration.followers_description
  end

  def test_page_title_and_subtitle_accept_text_or_a_callable
    I18n.backend.load_translations(File.expand_path("../config/locales/en.yml", __dir__))

    assert_nil @configuration.title
    assert_equal "", @configuration.subtitle

    @configuration.title = "  Pages you follow  "
    @configuration.subtitle = ->(controller) { "for #{controller}" }

    assert_equal "Pages you follow", @configuration.title
    assert_equal "for page", @configuration.subtitle.call("page")

    @configuration.subtitle = ""
    assert_equal "", @configuration.subtitle
    @configuration.subtitle = "   "
    assert_equal "", @configuration.subtitle

    @configuration.title = "Pages you follow"
    error = assert_raises(ArgumentError) { @configuration.title = 1 }
    assert_includes error.message, "title must be text or a callable"
    assert_equal "Pages you follow", @configuration.title

    @configuration.title = nil
    @configuration.subtitle = nil
    assert_nil @configuration.title
    assert_equal "", @configuration.subtitle
  end

  def test_followers_recording_defaults_to_the_current_root
    root = Object.new
    @configuration.current_root = ->(context) { context == :ctl ? root : nil }

    assert_equal root, @configuration.resolve_followers_recording(:ctl)

    page = Object.new
    @configuration.followers_recording = page
    assert_equal page, @configuration.resolve_followers_recording(:ctl)

    @configuration.followers_recording = ->(context) { context == :ctl ? page : nil }
    assert_equal page, @configuration.resolve_followers_recording(:ctl)
    assert_nil @configuration.resolve_followers_recording(:other)
  end
end
