# frozen_string_literal: true

module RecordingStudioFollowable
  module Api
    module OpenapiOverrides
      OVERRIDE_FIELDS = %i[title description tag_suffix].freeze

      module_function

      def store(type:, action:, **overrides)
        type_name = required_type!(type)
        name = known_action!(action)
        overlay = overlay!(overrides)

        entries[type_name] ||= {}
        entries[type_name][name] = overlay
        nil
      end

      def fetch(type, action)
        return if type.nil?

        entries.dig(type.to_s, action.to_sym)
      end

      def reset!
        @entries = {}
      end

      def entries
        @entries ||= {}
      end

      def required_type!(type)
        type_name = type.to_s
        raise ArgumentError, "type is required" if type_name.blank?

        type_name
      end

      def known_action!(action)
        name = action.to_sym
        return name if FOLLOWABLE_ACTION_SPECS.any? { |spec| spec.fetch(:name) == name }

        raise ArgumentError, "Unknown Followable action #{action.inspect}"
      end

      def overlay!(overrides)
        fields = known_override_fields!(overrides)
        required_copy!(fields[:title], fields[:description])
        required_tag_suffix!(fields)

        stored = { title: fields[:title], description: fields[:description] }
        stored[:tag_suffix] = fields[:tag_suffix] if fields.key?(:tag_suffix)
        stored.freeze
      end

      def known_override_fields!(overrides)
        fields = overrides.transform_keys(&:to_sym)
        unknown = fields.keys - OVERRIDE_FIELDS
        raise ArgumentError, "Unknown OpenAPI override #{unknown.first.inspect}" if unknown.any?

        fields
      end

      def required_tag_suffix!(fields)
        raise ArgumentError, "tag_suffix is required" if fields.key?(:tag_suffix) && fields[:tag_suffix].nil?
      end

      def required_copy!(title, description)
        raise ArgumentError, "title is required" if title.nil?
        raise ArgumentError, "description is required" if description.nil?
      end
    end
  end
end
