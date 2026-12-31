# Development notes

## Host upgrade to 0.22.0

No Followable migration. No runtime change. Bump to `0.22.0`.

Development and test Gemfiles pin the current Recording Studio git tags, including FlatPack `v0.5.42`, Recording Studio `v7.17.0`, Admin `v2.35.0`, MCP `v0.58.0`, Users `v0.59.0`, and Orderable `v0.13.0`. Followable gemspec floors stay the same.

## Host upgrade to 0.21.0

No Followable migration. No runtime change. Bump to `0.21.0`.

Development and test Gemfiles pin Recording Studio Cache `~> 0.10` at tag `v0.10.0` and Publishable `~> 1.18` at tag `v1.18.0`. Followable still does not depend on Cache or Publishable.

## Host upgrade to 0.20.0

No Followable migration. Bump to `0.20.0`.

Followable still does not depend on Recording Studio Publishable. When the host loads Publishable `~> 1.17` and turns on `edge_cache_signed_in_shell`, `follow_button` on that anonymous shell wraps `publishable_hydrate_slot("followable_button")`. The cached HTML shows a signed-out Follow placeholder. It does not include Following or Unfollow for the signed-in viewer.

Followable registers the `followable_button` fragment. Publishable 1.17 hydrates with `GET /publishable_viewer/:uuid` and does not send the original helper call to the provider. On the anonymous shell, `follow_button` ignores per-call `follow:`, `following:`, and `root:`. Invalid per-call values still raise `ArgumentError`. Development and test log a warning when those values are ignored. Production does not. The placeholder and the hydrated button both use `config.viewer_fragment_appearance`, parsed through the same button rules as `config.button`. Leave that unset and they use `config.button`. Unknown keys or styles raise when the config is set. Featured In should set `config.viewer_fragment_appearance` to ghost for press centers.

The signed-out placeholder is the Phase 1 Follow modal. The cached HTML leaves out the authenticity token and the nonce script. The modal fetches CSRF from the sign-in page before it posts.

The fragment uses `config.current_root` when that returns a workspace. When the current root is nil, the fragment uses the published recording's `parent_recording`, matching the press centers kit finder. Hosts and press gems that want a ghost button on Phase 2 set `config.viewer_fragment_appearance`.

A signed-in actor who should see no button gets `""`, so the signed-out placeholder is replaced. The fragment returns `nil` only when the actor or recording is blank. Hosts that leave the anonymous shell off keep the previous `follow_button` HTML.

Publishable 1.17 requires Recording Studio Cache `~> 0.9`. Development Gemfiles pin Cache `v0.9.0`.

## Host upgrade to 0.19.0

No Followable migration. Bump to `0.19.0`.

A new Follow sends `:new_follower` to direct members of the followed item's root. Title is `New follower`. Body is `Someone started following %{target}.` The URL is the mounted followers page. Copy does not name the follower.

`config.notify_on_follow` defaults to `true`. Set it to `false` to skip that notice. Register `:new_follower` yourself to replace the default title and body. Keep that copy generic.

## Host upgrade to 0.18.0

No Followable migration. No new Followable setting. Bump to `0.18.0`.

Recording Studio must be `>= 7.12.0`. `recording_studio_deny` landed in 7.12.0. Development Gemfiles pin tag `v7.12.0`.

`ListFollowers` checks the Core gate `followable.followers` after Accessible `:view`. No registered check allows the list. A deny raises `RecordingStudioFollowable::GateDeniedError` with the host `GateDecision`. The follows page passes that decision to `recording_studio_deny`. The Followers tab stays on the page. API and MCP `followers` return 403 with `decision.reason`.

Followable does not write the panel. The host sets `redirect_to`, `reason`, and `details` (`title`, `subtitle`, `button`).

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

## Host upgrade to 0.17.0

No Followable migration. No new setting. Bump to `0.17.0`. Opening `/follows` in a modal needs Flatpack 0.5.23. Development Gemfiles pin `~> 0.5` at tag `v0.5.23`.

