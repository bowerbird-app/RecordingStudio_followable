# Recording Studio Followable

`recording_studio_followable` lets a workspace follow an item that lives anywhere in Recording Studio. A Follow is a Recording Studio item stored under that workspace. It only points at the followed item. People with access to the workspace can add, change, or remove Follows. Accessible owns those grants. This gem does not add a second permission system.

A new Follow notifies members of the followed item's workspace by default. The notice stays generic, so it does not name who followed. Host code can also call `notify_followers` from Ruby when followers should hear about something. That method is not on the HTTP API or MCP.

## Install

Add the gem and a compatible Notifications pin:

```ruby
gem "recording_studio_followable", github: "bowerbird-app/RecordingStudio_followable"
gem "recording_studio_notifications", "~> 0.25", github: "bowerbird-app/RecordingStudio_notifications", tag: "v0.25.0"
```

Then:

```bash
bundle install
bin/rails generate recording_studio_followable:install
bin/rails generate recording_studio_followable:migrations
bin/rails generate recording_studio_notifications:migrations
bin/rails db:migrate
```

Requires Recording Studio 7.12 or newer (`>= 7.12.0, < 8.0`), Trashable 0.17 or newer, Accessible 0.44 or newer, and Notifications 0.25 or newer. Create a root with `RecordingStudio.create_root_recording!(recordable, actor:)`. `root_recording_for` only finds one. Set `config.authorize_write` and leave `allow_unauthorized_writes` unset.

## Host setup

1. Set `allowed_parent_types` to the root types that store follows (usually `Workspace`).
2. Add `RecordingStudioFollowable::Follow` to `RecordingStudio.configuration.recordable_types`.
3. On types people can follow:

```ruby
include RecordingStudio::Capabilities::Followable.to
```

4. On roots that store follows:

```ruby
include RecordingStudio::Capabilities::FollowParent.to
```

5. Let Accessible `:view` on the follow root create and trash Follows. Dummy `authorize_write` treats Follow creates as `:view`. Trashable on Follow also uses `:view`. The follow button for a signed-in person also needs `:edit` on that root. View access renders nothing.
6. Mount the engine (`generate recording_studio_followable:install` does this). Then render `follow_button(recording)` on a host page. The helper uses the current root and actor, and the button updates in place over Turbo. Without JavaScript it redirects back. The follows page is `GET` on the mount's `/follows`. It has two tabs, Following and Followers. Following is what the open workspace follows. Followers is who follows the recording from `config.followers_recording` (the open workspace by default). Set `config.followers_tab = false` to keep the page as Following only. Set `config.current_root` to the open workspace (dummy uses `current_root_recording`). `follow_target_url(recording)` is the path for a followed item. `config.followed_url` wins when it returns a path. Otherwise a publishable item uses its published path, and an unpublished one stays plain text. Anything else uses `polymorphic_path` on the recordable. The Following list loads that slice's targets in one query. Pass `already_following: true` to `follow_button` when the row is already a follow, so the button does not look it up again. `config.page_size` (default 25) is the slice for either tab. `FlatPack::PaginationInfinite` fetches the next slice as you scroll. See Button look to change the style, icon, or label. An empty list renders `FlatPack::EmptyState`. See Empty list and Followers tab.
7. Register a Notifications type with `scope: :root` before you call `notify_followers`. Pass `label_key:`, `description_key:`, `title_key:`, `body_key:`, and `trigger_key:` as full I18n keys. Do not resolve those keys at boot. `trigger_key` is the "Sent when..." sentence. Also pass `params:` (an array, possibly empty) and `sample_params:` covering every declared param. Dummy registers `:followed_update` with keys under `recording_studio_followable.notifications.followed_update` and `params: [:page]`.
8. Register the followed type and the root type with Recording Studio API so `follow`, `unfollow`, `followers`, and `follows` appear. Do not register `notify_followers`. This gem registers those capability actions in `recording_studio_followable.register_api` before Rails `:finisher_hook`, so they exist when `after_initialize` runs (including Recording Studio MCP catalog `validate!`).

