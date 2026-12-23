# frozen_string_literal: true

module RecordingStudioFollowable
  module FollowButtonLookup
    private

    def editable_follow_root?(actor, root)
      return false if root.blank?

      cache = (@editable_follow_roots ||= {})
      key = [actor.class.name, actor&.id, root.id]
      return cache[key] if cache.key?(key)

      cache[key] = Authorization.view?(actor: actor, recording: root) &&
                   Authorization.edit?(actor: actor, recording: root)
    end

    def root_is_following?(root, target)
      return @already_following_target unless @already_following_target.nil?
      return false if root.blank? || target.blank?

      following_target?(root, target)
    end
  end

  module FollowButtonHelper
    include FollowButtonSignIn
    include FollowButtonLookup

    # already_following skips the per-row follow lookup. Nil looks it up.
    # True or false is the caller's answer for this root and target.
    def follow_button( # rubocop:disable Metrics/ParameterLists
      recording, root: nil, actor: nil, follow: nil, following: nil, already_following: nil
    )
      @already_following_target = already_following
      target = RecordingStudioFollowable::RecordingIdentity.recording_for(recording)
      follow_root = resolve_follow_button_root(root)
      follow_actor = resolve_follow_button_actor(actor)
      return unless show_follow_button?(follow_actor, follow_root, target)

      render_visible_follow_button(target, follow_root, follow_actor, follow: follow, following: following)
    ensure
      @already_following_target = nil
    end

    def follow_target_url(recording)
      FollowedUrl.resolve(self, recording)
    end

    def follow_target_title(follow_recording, target: nil)
      target ||= follow_recording.recordable&.target_recording
      recordable = target&.recordable
      return "Unknown page" if recordable.blank?
      return recordable.title if recordable.respond_to?(:title)
      return recordable.name if recordable.respond_to?(:name)

      "Item"
    end

    # Following rows are as tall as this md button. Hide a matching button on
    # follower rows so a centered auto-height modal does not resize on tab switch.
    def follower_row_sizer
      face = ButtonAppearance.resolve(config: RecordingStudioFollowable.configuration.button).following
      button = render(FlatPack::Button::Component.new(
                        text: face.label, style: face.style, size: :md, icon: face.icon,
                        type: "button", disabled: true, tabindex: -1
                      ))
      tag.span(button, aria: { hidden: true }, data: { follower_row_sizer: true },
                       style: "visibility: hidden; pointer-events: none;")
    end

    private

    def render_visible_follow_button(target, follow_root, follow_actor, follow:, following:)
      appearance = ButtonAppearance.resolve(
        config: RecordingStudioFollowable.configuration.button, follow: follow, following: following
      )
      return render_sign_in_follow_button(target, appearance) if follow_actor.blank?

      render_follow_button(target, follow_root, appearance)
    end

    def render_follow_button(target, follow_root, appearance)
      follows_url = follow_button_follows_path
      render FollowButtonComponent.new(
        target: target,
        root: follow_root,
        following: root_is_following?(follow_root, target),
        follow_url: follows_url,
        unfollow_url: follows_url,
        appearance: appearance
      )
    end

    def render_sign_in_follow_button(target, appearance)
      return unless users_otp_start?

      embedded = follow_request_embedded?
      render FollowButtonComponent.new(
        target: target, root: nil, following: false, follow_url: nil, unfollow_url: nil,
        appearance: appearance, embedded: embedded,
        sign_in_url: follow_sign_in_url(target, embedded: embedded, appearance: appearance)
      )
    end

    def users_otp_start?
      return false unless defined?(RecordingStudioUser) && RecordingStudioUser.config.otp_enabled?
      return false unless respond_to?(:main_app)

      main_app.respond_to?(:recording_studio_user_otp_start_path)
    rescue StandardError
      false
    end

    def show_follow_button?(actor, root, target)
      return false if target.blank?

      if actor.present?
        return false unless editable_follow_root?(actor, root)
        return true if root_is_following?(root, target)

        Visibility.see?(actor: actor, recording: target)
      else
        Visibility.see?(actor: nil, recording: target)
      end
    end

    def following_target?(root, target)
      RecordingStudioFollowable::FollowQuery.active_for(root: root, target: target).present?
    end

    def resolve_follow_button_root(root)
      return RecordingStudioFollowable::RecordingIdentity.follow_root_for(root) if root.present?

      RecordingStudioFollowable.configuration.resolve_current_root(self)
    end

    def follow_button_follows_path
      if respond_to?(:recording_studio_followable)
        recording_studio_followable.follows_path
      else
        follows_path
      end
    end

    def resolve_follow_button_actor(actor)
      return actor if actor.present?
      return current_user if respond_to?(:current_user, true) && current_user.present?
      return unless RecordingStudio.configuration.respond_to?(:actor)

      RecordingStudio.configuration.actor&.call
    end
  end
end
