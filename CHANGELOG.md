# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.22.0] - 2026-12-31

### Changed
- Development and test Gemfiles pin FlatPack `~> 0.5` at tag `v0.5.42`, Recording Studio `~> 7.12` at tag `v7.17.0`, Accessible `~> 0.58` at tag `v0.71.0`, Admin `~> 2.20` at tag `v2.35.0`, API `~> 1.31` at tag `v1.34.0`, Attachable `~> 0.34` at tag `v0.50.0`, Cache `~> 0.10` at tag `v0.11.0`, Icons `~> 0.5` at tag `v0.6.0`, Logs `~> 0.9` at tag `v0.10.0`, MCP `~> 0.58` at tag `v0.58.0`, Metrics `~> 0.10` at tag `v0.12.0`, Moveable `~> 6.1` at tag `v6.2.0`, Notifications `~> 0.25` at tag `v0.33.0`, OAuth `~> 0.30` at tag `v0.30.0`, Orderable `~> 0.13` at tag `v0.13.0`, Publishable `~> 1.18` at tag `v1.19.0`, Site Settings `~> 0.7` at tag `v0.7.1`, and Trashable `~> 1.3` at tag `v1.4.0`. The dummy also pins Root Switchable `~> 0.17` at tag `v0.23.0` and Users `~> 0.41` at tag `v0.59.0`. These pins are development and test dependencies. Gemspec floors stay the same, so runtime dependency ranges do not change.
- Security: lockfile-only dependency updates (root and dummy: `debug` 1.11.1 → 1.13.3 for GHSA-7r39-x8rp-x2hf and GHSA-wg5r-4h8f-3w25; `puma` stays 8.2.1).

### Upgrade notes
- No Followable migration. No runtime change. Bump to `0.22.0`.
- Development and test require the git tags above. Followable still does not depend on Cache, Publishable, Admin, MCP, OAuth, Orderable, or the other dummy-only gems.

## [0.21.0] - 2026-12-30

### Changed
- Development and test Gemfiles pin Recording Studio Cache `~> 0.10` at tag `v0.10.0` and Publishable `~> 1.18` at tag `v1.18.0`.

### Upgrade notes
- No Followable migration. No runtime change. Bump to `0.21.0`.
- Development and test require Cache 0.10 and Publishable 1.18. The gemspec still does not depend on Cache or Publishable.

## [0.20.0] - 2026-12-29

### Added
- When Recording Studio Publishable 1.17 is loaded, `follow_button` on the anonymous published shell wraps a `followable_button` hydrate slot. The slot shows a signed-out Follow placeholder and never the viewer's Following or Unfollow state.
- Followable registers the `followable_button` viewer fragment. The fragment checks that the actor can see the recording, then renders that actor's follow button. A signed-in actor who should see no button gets an empty string, so hydration replaces the signed-out placeholder.
- `config.viewer_fragment_appearance` sets the Follow and Following look for the Phase 2 placeholder and the hydrated button. Leave it unset and Phase 2 uses `config.button`.
- The Phase 2 signed-out placeholder is the Follow sign-in modal. Cached shell HTML omits the authenticity token and the nonce script. The modal fetches CSRF from the sign-in page before it posts.
- When `config.current_root` is nil, the viewer fragment uses the published recording's `parent_recording`.
- Development Gemfiles pin Publishable `~> 1.17` at tag `v1.17.0`. Publishable 1.17 requires Cache `~> 0.9`, so those Gemfiles pin Cache `v0.9.0`.

### Upgrade notes
- No Followable migration. Bump to `0.20.0`.
- Hosts that do not load Publishable keep the current `follow_button` HTML.
- Hosts that turn on Publishable `edge_cache_signed_in_shell` need Publishable `~> 1.17` so the public `/published/*` HTML can stay anonymous and hydrate `followable_button`.
- Followable still does not depend on Publishable. Load Publishable in the host when published pages use the anonymous shell.
- Publishable 1.17 needs Recording Studio Cache `~> 0.9`.
- On the anonymous shell, per-call `follow:`, `following:`, and `root:` are ignored. Development and test log a warning. Hosts and press gems set `config.viewer_fragment_appearance` for the Phase 2 button look. Featured In should set that look to ghost for press centers.
- When `config.current_root` is nil, the viewer fragment uses the published recording's `parent_recording`, matching the press centers kit finder.

## [0.19.0] - 2026-12-22

### Added
- A new Follow sends the `:new_follower` notification to direct members of the followed item's root. Title is `New follower`. Body is `Someone started following %{target}.` The URL is the mounted followers page. Copy does not name the follower.
- `config.notify_on_follow` defaults to `true`. Set it to `false` to skip that notice.
- Hosts override the copy by registering `:new_follower` before Followable's default registration.

