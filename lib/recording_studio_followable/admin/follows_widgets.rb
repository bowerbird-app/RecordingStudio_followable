# frozen_string_literal: true

return unless defined?(RecordingStudioAdmin)

module RecordingStudioFollowable
  module Admin
    RecentFollowsWidget = RecordingStudioAdmin::Widget.new(RECENT_WIDGET_KEY, blast_radius: :site) do
      type :number
      title "New follows"
      info "Added in the last 7 days."
      hide_change
      hide_period
      value { |_context| Catalog.added_recently.count }
      link_to { |context| "#{context.admin_screen_path(SCREEN_KEY)}?#{Catalog.recent_table_query}" }
      link_label "Open the table"
    end

    LatestFollowsWidget = RecordingStudioAdmin::Widget.new(LATEST_FOLLOWS_WIDGET_KEY, blast_radius: :site) do
      type :list
      title "Recent follows"
      info "The latest kept follows."
      hide_change
      hide_period
      items { |context| Timeline.latest_items(context.admin_screen_path(SCREEN_KEY)) }
      link_to { |context| context.admin_screen_path(SCREEN_KEY) }
      link_label "Open the table"
    end

    FollowsOverTimeWidget = RecordingStudioAdmin::Widget.new(OVER_TIME_WIDGET_KEY, blast_radius: :site) do
      type :chart
      title "Follows over time"
      info "Kept follows each day for the last 30 days."
      hide_metric
      hide_change
      hide_period
      chart_type :area
      series { |_context| [{ name: "Follows", data: Timeline.daily_series }] }
      link_to { |context| "#{context.admin_screen_path(SCREEN_KEY)}?#{Timeline.chart_table_query}" }
      link_label "Open the table"
    end

    MostFollowedWidget = RecordingStudioAdmin::Widget.new(MOST_FOLLOWED_WIDGET_KEY, blast_radius: :site) do
      type :list
      title "Most followed"
      info "Recordings the most workspaces are watching."
      items { |_context| Catalog.most_followed_items }
    end
  end
end
