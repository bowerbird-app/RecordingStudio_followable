# frozen_string_literal: true

require "test_helper"

class FollowButtonHelperTest < ActionView::TestCase
  include RecordingStudioFollowable::FollowButtonHelper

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
  end

  teardown do
    Current.actor = nil
    RecordingStudioFollowable.configuration.followed_url = nil
    RecordingStudioFollowable.configuration.button = nil
  end

  test "follow_button renders Follow when the root is not following" do
    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert_includes html, "Follow"
    assert_includes html, "M12 9v6m3-3H9m12"
    assert_includes html, 'data-fp-style="default"'
    refute_includes html, 'data-fp-style="primary"'
    refute_includes html, "Unfollow"
    refute_includes html, "follow_sign_in"
  end

  test "follow_button renders Following and Unfollow when the root is following" do
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    html = follow_button(@page_recording, root: @client, actor: @admin)

    assert_includes html, "Following"
    assert_includes html, "M9 12.75 11.25 15 15 9.75M21"
    assert_includes html, 'data-fp-style="secondary"'
    assert_includes html, "Unfollow"
    assert_includes html, "M15 12H9m12"
  end

  test "follow_button renders for a signed-out visitor on a public page" do
    @view_actor = nil
    Current.actor = nil
    html = follow_button(@page_recording)

    assert_includes html, "Follow"
    assert_includes html, "M12 9v6m3-3H9m12"
    assert_includes html, 'data-fp-style="default"'
    assert_includes html, "follow_sign_in"
    assert_includes html, @page_recording.id
  end

  test "signed-out follow uses the follow look from config and from the call" do
    @view_actor = nil
    Current.actor = nil
    RecordingStudioFollowable.configuration.button = { follow: { style: :ghost, label: "Watch" } }
    html = follow_button(@page_recording)

    assert_includes html, "Watch"
    assert_includes html, 'data-fp-style="ghost"'
    assert_includes html, "M12 9v6m3-3H9m12"
    assert_includes html, "follow_sign_in"

    html = follow_button(@page_recording, follow: { label: "Pin", icon: "check-circle" })

    assert_includes html, "Pin"
    assert_includes html, "M9 12.75 11.25 15 15 9.75M21"
    refute_includes html, "Watch"
    assert_includes html, 'data-fp-style="ghost"'
  end

  test "a per-call override is carried on the follow form and the unfollow link" do
    html = follow_button(
      @page_recording,
      root: @client,
      actor: @admin,
      follow: { style: :primary, label: "Mark" },
      following: { label: "Kept" }
    )

    assert_includes html, "Mark"
    assert_includes html, 'data-fp-style="primary"'
    assert_includes html, 'name="follow_button[follow][style]"'
    assert_includes html, 'value="primary"'
    assert_includes html, 'name="follow_button[follow][label]"'
    assert_includes html, 'value="Mark"'

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    html = follow_button(
      @page_recording,
      root: @client,
      actor: @admin,
      follow: { label: "Mark" },
      following: { label: "Kept", icon: "plus-circle" }
    )

    assert_includes html, "Kept"
    assert_includes html, "M12 9v6m3-3H9m12"
    assert_includes CGI.unescape(html), "follow_button[following][icon]=plus-circle"
    assert_includes CGI.unescape(html), "follow_button[follow][label]=Mark"
    assert_includes CGI.unescape(html), "follow_button[following][label]=Kept"
  end

  test "follow_button rejects an unknown setting and an unknown style" do
    assert_raises(ArgumentError) do
      follow_button(@page_recording, root: @client, actor: @admin, follow: { color: "red" })
    end
    assert_raises(ArgumentError) do
      follow_button(@page_recording, root: @client, actor: @admin, following: { style: :nope })
    end
  end

  test "follow_button is blank without view on the follow root" do
    stranger = User.find_or_create_by!(email: "stranger@example.com") do |user|
      user.password = "Password"
      user.password_confirmation = "Password"
    end

    assert_nil follow_button(@page_recording, root: @client, actor: stranger)
  end

  test "follow_button is blank for a view-only member, including when already following" do
    charlie = User.find_by!(email: "charlie@example.com")

    assert_nil follow_button(@page_recording, root: @client, actor: charlie)

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)

    assert_nil follow_button(@page_recording, root: @client, actor: charlie)
  end

  test "follow_button renders for an edit member" do
    bob = User.find_by!(email: "bob@example.com")
    html = follow_button(@page_recording, root: @client, actor: bob)

    assert_includes html, "Follow"
    refute_includes html, "follow_sign_in"
  end

  test "follow_target_url uses polymorphic_path on the recordable" do
    assert_equal page_path(@page), follow_target_url(@page_recording)
  end

  test "follow_target_url uses config.followed_url when set" do
    RecordingStudioFollowable.configuration.followed_url = ->(_recording) { "/custom-page" }

    assert_equal "/custom-page", follow_target_url(@page_recording)
  end

  test "follow_target_url lets a host path win over a published path" do
    mark_publishable(@page_recording, "/p/getting-started")
    RecordingStudioFollowable.configuration.followed_url = ->(_recording) { "/custom-page" }

    assert_equal "/custom-page", follow_target_url(@page_recording)
  end

  test "follow_target_url uses the published path when the host path is blank" do
    mark_publishable(@page_recording, "/p/getting-started")
    RecordingStudioFollowable.configuration.followed_url = ->(_recording) { " " }

    assert_equal "/p/getting-started", follow_target_url(@page_recording)
  end

  test "follow_target_url uses the published path for a publishable target" do
    mark_publishable(@page_recording, "/p/getting-started")

    assert_equal "/p/getting-started", follow_target_url(@page_recording)
  end

  test "follow_target_url is nil for an unpublished publishable target" do
    mark_publishable(@page_recording, nil)

    assert_nil follow_target_url(@page_recording)
  end

  test "follow_target_url is nil when a non-publishable target has no route" do
    folder = Folder.create!(name: "Loose notes #{SecureRandom.hex(2)}")
    studio = RecordingStudio.root_recording_for(Workspace.find_by!(name: "Studio Workspace"))
    recording = RecordingStudio.record!(
      action: "created",
      recordable: folder,
      root_recording: studio,
      parent_recording: studio
    ).recording

    assert_nil follow_target_url(recording)
  end

  test "follower_row_sizer reserves a hidden following-sized button" do
    html = follower_row_sizer

    assert_includes html, "data-follower-row-sizer"
    assert_includes html, "aria-hidden=\"true\""
    assert_includes html, "visibility: hidden"
    assert_includes html, "Following"
    assert_includes html, "disabled"
    refute_includes html, "Unfollow"
  end

  test "follow_button uses already_following instead of looking the follow up" do
    html = follow_button(@page_recording, root: @client, actor: @admin, already_following: true)

    assert_includes html, "Following"
    assert_includes html, "Unfollow"

    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
    html = follow_button(@page_recording, root: @client, actor: @admin, already_following: false)

    assert_includes html, ">Follow<"
    refute_includes html, "Unfollow"
  end

  def mark_publishable(recording, path)
    recording.recordable.define_singleton_method(:published_url) { path }
    recording.define_singleton_method(:publishable_public_path) { path }
  end

  def current_user
    @view_actor
  end

  def current_root_recording
    @client
  end
end
