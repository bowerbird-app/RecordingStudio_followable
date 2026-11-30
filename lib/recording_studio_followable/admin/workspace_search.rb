# frozen_string_literal: true

module RecordingStudioFollowable
  module Admin
    module WorkspaceSearch
      module_function

      def matching(relation, query)
        term = query.to_s.strip
        return relation if term.blank?

        like = "%#{ActiveRecord::Base.sanitize_sql_like(term.downcase)}%"
        scopes = parent_models.filter_map { |model| root_ids_named(model, like) }
        root_ids = scopes.reduce { |acc, scope| acc.or(scope) }
        return relation.none if root_ids.nil?

        relation.where(root_recording_id: root_ids)
      end

      def parent_models
        Array(RecordingStudioFollowable.configuration.allowed_parent_types).filter_map do |type_name|
          type_name.to_s.safe_constantize
        end
      end

      def root_ids_named(model, like)
        column = %w[name title].find { |name| model.column_names.include?(name) }
        return if column.nil?

        quoted = model.connection.quote_column_name(column)
        recordable_ids = model.where("LOWER(#{quoted}) LIKE ?", like).select(:id)
        RecordingStudio::Recording.where(recordable_type: model.name, recordable_id: recordable_ids).select(:id)
      end
    end
  end
end