### Upgrade notes
- No Followable migration. Bump to `0.19.0`.
- Leave `notify_on_follow` unset and a new Follow notifies the followed workspace. Set `config.notify_on_follow = false` to keep the old silence.
- Register `:new_follower` yourself to replace the default title and body. Keep that copy generic.

## [0.18.0] - 2026-12-22

### Added
- Core gate `followable.followers` (`RecordingStudioFollowable::FollowersGate::NAME`). `ListFollowers` checks it after Accessible `:view`. No registered check allows the list. A deny raises `GateDeniedError` with the host's `GateDecision`.
- `/follows?tab=followers` passes that decision to Core `recording_studio_deny`. A full page redirects to `redirect_to`, or returns 403 when it is blank. A Turbo frame renders Core's deny panel. The Followers tab stays visible.
- API and MCP `followers` raise `RecordingStudioApi::AuthorizationError` with `decision.reason`, so the HTTP API returns 403 with that reason.

### Changed
- `recording_studio` is `>= 7.12.0, < 8.0`. Development Gemfiles pin `~> 7.12` at tag `v7.12.0`. `recording_studio_deny` landed in 7.12.0.

### Upgrade notes
- No Followable migration. No new Followable setting. Bump to `0.18.0`.
- Pin Recording Studio `v7.12.0` or newer and run `bundle update recording_studio`. A host still on 7.8 through 7.11 does not have `recording_studio_deny`.
- Leave the gate unregistered and listing followers is unchanged. The Followers tab stays.
- To limit who can see followers, register `followable.followers`. Followable does not supply paywall copy. Set `redirect_to`, `reason`, and `details` (`title`, `subtitle`, `button`) on the `GateDecision`.

## [0.17.0] - 2026-12-22

### Added
- `/follows` renders inside a host `FlatPack::Modal` (`navigable: true`, `src:` set to the follows path). The dialog body is the list. The full page is unchanged.

### Changed
- Following and Followers in that modal are the same `register_page_nav` links, drawn in the dialog header with `page_nav: true`.
- Development Gemfiles pin Flatpack `~> 0.5` at tag `v0.5.23`.

### Upgrade notes
- No Followable migration. No new setting. Bump to `0.17.0`.
- Opening follows in a modal needs Flatpack 0.5.23. Earlier Flatpack does not accept `page_nav:` on `flat_pack_modal_screen`.
- To open follows in a modal, render `FlatPack::Modal` on a host page with `navigable: true` and `src:` set to the follows path. Add a trigger with `data-modal-id` set to that modal id. See README, "Open follows in a modal".

## [0.16.3] - 2026-12-17

### Changed
- `follow_target_url` uses a publishable item's published path when `config.followed_url` is unset or blank. An unpublished publishable item has no link. Other items still use `polymorphic_path`.
- The Following page loads the targets for a slice in one query. `follow_button` accepts `already_following:` so that page does not look up each follow again.

### Upgrade notes
- No Followable migration. `config.followed_url` still wins when it returns a path.
- A host that linked publishable items with `polymorphic_path` now sends people to the published path. Set `config.followed_url` to keep a different path.
- An unpublished publishable item renders as plain text. Followers in another workspace cannot open the editable path.
- Pass `already_following: true` when the caller already knows the workspace follows that item. Leave it unset and the button looks the follow up as before.

## [0.16.2] - 2026-12-16

### Changed
- Development Gemfiles pin Recording Studio API `~> 1.31` at tag `v1.31.0`. The gemspec still does not depend on the API gem.
- The dummy public API sets `root_type` to `Workspace`. Page `title` and Workspace `name` are string output keys.

### Upgrade notes
- Bump to `0.16.2`. No Followable migration. No host code change.
- Followable capability actions still pass `openapi:` on the action. Input fields stay plain types. There is no `details_schema`.
- API 1.26.0 requires `root_type` on every API, including public. API 1.31.0 raises in the test environment when an output key has no type. Declare that type on `output_keys` or the field.

## [0.16.1] - 2026-12-09

### Fixed
- A signed-in member with only view access on the open workspace does not see Follow or Unfollow. The button still requires a seeable target, or an existing follow. The member needs no access to the target.
- Follow and unfollow return 403 when the host write policy denies the write (`RecordingStudio::AuthorizationError`), or when Trashable refuses the unfollow. Turbo Stream responds with `head :forbidden`. HTML redirects back with the existing alert.

### Upgrade notes
- Bump to `0.16.1`. No Followable migration. No host code change.
- `notify_followers` is unchanged. Follow and unfollow stay idempotent.

## [0.16.0] - 2026-12-08

