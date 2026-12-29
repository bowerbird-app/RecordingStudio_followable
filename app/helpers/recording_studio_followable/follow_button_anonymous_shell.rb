# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowButtonAnonymousShell
    private

    def anonymous_follow_shell?(viewer_fragment)
      return false if viewer_fragment

      PublishableShell.active?(self)
    end

    def render_anonymous_follow_shell(target, follow:, following:)
      return if target.blank?

      appearance = ButtonAppearance.resolve(
        config: RecordingStudioFollowable.configuration.button, follow: follow, following: following
      )
      wrap_follow_hydrate_slot(anonymous_follow_placeholder(target, appearance))
    end

    def anonymous_follow_placeholder(target, appearance)
      return unless Visibility.see?(actor: nil, recording: target)

      render_sign_in_follow_button(target, appearance)
    end

    def wrap_follow_hydrate_slot(placeholder)
      return placeholder unless respond_to?(:publishable_hydrate_slot)

      publishable_hydrate_slot(PublishableShell::SLOT_NAME) { placeholder }
    end
  end
end