## Open follows in a modal

`GET /follows` is still the full page. A host can also open that path in its own Flatpack modal. There is no helper and no configuration setting. The modal header uses the same Following and Followers registrations as the page. That needs Flatpack 0.5.23, which draws `register_page_nav` into the dialog header when the screen passes `page_nav: true`.

Flatpack requests `src` with the `Turbo-Frame` header `<id>-screen`. The follows page returns that frame and skips the page layout. The header links target that frame, so Following and Followers stay in the modal and the open tab keeps `aria-current="page"`. The dialog body is the list. The subtitle and the line under the heading stay on the full page. A row link targets the top frame, so the item opens on the full page. The next page URL keeps `modal=<id>` because infinite scroll fetches with `X-Requested-With` and no `Turbo-Frame` header. Those rows link out the same way.

```erb
<%= render FlatPack::Button::Component.new(
  text: "Following",
  type: "button",
  data: { modal_id: "follows-browser" }
) %>

<%= render FlatPack::Modal::Component.new(
  id: "follows-browser",
  title: "Following",
  navigable: true,
  src: follows_path
) %>
```

Use any modal id. The frame id is that id plus `-screen`.

## Admin

Recording Studio Admin is optional. This gem does not depend on it. When the host loads Admin `~> 2.20`, a `to_prepare` block registers a view-only Follows section, screen, and widgets. Nothing in that slice calls `notify_followers`, `ListFollowers`, or `ListFollows`.

On the admin root:

```ruby
recording_studio_admin_sections do
  section :follows
end
```

The hub shows follows added in the last 7 days, a daily chart for the last 30 days with four dates along the axis, the recordings the most workspaces are watching, and a link to the table. The table lists kept follows, newest first: workspace, followed type and label, and when it was created. Filters are a date range, followed type, and a workspace search. There is no remove action. Every definition uses `blast_radius :site`, so someone who can view the admin root sees follows from every workspace.

## Named MCP tools

Recording Studio MCP is optional. This gem does not depend on it. When the host loads MCP `~> 0.45.2` (0.45.x, below 0.46), `Api.register!` registers tools only for types that include Followable. The suffix is that type's public snake_case name from its API registration, the same name `RecordingStudioMcp::ToolName` builds.

| Tool | Action | Run it on |
| --- | --- | --- |
| `follow_<type>` | `follow` | That followable type. Pass `root_id` for the workspace that stores the follow. |
| `unfollow_<type>` | `unfollow` | That followable type. Pass `root_id` for the workspace that holds the follow. |
| `followers_<type>` | `followers` | That followable type. |

A Page with public name `Page` gets `follow_page`, `unfollow_page`, and `followers_page`. The Follow recordable gets no tools. FollowParent roots get no `follows_<type>` tool, because that action lists Follow records. Typeless `follow`, `unfollow`, `followers`, and `follows` are not registered.

Names come from `RecordingStudioMcp::ToolName`. A type and action already in `RecordingStudioMcp.configuration.tools` is skipped, whatever name it uses. Press Centers registers `follow_press_center`, `unfollow_press_center`, and `list_press_center_followers` for PressCenter. This gem does not add `followers_press_center` when that followers tool is already registered. Tool registration is appended to `to_prepare` from `register_api`, after other engines.

Include the names on the MCP server. Leave `capability_action` off that server when these named tools cover the follow actions. `notify_followers` stays off HTTP and MCP.

```ruby
RecordingStudioMcp.register_server(:public, api: :public) do
  include_tools(*RecordingStudioFollowable::McpCopy.tool_names)
end
```

`follow` and `unfollow` change data. The recording must already exist. `follow` also refuses a recording in the trash, a follow, and a recording you cannot see. Pass `root_id` as the workspace id from list or show. A missing or trashed workspace is rejected as not found. Calling `follow` again when that workspace already follows the recording returns the same follow. `unfollow` on a workspace that is not following returns `unfollowed: true`.