### Added
- OpenAPI 200 response schemas for `follow`, `unfollow`, `followers`, and `follows`. `follow` is an object with `id`, `type`, `root_id`, `parent_id`, and `target_id`. `unfollow` is that object or `{ "unfollowed": true }`. `followers` and `follows` are arrays of the follow object. MCP docs read that schema for the output example.

### Upgrade notes
- Bump to `0.16.0`. No Followable migration. No host code change.
- `notify_followers` stays off HTTP and MCP. Follow and unfollow stay idempotent.

## [0.15.0] - 2026-12-04

### BREAKING
- `NotifyFollowers.call(recording, url:, event_key:, params: {}, notification_type: :followed_update)` reads title and body from the registered notification type. `title:`, `body:`, `title_key:`, and `body_key:` raise `ArgumentError`. The message points at `register`.
- `params` must match the type's declared list. A missing param raises `ArgumentError`. An unknown param raises `ArgumentError`.
- Dummy registers `:followed_update` with `title_key`, `body_key`, `trigger_key`, `params: [:page]`, and `sample_params`. The trigger sentence is `recording_studio_followable.notifications.followed_update.trigger`.

### Changed
- `recording_studio_notifications` is `>= 0.25.0, < 2.0`. Development Gemfiles pin `~> 0.25` at tag `v0.25.0`.

### Upgrade notes
- Bump to `0.15.0`. No Followable migration. Notifications 0.25.0 has no migration.
- Drain queued notify and fan-out jobs before deploy. A queued `NotifyJob` that still includes `title_key` raises. A job that sends after this release uses the registered copy.
- Move `title_key`, `body_key`, and `trigger_key` onto `register`. Declare `params` and a `sample_params` hash that covers every param. `params` may be `[]`.
- Delete `title_key:` and `body_key:` from `notify_followers`. Pass `params:` and `url:`.
- Delete `config.strict_registration` if you set it. Notifications 0.25.0 removed that setting.

## [0.14.1] - 2026-12-03

### Added
- `RecordingStudioFollowable::Api.override_openapi` stores optional `tag_suffix` for one recordable type, next to title and description. MCP docs read that suffix from the registered action's `openapi_for(type:, action:)` overlay.

### Upgrade notes
- Bump to `0.14.1`. No Followable migration.
- Pass `tag_suffix:` on `override_openapi` when a type's follow actions should sit in their own docs group. Title and description are still required. Leaving `tag_suffix` off keeps today's overlay.

## [0.14.0] - 2026-12-03

### BREAKING
- `NotifyFollowers.call(recording, title_key:, body_key:, params:, url:, event_key:)` replaces `title:` and `body:`. `body_key:` is optional. `params:` defaults to `{}`. `title:` and `body:` raise `ArgumentError`. A blank `title_key` raises `InvalidFollow`.
- Notification types register with `label_key:` and `description_key:` (full I18n keys). `label:` and `description:` are rejected. Do not resolve the keys at boot. Dummy registers `:followed_update` under `recording_studio_followable.notifications.followed_update`.

### Changed
- `recording_studio_notifications` is `>= 0.23.0, < 2.0`. Development Gemfiles pin `~> 0.23` at tag `v0.23.0`.

### Upgrade notes
- Bump to `0.14.0`. No Followable migration.
- Run Notifications migration `20261203010000`. It deletes existing notifications, deliveries, and replies. Preference rows stay. `down` is irreversible.
- Press Centers calls `notify_followers` with `title:` and `body:`. Switch that call to `title_key:`, `body_key:`, and `params:`, and pin this release.
- Featured In hosts need the Notifications 0.23.0 migration. It deletes saved notifications.

## [0.13.0] - 2026-12-02

### Added
- `/follows` has a Followers tab beside Following. Following stays the open workspace's list. Followers lists who follows `config.followers_recording` (the open workspace by default). Each tab is its own URL (`?tab=followers`) and uses the same keyset pages as Following (`config.page_size`).
- `RecordingStudioFollowable.followers` accepts optional `limit` and `cursor`. With either one it returns a `FollowsPage`. Without them it still returns the relation.
- Optional config: `followers_recording`, `follower_label`, `follower_url`, `followers_tab` (default true), and `followers_empty_state_title` (default "Nobody is following yet."). The followers empty state reuses `empty_state_icon`. Follower rows are read only.
- `config.following_description` and `config.followers_description` are the line under the heading. Each is a string or a callable that receives the controller. Defaults are "What you follow" and "Who follows you", from the locale file. A blank string hides the line.
- `config.followed_avatar` and `config.follower_avatar` put an avatar in front of each Following or Followers row. Each is a callable that receives the follow recording. It returns an image URL, a hash of `src`, `alt`, `name`, `initials`, and `icon`, or blank for no avatar. A name with no image becomes initials. The default is nil, so existing hosts see no avatar. A raised error is treated as no avatar. The row uses `FlatPack::Avatar` at size `:sm` in `FlatPack::List::Item`'s `leading` slot.
- `config.title` and `config.subtitle` are the page heading and the line under it. Each is a string or a callable that receives the controller. Unset `title` uses `follows.title` ("Follow") on Following and `follows.followers_title` ("Followers") on Followers. A set title replaces both tabs; the callable can read `params[:tab]`. Unset `subtitle` uses `follows.subtitle`, which is blank, so nothing renders. `""` hides the subtitle. `nil` restores the default. Both are `content_for` slots in core's default layout (`:title` and `:subtitle`).

