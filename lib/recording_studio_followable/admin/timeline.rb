# frozen_string_literal: true

module RecordingStudioFollowable
  module Admin
    # Latest kept follows and daily counts for the hub widgets.
    module Timeline
      LATEST_LIMIT = 5
      CHART_DAYS = 30

      module_function

      def latest_items(table_path)
        latest_follows.map { |recording| list_item(recording, table_path) }
      end

      def daily_series
        RecordingStudioAdmin::AdminActivityLogsSupport.date_series(
          chart_relation,
          field: :created_at,
          bucket: :day
        )
      end

      def chart_table_query
        bounds = chart_bounds
        "start_date=#{bounds.begin.to_date.iso8601}&end_date=#{bounds.end.to_date.iso8601}"
      end

      def latest_follows
        Catalog.kept_follows.limit(LATEST_LIMIT)
      end

      def list_item(recording, table_path)
        {
          text: "#{Catalog.workspace_label(recording)} · #{Catalog.followed_label_for(recording)}",
          trailing: Labels.followed_when(recording),
          href: table_path
        }
      end

      def chart_relation
        bounds = chart_bounds
        Catalog.kept_follows.unscope(:order).where(created_at: bounds.begin..).where(created_at: ..bounds.end)
      end

      def chart_bounds
        start_on = (Date.current - (CHART_DAYS - 1)).beginning_of_day
        start_on..Date.current.end_of_day
      end
    end
  end
end
