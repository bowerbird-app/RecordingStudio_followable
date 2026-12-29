# frozen_string_literal: true

module RecordingStudioFollowable
  module ButtonConfiguration
    def button=(value)
      @button = parsed_button_settings(value)
    end

    def viewer_fragment_appearance=(value)
      @viewer_fragment_appearance = parsed_button_settings(value)
    end

    def viewer_fragment_button
      viewer_fragment_appearance.presence || button
    end

    private

    def parsed_button_settings(value)
      parsed = ButtonAppearance.parse(value)
      parsed.each_value(&:freeze)
      parsed.freeze
    end
  end
end
