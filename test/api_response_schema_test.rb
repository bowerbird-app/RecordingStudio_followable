# frozen_string_literal: true

require "test_helper"

class ApiResponseSchemaTest < Minitest::Test
  FOLLOW_KEYS = %w[id parent_id root_id target_id type].freeze

  def setup
    skip unless defined?(RecordingStudioApi) && RecordingStudioApi.respond_to?(:register_capability_action)

    RecordingStudioFollowable::Api.register!
  end

  def test_follow_schema_is_the_follow_object
    schema = response_schema(:follow)

    assert_equal "object", schema.fetch(:type)
    assert_equal false, schema.fetch(:additionalProperties)
    assert_equal FOLLOW_KEYS, schema.fetch(:required).sort
    assert_equal FOLLOW_KEYS, schema.fetch(:properties).keys.map(&:to_s).sort
  end

  def test_unfollow_schema_is_the_follow_or_unfollowed_true
    branches = response_schema(:unfollow).fetch(:oneOf)

    assert_equal "object", branches.fetch(0).fetch(:type)
    assert_equal FOLLOW_KEYS, branches.fetch(0).fetch(:required).sort
    assert_equal false, branches.fetch(1).fetch(:additionalProperties)
    assert_equal %w[unfollowed], branches.fetch(1).fetch(:required)
    assert_equal [true], branches.fetch(1).dig(:properties, :unfollowed, :enum)
  end

  def test_followers_and_follows_schemas_are_arrays_of_follows
    %i[followers follows].each do |name|
      schema = response_schema(name)

      assert_equal "array", schema.fetch(:type)
      assert_equal FOLLOW_KEYS, schema.dig(:items, :required).sort
      assert_equal false, schema.dig(:items, :additionalProperties)
    end
  end

  def test_notify_followers_stays_unregistered
    assert_nil RecordingStudioApi.capability_action(:notify_followers)
  end

  private

  def response_schema(name)
    action = RecordingStudioApi.capability_action(name)
    schema = action.openapi.dig(:responses, :"200", :content, :"application/json", :schema)

    assert schema, "#{name} is missing a 200 response schema"
    assert_equal schema, RecordingStudioApi.lookup(action: name).output_schema
    schema
  end
end
