# frozen_string_literal: true

module RecordingStudioFollowable
  # Optional Recording Studio Admin screens. Loaded only when that gem is present.
  module Admin
    SECTION_KEY = "follows"
    SCREEN_KEY = "follows_table"
    RECENT_WIDGET_KEY = "widgets.follows.recent"
    MOST_FOLLOWED_WIDGET_KEY = "widgets.follows.most_followed"

    module_function

    def register!
      return unless defined?(::RecordingStudioAdmin)

      load_definitions
      RecordingStudioAdmin.register_widget(RecentFollowsWidget)
      RecordingStudioAdmin.register_widget(MostFollowedWidget)
      RecordingStudioAdmin.register_screen(FollowsScreen)
      RecordingStudioAdmin.register_section(FollowsSection)
    end

    def load_definitions
      %w[labels workspace_search catalog follows_widgets follows_screen follows_section].each do |name|
        require_relative "admin/#{name}"
      end
    end
  end
end