`GET /follows` still uses the core layout, the page nav, and the two-column grid. A host can also open that path in a Flatpack modal it owns. Render `FlatPack::Modal` with `navigable: true` and `src:` set to the follows path, and a trigger with `data-modal-id`. Flatpack sends `Turbo-Frame: <id>-screen`. The response is that frame. The same `register_page_nav` links are drawn in the dialog header (`page_nav: true`). Those links target the screen frame, and the open tab sets `aria-current="page"`. The dialog body is the list. The subtitle and the description line stay on the full page. A row link opens the item on the full page. Infinite scroll adds `modal=<id>` to the next page URL so later rows do the same.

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

## Host upgrade to 0.16.3

No Followable migration. No new dependency.

`follow_target_url` checks `config.followed_url` first. A present path still wins. When that setting is unset or blank, a publishable item (one whose recordable responds to `published_url` and whose recording responds to `publishable_public_path`) uses the published path. If that path is blank, the title is plain text. This gem does not fall back to the editable `polymorphic_path` for those items. Other items still use `polymorphic_path`, or no link when Rails cannot build one.

The Following page loads the slice's targets and their recordables in one query. `follow_button` takes `already_following:`. The Following rows pass `true`. Other callers can leave it unset.

## Host upgrade to 0.16.2

No Followable migration. No host code change. The gemspec still does not depend on Recording Studio API.

Development Gemfiles pin API `~> 1.31` at tag `v1.31.0`.

Followable capability actions still pass `openapi:` on the action. Input fields stay `{ type: :string }`. There is no `details_schema`. A field `openapi` hash is not used.

API 1.26.0 requires `root_type` on every API, including public. The dummy sets `config.root_type = "Workspace"`. API 1.31.0 raises in the test environment when an output key has no type. The dummy declares Page `title` and Workspace `name` as `{ type: :string }` on `output_keys`.

## Host upgrade to 0.16.1

No Followable migration. No host code change.

A signed-in member needs edit access on the open workspace before Follow or Unfollow renders. View access renders nothing. Signed-out Follow is unchanged.

A follow or unfollow that the host write policy denies returns 403. An unfollow that Trashable refuses also returns 403. Turbo Stream is an empty forbidden response. HTML redirects back with the existing alert.

`notify_followers` is unchanged. Follow and unfollow stay idempotent.

## Host upgrade to 0.16.0

No Followable migration. No host code change.

`follow`, `unfollow`, `followers`, and `follows` declare an OpenAPI 200 response schema. MCP docs read that schema for the output example.

`follow` returns `id`, `type`, `root_id`, `parent_id`, and `target_id`. `unfollow` returns that object, or `{ "unfollowed": true }` when the workspace is not following. `followers` and `follows` return an array of the follow object. The array is empty when there are no follows.

`notify_followers` stays off HTTP and MCP. Follow and unfollow stay idempotent.

## Host upgrade to 0.15.0

Breaking. No Followable migration. Notifications 0.25.0 has no migration.

`recording_studio_notifications` is `>= 0.25.0, < 2.0`.

Drain queued notify and fan-out jobs before you deploy. A queued `NotifyJob` that still includes `title_key` raises. A job that sends after the new registration uses the registered copy.

Before:

```ruby
RecordingStudioFollowable.notify_followers(
  page_recording,
  title_key: "press_centers.notifications.kit.title",
  body_key: "press_centers.notifications.kit.body",
  params: { kit: kit.name },
  url: published_kit_path,
  event_key: "kit-created-#{kit.id}"
)
```

Register the type once, then send with `params:` and `url:`:

```ruby
RecordingStudioNotifications.notification_types.register(
  :followed_update,
  label_key: "press_centers.notifications.kit.label",
  description_key: "press_centers.notifications.kit.description",
  title_key: "press_centers.notifications.kit.title",
  body_key: "press_centers.notifications.kit.body",
  trigger_key: "press_centers.notifications.kit.trigger",
  params: [:kit],
  sample_params: { kit: "Spring kit" },
  scope: :root
)

RecordingStudioFollowable.notify_followers(
  page_recording,
  params: { kit: kit.name },
  url: published_kit_path,
  event_key: "kit-created-#{kit.id}"
)
```

`title:`, `body:`, `title_key:`, and `body_key:` on `notify_followers` raise `ArgumentError`. The message points at `register`. A missing or unknown param raises `ArgumentError`. `trigger_key` is a full I18n key for a "Sent when..." sentence. `sample_params` must include every name in `params`. `params` may be `[]`.