### Changed
- Each tab's list sits in one `FlatPack::Card` with `padding: :none` and `border: :default`. Dividers run between rows, flush to that border. The next page appends into that same list. An empty list stays outside the card.
- The card sits in the first column of a `FlatPack::Grid` (`cols: 2`). That preset is one column on a phone and two from the `md` breakpoint. The second column is empty. The title, tabs, and description stay full width above the grid. The next-page sentinel stays in the first column.
- Following and Followers are `register_page_nav` links with role `:secondary`. Core draws that bucket in the top right. `flat_pack_page_nav` only draws the back button. The open link sets `aria-current="page"`. Flatpack has no `current:` flag on a registered link, so the button has no selected paint. The heading shows which list is open. `config.followers_tab = false` registers nothing. The description line stays under the heading.
- The `/follows` heading is "Follow", from `recording_studio_followable.follows.title`. The Followers tab heading stays "Followers". The tab labels are unchanged. The heading is `content_for :title` in core's default layout. `flat_pack_page_nav` supplies the history back button. A nil `config.layout` still resolves to that layout.

### Upgrade notes
- Bump to `0.13.0`. No Followable migration. No pin bump is required for hosts that already depend on this gem.
- Existing `follows`, `followers`, `notify_followers`, the follow button, and the Admin section behave as before. `followers` without `limit` or `cursor` still returns the relation.
- Leave the new config unset and the Followers tab lists who follows the open workspace, titled with that workspace's name. Set `config.followers_tab = false` to hide the switcher. The line under the heading reads "What you follow" or "Who follows you" until a host sets `following_description` or `followers_description`. Set either to `""` to hide that line. Leave `title` and `subtitle` unset and the heading stays "Follow" or "Followers" with no subtitle. Leave `followed_avatar` and `follower_avatar` unset and rows stay text only. Set `title` to replace the heading on both tabs. A callable can return a different title per tab from `controller.params[:tab]`. Set `subtitle` to a string or a callable. `""` hides it.
- A press center host sets three lines. `followers_recording` returns the press center. `follower_label` names the workspace that follows it. `follower_url` links that workspace when there is a page for it.

## [0.12.0] - 2026-11-30

### Added
- `config.empty_state_title` and optional `config.empty_state_description` for the empty Following list. The title defaults to "You haven't followed anything yet." `follows_empty_state` renders the same panel on a host page.
- `config.empty_state_icon` defaults to `bookmark`. Set another Flatpack icon name, or `nil` or `false` to hide it.

### Changed
- An empty Following list renders `FlatPack::EmptyState` instead of a `FlatPack::Text` line. The locale key `recording_studio_followable.follows.empty` is gone.

### Upgrade notes
- Bump to `0.12.0`. No Followable migration.
- Set `config.empty_state_title`, and `config.empty_state_description` when you want a second line. A host that overrode `recording_studio_followable.follows.empty` should move that sentence to `empty_state_title`.
- The empty list shows a bookmark icon. Set `config.empty_state_icon` to another icon name, or to `nil` or `false` to hide it.

## [0.11.0] - 2026-11-30

### Added
- Optional Recording Studio Admin Follows section for Admin `~> 2.20`. It registers from `to_prepare` only when `RecordingStudioAdmin` is loaded. No new runtime gemspec dependency.
- Hub: follows added in the last 7 days (linked to the table), daily counts for the last 30 days with four dates on the axis, the recordings the most workspaces are watching, and a link to the full table.
- Table of kept follows, newest first. Columns are workspace, followed type and label, and created at. Filters are date range, followed type, and workspace search. View only: no remove action.
- Every section, screen, and widget uses `blast_radius :site`.

### Changed
- Development and dummy lockfiles update `websocket-driver` to 0.9.1. Bundler Audit flags 0.8.2.

### Upgrade notes
- Bump to `0.11.0`. No Followable migration.
- Hosts that already load Recording Studio Admin `~> 2.20` turn the section on with `section :follows` inside `recording_studio_admin_sections` on the admin root. Hosts without Admin are unchanged.
- The screens read kept Follow recordings. They do not call `notify_followers`.

