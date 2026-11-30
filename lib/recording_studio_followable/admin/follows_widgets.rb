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

    MostFollowedWidget = RecordingStudioAdmin::Widget.new(MOST_FOLLOWED_WIDGET_KEY, blast_radius: :site) do
      type :list
      title "Most followed"
      info "Recordings the most workspaces are watching."
      items { |_context| Catalog.most_followed_items }
    end
  end
end
