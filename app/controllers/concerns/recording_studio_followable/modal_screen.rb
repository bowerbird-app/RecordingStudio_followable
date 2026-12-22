# frozen_string_literal: true

module RecordingStudioFollowable
  module ModalScreen
    extend ActiveSupport::Concern

    included do
      helper_method :modal_screen_id, :modal_screen?
    end

    def recording_studio_resolved_layout
      return false if modal_screen?

      super
    end

    def modal_screen_id
      framed_modal_id.presence || modal_query_id
    end

    def modal_screen?
      modal_screen_id.present?
    end

    private

    def framed_modal_id
      frame = request.headers["Turbo-Frame"].to_s
      return if frame.blank?

      suffix = FlatPack::Modal::Component.screen_frame_id("")
      return unless frame.end_with?(suffix)

      id = frame.delete_suffix(suffix)
      return if id.blank?
      return unless FlatPack::Modal::Component.screen_frame_id(id) == frame

      id
    end

    def modal_query_id
      value = params[:modal]
      return unless value.is_a?(String)

      value.presence
    end
  end
end
