# frozen_string_literal: true

return unless defined?(RecordingStudioAdmin)

module RecordingStudioFollowable
  module Admin
    class FollowsScreen < RecordingStudioAdmin::Screen
      key SCREEN_KEY
      icon :eye
      blast_radius :site
      title "All follows"
      subtitle "Newest first."

      query { |_context| Catalog.kept_follows }

      filter :date_range, field: :created_at, label: "Date range"
      filter :followed_type,
             label: "Followed type",
             options: -> { Catalog.followed_type_choices },
             apply: ->(relation, value, _context) { Catalog.with_followed_type(relation, value) }
      filter :workspace,
             label: "Workspace",
             apply: ->(relation, value, _context) { Catalog.matching_workspace(relation, value) }

      table do
        title "Follows"
        column :workspace,
               title: "Workspace",
               sortable: false,
               value: ->(row, _context) { Catalog.workspace_label(row) }
        column :followed,
               title: "Followed",
               sortable: false,
               value: ->(row, _context) { Catalog.followed_label_for(row) }
        column :created_at, title: "Created at"

        default_sort :created_at, direction: :desc
        paginate per_page: 25
      end
    end
  end
end
