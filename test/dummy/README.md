# Dummy app

This Rails app exists to prove `recording_studio_followable` boots in a host application.

## What it covers

- Devise authentication with a seeded admin user
- `Current.actor` wiring for Recording Studio events
- Root workspace plus seeded folder and page recordables
- Recording Studio default layout, FlatPack assets, and Tailwind source scanning
- Mounted `RecordingStudio::Engine` route behavior inside a host app
- Follow and unfollow a page from the open workspace
- List follows and ping followers into the Notifications inbox
- Recording Studio Admin at `/admin`, with the Follows section for a staff grant on the admin root

## Quick start

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Run those commands from the dummy app directory, not the repository root.

Then open the app and sign in with:

- Email: `admin@admin.com`
- Password: `Password`
- Staff admin: `staff@example.com` / `Password` (grant on the admin root; open `/admin/sections/follows`)

## Useful routes

- `/` - dummy app home page. Browse follows opens Following in a navigable modal (`follows-browser`). See the full list opens the page.
- `/recording_studio` - redirects to `/` while the mounted Recording Studio engine stays available under that prefix for non-root routes
- `/users/sign_in` - Devise sign-in page
- `/up` - Rails health check
- `/recording_studio_followable/follows` - Following and Followers for the open workspace. Followers is `?tab=followers`. Both lists use a divided `FlatPack::List` and `PaginationInfinite`. An empty list uses `FlatPack::EmptyState`. The same path fills the home modal when Flatpack sends `Turbo-Frame: follows-browser-screen`. Those tabs sit in the modal header.
- `/pages` - pages in the open workspace
- `/sample` - public page. Follow shows for a signed-out visitor and for a member who can edit the open workspace. A member who can only view that workspace sees no follow control.
- `/notifications` - inbox from Recording Studio Notifications
- `/admin/sections/follows` - Admin Follows hub (sign in as `staff@example.com`)
- `/admin/screens/follows_table` - kept follows, newest first

Sign in as `admin@admin.com`, switch to Client Workspace, follow Getting Started, then ping followers. Alice, Bob, and Charlie share Client Workspace. Bob can edit it, so `/sample` shows Follow. Charlie can only view it, so `/sample` shows no follow control. Getting Started lives in Studio Workspace. In development, 30 extra pages are followed from Studio and Client. Those follows are dated across the last 30 days so the admin chart is not one spike. Client, Private, and 30 follower workspaces follow Studio Workspace, so the Followers tab on Studio has more than one page.
