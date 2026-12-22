# frozen_string_literal: true

require "test_helper"

class FollowersGateTest < Minitest::Test
  def teardown
    RecordingStudio::Gates.reset!
  end

  def test_followers_gate_name_matches_the_core_convention
    assert_equal "followable.followers", RecordingStudioFollowable::FollowersGate::NAME
    assert_match RecordingStudio::Gates::CONVENTIONAL_NAME, RecordingStudioFollowable::FollowersGate::NAME
  end

  def test_check_gate_returns_the_host_decision_for_the_followers_gate
    RecordingStudio.register_gate(RecordingStudioFollowable::FollowersGate::NAME, "members") do
      RecordingStudio::GateDecision.deny(redirect_to: "/plans", reason: "members")
    end

    decision = RecordingStudio.check_gate(
      RecordingStudioFollowable::FollowersGate::NAME,
      actor: :ada,
      recording: nil
    )

    assert_predicate decision, :denied?
    assert_equal "/plans", decision.redirect_to
    assert_equal "members", decision.reason
    assert_equal "followable.followers", decision.gate
    assert_equal "members", decision.check
  end

  def test_gate_denied_error_carries_the_decision_and_is_not_not_authorized
    decision = RecordingStudio::GateDecision.deny(redirect_to: "/plans", reason: "members")
    error = RecordingStudioFollowable::GateDeniedError.new(decision)

    assert_same decision, error.decision
    assert_equal "members", error.message
    refute_kind_of RecordingStudioFollowable::NotAuthorized, error
  end
end
