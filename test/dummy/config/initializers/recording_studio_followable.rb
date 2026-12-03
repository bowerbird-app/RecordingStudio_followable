# frozen_string_literal: true

RecordingStudioFollowable.configure do |config|
  config.allowed_parent_types = [ "Workspace" ]
  config.current_root = lambda do |context|
    context.current_root_recording if context.respond_to?(:current_root_recording)
  end
  # Page heading. Unset title uses the gem locale ("Follow" / "Followers"). Unset subtitle stays blank.
  config.title = lambda do |controller|
    controller.params[:tab].to_s == "followers" ? "People who follow you" : "Pages you follow"
  end
  config.subtitle = "Newest first"
  # Avatar in front of each row. Unset means no avatar.
  row_avatar = lambda do |label|
    next if label.blank?

    number = label[/\d+\z/]
    words = label.split(/\s+/)
    mark = number || (words.length > 1 ? "#{words[0][0]}#{words[1][0]}" : words[0][0, 2])
    { name: label, initials: mark }
  end
  config.followed_avatar = lambda do |follow_recording|
    recordable = follow_recording.recordable&.target_recording&.recordable
    title = recordable.title if recordable.respond_to?(:title)
    title = recordable.name if title.blank? && recordable.respond_to?(:name)
    row_avatar.call(title)
  end
  config.follower_avatar = lambda do |follow_recording|
    recordable = follow_recording.root_recording&.recordable
    name = recordable.name if recordable.respond_to?(:name)
    row_avatar.call(name)
  end
end