## [0.10.3] - 2026-11-23

### Fixed
- `follow` and `unfollow` treat a blank or whitespace `root_id` as missing. The API returns 422 `invalid_input`. MCP reports a tool error. The recording lookup runs only when `root_id` is present.

### Upgrade notes
- Bump to `0.10.3`. No Followable migration.
- A blank or whitespace `root_id` on `follow` or `unfollow` is invalid input. A workspace id is unchanged. Follow and unfollow stay idempotent.
- `notify_followers` stays off HTTP and MCP.

## [0.10.2] - 2026-11-23

### Added
- Per-type Recording Studio MCP tools for types that include Followable: `follow_<type>`, `unfollow_<type>`, and `followers_<type>`. The suffix is that type's public snake_case name (`RecordingStudioMcp::ToolName`). The Follow recordable gets no tools. FollowParent roots get no `follows_<type>` tool, because that action lists Follow records. Typeless `follow`, `unfollow`, `followers`, and `follows` are not registered. They register from `Api.register!` when MCP is loaded, and do nothing when it is not. MCP stays an optional host gem (`~> 0.45.2`).
- `follows` has an OpenAPI title and description for HTTP callers. It is not an MCP tool.
- A type and action already in `RecordingStudioMcp.configuration.tools` is not registered again, whatever name it uses. Press Centers' `list_press_center_followers` covers PressCenter followers, so this gem does not also register `followers_press_center`.

### Changed
- Development Gemfiles pin API `v1.21.3` and MCP `v0.45.2`. The dummy also pins Oauth `v0.25.1` and Site Settings `v0.6.0`, and registers `RecordingStudioSiteSettings::SiteSetting` so declaration checks pass.
- Dummy security pins: Puma `>= 8.1.2`, net-ssh `>= 7.3.10`, rack-protection `>= 4.2.2`, Brakeman `8.1.1`, and `.ruby-version` `3.3.14`.

### Upgrade notes
- Bump to `0.10.2`. No Followable migration. The gemspec does not gain a Recording Studio MCP dependency.
- Hosts that want the named tools pin Recording Studio MCP `~> 0.45.2` and include `RecordingStudioFollowable::McpCopy.tool_names` on the MCP server. Leave `capability_action` off that server when these tools cover follow. Leave typeless `follow`, `unfollow`, `followers`, and `follows` off that server.
- `recording_studio_followable.register_api` runs before `:run_prepare_callbacks` (still before MCP `validate!`). That initializer appends a `to_prepare` block that registers tools after other engines have registered theirs. A type and action already in the public tool registry is skipped. A host initializer `to_prepare` can include `McpCopy.tool_names`.
- OpenAPI titles and descriptions for `follow`, `unfollow`, `followers`, and `follows` describe the HTTP method, path, body, 200 response, and 403, 404, and 422 errors. MCP tools keep their own copy. A host `override_openapi` still replaces that type's HTTP title and description, and that type's named tool uses the override.
- `notify_followers` stays off HTTP and MCP.

## [0.10.1] - 2026-11-20

### Changed
- `recording_studio_followable.register_api` calls `RecordingStudioFollowable::Api.register!` in a named initializer `before: :finisher_hook`, so followable capability actions exist before Rails runs `after_initialize` (including Recording Studio MCP catalog `validate!`).
- Dummy app pins RS Users v0.41.0 and no longer pre-registers `users_update`.

### Upgrade notes
- Bump to `0.10.1`. No Followable migration.
- Hosts that name Followable API actions on MCP tools at boot no longer depend on engine load order versus MCP `validate!`.

## [0.10.0] - 2026-11-19

### Changed
- Development Gemfiles pin Recording Studio `~> 7.8` (`v7.8.0`), Flatpack `~> 0.2` (`v0.2.0`), Accessible `~> 0.58` (`v0.58.0`), API `~> 1.21` (`v1.21.2`), Icons `~> 0.5` (`v0.5.0`), Logs `~> 0.9` (`v0.9.0`), Metrics `~> 0.10` (`v0.10.0`), Moveable `~> 6.1` (`v6.1.0`), Notifications `~> 0.21` (`v0.21.0`), and Trashable `~> 1.3` (`v1.3.0`).
- The dummy also pins Admin `~> 2.20` (`v2.20.0`), Attachable `~> 0.34` (`v0.34.0`), Cache `~> 0.8` (`v0.8.0`), and Root Switchable `~> 0.17` (`v0.17.0`). Users stays `v0.32.0`.
- The dummy drops the manual `flat_pack/heroicons` importmap pin and the `flat-pack--icon` controller pin. Flatpack 0.2 renders icons on the server.
- Users stays `v0.32.0`. API 1.21 requires `required_role` on `users_update` when `scope_id` is false. The dummy registers that endpoint with `required_role: :edit` before Users does, so Users skips its own registration.

