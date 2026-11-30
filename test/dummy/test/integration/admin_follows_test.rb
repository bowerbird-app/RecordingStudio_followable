# frozen_string_literal: true

require "test_helper"

class AdminFollowsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    load Rails.root.join("db/seeds.rb")
    @staff = User.find_by!(email: "staff@example.com")
    @alice = User.find_by!(email: "alice@example.com")
    @admin = User.find_by!(email: "admin@admin.com")
    Current.actor = @admin
    @studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    @kept = record_page("Visible follow")
    @hidden = record_page("Hidden follow")
    @kept_follow = RecordingStudioFollowable.follow(target: @kept, root: @client, actor: @admin)
    hidden_follow = RecordingStudioFollowable.follow(target: @hidden, root: @studio, actor: @admin)
    RecordingStudioTrashable.void_recording!(hidden_follow)
  end

  teardown do
    Current.actor = nil
  end

  test "hub and table render for a granted actor" do
    sign_in @staff

    guard_notification_services do
      get "/admin/sections/follows"
      assert_response :success
      assert_includes response.body, "Follows"
      assert_includes response.body, "Who is watching what."
      assert_includes response.body, "All follows"
      assert_includes response.body, "New follows"
      assert_includes response.body, "Most followed"

      bodies = [response.body]
      widget_paths(response.body).each do |path|
        get path
        assert_response :success
        bodies << response.body
      end
      rendered = bodies.join
      assert_includes rendered, "Recent follows"
      assert_includes rendered, "Follows over time"
      assert_includes rendered, @kept.recordable.title

      get "/admin/screens/follows_table"
      assert_response :success
      assert_includes response.body, "Date range"
      assert_includes response.body, "Followed type"
      assert_includes response.body, "Workspace"

      get "/admin/screens/follows_table/table"
      assert_response :success
      assert_includes response.body, @kept.recordable.title
      refute_includes response.body, @hidden.recordable.title
      assert_includes response.body, "Client Workspace"
    end
  end

  test "a trashed follow stays off the table" do
    sign_in @staff

    get "/admin/screens/follows_table/table", params: { workspace: "Studio" }

    assert_response :success
    refute_includes response.body, @hidden.recordable.title
  end

  test "an actor without an admin root grant is forbidden" do
    sign_in @alice

    get "/admin/sections/follows"

    assert_response :forbidden
  end

  test "a missing admin root is forbidden" do
    sign_in @staff
    blank = lambda { |*| nil }
    admin_config = RecordingStudioAdmin.configuration
    access_config = RecordingStudioAccessible.configuration
    previous_access = admin_config.access_recording_resolver
    previous_root = admin_config.current_root_recording_resolver
    previous_admin_root = access_config.admin_root_resolver
    admin_config.access_recording_resolver = blank
    admin_config.current_root_recording_resolver = blank
    access_config.admin_root_resolver = blank

    get "/admin/sections/follows"

    assert_response :forbidden
  ensure
    admin_config.access_recording_resolver = previous_access if admin_config
    admin_config.current_root_recording_resolver = previous_root if admin_config
    access_config.admin_root_resolver = previous_admin_root if access_config
  end

  private

  def record_page(title)
    page = Page.create!(title: "#{title} #{SecureRandom.hex(4)}")
    RecordingStudio.record!(
      action: "created",
      recordable: page,
      root_recording: @studio,
      parent_recording: @studio
    ).recording
  end

  def widget_paths(body)
    body.scan(/src="([^"]*\/admin\/sections\/follows\/widgets\/[^"]+)"/).flatten.map do |path|
      CGI.unescapeHTML(path)
    end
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