Delete `config.strict_registration` if the host set it.

Users 0.41 still registers OTP types without those keys and still calls `notify` with `title:`. The dummy registers the OTP copy in `test/dummy/config/initializers/recording_studio_user.rb` and drops `title`, `body`, `title_key`, and `body_key` before `notify`. A Users release that registers the copy can drop that shim.

## Host upgrade to 0.14.1

No Followable migration.

`RecordingStudioFollowable::Api.override_openapi(type:, action:, **overrides)` still requires `title` and `description`. Optional `tag_suffix` is the docs-group label MCP reads from the registered action's `openapi_for(type:, action:)` overlay. Omit it and the overlay stays title and description only.

## Host upgrade to 0.14.0

Breaking. No Followable migration.

`recording_studio_notifications` is `>= 0.23.0, < 2.0`. Run Notifications migration `20261203010000` (`ReplaceNotificationTextWithTranslationKeys`). It deletes every notification, delivery, and reply. Preference rows stay. `down` is irreversible.

```ruby
NotifyFollowers.call(recording, title_key:, body_key:, params:, url:, event_key:)
```

`RecordingStudioFollowable.notify_followers` takes the same keywords. `body_key:` is optional. `params:` defaults to `{}`. `title:` and `body:` raise `ArgumentError`. A blank `title_key` raises `InvalidFollow`.

Register the notification type with `label_key:` and `description_key:`. Those are full I18n keys in your locale. Do not resolve them when the app boots. Dummy registers `:followed_update` with `recording_studio_followable.notifications.followed_update.label` and `recording_studio_followable.notifications.followed_update.description`.

Press Centers on main calls `notify_followers` with `title:` and `body:`. Change that call to the key form and pin `0.14.0`. Featured In hosts need the Notifications 0.23.0 migration. It deletes saved notifications.

Users 0.41 still registers OTP types with `label:` and still calls `notify` with `title:`. The 0.14 dummy prepended those two methods so boot and the sign-in code kept the keys Users stored. 0.15.0 replaces that prepend. See Host upgrade to 0.15.0.

## Host upgrade to 0.13.0

No Followable migration. Hosts do not need a new pin beyond the version bump.

`/follows` lays the list in the first column of a `FlatPack::Grid` with two columns from the `md` breakpoint, and one column on a phone. The title and description stay full width above that grid. Following and Followers are `register_page_nav` links in the top right. The back button stays on the left. The open link sets `aria-current="page"` and has no selected paint, because a registered link has no `current:` flag. `config.followers_tab = false` registers nothing and leaves the back button only. The next-page sentinel stays in the first column. The page heading is "Follow" (`recording_studio_followable.follows.title`). The Followers tab heading stays "Followers". Both are `content_for :title` in `recording_studio/default_layout`, and a subtitle is `content_for :subtitle` on the same page title. `flat_pack_page_nav` draws the history back button. Leave `config.layout` unset and that shell is used. Leave `config.title` unset and those locale headings stay. Set a string and both tabs use it. Set a callable that receives the controller when the tabs need different headings (`params[:tab]` is `"followers"` on that tab). `config.subtitle` defaults to the blank locale key `follows.subtitle`, so no subtitle renders. A string or a callable sets it. `""` hides it. `nil` restores the default.

`/follows` adds a Followers tab. `?tab=followers` lists kept Follows of `config.followers_recording`, newest first, in `config.page_size` slices. The default recording is `config.current_root`. Rows have no Unfollow button. The empty state title is `config.followers_empty_state_title` (default "Nobody is following yet.") and the icon stays `config.empty_state_icon`.

`RecordingStudioFollowable.followers` takes optional `limit` and `cursor`. Pass either and it returns a `FollowsPage`. Call it as before and it still returns the relation. `follows`, `notify_followers`, the follow button, and Admin are unchanged.

`config.followers_tab = false` hides the tab. A press center host sets `followers_recording`, `follower_label`, and `follower_url`.

