# frozen_string_literal: true

module RecordingStudioFollowable
  # Path for a followed item. A host `followed_url` wins. A publishable item
  # uses its published path, and stays unlinked when that path is blank.
  # Other items use polymorphic_path.
  class FollowedUrl
    def self.resolve(view, recording)
      new(view, recording).path
    end

    def initialize(view, recording)
      @view = view
      @target = RecordingIdentity.recording_for(recording)
    end

    def path
      custom = host_path
      return custom if custom.present?

      default_path
    end

    private

    attr_reader :view, :target

    def host_path
      custom = RecordingStudioFollowable.configuration.followed_url
      custom.call(target) if custom.respond_to?(:call)
    end

    def default_path
      recordable = target&.recordable
      return if recordable.blank?
      return target.publishable_public_path.presence if publishable?(recordable)

      view_path(recordable)
    end

    # Duck-typed so this gem does not depend on recording_studio_publishable.
    # A blank public path stays unlinked. Do not fall through to the editable
    # polymorphic path: a follower in another workspace cannot open that URL.
    def publishable?(recordable)
      recordable.respond_to?(:published_url) && target.respond_to?(:publishable_public_path)
    end

    def view_path(recordable)
      if view.respond_to?(:main_app)
        view.main_app.polymorphic_path(recordable)
      else
        view.polymorphic_path(recordable)
      end
    rescue ArgumentError, NoMethodError, ActionController::UrlGenerationError
      nil
    end
  end
end