### Upgrade notes
- Bump to `0.10.0`. No Followable migration. Gemspec floors are unchanged.
- Hosts MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.
- Users 0.31 refuses password sign-in for an unconfirmed account. The dummy confirms seeded password users. One-time-code sign-up stays unconfirmed until the code step.

## [0.9.0] - 2026-11-18

### Added
- `RecordingStudioFollowable::Api.override_openapi(type:, action:, title:, description:)` sets the OpenAPI title and description for `follow`, `unfollow`, or `followers` on one recordable type. MCP 0.36.5 reads that copy from `openapi_for(type:, action:)` on `describe` and the docs page.

### Upgrade notes
- Bump to `0.9.0`. No Followable migration. The Recording Studio API pin stays `v1.2.1`. That release already accepts a per-type `openapi_for` proc on a capability action.
- Shared titles stay Follow, Unfollow, and Followers until a host sets an override for that type. Summary and `root_id` stay the shared copy. `notify_followers` stays off HTTP and MCP.

## [0.8.1] - 2026-11-17

### Changed
- MCP copy for this gem's `follow`, `unfollow`, and `followers` actions. Titles, summaries, action text, and `root_id` field descriptions follow the Press Kit MCP style. `follows` wording is unchanged.

### Upgrade notes
- Bump to `0.8.1`. No Followable migration. MCP and OpenAPI text for `follow`, `unfollow`, and `followers` changed. Action names and fields did not.

## [0.8.0] - 2026-11-16

### Changed
- Recording Studio runtime dependencies keep their last-tested floors and gain an upper cap. 0.x dependencies cap at `< 2.0`. `recording_studio` stays `>= 7.0, < 8.0`.
- `recording_studio_accessible` is `>= 0.44.0, < 2.0`. `recording_studio_notifications` is `>= 0.18.0, < 2.0`. `recording_studio_trashable` is `>= 0.17.0, < 2.0`.

### Upgrade notes
- Bump to `0.8.0`. No Followable migration.
- Accessible, Notifications, and Trashable may resolve through 1.x. The previous cap was `< 1.0`. Floors are unchanged.

## [0.7.0] - 2026-11-15

### Changed
- Requires Recording Studio 7. `recording_studio` is `>= 7.0, < 8.0`.
- `recording_studio_accessible` is `>= 0.44.0, < 1.0`. `recording_studio_notifications` is `>= 0.18.0, < 1.0`. `recording_studio_trashable` is `>= 0.17.0, < 1.0`.
- Development Gemfiles pin Recording Studio `v7.0.0`, Accessible `v0.44.0`, Trashable `v0.17.0`, Notifications `v0.18.0`, Metrics `v0.9.0`, Logs `v0.8.0`, and API `v0.23.4`. The dummy also pins Root Switchable `v0.16.0`, Admin `v2.16.0`, and Users `v0.30.0`.
- Seeds and tests create roots with `RecordingStudio.create_root_recording!(recordable, actor:)`. Lookups stay on `root_recording_for`.
- Development locks update Puma to 8.1.0 and msgpack to 1.8.7.

### Upgrade notes
- Breaking. Bump to `0.7.0`. No Followable migration.
- Require Recording Studio `>= 7.0, < 8.0`, Accessible `>= 0.44.0`, Notifications `>= 0.18.0`, and Trashable `>= 0.17.0`.
- `root_recording_for` only finds a root. Create one with `RecordingStudio.create_root_recording!(recordable, actor:)`. A second call returns the same root.
- Set `config.authorize_write`. Leave `allow_unauthorized_writes` unset. The dummy callback still treats a Follow create as Accessible `:view` on the parent.
- Follow access is unchanged: `:view` on the follow root, a seeable target, and `.kept` lookups.
- Users `v0.30.0` defaults `minimum_password_length` to 12. The dummy sets it to 6 so the seeded password still signs in. Attachable stays at `v0.23.0`.

## [0.6.1] - 2026-11-15

### Changed
- Allow recording_studio < 8.0 (core 7 phase 1).

### Upgrade notes
- Bump to `0.6.1`. No migration.
- `recording_studio` is `>= 6.14.0, < 8.0`. This release does not require core 7.

## [0.6.0] - 2026-11-14

