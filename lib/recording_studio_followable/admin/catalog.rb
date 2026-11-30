# frozen_string_literal: true

module RecordingStudioFollowable
  module Admin
    # Kept Follow recordings for the site-wide admin screens.
    # Reads FollowQuery directly. Does not notify or list through the services.
    module Catalog
      RECENT_WINDOW = 7.days
      MOST_FOLLOWED_LIMIT = 5

      module_function

      def kept_follows
        FollowQuery.kept_follow_recordings.order(created_at: :desc, id: :desc)
      end

      def added_recently
        kept_follows.where(created_at: recent_window)
      end

      def recent_window
        start_on = RECENT_WINDOW.ago.to_date
        start_on.beginning_of_day..Date.current.end_of_day
      end

      def recent_table_query
        window = recent_window
        start_on = window.begin.to_date
        finish_on = window.end.to_date
        "start_date=#{start_on.iso8601}&end_date=#{finish_on.iso8601}"
      end

      def most_followed(limit: MOST_FOLLOWED_LIMIT)
        recordings_for(followed_counts(limit))
      end

      def most_followed_items
        most_followed.map do |recording, count|
          { text: Labels.followed_label(recording), trailing: count.to_s }
        end
      end

      def with_followed_type(relation, type_name)
        return relation if type_name.blank?

        target_ids = RecordingStudio::Recording.where(recordable_type: type_name.to_s).select(:id)
        follow_ids = Follow.where(target_recording_id: target_ids).select(:id)
        relation.where(recordable_id: follow_ids)
      end

      def matching_workspace(relation, query)
        WorkspaceSearch.matching(relation, query)
      end

      def followed_type_choices
        names = (followable_type_names + seen_followed_type_names).uniq.sort
        names.map { |name| { value: name, label: Labels.type_label(name) } }
      end

      def workspace_label(follow_recording)
        Labels.workspace_label(follow_recording)
      end

      def followed_label_for(follow_recording)
        Labels.followed_label_for(follow_recording)
      end

      def followed_counts(limit)
        kept_follows
          .unscope(:order)
          .joins(follows_join)
          .group("recording_studio_follows.target_recording_id")
          .order(Arel.sql(most_followed_order))
          .limit(limit)
          .pluck(
            Arel.sql("recording_studio_follows.target_recording_id"),
            Arel.sql("COUNT(DISTINCT recording_studio_recordings.root_recording_id)")
          )
      end

      def recordings_for(counted)
        ids = counted.map(&:first)
        recordings = RecordingStudio::Recording.where(id: ids).index_by { |row| row.id.to_s }
        counted.filter_map do |target_id, count|
          recording = recordings[target_id.to_s]
          next unless recording

          [recording, count.to_i]
        end
      end

      def follows_join
        <<~SQL.squish
          INNER JOIN recording_studio_follows
            ON recording_studio_follows.id = recording_studio_recordings.recordable_id
            AND recording_studio_recordings.recordable_type = 'RecordingStudioFollowable::Follow'
        SQL
      end

      def most_followed_order
        "COUNT(DISTINCT recording_studio_recordings.root_recording_id) DESC, " \
          "recording_studio_follows.target_recording_id ASC"
      end

      def followable_type_names
        Array(RecordingStudio.configuration.recordable_types).map(&:to_s).select do |type_name|
          model = type_name.safe_constantize
          model && RecordingStudio.capability_enabled?(:followable, for: model)
        end
      end

      def seen_followed_type_names
        target_ids = Follow.where(id: kept_follows.select(:recordable_id)).select(:target_recording_id)
        RecordingStudio::Recording.where(id: target_ids).distinct.pluck(:recordable_type)
      end
    end
  end
end