The OpenAPI 200 schema for `follow` is an object with `id`, `type`, `root_id`, `parent_id`, and `target_id`. `unfollow` is `oneOf` that object and `{ "unfollowed": true }`. `followers` and `follows` are arrays of the follow object. An empty list is `[]`. MCP docs read this schema for the output example.

## Per-type action copy

`override_openapi` sets the OpenAPI title and description for `follow`, `unfollow`, or `followers` on one recordable type. Optional `tag_suffix` is the docs-group label. That override replaces the shared HTTP title and description, and that type's named MCP tool uses the same title and description. MCP reads `tag_suffix` from the registered action's `openapi_for(type:, action:)` overlay. Without an override, the HTTP description and the MCP description differ. Summary and `root_id` stay the shared HTTP copy. `notify_followers` stays off HTTP and MCP.

Pass the recordable class name MCP sends as `recordable_type`. Title and description are required. An unknown action name raises `ArgumentError`.

```ruby
RecordingStudioFollowable::Api.override_openapi(
  type: "RecordingStudioPressCenters::PressCenter",
  action: :follow,
  title: "Follow press center",
  description: "Follow this press center from a workspace.",
  tag_suffix: "Follows"
)

RecordingStudioFollowable::Api.override_openapi(
  type: "RecordingStudioPressCenters::PressCenter",
  action: :unfollow,
  title: "Unfollow press center",
  description: "Stop following this press center from a workspace."
)

RecordingStudioFollowable::Api.override_openapi(
  type: "RecordingStudioPressCenters::PressCenter",
  action: :followers,
  title: "List press center followers",
  description: "List the follows that point at this press center."
)
```

## Follow API

```ruby
RecordingStudioFollowable.follow(target: page_recording, root: workspace_recording, actor: current_user)
RecordingStudioFollowable.unfollow(target: page_recording, root: workspace_recording, actor: current_user)
RecordingStudioFollowable.follows(root: workspace_recording, actor: current_user)
RecordingStudioFollowable.follows(root: workspace_recording, actor: current_user, limit: 25, cursor: next_cursor)
RecordingStudioFollowable.followers(recording: page_recording, actor: current_user)
RecordingStudioFollowable.followers(recording: page_recording, actor: current_user, limit: 25, cursor: next_cursor)
```

`target` and `root` can be a Recording Studio recording or the recordable it wraps. The Follow always sits under the root, like a list. Follow and unfollow are idempotent. One kept Follow exists per root and target.

A new Follow sends the `:new_follower` notification to people with a direct Accessible grant on the followed item's root. The actor who followed is left out. A Follow of an item in the same root sends nothing. Returning an existing Follow sends nothing. `config.notify_on_follow` defaults to `true`. Set it to `false` to skip the notice.

The default type is registered after boot unless the host already registered `:new_follower`. Title is `New follower`. Body is `Someone started following %{target}.` `%{target}` is the followed item's title or name, or `this` when both are blank. The URL is the mounted Followable followers page (`/follows?tab=followers` on the engine mount). Opening that URL runs the `followable.followers` gate when a host registered one. The notice does not include the follower's name or workspace.

Override the copy by registering `:new_follower` yourself with your own `title_key` and `body_key`. Keep the words generic. Do not put the follower in the title, body, or params.

```ruby
RecordingStudioFollowable.configure do |config|
  config.notify_on_follow = false
end
```

Without `limit` or `cursor`, `follows` and `followers` return the full relation, newest first (`created_at`, then `id`). Pass `limit`, or `cursor`, and the method returns a `FollowsPage` of that slice plus `next_cursor` for the next keyset page. A cursor with no limit uses `config.page_size`.

The actor needs Accessible `:view` on the follow root to create, list, or remove Follows. Listing a recording's followers also needs `:view` on that recording. Listing follows needs `:view` on the follow root.

A host can add one more check on that list, the Core gate `followable.followers` (`RecordingStudioFollowable::FollowersGate::NAME`). `ListFollowers` runs it after the view check. No registered check means the list is allowed, the same as before. A deny raises `RecordingStudioFollowable::GateDeniedError` and carries the host's `GateDecision`. That error is not `NotAuthorized`.

