# frozen_string_literal: true

return unless defined?(RecordingStudioAdmin)

module RecordingStudioFollowable
  module Admin
    class FollowsSection < RecordingStudioAdmin::Section
      key SECTION_KEY
      icon :eye
      blast_radius :site
      title "Follows"
      subtitle "Who is watching what."

      link :follows_table,
           text: "All follows",
           url: ->(context) { context.admin_screen_path(SCREEN_KEY) }

      widget RECENT_WIDGET_KEY
      widget LATEST_FOLLOWS_WIDGET_KEY
      widget OVER_TIME_WIDGET_KEY
      widget MOST_FOLLOWED_WIDGET_KEY
    end
  end
end
