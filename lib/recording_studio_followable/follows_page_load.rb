# frozen_string_literal: true

module RecordingStudioFollowable
  class FollowsPageLoad
    def self.tab_name(requested, enabled:)
      return "following" unless enabled
      return "followers" if requested.to_s == "followers"

      "following"
    end

    def self.call(controller:, root:, actor:, tab:, cursor:)
      new(controller: controller, root: root, actor: actor, tab: tab, cursor: cursor).call
    end

    def initialize(controller:, root:, actor:, tab:, cursor:)
      @controller = controller
      @root = root
      @actor = actor
      @tab = tab
      @cursor = cursor
    end

    def call
      page = followers? ? follower_list : following_list
      [page.records, page.next_cursor]
    end

    private

    def followers?
      @tab == "followers"
    end

    def follower_list
      RecordingStudioFollowable.followers(
        recording: RecordingStudioFollowable.configuration.resolve_followers_recording(@controller),
        actor: @actor,
        limit: page_size,
        cursor: @cursor
      )
    end

    def following_list
      RecordingStudioFollowable.follows(root: @root, actor: @actor, limit: page_size, cursor: @cursor)
    end

    def page_size
      RecordingStudioFollowable.configuration.page_size
    end
  end
end