The Followers tab stays on the page, including when a check is registered. Opening it runs the gate. A full page redirects to `decision.redirect_to`, or returns 403 when that is blank. A modal request (`Turbo-Frame` ending in `-screen`) renders Core's deny panel inside that frame. Followable does not write the title, subtitle, or button. Put those on `details`. The API and MCP `followers` actions return 403 with `decision.reason`.

```ruby
RecordingStudio.register_gate("followable.followers", "members") do |actor:, recording:, **|
  next true if member?(actor, recording)

  RecordingStudio::GateDecision.deny(
    redirect_to: "/plans",
    reason: "Followers are for members",
    details: {
      title: "Members can see followers",
      subtitle: "Join to see who follows this.",
      button: "See plans"
    }
  )
end
```

`member?` is the host's rule. The words on the panel are the host's.

Following the item itself uses a seeable check. A kept Accessible `:view` grant counts. A public page also counts, with no grant, when Accessible's audience for `config.visibility_action` (default `:"recording_studio_followable.see"`) is `:public`. A private item the actor cannot see is refused. The HTTP follow action, and the API/MCP `follow` handler, use that check. `followers` and `follows` stay on `:view`. The API gem still only routes a member action to a recording inside the credential's accessible scope. The handler no longer adds a second `:view` grant check on the target. `unfollow` still needs `:view` on the follow root only.

`follow_button` for a signed-in person also needs `:edit` on the follow root. View access renders nothing, including when that workspace is already following. The target check is unchanged. The person does not need access to the target. A signed-out visitor still sees Follow when the target is publicly seeable. A forced follow or unfollow returns 403 when the host write policy denies the write, or when Trashable refuses the unfollow.

Followable does not depend on Recording Studio Publishable. When the host loads Publishable `~> 1.17` and a public `/published/*` request is the anonymous shell (`RecordingStudioPublishable::AnonymousShell.active?`), `follow_button` wraps `publishable_hydrate_slot("followable_button")`. That HTML is a signed-out Follow placeholder. It does not read the viewer's follow state. Followable registers the matching `followable_button` fragment, which checks that the actor can see the recording and then renders that actor's button. A signed-in actor who should see no button gets an empty string. Leave Publishable unloaded, or leave the anonymous shell off, and `follow_button` stays the Phase 1 HTML.

Publishable 1.17 hydrates with `GET /publishable_viewer/:uuid` and does not send the original `follow_button` call to the fragment. Phase 2 therefore ignores per-call `follow:`, `following:`, and `root:` on the anonymous shell. Invalid per-call values still raise. In development and test, Followable logs a warning when those per-call values differ from the configured Phase 2 look or when `root:` is present. Production stays quiet. The placeholder and the hydrated button both use `config.viewer_fragment_appearance`. Leave that unset and they use `config.button`. Featured In should set `config.viewer_fragment_appearance` to ghost for press centers.

The signed-out placeholder is the same Follow modal as Phase 1. The cached shell omits the authenticity token and the nonce script. The modal fetches a CSRF token from the sign-in page before it posts.

The fragment uses `config.current_root` when that returns a workspace. When it is nil, the fragment uses the published recording's `parent_recording`, the same fallback the press centers kit finder uses.

```ruby
RecordingStudioFollowable.configure do |config|
  config.viewer_fragment_appearance = {
    follow: { style: :ghost },
    following: { style: :ghost }
  }
end
```

## Button look

Follow uses FlatPack style `:default`, icon `plus-circle`, and the label Follow. Following uses style `:secondary`, icon `check-circle`, and the label Following. Unfollow stays `minus-circle`. The signed-out link uses that same Follow look. A Turbo Stream replace uses it too.

Set a global default, a per-call override, or both. Omit a key to keep that part of the default. A label you pass wins over the translation. Unknown keys raise `ArgumentError`.

```ruby
RecordingStudioFollowable.configure do |config|
  config.button = {
    follow: { style: :ghost, icon: "plus-circle", label: "Watch" },
    following: { style: :ghost, icon: "check-circle", label: "Watching" }
  }
end
```

