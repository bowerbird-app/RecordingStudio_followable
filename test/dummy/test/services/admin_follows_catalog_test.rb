# frozen_string_literal: true

require "test_helper"

class AdminFollowsCatalogTest < ActiveSupport::TestCase
  setup do
    @admin = user("admin@admin.com")
    @staff = user("staff@example.com")
    Current.actor = @admin

    @studio = root_for("Studio")
    @client = root_for("Client")
    own(@studio)
    own(@client)

    @kept_page = page_under(@studio, "Kept page")
    @trashed_page = page_under(@studio, "Trashed page")
    @kept_follow = RecordingStudioFollowable.follow(target: @kept_page, root: @client, actor: @admin)
    @trashed_follow = RecordingStudioFollowable.follow(target: @trashed_page, root: @studio, actor: @admin)
    RecordingStudioTrashable.void_recording!(@trashed_follow)
  end

  teardown do
    Current.actor = nil
  end

  test "follows section registers at site blast radius when admin is loaded" do
    section = RecordingStudioAdmin.section_for("follows")
    screen = RecordingStudioAdmin.screen_for("follows_table")

    assert section
    assert screen
    assert_equal :site, section.blast_radius
    assert_equal :site, screen.blast_radius
    assert_equal :site, RecordingStudioAdmin.widget_for("widgets.follows.recent").blast_radius
    assert_equal :site, RecordingStudioAdmin.widget_for("widgets.follows.most_followed").blast_radius
    assert_equal [
      "widgets.follows.recent",
      "widgets.follows.recent_list",
      "widgets.follows.over_time",
      "widgets.follows.most_followed"
    ], section.widget_keys
    refute screen.table.actions.any?
  end

  test "query returns kept follows and skips trashed ones" do
    ids = RecordingStudioFollowable::Admin::Catalog.kept_follows.map(&:id)

    assert_includes ids, @kept_follow.id
    refute_includes ids, @trashed_follow.id
  end

  test "recent count, type filter, and workspace search stay on kept follows" do
    catalog = RecordingStudioFollowable::Admin::Catalog
    relation = catalog.kept_follows

    assert_includes catalog.added_recently.map(&:id), @kept_follow.id
    assert_equal [ @kept_follow.id ], catalog.with_followed_type(relation, "Page").where(id: [ @kept_follow.id, @trashed_follow.id ]).map(&:id)
    assert_equal [ @kept_follow.id ], catalog.matching_workspace(relation, "Client").where(id: @kept_follow.id).map(&:id)
    assert_empty catalog.matching_workspace(relation, "Client").where(id: @trashed_follow.id)
  end

  test "most followed counts workspaces and skips a trashed follow" do
    second = page_under(@studio, "Second page")
    RecordingStudioFollowable.follow(target: second, root: @studio, actor: @admin)
    RecordingStudioFollowable.follow(target: second, root: @client, actor: @admin)

    ranked = RecordingStudioFollowable::Admin::Catalog.most_followed
    top = ranked.first

    assert_equal second.id, top.first.id
    assert_equal 2, top.last
    refute_includes ranked.map { |recording, _count| recording.id }, @trashed_page.id
  end

  test "recent follows lists the latest kept follows and links to the table" do
    older = page_under(@studio, "Older page")
    older_follow = RecordingStudioFollowable.follow(target: older, root: @studio, actor: @admin)
    older_follow.update_columns(created_at: 2.days.ago)
    older_follow.reload

    context = table_context
    widget = RecordingStudioAdmin.widget_for("widgets.follows.recent_list")
    resolved = widget.resolve(context)
    texts = resolved.items.map { |item| item[:text] }

    assert_equal :list, resolved.type
    assert_equal :site, widget.blast_radius
    assert_equal "/admin/screens/follows_table", resolved.link_to
    assert_includes texts.first, @kept_page.recordable.title
    assert_includes texts.first, "Client"
    refute_includes texts.join, @trashed_page.recordable.title
    assert_equal "/admin/screens/follows_table", resolved.items.first[:href]
    labels = RecordingStudioFollowable::Admin::Labels
    assert_equal labels.followed_when(@kept_follow), resolved.items.first[:trailing]
    assert_equal labels.followed_when(older_follow), resolved.items.last[:trailing]
  end

  test "follows over time charts kept daily counts for the last 30 days" do
    old_page = page_under(@studio, "Old page")
    old_follow = RecordingStudioFollowable.follow(target: old_page, root: @client, actor: @admin)
    old_follow.update_columns(created_at: 40.days.ago)

    widget = RecordingStudioAdmin.widget_for("widgets.follows.over_time")
    resolved = widget.resolve(table_context)
    data = resolved.series.first[:data]

    assert_equal :chart, resolved.type
    assert_equal :area, resolved.chart_type
    assert_equal :site, widget.blast_radius
    assert_equal RecordingStudioFollowable::Admin::Timeline::CHART_DAYS, data.size
    assert_equal 1, data.sum { |point| point[:y] }
    assert_includes resolved.link_to, "/admin/screens/follows_table"
    assert_includes resolved.link_to, "start_date="
  end

  test "catalog does not call notify_followers" do
    guard_notification_services do
      catalog = RecordingStudioFollowable::Admin::Catalog
      assert_includes catalog.kept_follows.map(&:id), @kept_follow.id
      catalog.added_recently.load
      catalog.most_followed
      catalog.followed_type_choices
      RecordingStudioFollowable::Admin::Timeline.latest_items("/admin/screens/follows_table")
      RecordingStudioFollowable::Admin::Timeline.daily_series
    end
  end

  private

  def table_context
    Class.new do
      def admin_screen_path(key)
        "/admin/screens/#{key}"
      end
    end.new
  end

  def user(email)
    found = User.find_or_create_by!(email: email) do |record|
      record.password = "Password"
      record.password_confirmation = "Password"
    end
    found.confirm_for_password_sign_in!
    found
  end

  def root_for(name)
    workspace = Workspace.create!(name: "#{name} #{SecureRandom.hex(4)}")
    RecordingStudio.create_root_recording!(workspace, actor: @admin)
  end

  def own(recording)
    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: @admin)
    raise result.error if result.failure?
  end

  def page_under(root_recording, title)
    page = Page.create!(title: "#{title} #{SecureRandom.hex(4)}")
    RecordingStudio.record!(
      action: "created",
      recordable: page,
      root_recording: root_recording,
      parent_recording: root_recording
    ).recording
  end

  def guard_notification_services
    services = [
      RecordingStudioFollowable::Services::NotifyFollowers,
      RecordingStudioFollowable::Services::ListFollowers,
      RecordingStudioFollowable::Services::ListFollows
    ]
    originals = services.map { |service| service.method(:call) }
    services.each do |service|
      service.define_singleton_method(:call) { |*| raise "#{service.name} called" }
    end

    yield
  ensure
    services.each_with_index do |service, index|
      service.define_singleton_method(:call, originals[index])
    end
  end
end
