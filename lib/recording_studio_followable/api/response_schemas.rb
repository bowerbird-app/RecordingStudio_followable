# frozen_string_literal: true

module RecordingStudioFollowable
  module Api
    FOLLOW_KEYS = %w[id type root_id parent_id target_id].freeze

    FOLLOW_RESPONSE_SCHEMA = {
      type: "object",
      additionalProperties: false,
      required: FOLLOW_KEYS,
      properties: FOLLOW_KEYS.to_h { |key| [key.to_sym, { type: "string" }] }
    }.freeze

    UNFOLLOWED_RESPONSE_SCHEMA = {
      type: "object",
      additionalProperties: false,
      required: %w[unfollowed],
      properties: {
        unfollowed: { type: "boolean", enum: [true] }
      }
    }.freeze

    UNFOLLOW_RESPONSE_SCHEMA = {
      oneOf: [FOLLOW_RESPONSE_SCHEMA, UNFOLLOWED_RESPONSE_SCHEMA]
    }.freeze

    FOLLOW_LIST_RESPONSE_SCHEMA = {
      type: "array",
      items: FOLLOW_RESPONSE_SCHEMA
    }.freeze
  end
end