```ruby
follow_button(recording, root: workspace, follow: { style: :primary }, following: { label: "Saved" })
```

Translations are `recording_studio_followable.follow_button.follow`, `.following`, and `.unfollow`.

To restore the 0.3.0 primary Follow button:

```ruby
config.button = { follow: { style: :primary } }
```

A per-call override is sent with the follow and unfollow request, so the Turbo Stream replace keeps it.

## Empty list

When the open workspace follows nothing, the Following page renders `FlatPack::EmptyState`. `follows_empty_state` renders that same panel on a host page. Both read the same copy.

`config.empty_state_title` defaults to "You haven't followed anything yet." `config.empty_state_description` is optional. Leave it unset and there is no second line. A blank title is rejected. A blank description clears the second line. `nil` for the title restores the default.

`config.empty_state_icon` defaults to `bookmark`, a Flatpack icon. Set another icon name, or `nil` or `false`, to change or hide it.

```ruby
RecordingStudioFollowable.configure do |config|
  config.empty_state_title = "You haven't followed any press centers yet."
  config.empty_state_description = "Open a press center and hit Follow."
  config.empty_state_icon = :bell
end
```

## Followers tab

`/follows?tab=followers` lists kept Follows whose target is `config.followers_recording`. The default is the open workspace from `config.current_root`. Rows are read only. The title is the following workspace's name. The link is that workspace's page when Rails can build it. Otherwise the row is plain text. The list sits in one card, in the first column of a two-column `FlatPack::Grid`, the same way Following does. The second column is empty. On a phone the grid is one column. An empty list uses `FlatPack::EmptyState`, `config.followers_empty_state_title` (default "Nobody is following yet."), and `config.empty_state_icon`. The empty panel is not inside the card.

Each row can lead with an avatar. `config.followed_avatar` is the Following list. `config.follower_avatar` is the Followers list. Each is a callable that receives the follow recording. Return an image URL, or a hash of `src`, `alt`, `name`, `initials`, and `icon`. A name with no image becomes initials. Return nil, `""`, or `{}` for no avatar. Leave the config unset and the row is text only. A raised error is treated as no avatar. The row renders `FlatPack::Avatar` at size `:sm`, circle shape, in `FlatPack::List::Item`'s `leading` slot.

```ruby
config.followed_avatar = ->(follow_recording) {
  { name: follow_recording.recordable.target_recording.recordable.title }
}
config.follower_avatar = ->(follow_recording) {
  recordable = follow_recording.root_recording.recordable
  recordable.try(:avatar_url).presence || { name: recordable.name }
}
```

A press center host points the tab at the press center and names each row from the workspace that follows it:

```ruby
RecordingStudioFollowable.configure do |config|
  config.followers_recording = ->(controller) { controller.current_press_center_recording }
  config.follower_label = ->(follow_recording) { follow_recording.root_recording.recordable.name }
  config.follower_url = ->(follow_recording) { workspace_path(follow_recording.root_recording.recordable) }
end
```

The heading and the line under it come from the default layout. `content_for :title` is the heading. `content_for :subtitle` is the line under it, drawn by `FlatPack::PageTitle`. Leave `config.title` unset and Following reads `follows.title` ("Follow") and Followers reads `follows.followers_title` ("Followers"). Set a string and both tabs use it. Set a callable that receives the controller when the tabs need different headings. `controller.params[:tab]` is `"followers"` on that tab. Leave `config.subtitle` unset and nothing renders. The locale default `follows.subtitle` is blank. A string or a callable sets the subtitle. `""` hides it. `nil` restores the default. Translate a heading by editing those locale keys, or by passing `I18n.t` from the callable.

```ruby
config.title = ->(controller) {
  controller.params[:tab].to_s == "followers" ? I18n.t("press.followers") : I18n.t("press.follow")
}
config.subtitle = ->(_controller) { I18n.t("press.follows_subtitle") }
```