`config.followed_avatar` and `config.follower_avatar` are optional callables. Each receives the follow recording and returns an image URL, a hash of `src`, `alt`, `name`, `initials`, and `icon`, or blank. Leave them unset and the rows have no avatar. The list renders `FlatPack::Avatar` at size `:sm` in the row's leading slot. A name with no image becomes initials. A raised error shows no avatar.

A line under the heading reads `config.following_description` or `config.followers_description` for the open list. Leave them unset and the line is "What you follow" or "Who follows you" (locale keys `recording_studio_followable.follows.following_description` and `followers_description`). A string or a callable that receives the controller replaces that line. `""` hides it.

## Host upgrade to 0.12.0

No Followable migration.

An empty Following list renders `FlatPack::EmptyState`. `follows_empty_state` renders that panel on a host page. Both use `config.empty_state_title` (default "You haven't followed anything yet."), optional `config.empty_state_description`, and `config.empty_state_icon` (default `bookmark`). Set the icon to `nil` or `false` to hide it. The locale key `recording_studio_followable.follows.empty` is gone. Move a translated override to `empty_state_title`.

## Host upgrade to 0.11.0

No Followable migration. The gemspec does not depend on Recording Studio Admin.

When the host loads Admin `~> 2.20`, this gem registers a view-only Follows section, screen, and widgets from `recording_studio_followable.register_admin` in `to_prepare`. Turn it on with `section :follows` inside `recording_studio_admin_sections` on the admin root. The hub and table use `blast_radius :site` and Admin's built-in Flatpack rendering. The hub charts daily counts for the last 30 days with `FlatPack::Chart`, and shows four dates on that axis. They read kept Follow recordings and do not call `notify_followers`.

## Host upgrade to 0.10.3

No Followable migration.

`follow` and `unfollow` treat a blank or whitespace `root_id` as missing. The API returns 422 `invalid_input`. MCP reports a tool error. A workspace id still follows and unfollows, and both stay idempotent. `notify_followers` stays off HTTP and MCP.

## Host upgrade to 0.10.2

No Followable migration. The gemspec does not depend on Recording Studio MCP.

`recording_studio_followable.register_api` runs before `:run_prepare_callbacks`, which runs before `:finisher_hook`. `Api.register!` registers the API actions and, when MCP is loaded, tools only for types that include Followable: `follow_<type>`, `unfollow_<type>`, and `followers_<type>`. The suffix is the type's public snake_case name. The Follow recordable gets no tools. FollowParent roots get no `follows_<type>` tool, because that action lists Follow records. Typeless `follow`, `unfollow`, `followers`, and `follows` are not registered. `register_api` appends a `to_prepare` block that registers tools after other engines. A type and action already in `RecordingStudioMcp.configuration.tools` is skipped, whatever name it uses. Press Centers' `list_press_center_followers` covers PressCenter followers, so `followers_press_center` is not added. A host initializer `to_prepare` can include the tool names.

Include `RecordingStudioFollowable::McpCopy.tool_names` on the MCP server. Pin MCP `~> 0.45.2`. Leave `capability_action` off that server when these named tools cover the follow actions. `notify_followers` stays off HTTP and MCP.

HTTP titles and descriptions for `follow`, `unfollow`, `followers`, and `follows` describe the request and response. MCP tools keep their own copy. `override_openapi` still sets the OpenAPI title and description for one type, and that type's named tool uses the override.

Development Gemfiles pin API `v1.21.3` and MCP `v0.45.2`. The dummy also pins Oauth `v0.25.1` and Site Settings `v0.6.0`. Dummy security pins are Puma `>= 8.1.2`, net-ssh `>= 7.3.10`, rack-protection `>= 4.2.2`, Brakeman `8.1.1`, and Ruby `3.3.14`.

## Host upgrade to 0.10.1

No Followable migration. The engine registers Followable API capability actions (`RecordingStudioFollowable::Api.register!`) from `recording_studio_followable.register_api` before `:finisher_hook`. That runs before Rails `after_initialize` callbacks, including Recording Studio MCP catalog `validate!`. Calling `register!` more than once is a no-op for actions already present.

## Host upgrade to 0.10.0

No Followable migration. Gemspec floors are unchanged.

Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.

flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.

