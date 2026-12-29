# frozen_string_literal: true

module RecordingStudioFollowable
  # Optional Publishable Phase 2 wiring. Followable does not depend on
  # Publishable; hosts that load recording_studio_publishable 1.17 get the
  # anonymous-shell slot and the matching viewer fragment.
  module PublishableShell
    SLOT_NAME = "followable_button"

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

    def fragment_html(controller:, recording:, actor:)
      return unless Visibility.see?(actor: actor, recording: recording)

      view = fragment_view(controller)
      return if view.blank? || !view.respond_to?(:follow_button)

      render_fragment_button(view, recording, actor)
    end

    def render_fragment_button(view, recording, actor)
      appearance = fragment_appearance
      view.follow_button(
        recording,
        root: fragment_root(view, recording),
        actor: actor,
        follow: face_settings(appearance.follow),
        following: face_settings(appearance.following),
        viewer_fragment: true
      )
    end

    def fragment_root(view, recording)
      current = RecordingStudioFollowable.configuration.resolve_current_root(view)
      return current if current.present?

      target = RecordingIdentity.recording_for(recording)
      target.parent_recording if target.respond_to?(:parent_recording)
    end

    def fragment_appearance
      ButtonAppearance.resolve(config: RecordingStudioFollowable.configuration.viewer_fragment_button)
    end

    def face_settings(face)
      { style: face.style, icon: face.icon, label: face.label }
    end
  end
end