Following and Followers are two `register_page_nav` links, role `:secondary`, in the default bucket. Core's layout draws that bucket in the top right. `flat_pack_page_nav` only draws the back button. The open link sets `aria-current="page"`. Flatpack does not give a registered link a `current:` flag, so the button has no selected paint. The heading shows which list is open. `config.followers_tab = false` registers nothing and leaves the back button only.

A line under the heading describes the open list. `config.following_description` defaults to "What you follow". `config.followers_description` defaults to "Who follows you". Both strings live in the gem locale. Set a string, or a callable that receives the controller, to replace one. Set `""` to hide that line. That line is separate from the subtitle.

```ruby
config.following_description = "Press centers you follow"
config.followers_description = ->(_controller) { I18n.t("press_centers.followers_description") }
```

`config.followers_tab = false` hides the switcher. `/follows` stays the Following list. The following line still shows unless `following_description` is blank.

## Signed-out follow

`follow_button` renders for a signed-out visitor when the target is publicly seeable and Users OTP start is routed. The button looks like Follow (`plus-circle`) and opens a modal. The email posts to Recording Studio Users. The code step is `RecordingStudioUser::OtpCodeForm`. This gem does not depend on Recording Studio Messages, and it does not collect the code itself.

Add the Users gem in the host app. It is not a dependency of this gemspec, so signed-in-only hosts can skip it. Users profiles include Attachable, so the host also needs that gem. This gemspec does not depend on either one. Signed-out Follow on Recording Studio 7 needs Users `v0.30.0`.

```ruby
gem "recording_studio_attachable", "~> 0.34", github: "bowerbird-app/RecordingStudio_attachable", tag: "v0.34.0"
gem "recording_studio_user", github: "bowerbird-app/RecordingStudio_users", tag: "v0.32.0"
```

Then:

```bash
bin/rails generate recording_studio_user:migrations
bin/rails db:migrate
```

```ruby
RecordingStudioUser.configure do |config|
  config.otp_enabled = true
  config.otp_registration_channels = %i[email]
  config.otp_login_channels = %i[email]
end

RecordingStudioNotifications.channels.register(:email, email_adapter)

Rails.application.config.to_prepare do
  RecordingStudioUser::Engine.apply_otp_setup!(User)
end

RecordingStudioAccessible.configuration.action_audiences[:"recording_studio_followable.see"] = {
  allowed: %i[public signed_in granted],
  default: :granted,
  granted_roles: %i[view],
  granted_override: true
}
```

Enable `:action_audiences` on types that can be public, and mark those recordings with audience `:public` for `config.visibility_action`. A page with no audience rule stays at the default, which is a `:view` grant.

Register `RecordingStudioUser::People`, `RecordingStudioUser::Profile`, and `RecordingStudioAttachable::Attachment` in `recordable_types`. OTP delivery needs a registered email channel. The code itself is stored on the Users challenge. The email adapter only has to deliver the notification.

Draw the Users inline OTP routes. `recording_studio_user_auth_for` draws the `/users/otp` routes when that helper owns sign-in. A host that already has `devise_for :users` adds those routes beside Devise, plus `POST /auth/otp/challenge` and `POST /auth/otp/resend`. The code box posts to the `/auth` paths. See `MIGRATION_NOTES.md`.

The modal keeps the visitor on the page. Users emails the code and renders the code box, including a terms checkbox when a new address still has pending Terms. The host sends that form as Users rendered it. Without `accept_terms=1`, verify does not sign the person in.

On `recording_studio_user:signed_in`, the page posts to `POST /follow_sign_in` with the fresh `csrf_token` from the event. The `return_to` query carries a signed `intent` (target, page, allowlisted parent, button look, 15 minutes). Finish reads that token again. It follows only when the person can view the workspace root and the target is seeable. A second post does not create a second Follow.

The follow is stored on `config.current_root` after sign-in. That is the workspace the person is signed into. A new account with no usable workspace does not get a Follow. Finish redirects to `GET /follow_sign_in/setup`, or to `config.account_setup_url` when that is set.

