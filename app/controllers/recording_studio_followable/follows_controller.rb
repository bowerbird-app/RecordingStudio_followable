# frozen_string_literal: true

module RecordingStudioFollowable
  class FollowsController < ApplicationController
    include ModalScreen

    def index
      @follow_root = configured_root
      raise RecordingStudioFollowable::NotAuthorized if @follow_root.blank? || !view_on_root?(@follow_root)

      load_follows_page
      render_xhr_rows if request.xhr?
    rescue RecordingStudioFollowable::GateDeniedError => e
      recording_studio_deny(e.decision.redirect_to, decision: e.decision)
    rescue RecordingStudioFollowable::NotAuthorized, RecordingStudioFollowable::InvalidFollow,
           ActiveRecord::RecordNotFound
      respond_unauthorized
    end

    def create
      mutate_follow(:follow)
    end

    def destroy
      mutate_follow(:unfollow)
    end

    private

    def load_follows_page
      config = RecordingStudioFollowable.configuration
      @tab = FollowsPageLoad.tab_name(params[:tab], enabled: config.followers_tab)
      @follows, @next_cursor = FollowsPageLoad.call(
        controller: self, root: @follow_root, actor: follow_actor, tab: @tab, cursor: params[:cursor]
      )
    end

    def render_xhr_rows
      partial = @tab == "followers" ? "follower_rows" : "rows"
      render partial: partial, locals: { follows: @follows, next_cursor: @next_cursor }, layout: false
    end

    def mutate_follow(action)
      @button_overrides = button_overrides
      apply_follow_change(action)
      respond_after_change
    rescue RecordingStudioFollowable::NotAuthorized, ActiveRecord::RecordNotFound,
           RecordingStudio::AuthorizationError
      respond_unauthorized
    end

    def apply_follow_change(action)
      RecordingStudioFollowable.public_send(
        action,
        target: target_recording,
        root: follow_root,
        actor: follow_actor
      )
    rescue ArgumentError => e
      raise e unless e.message.start_with?("Not authorized to ")

      raise RecordingStudioFollowable::NotAuthorized, e.message
    end

    def respond_after_change
      respond_to do |format|
        format.turbo_stream { render :button }
        format.html { redirect_back_or_to after_change_fallback }
      end
    end

    def respond_unauthorized
      respond_to do |format|
        format.turbo_stream { head :forbidden }
        format.html do
          redirect_back_or_to after_change_fallback, alert: I18n.t("recording_studio_followable.follows.unauthorized")
        end
      end
    end

    def target_recording
      @target_recording ||= RecordingStudio::Recording.kept.find(params.require(:target_id))
    end

    def follow_root
      @follow_root ||= resolve_follow_root
      raise ActiveRecord::RecordNotFound, "a follow root is required" if @follow_root.blank?

      @follow_root
    end

    def resolve_follow_root
      root_id = params.permit(:root_id).fetch(:root_id, nil)
      if root_id.present?
        RecordingStudio::Recording.kept.find(root_id)
      else
        configured_root
      end
    end

    def configured_root
      RecordingStudioFollowable.configuration.resolve_current_root(self)
    end

    def view_on_root?(root)
      RecordingStudioAccessible.authorized?(actor: follow_actor, recording: root, role: :view)
    end

    def follow_actor
      actor = current_user if respond_to?(:current_user, true)
      actor ||= RecordingStudio.configuration.actor&.call
      raise RecordingStudioFollowable::NotAuthorized, "an actor is required" if actor.blank?

      actor
    end

    def after_change_fallback
      main_app.respond_to?(:root_path) ? main_app.root_path : "/"
    end

    def button_overrides
      permitted = params.permit(ButtonAppearance::PARAM_KEY => ButtonAppearance.permit_shape)
      ButtonAppearance.parse(permitted.to_h[ButtonAppearance::PARAM_KEY.to_s])
    end
  end
end