Development Gemfiles pin Recording Studio `v7.8.0`, Flatpack `v0.2.0`, Accessible `v0.58.0`, API `v1.21.2`, Icons `v0.5.0`, Logs `v0.9.0`, Metrics `v0.10.0`, Moveable `v6.1.0`, Notifications `v0.21.0`, and Trashable `v1.3.0`. The dummy also pins Admin `v2.20.0`, Attachable `v0.34.0`, Cache `v0.8.0`, and Root Switchable `v0.17.0`. Users stays `v0.32.0`.

## Host upgrade to 0.9.0

No Followable migration. The Recording Studio API pin stays `v1.2.1`.

Call `RecordingStudioFollowable::Api.override_openapi(type:, action:, title:, description:)` to set the OpenAPI title and description for `follow`, `unfollow`, or `followers` on one recordable type. Pass the recordable class name MCP sends as `recordable_type`, for example `RecordingStudioPressCenters::PressCenter`. MCP 0.36.5 reads the override from `openapi_for(type:, action:)`. Shared titles stay Follow, Unfollow, and Followers when that type has no override. An unknown action name raises `ArgumentError`. `notify_followers` stays off HTTP and MCP.

## Host upgrade to 0.8.1

No Followable migration. MCP and OpenAPI text for `follow`, `unfollow`, and `followers` changed. Action names and fields did not.

## Host upgrade to 0.7.0

Breaking. No Followable migration. Require Recording Studio `>= 7.0, < 8.0`, Accessible `>= 0.44.0`, Notifications `>= 0.18.0`, and Trashable `>= 0.17.0`.

`RecordingStudio.root_recording_for` only finds a root and returns `nil` when there is none. Create a root with `RecordingStudio.create_root_recording!(recordable, actor:)`. A later call returns that root and does not append another event.

Set `config.authorize_write`. Do not set `allow_unauthorized_writes`. Root creation calls that callback with `parent_recording: nil`. The dummy callback allows that when an actor is present, and it still treats a Follow create as Accessible `:view` on the follow root.

Follow access is unchanged. The actor needs `:view` on the follow root. The target must be seeable. Lookups use `Recording.kept`.

Users 0.30 defaults `minimum_password_length` to 12. The dummy sets it to 6 so the seeded password still signs in. Attachable stays at `v0.23.0`.

## Host upgrade to 0.6.1

No migration. `recording_studio` is `>= 6.14.0, < 8.0`. This release does not require core 7. Development lockfiles stay on Recording Studio `v6.14.0`.

## Host upgrade to 0.6.0

No Followable migration. Require Recording Studio `>= 6.14.0`, Trashable `>= 0.16.0`, and Accessible `>= 0.42.0`. Follow lookups use `Recording.kept`. A trashed target or follow root cannot be followed. `Follow#target_recording` is nil when the target is trashed, and the Following page skips that row.

Accessible 0.36 requires `config.access_management_actor_scope`. The dummy sets it to `User.order(:email)`.

Hosts that are not already on Recording Studio 6.9 need core migration `20261114090000_add_root_recording_id_to_recording_studio_events` before writing events.

## Host upgrade to 0.5.1

Runtime bounds for the 0.x addons are open through `< 1.0`. Notifications accepts `>= 0.14.9, < 1.0`. No migration. Notifications `0.15.0` needs Flatpack `>= 0.1.353` (dummy pins `v0.1.356`).

## Host upgrade to 0.5.0

Signed-out Follow no longer has its own code screen. Pin `recording_studio_user` at tag `v0.28.1`. The `v0.27.2` pin in the 0.3.0 notes is out of date.

1. Draw the Users inline OTP routes. If `devise_for :users` already owns sign-in, add these beside it. Do not replace Devise.

```ruby
scope module: "recording_studio_user/auth", path: "users" do
  post "otp/start", to: "otp_challenges#create", as: :recording_studio_user_otp_start
  get "otp/challenge", to: "otp_challenges#show", as: :recording_studio_user_otp_challenge
  post "otp/challenge", to: "otp_challenges#submit"
  post "otp/resend", to: "otp_challenges#resend", as: :recording_studio_user_otp_resend
end

scope module: "recording_studio_user/auth", path: "auth" do
  post "otp/challenge", to: "otp_challenges#submit"
  post "otp/resend", to: "otp_challenges#resend"
end
```

