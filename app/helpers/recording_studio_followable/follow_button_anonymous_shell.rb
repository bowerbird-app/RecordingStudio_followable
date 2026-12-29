# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowButtonAnonymousShell
    private

    def anonymous_follow_shell?(viewer_fragment)
      return false if viewer_fragment

      PublishableShell.active?(self)
    end

    def render_anonymous_follow_shell(target, root:, follow:, following:)
      return if target.blank?

      # Per-call look and root cannot travel with the cached shell. Parse them
      # so a bad value still raises, then ignore them. Phase 2 uses config.
      ButtonAppearance.resolve(config: {}, follow: follow, following: following)
      warn_ignored_shell_options(root:, follow:, following:)
      appearance = PublishableShell.fragment_appearance
      wrap_follow_hydrate_slot(anonymous_follow_placeholder(target, appearance))
    end

    def warn_ignored_shell_options(root:, follow:, following:)
      return unless Rails.env.development? || Rails.env.test?
      return unless shell_options_ignored?(root:, follow:, following:)

      Rails.logger.warn(
        "follow_button ignored per-call follow:, following:, or root: on the Publishable anonymous shell. " \
        "Set config.viewer_fragment_appearance for the Phase 2 look. " \
        "The fragment uses config.current_root, then the recording parent."
      )
    end

    def shell_options_ignored?(root:, follow:, following:)
      return true if root.present?
      return false if follow.nil? && following.nil?

      called = ButtonAppearance.resolve(
        config: RecordingStudioFollowable.configuration.viewer_fragment_button,
        follow: follow,
        following: following
      )
      configured = PublishableShell.fragment_appearance
      called.follow != configured.follow || called.following != configured.following
    end

    def anonymous_follow_placeholder(target, appearance)
      return unless Visibility.see?(actor: nil, recording: target)
      return unless users_otp_start?

      render FollowButtonComponent.new(
        target: target, root: nil, following: false, follow_url: nil, unfollow_url: nil,
        appearance: appearance, embedded: false, shell: true,
        sign_in_url: follow_sign_in_url(target, embedded: false, appearance: appearance)
      )
    end

    def wrap_follow_hydrate_slot(placeholder)
      return placeholder unless respond_to?(:publishable_hydrate_slot)

      publishable_hydrate_slot(PublishableShell::SLOT_NAME) { placeholder }
    end
  end
end