### Changed
- Kept follow lookups use `RecordingStudio::Recording.kept`. `FollowQuery` no longer calls `recording_studio_trashable_kept_sql`.
- `Follow#target_recording`, the HTTP follow and root lookup, the API root lookup, and the sign-in finish use `.kept`. A trashed recording cannot be followed, and the Following page skips it.
- `recording_studio` is `~> 6.0` with a floor of `>= 6.14.0`. `recording_studio_trashable` is `>= 0.16.0, < 1.0`. `recording_studio_accessible` is `>= 0.42.0, < 1.0`. Development Gemfiles pin Recording Studio `v6.14.0`, Trashable `v0.16.0`, and Accessible `v0.42.0`.

### Upgrade notes
- Bump to `0.6.0`. No Followable migration.
- Require Recording Studio `>= 6.14.0`, Trashable `>= 0.16.0`, and Accessible `>= 0.42.0`. Older Accessible releases still call the Trashable SQL helpers that 0.16.0 removed.
- Hosts moving onto Recording Studio 6.9 or newer need core migration `20261114090000_add_root_recording_id_to_recording_studio_events` before writing events.
- A trashed target or follow root is refused. `Follow#target_recording` is nil when that target is trashed.

## [0.5.1] - 2026-11-13

### Changed
- 0.x addon bounds stay open through the next major. `recording_studio_accessible` is `>= 0.18.0, < 1.0`. `recording_studio_notifications` is `>= 0.14.9, < 1.0`, so `0.15.0` resolves. `recording_studio_trashable` is `>= 0.12.0, < 1.0`.
- `recording_studio` is `~> 6.0` with a floor of `>= 6.3.0`.
- Development and dummy Gemfiles pin Notifications `v0.15.0` and Flatpack `v0.1.356`. Notifications `0.15.0` requires Flatpack `>= 0.1.353`.

### Upgrade notes
- Bump to `0.5.1`. No migration.
- A host pinned to Notifications `~> 0.14.9` can use `>= 0.14.9, < 1.0`. Notifications `0.15.0` needs Flatpack `>= 0.1.353`.

## [0.5.0] - 2026-11-12

### Changed
- Signed-out Follow stays in a modal and uses Recording Studio Users 0.28.1 inline OTP. The email posts to `POST /users/otp/start`. The code step is `RecordingStudioUser::OtpCodeForm`.
- `recording_studio_user:signed_in` carries `csrf_param` and `csrf_token`. The open page posts that token to `POST /follow_sign_in` and follows once.
- The page to follow is a url-safe signed `intent` on the Users `return_to` (purpose `recording_studio_followable.follow`, 15 minutes). Users rotates the session on sign-in, so the target is not stored there.
- Finish checks Accessible `:view` on the workspace root, then `RecordingStudioFollowable.follow`. A public target still needs to be seeable. It does not need its own `:view` grant.

### Added
- `GET /follow_sign_in/setup` when the signed-in person has no usable workspace.

### Removed
- Followable's own code screen, `EmailCode`, and `GET`/`POST /follow_sign_in/verify`.
- `POST /follow_sign_in` no longer accepts an email. It finishes a follow for someone who is already signed in.

### Upgrade notes
- Breaking. Bump to `0.5.0` and pin `recording_studio_user` at tag `v0.28.1`.
- Draw Users OTP routes `otp/start`, `otp/challenge`, and `otp/resend`. `recording_studio_user_auth_for` draws them when you are not using `devise_for` for sessions. A host that already has `devise_for :users` should add those three routes beside it.
- `GET /follow_sign_in` stays open. `POST /follow_sign_in` requires a signed-in person. Drop any host links to `/follow_sign_in/verify`.
- A new address with pending Terms must tick the checkbox in the Users code box (`accept_terms=1`). Verify does not sign them in without it. An existing login does not see the box.
- Signed-in-only hosts can still skip Users. The signed-out button stays hidden when OTP start is not routed.

## [0.4.0] - 2026-11-12

### Added
- `config.button` and `follow_button(recording, follow:, following:)` set the FlatPack style, icon, and label for Follow and for Following. Omit a key to keep that part of the default. An explicit label wins over I18n. Unknown keys raise `ArgumentError`.
- Button labels are translated at `recording_studio_followable.follow_button.follow`, `.following`, and `.unfollow`.

### Changed
- Follow and the signed-out link use FlatPack style `:default`. Following stays `:secondary`.

### Upgrade notes
- Bump to `0.4.0`. Follow no longer uses the primary button, so it no longer competes with the host's main action.
- To restore the 0.3.0 primary Follow button, set `config.button = { follow: { style: :primary } }`.
- Icons stay `plus-circle`, `check-circle`, and `minus-circle` when you set nothing. Unfollow stays on `minus-circle`.
- A per-call override is posted with follow and unfollow, so a Turbo Stream replace keeps it. The signed-out link uses the Follow look.

## [0.3.0] - 2026-11-11

