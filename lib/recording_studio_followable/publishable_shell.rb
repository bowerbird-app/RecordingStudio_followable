# frozen_string_literal: true

module RecordingStudioFollowable
  # Optional Publishable Phase 2 wiring. Followable does not depend on
  # Publishable; hosts that load recording_studio_publishable 1.17 get the
  # anonymous-shell slot and the matching viewer fragment.
  module PublishableShell
    SLOT_NAME = "followable_button"
    CALLS_MUTEX = Mutex.new

    module_function

    def register!
      return unless defined?(::RecordingStudioPublishable)
      return unless ::RecordingStudioPublishable.respond_to?(:register_viewer_fragment)

      ::RecordingStudioPublishable.register_viewer_fragment(SLOT_NAME) do |controller:, recording:, actor:|
        render_fragment(controller: controller, recording: recording, actor: actor)
      end
    end

    def active?(view)
      return false unless defined?(::RecordingStudioPublishable::AnonymousShell)
      return false unless view.respond_to?(:request)

      request = view.request
      return false if request.blank?

      ::RecordingStudioPublishable::AnonymousShell.active?(request)
    end

    def remember_call(target, root:, follow:, following:)
      return if target.blank?

      payload = {
        "root_id" => root_id_for(root),
        "follow" => parsed_face(:follow, follow),
        "following" => parsed_face(:following, following)
      }
      CALLS_MUTEX.synchronize { calls[target.id] = payload }
      Rails.cache.write(cache_key(target), payload)
      payload
    end

    def slot_data(target, root:, follow:, following:)
      payload = remember_call(target, root:, follow:, following:)
      data = {}
      %w[follow following].each do |state|
        face = payload[state]
        next if face.blank?

        face.each { |key, value| data[:"followable_#{state}_#{key}"] = value }
      end
      data
    end

    def render_fragment(controller:, recording:, actor:)
      return if actor.blank? || recording.blank?

      html = fragment_html(controller:, recording:, actor:)
      html.presence || ""
    end

    def fragment_view(controller)
      return controller if controller.respond_to?(:follow_button)
      return controller.view_context if controller.respond_to?(:view_context)

      controller
    end

    def clear_calls!
      CALLS_MUTEX.synchronize { calls.clear }
    end

    def fragment_html(controller:, recording:, actor:)
      return unless Visibility.see?(actor: actor, recording: recording)

      view = fragment_view(controller)
      return if view.blank? || !view.respond_to?(:follow_button)

      render_stored_button(view, recording, actor)
    end

    def render_stored_button(view, recording, actor)
      call = recalled_call(recording)
      view.follow_button(
        recording,
        root: remembered_root(call),
        actor: actor,
        follow: call["follow"],
        following: call["following"],
        viewer_fragment: true
      )
    end

    def recalled_call(recording)
      cached = Rails.cache.read(cache_key(recording))
      return stringify_call(cached) if cached.present?

      CALLS_MUTEX.synchronize { calls[recording.id] } || {}
    end

    def remembered_root(call)
      root_id = call["root_id"]
      return if root_id.blank?

      RecordingStudio::Recording.kept.find_by(id: root_id)
    end

    def parsed_face(state, settings)
      return if settings.nil?

      ButtonAppearance.parse(state => settings).fetch(state).transform_values(&:to_s)
    end

    def root_id_for(root)
      return if root.blank?

      RecordingIdentity.follow_root_for(root).id
    end

    def stringify_call(payload)
      payload.to_h.transform_keys(&:to_s)
    end

    def cache_key(recording)
      "recording_studio_followable/followable_button/#{recording.id}"
    end

    def calls
      @calls ||= {}
    end
  end
end
