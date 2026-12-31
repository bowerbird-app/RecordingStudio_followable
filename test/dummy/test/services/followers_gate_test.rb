# frozen_string_literal: true

require "test_helper"

class FollowersGateServiceTest < ActiveSupport::TestCase
  setup do
    @admin = users("admin@admin.com")
    @charlie = users("charlie@example.com")
    Current.actor = @admin
    @studio = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Studio #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    bootstrap(@studio, @admin)
    @page = Page.create!(title: "Kit #{SecureRandom.hex(4)}")
    @page_recording = RecordingStudio.record!(
      action: "created",
      recordable: @page,
      root_recording: @studio,
      parent_recording: @studio
    ).recording
    @client = RecordingStudio.create_root_recording!(
      Workspace.create!(name: "Client #{SecureRandom.hex(4)}"),
      actor: @admin
    )
    bootstrap(@client, @admin)
    grant(@client, @charlie, :view)
    RecordingStudioFollowable.follow(target: @page_recording, root: @client, actor: @admin)
  end

  teardown do
    Current.actor = nil
    RecordingStudio::Gates.reset!
  end

  test "followers allows the list when no gate is registered" do
    refute RecordingStudio.gate_registered?(RecordingStudioFollowable::FollowersGate::NAME)

    followers = RecordingStudioFollowable.followers(recording: @page_recording, actor: @admin)

    assert_includes followers.map(&:root_recording_id), @client.id
  end

  test "followers allows the list when the gate allows" do
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") { true }

    followers = RecordingStudioFollowable.followers(recording: @page_recording, actor: @admin)

    assert_includes followers.map(&:root_recording_id), @client.id
  end

  test "followers raises gate denied with the host decision" do
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      RecordingStudio::GateDecision.deny(
        redirect_to: "/plans",
        reason: "Followers are for members",
        details: { title: "Members can see followers" }
      )
    end

    error = assert_raises(RecordingStudioFollowable::GateDeniedError) do
      RecordingStudioFollowable.followers(recording: @page_recording, actor: @admin)
    end

    assert_equal "/plans", error.decision.redirect_to
    assert_equal "Followers are for members", error.decision.reason
    assert_equal "followable.followers", error.decision.gate
    assert_equal "members", error.decision.check
    assert_equal "Members can see followers", error.decision.details[:title]
    refute_kind_of RecordingStudioFollowable::NotAuthorized, error
  end

  test "view denial runs before the followers gate" do
    called = false
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      called = true
      false
    end

    assert_raises(RecordingStudioFollowable::NotAuthorized) do
      RecordingStudioFollowable.followers(recording: @page_recording, actor: @charlie)
    end
    refute called
  end

  test "api followers raises authorization error with the gate reason" do
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      RecordingStudio::GateDecision.deny(redirect_to: "/plans", reason: "Followers are for members")
    end
    context = Struct.new(:recording, :access_grant, :actor, :params).new(
      @page_recording,
      view_grant(@admin),
      @admin,
      {}
    )

    error = assert_raises(RecordingStudioApi::AuthorizationError) do
      RecordingStudioFollowable::Api::Actions::Followers.call(context)
    end

    assert_equal "Followers are for members", error.message
  end

  private

  def users(email)
    user = User.find_or_create_by!(email: email) do |record|
      record.password = "Password"
      record.password_confirmation = "Password"
    end
    user.confirm_for_password_sign_in!
    user
  end

  def bootstrap(recording, actor)
    result = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
    raise result.error if result.failure?
  end

  def grant(recording, actor, role)
    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: @admin
    )
    raise result.error if result.failure?
  end

  def view_grant(actor)
    Struct.new(:actor) do
      def authorize!(recording:, role:)
        return if RecordingStudioAccessible.authorized?(actor: actor, recording: recording, role: role)

        raise RecordingStudioApi::AuthorizationError, "not authorized"
      end
    end.new(actor)
  end
end