### Added
- Signed-out `follow_button` on a publicly seeable item. The button matches Follow (`plus-circle`) and starts an email-code sign-in.
- Email-code routes under the engine mount. The code uses Recording Studio Users (`request_otp!`, `verify_otp!`, `complete_email_proof!`) and Devise/Warden. Messages is not a dependency.
- `config.visibility_action` (default `:"recording_studio_followable.see"`), `config.account_setup_url`, and `config.allowed_return_origins`.
- Setup state when the signed-in person has no usable workspace. No Follow is created, and the host can redirect with `account_setup_url`.
- Iframe sign-in opens in a new tab. A same-origin Turbo frame breaks out to the top window.

### Changed
- Follow allows any target the actor can see. A `:view` grant still counts. A public Accessible audience for `visibility_action` counts with no grant. A private target without access is refused on the helper, the HTTP follow action, and the API/MCP `follow` handler.
- API `follow` and `unfollow` no longer pre-authorize `:view` on the target. `followers` and `follows` still require `:view`.

### Upgrade notes
- Bump to `0.3.0`. Signed-in follow of an item the actor can already see stays the same.
- To show Follow to signed-out visitors, add `recording_studio_user`, enable OTP, configure the Accessible audience action, enable `:action_audiences` on public types, and set those recordings to audience `:public`.
- Set `config.account_setup_url` when a new account should leave the setup page for the host's own setup flow.
- Set `config.allowed_return_origins` when an embedded follow should return to a third-party parent URL. Same-host return URLs work without that list.
- Do not call `notify_followers` over HTTP, the API, or MCP.

## [0.2.0] - 2026-11-11

### Added
- `RecordingStudioFollowable::Follow` recordable. It stores `target_recording_id` under a host root.
- `follow`, `unfollow`, `follows`, and `followers` services, plus matching API capability actions (`:followable` on the target, `:follow_parent` on the root). MCP uses the same actions.
- `RecordingStudioFollowable.notify_followers` (Ruby only). Notifications set `recording` to the Follow, `root_recording` to the Follow's root, and `notifiable` to that root's recordable. Recipients are direct Accessible grants on that root.
- Dummy ping action and Notifications inbox, using the gem `follow_button` helper.
- `follow_target_url(recording)` plus optional `config.followed_url`. Default is `polymorphic_path` on the followed recordable.
- Engine `follows` routes and `follow_button(recording)`. Follow is a Flatpack button with `plus-circle`. Following is a Flatpack dropdown with `check-circle` and Unfollow (`minus-circle`). Turbo Stream replaces the button. HTML redirects back.
- Engine Following page at `GET /follows`. One divided `FlatPack::List` with `FlatPack::Link` titles and `follow_button` on each row. Keyset pages (`config.page_size`, default 25) load through `FlatPack::PaginationInfinite`. `RecordingStudioFollowable.follows` accepts optional `limit` and `cursor`. `config.current_root` supplies the open workspace.

### Changed
- Requires Recording Studio 6.3 or newer and pins Notifications `~> 0.14.9`.
- Dummy home keeps one page title. Dummy Following is the mounted engine page. Dummy skips unused `RecordingStudioApi::AdminApi` so CI eager-load declaration checks pass.

### Upgrade notes
- Bump to `0.2.0`. Run the followable and notifications migrations.
- Add `RecordingStudioFollowable::Follow` to `recordable_types`.
- Include `Followable` on types people follow and `FollowParent` on roots that store follows.
- Register a `:root` notification type before calling `notify_followers`.
- Point `authorize_write` (and Follow trash) at Accessible `:view` on the follow root if anyone with access should manage Follows.
- Mount the engine and call `follow_button(recording)` for the turnkey button. The Following page is `GET …/follows` on that mount.
- Set `config.current_root` so the engine can read the open workspace (dummy uses `current_root_recording`).
- Optional `config.followed_url` when `follow_target_url` cannot use `polymorphic_path`.
- Optional `config.page_size` (default 25) for the Following page.
- Do not call `notify_followers` over the API. It is host Ruby only.
- Inherited Accessible grants are not notified in v1.
- Keep `title` and `body` free of secrets. Inbox access is the Follow root, not the followed item.

## [0.1.0] - 2026-11-11

### Added
- Initial `recording_studio_followable` engine copied from RecordingStudio_gem_template and renamed.
- Dummy host app for Recording Studio, Devise, and FlatPack wiring.

### Notes
- Follow features are coming soon. This version does not ship a follow API, models, or public helpers.

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.10.1...HEAD
[0.10.1]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.10.0...v0.10.1
[0.10.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.9.0...v0.10.0
[0.6.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.5.1...v0.6.0
[0.5.1]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/bowerbird-app/RecordingStudio_followable/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/bowerbird-app/RecordingStudio_followable/releases/tag/v0.1.0