The email form posts to `/users/otp/start`. The code box is rendered by the Users controller, and that render uses the engine paths `/auth/otp/challenge` and `/auth/otp/resend`. Draw both. `recording_studio_user_auth_for` draws the `/users` routes when it owns sign-in. It does not draw the `/auth` posts. Add those beside it.

2. Remove bookmarks and links to `GET` or `POST /follow_sign_in/verify`. `POST /follow_sign_in` now finishes a follow. It does not accept an email.
3. Leave `authenticate_user!` off for `GET /follow_sign_in`. The engine already skips it. Keep the filter on `POST /follow_sign_in`.
4. A new email with pending Terms sees the Users checkbox. The host does not add that box. Verify fails closed until the form sends `accept_terms=1`.
5. `config.allowed_return_origins` and `config.account_setup_url` stay. An iframe still opens sign-in in a new tab.

## Host upgrade to 0.4.0

Follow and the signed-out link use FlatPack style `:default`. Following stays `:secondary`. Icons are unchanged. To restore the 0.3.0 primary Follow button:

```ruby
RecordingStudioFollowable.configure do |config|
  config.button = { follow: { style: :primary } }
end
```

Per-call overrides use the same keys. `follow_button(recording, follow: { style:, icon:, label: }, following: { style:, icon:, label: })`. A label you pass wins over `recording_studio_followable.follow_button`. Unknown keys raise `ArgumentError`.

## Host upgrade to 0.3.0

Signed-in follow of an item the person can already see does not change. Hosts that want signed-out Follow on a public page need to:

1. Add `recording_studio_user` (tag `v0.28.1` in the dummy) and `recording_studio_attachable` (tag `v0.23.0`). Users profiles include Attachable, so the host must load it. Neither gem is a gemspec dependency. Run `bin/rails generate recording_studio_user:migrations`. Register `RecordingStudioUser::People`, `RecordingStudioUser::Profile`, and `RecordingStudioAttachable::Attachment` as recordable types.
2. Enable OTP, call `RecordingStudioUser::Engine.apply_otp_setup!(User)`, and register a Notifications email channel. Point `otp_registration_channels` and `otp_login_channels` at that channel.
3. Configure Accessible `action_audiences` for `config.visibility_action` (`:"recording_studio_followable.see"` by default) with `:public` allowed and default `:granted`.
4. Enable `:action_audiences` on recordable types that can be public, and set those recordings' audience to `:public`.
5. Optional: `config.account_setup_url` for people with no workspace, and `config.allowed_return_origins` for a third-party parent URL after an embedded sign-in.

HTTP follow of a private item the actor cannot see now fails. It previously succeeded when the actor could view the follow root only. API `follow` no longer requires a `:view` grant on the target beyond that seeable check. `followers` and `follows` still require `:view`.

## Dummy password accounts

Users 0.31 refuses password sign-in until the account is confirmed. Seeded password users are confirmed so `admin@admin.com` / `Password` still signs in. One-time-code sign-up stays unconfirmed until the code step.

## Requirements

- Ruby 3.3 or newer
- Rails 8.1 or newer
- Recording Studio 7 (dummy GitHub tag `v7.8.0`)
- Accessible dummy tag `v0.58.0`
- Trashable dummy tag `v1.3.0` (`Recording.kept`)
- Notifications dummy tag `v0.25.0`
- Root Switchable dummy tag `v0.17.0` (mounted switch page needs Accessible `:view` on the current root)
- Metrics dummy tag `v0.10.0`
- Logs dummy tag `v0.9.0`
- Cache dummy tag `v0.8.0`
- Icons dummy tag `v0.5.0`
- Moveable dummy tag `v6.1.0`
- Attachable dummy tag `v0.34.0`
- API dummy tag `v1.21.2`
- Admin dummy tag `v2.20.0`
- Users dummy tag `v0.32.0` (signed-out follow)
- FlatPack dummy tag `v0.2.0`

## Verification

```bash
bundle install
BUNDLE_GEMFILE=test/dummy/Gemfile bundle install
bundle exec rake test:all
```

Run the dummy host from `test/dummy`:

```bash
cd test/dummy
bin/dev
```
