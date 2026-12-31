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
    @admin.confirm_for_password_sign_in!
    Current.actor = @admin
    @view_actor = @admin
    load Rails.root.join("db/seeds.rb")
    @page = Page.find_by!(title: "Getting Started")
    @page_recording = RecordingStudio::Recording.find_by!(recordable: @page)
    @client = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Client Workspace"))
    @studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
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
    RecordingStudioFollowable.configuration.viewer_fragment_appearance = nil
    @view_root = nil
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
    refute_includes html, "authenticity_token"
    refute_includes html, @admin.id.to_s
    refute_includes html, @client.id.to_s
  end

  test "anonymous shell placeholder stays signed out on a public page" do
    mark_anonymous_shell!

    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert_includes html, %(data-publishable-hydrate-slot="followable_button")
    assert_includes html, "Follow"
    assert_includes html, "follow_sign_in"
    assert_includes html, "data-modal-id="
    assert_includes html, "follow-sign-in-#{@page_recording.id}"
    assert_includes html, 'name="email"'
    assert_includes html, 'name="return_to"'
    assert_includes html, "intent="
    refute_includes html, "Following"
    refute_includes html, 'target="_blank"'
    refute_includes html, "authenticity_token"
    refute_includes html, "nonce="
    refute_includes html, @admin.id.to_s
    refute_includes html, @client.id.to_s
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

    assert_includes html, ">Follow<"
    refute_includes html, "Unfollow"
    refute_includes html, ">Following<"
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

    assert_equal "", html
  end

  test "viewer fragment returns an empty string for a view-only signed-in actor" do
    charlie = User.find_by!(email: "charlie@example.com")

    html = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: charlie
    )

    assert_equal "", html
  end

  test "viewer fragment returns nil when the actor or recording is blank" do
    assert_nil RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: nil
    )
    assert_nil RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: nil,
      actor: @admin
    )
  end

  test "configured ghost style survives hydration" do
    RecordingStudioFollowable.configuration.viewer_fragment_appearance = {
      follow: { style: :ghost },
      following: { style: :ghost }
    }
    mark_anonymous_shell!
    html = follow_button(
      @page_recording,
      root: @client,
      actor: @admin,
      follow: { style: :primary },
      following: { style: :primary }
    )

    assert_includes html, %(data-publishable-hydrate-slot="followable_button")
    assert_includes html, %(data-modal-id="follow-sign-in-#{@page_recording.id}")
    assert_match(/data-modal-id="follow-sign-in-#{@page_recording.id}"[^>]*data-fp-style="ghost"/, html)
    refute_match(/data-modal-id="follow-sign-in-#{@page_recording.id}"[^>]*data-fp-style="primary"/, html)
    refute_includes html, "data-followable-follow-style"
    refute_includes html, "data-followable-following-style"

    fragment = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: @admin
    )

    assert_includes fragment, "Follow"
    assert_includes fragment, 'data-fp-style="ghost"'
    refute_includes fragment, 'data-fp-style="primary"'
    refute_includes fragment, "data-publishable-hydrate-slot"
  end

  test "viewer fragment uses the recording parent when the signed-in actor has no current root" do
    @view_root = false

    fragment = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: @admin
    )

    parent_root = RecordingStudioFollowable::RecordingIdentity.follow_root_for(@page_recording.parent_recording)
    assert_includes fragment, "follow-button-#{@page_recording.id}-#{parent_root.id}"
    assert_includes fragment, ">Follow<"
    refute_includes fragment, "follow-button-#{@page_recording.id}-#{@client.id}"
  end

  test "anonymous shell warns in test when per-call look or root is ignored" do
    mark_anonymous_shell!
    log = StringIO.new
    previous = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(log)

    follow_button(@page_recording, root: @client, actor: @admin, follow: { style: :primary })

    assert_includes log.string, "ignored per-call follow:"
  ensure
    Rails.logger = previous
  end

  test "anonymous shell stays quiet outside development and test when per-call look or root is ignored" do
    mark_anonymous_shell!
    log = StringIO.new
    previous = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(log)

    previous_env = Rails.env
    Rails.env = "production"
    follow_button(@page_recording, root: @client, actor: @admin, follow: { style: :primary })
    Rails.env = previous_env

    refute_includes log.string, "ignored per-call follow:"
  ensure
    Rails.env = previous_env if previous_env
    Rails.logger = previous
  end

  test "viewer fragment uses the current root when the shell omitted an explicit root" do
    mark_anonymous_shell!
    follow_button(@page_recording, root: @studio, actor: @admin)
    @view_root = @client

    fragment = RecordingStudioFollowable::PublishableShell.render_fragment(
      controller: self,
      recording: @page_recording,
      actor: @admin
    )

    assert_includes fragment, "follow-button-#{@page_recording.id}-#{@client.id}"
    refute_includes fragment, "follow-button-#{@page_recording.id}-#{@studio.id}"
  end

  test "anonymous shell rejects an unknown follow style" do
    mark_anonymous_shell!

    assert_raises(ArgumentError) do
      follow_button(@page_recording, root: @client, actor: @admin, follow: { style: :nope })
    end
  end

  test "viewer fragment appearance rejects an unknown style" do
    error = assert_raises(ArgumentError) do
      RecordingStudioFollowable.configuration.viewer_fragment_appearance = { follow: { style: :nope } }
    end

    assert_includes error.message, "style"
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
    return if @view_root == false

    @view_root || @client
  end
end
