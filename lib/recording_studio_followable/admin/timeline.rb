# frozen_string_literal: true

module RecordingStudioFollowable
  module Admin
    # Daily counts for the follows-over-time chart.
    module Timeline
      CHART_DAYS = 30
      VISIBLE_DATES = 4

      module_function

      def axis_options
        { xaxis: date_axis }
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

      def chart_relation
        bounds = chart_bounds
        Catalog.kept_follows.unscope(:order).where(created_at: bounds.begin..).where(created_at: ..bounds.end)
      end

      def chart_bounds
        start_on = (Date.current - (CHART_DAYS - 1)).beginning_of_day
        start_on..Date.current.end_of_day
      end

      def spaced_date_labels(points)
        labels = points.map { |point| point.fetch(:x).to_s }
        return labels if labels.size <= VISIBLE_DATES

        chosen = visible_date_indexes(labels.size)
        labels.each_index.map { |index| chosen.include?(index) ? labels.fetch(index) : "" }
      end

      def visible_date_indexes(size)
        last = size - 1
        gaps = VISIBLE_DATES - 1
        (0..gaps).map { |step| (last * step / gaps.to_f).round }.uniq
      end

      def date_axis
        {
          tickAmount: nil,
          overwriteCategories: spaced_date_labels(daily_series),
          labels: date_label_style
        }
      end

      def date_label_style
        { hideOverlappingLabels: false, rotate: 0 }
      end
    end
  end
end
