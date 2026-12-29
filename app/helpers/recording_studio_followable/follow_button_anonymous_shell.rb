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

      # Per-call look and root cannot travel with the cached shell. Parse them
      # so a bad value still raises, then ignore them. Phase 2 uses config.
      ButtonAppearance.resolve(config: {}, follow: follow, following: following)
      appearance = PublishableShell.fragment_appearance
      wrap_follow_hydrate_slot(anonymous_follow_placeholder(target, appearance))
    end

    def anonymous_follow_placeholder(target, appearance)
      return unless Visibility.see?(actor: nil, recording: target)
      return unless users_otp_start?

      render FollowButtonComponent.new(
        target: target, root: nil, following: false, follow_url: nil, unfollow_url: nil,
        appearance: appearance, embedded: true,
        sign_in_url: follow_sign_in_url(target, embedded: true, appearance: appearance)
      )
    end

    def wrap_follow_hydrate_slot(placeholder)
      return placeholder unless respond_to?(:publishable_hydrate_slot)

      publishable_hydrate_slot(PublishableShell::SLOT_NAME) { placeholder }
    end
  end
end