Inside a third-party iframe (`Sec-Fetch-Dest: iframe`) the button opens sign-in in a new tab (`target="_blank"`) so the code step can set a first-party cookie. After sign-in the new tab goes to an allowlisted parent URL (`config.allowed_return_origins`), otherwise the page they were on, otherwise the canonical followed URL. Same-host URLs are allowed. Other absolute URLs are not.

Routes, mounted with the engine:

- `GET /follow_sign_in` (email step, no sign-in required)
- `POST /follow_sign_in` (signed-in finish)
- `GET /follow_sign_in/setup`

The engine skips `authenticate_user!` on `GET /follow_sign_in` when the host defines it. Leave the filter on the finish post.

## notify_followers

Ruby only:

```ruby
RecordingStudioFollowable.notify_followers(
  page_recording,
  params: { kit: kit.name },
  url: published_kit_path,
  event_key: "kit-created-#{kit.id}",
  actor: current_user,
  deliver_later: true
)
```

For each kept Follow of that item, this gem calls `RecordingStudioNotifications.notify` with `recording` set to the Follow, `root_recording` set to the Follow's root, and `notifiable` set to that root's recordable. Pointing `recording` or `notifiable` at the followed item fails `RootResolver.consistent?` when the item lives in another workspace. Passing the Follow recording as `notifiable` also fails, because Notifications treats `notifiable` as a recordable and Follow is not a root. The followed item is only in `url:` and in metadata (`followed_recording_id`, `followed_recordable_type`). The inbox keys off the Follow root.

Recipients are actors with a **direct** Accessible grant on the Follow's root. Inherited grants are out of scope for v1.

The idempotency key is `followable/{follow_root_id}/{followed_recording_id}/{event_key}`. Notifications already unique that key per recipient. Two workspaces following the same item keep two inbox rows.

Title, body, and `params` must not be sensitive. Inbox visibility only checks access to the Follow's root. Someone with workspace access can read the rendered notice even if they cannot open the followed item. Title and body come from the registered type. `params` must match that type's `params` list and defaults to `{}`. `title:`, `body:`, `title_key:`, and `body_key:` raise `ArgumentError`. A missing or unknown param raises `ArgumentError`.

## Dummy host app

`test/dummy` signs in at `/users/sign_in` with `admin@admin.com` / `Password`.

Dummy screenshots from this version:

![Follow](docs/screenshots/follow-button.png)
![Following](docs/screenshots/following-button.png)
![Watching, ghost style on a page](docs/screenshots/follow-button-override.png)
![Following list](docs/screenshots/follows-list.png)
![Inbox notice](docs/screenshots/notification-inbox.png)

- Home: one title and `follow_button` for Getting Started, using the default look. Browse follows opens `/follows` in a navigable modal. See the full list still opens the page.
- A page show uses `follow: { style: :ghost, label: "Watch" }` and `following: { style: :ghost, label: "Watching" }`
- Following dropdown: Unfollow with `minus-circle`
- `/recording_studio_followable/follows`: core's default layout, with the history back button. The dummy sets the heading to "Pages you follow" on Following and "People who follow you" on Followers, with the subtitle "Newest first". Leave `config.title` and `config.subtitle` unset and the heading is "Follow" or "Followers" with no subtitle. Each row leads with an avatar of the item's number. Leave `followed_avatar` and `follower_avatar` unset and the rows are text only. Following and Followers sit in the top right of the nav. The back button stays on the left. The open link has `aria-current="page"` and no selected paint. A short line under the heading reads "What you follow" or "Who follows you". Below that, a `FlatPack::Grid` (`cols: 2`) puts the list in column one. Column two is empty. A phone shows one column. Each list is one `FlatPack::Card` (`padding: :none`, `border: :default`) around a divided `FlatPack::List`. Titles link. Following rows use `follow_button`. `PaginationInfinite` appends the next page into that list, still in column one. Followers is the same list without Unfollow. An empty list uses `FlatPack::EmptyState` outside the card, in the same column
- `/notifications`: inbox from Recording Studio Notifications

Alice (`alice@example.com`), Bob, and Charlie share Client Workspace. Getting Started lives in Studio Workspace.

## Version

The gem version is `0.21.0`.
