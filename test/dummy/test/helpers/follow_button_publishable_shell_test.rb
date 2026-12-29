# frozen_string_literal: true

require "test_helper"

class FollowButtonPublishableShellTest < ActionView::TestCase
  include RecordingStudioFollowable::FollowButtonHelper
  include RecordingStudioPublishable::HydrateHelper

  setup do
    @admin = User.find_or_create_by!(email: "admin@admin.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end
    Current.actor = @admin
    @view_actor = @admin
    load Rails.root.join("db/seeds.rb")
    @page = Page.find_by!(title: "Getting Started")
    @page_recording = RecordingStudio::Recording.find_by!(recordable: @page)
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    @private_page = Page.find_or_create_by!(title: "Private notes")
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    folder = RecordingStudio::Recording.kept.find_by!(recordable: Folder.find_by!(name: "Product Docs"))
    @private_recording = RecordingStudio::Recording.kept.find_by(recordable: @private_page) ||
                         RecordingStudio.record!(
                           action: "created",
                           recordable: @private_page,
                           root_recording: studio,
                           parent_recording: folder
                         ).recording
  end

  teardown do
    Current.actor = nil
    request.env.delete(RecordingStudioPublishable::AnonymousShell::ENV_KEY)
    RecordingStudioFollowable.configuration.button = nil
  end

  test "Phase 1 follow_button still renders the actor follow state" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert_includes html, "Following"
    assert_includes html, "Unfollow"
    refute_includes html, "data-publishable-hydrate-slot"
  end

  test "anonymous shell follow_button hides viewer follow state" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    mark_anonymous_shell!

    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert RecordingStudioPublishable::AnonymousShell.active?(request)
    assert_includes html, %(data-publishable-hydrate-slot="followable_button")
    refute_includes html, "Following"
    refute_includes html, "Unfollow"
    refute_includes html, "follow-button-#{@page_recording.id}-#{@client.id}"
  end

  test "anonymous shell placeholder stays signed out on a public page" do
    mark_anonymous_shell!

    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert_includes html, %(data-publishable-hydrate-slot="followable_button")
    assert_includes html, "Follow"
    assert_includes html, "follow_sign_in"
    refute_includes html, "Following"
  end

  test "viewer fragment renders Following for an actor whose workspace follows" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)

    html = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: @admin
    )

    assert_includes html, "Following"
    assert_includes html, "Unfollow"
    refute_includes html, "data-publishable-hydrate-slot"
  end

  test "viewer fragment renders Follow when the actor is not following" do
    html = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: @admin
    )

    assert_includes html, "Follow"
    refute_includes html, "Unfollow"
    refute_includes html, "Following"
  end

  test "viewer fragment returns nothing when the actor cannot see the recording" do
    stranger = User.find_or_create_by!(email: "stranger@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end

    html = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @private_recording,
      actor: stranger
    )

    assert_nil html
  end

  test "viewer fragment renders from a controller view context" do
    follow_root = @client
    viewer = ApplicationController.new
    request = ActionDispatch::TestRequest.create
    request.env["warden"] = Warden::Proxy.new(request.env, Warden::Manager.new(nil))
    viewer.request = request
    viewer.define_singleton_method(:current_root_recording) { follow_root }

    html = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: viewer,
      recording: @page_recording,
      actor: @admin
    )

    assert_includes html, "Follow"
    refute_includes html, "data-publishable-hydrate-slot"
  end

  test "registered fragment provider authorizes and renders actor state" do
    RecordingStudioFollowable::PublishableShell.register!
    provider = RecordingStudioPublishable.configuration.viewer_fragment_providers.fetch("followable_button")
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)

    html = provider.call(controller: self, recording: @page_recording, actor: @admin)

    assert_includes html, "Following"
    refute_includes html, "data-publishable-hydrate-slot"
  end

  def mark_anonymous_shell!
    request.env[RecordingStudioPublishable::AnonymousShell::ENV_KEY] = true
  end

  def current_user
    @view_actor
  end

  def current_root_recording
    @client
  end
end
