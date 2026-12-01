# Simply Countdown — CLAUDE.md

A calm, kid-friendly countdown to things she's waiting for, good and hard (the first
one is an orthodontist appointment with oral surgery). Most countdown apps only
celebrate; this one should also feel steady for a nervous kid. **Personal-first
prototype** for Kyra's daughter: no in-app purchases, no analytics, no App Store work
yet, but built to house standards so it can grow into a real app.

The widgets matter more than the app: she mostly sees this on her Home Screen, Lock
Screen and the Watch Smart Stack.

Brand voice (SimplyKyra): calm, gentle, non-shaming. Copy is warm and short, no
exclamation marks except celebrations, **no em dashes**. "Done · nice work", never
confetti. Getting-ready list rule of thumb: if a feature needs a date or a reminder,
it belongs in Simply Remember It, not here.

## Before writing code

- Read the code first; this file explains *why*, the code is the source of truth.
- Simply Remember It (`../SimplyRemindMeLater`) is the conventions reference.
- Check `SimplyKyraBaseProject` (package name `SimplyKyraBasePackage`) before building
  anything generic. Its `StandAloneViews`/`BaseViews` do **not** support watchOS.

## Targets

| Target | Bundle ID | Min OS | Notes |
|---|---|---|---|
| `SimplyCountdown` | `com.SimplyKyra.SimplyCountdown` | iOS 17 | iPhone + iPad. Mac via **Designed for iPad** (Apple silicon), for sync testing. |
| `CountdownWidget` | `…SimplyCountdown.CountdownWidget` | iOS 17 | Embedded in app `PlugIns/` |
| `CountdownWatch` | `…SimplyCountdown.watchkitapp` | watchOS 26 | Embedded in app `Watch/`. Companion = the iOS app. |
| `CountdownWatchWidget` | `…watchkitapp.CountdownWatchWidget` | watchOS 26 | Embedded in watch app `PlugIns/` |
| `SimplyCountdownTests` | | iOS 17 | Swift Testing, hosted in the app |

- iOS 17 floor is the house standard. watchOS is 26 because below that a watch
  widget can't be configured on the watch (see Watch below).
- Native macOS and visionOS are off. Designed for iPad reports the `.pad` idiom, so
  it uses the iPad count defaults.
- App Group `group.com.SimplyKyra.SimplyCountdown` on all four (the watch's is a
  separate container: App Groups never span devices). iCloud container
  `iCloud.com.SimplyKyra.SimplyCountdown` on the iOS app only.
- Swift 6, default actor isolation **MainActor** in every target.
- Base package: remote, `up-to-next-major` from 0.1.164 (the Simply Family Feed
  form). App links `AppBase`, `BaseViews`, `StandAloneViews`, `UserSettings`. Widgets
  and watch link nothing from it.

## Folders and target membership

| Folder | Compiled into | What goes here |
|---|---|---|
| `CountdownCore/` | all four | Pure, Foundation/SwiftUI-only, **no SwiftData**: counting, snapshot, timeline planner, palette, fonts, tag view, deep link, watch snapshot store. Mark types `nonisolated`. |
| `Shared/` | app + iOS widget | SwiftData models, `SharedModelContainer`, `Countdown.snapshot` |
| `WidgetShared/` | both widget extensions | Configuration intent, entity, provider, Lock Screen/watch-face views. Data comes from `WidgetSnapshotSource`, defined once per extension. |
| `SimplyCountdown/` | app | Navigation, views, calendar, watch sync |
| `CountdownWidget/` | iOS widget | `WidgetFetchActor`, Home Screen views, checkbox intent |
| `CountdownWatch/`, `CountdownWatchWidget/` | watch | Watch app, receiver, watch widget bundle |

## Project file gotchas (Xcode 27 `project.xcproj` format)

- The project is the new JSON-ish `project.xcproj`, not `project.pbxproj`. Folders
  are synchronized: drop a file in a folder and it's in that folder's targets. Remember
  It's "add files with the ruby script" note does **not** apply here.
- Xcode silently drops keys it doesn't know when it re-saves the file. The watch
  embed phase needs `"bundle-base-path": "build-products-directory"` plus
  `"relative-path": "$(CONTENTS_FOLDER_PATH)/Watch"` (found by testing; `subpath`,
  `path`, `destination-path` are all ignored).
- `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY` is on: a file using
  `StringConstants` needs `import UserSettings`; `existingModel(for:)` needs
  `import StandAloneViews`; `Array.move(fromOffsets:)` needs `import SwiftUI`.
- Builds land in Kyra's global build location `/Volumes/SimplyStorage/Xcode`. If
  `xcodebuild` says the build database is locked, Xcode is building at the same time.

## Navigation (Remember It's current shape, trimmed)

`EntryRootView` → `EntryTab` (two tabs: Countdowns, Settings) →
`GetViewForInnerDestination`, destinations in
`StringConstants.entrySecondaryDestination`, state in `NavigationCoordinator`
(subclass of `BaseNavigationCoordinator`). No `EntrySidebar`: the Countdowns tab is a
`NavigationSplitView`, so iPad gets list-beside-detail anyway. `.tabItem`, not the
`Tab` API (that needs iOS 18). New Countdown is a sheet, not a destination.
`EntryRootView` also handles widget deep links (`simplycountdown://countdown/<uuid>`,
unregistered scheme, as in Move It and Remember It) and the calendar-moved alert.

## Data

- Models: `Countdown`, `CountdownNote`, `ChecklistItem`. CloudKit rules: defaults or
  optionals everywhere, optional relationships, no `.unique`. Enum stored as
  `countStyleRaw` String with a `@Transient` typed accessor.
- Relationships (cascade) rather than Remember It's link-by-UUID, because v1 has one
  private zone. **Revisit if family sharing arrives.**
- `widgetUUID`/`widgetIDPerm` on `Countdown` and `ChecklistItem`: stable IDs for
  widgets, intents, the watch snapshot and deep links.
- Every model has `created` and `lastUpdated`; `lastUpdated` is bumped only on
  committed saves.
- Day-only countdowns are stored at the start of their day.
- `SharedModelContainer`: App Group SQLite store. The app uses CloudKit
  `.private(container)`; **extensions open it with CloudKit `.none`** (Remember It
  crashed when extensions synced). Widget ticks reach other devices when the app next
  runs.
- App owns the container through `BaseModelContainerStore` with
  `BaseDataLoadFailureView` on failure.

## Display / Edit / Delete

`CountdownDisplay` (BaseViews `DisplayView`), `CountdownEdit` (`EditView`, fetched
by `PersistentIdentifier` with `existingModel(for:)`), `CountdownAdd` (`AddView`,
nothing inserted until Save, so `deleteItem` is empty). All edits go through
`CountdownDraft` (`init(from:)`, `apply(to:in:)`, `hasChanges(comparedTo:)`):
**no auto-save**, Cancel drops the draft. `beforeSave` saves itself before calling
`CountdownChanges.didChange()` so widgets reload with the new data.

**One agreed exception:** ticking a getting-ready checkbox (in the detail screen or
the large widget) saves immediately and bumps `lastUpdated`.

`CountdownChanges.didChange()` is the single hook after any committed change: reloads
widgets and pushes the watch snapshot.

## Counting (`CountdownCore/CountdownCounter.swift`, tested)

Pure: takes a `CountdownTiming`, `now` and a calendar (its `timeZone` is the one to
count in). Returns `.count(n, .sleeps/.days)`, `.today`, `.timeLeft`, or `.done`.

- **Sleeps** = calendar days between `startOfDay(now)` and `startOfDay(target)`.
  Tomorrow is 1 sleep even under 24 hours away. Zero is `.today`.
- **Days**: same number, "days" label.
- **Time left**: wall-clock components, so "same time tomorrow" is 1 day across a
  DST change. Without seconds it rounds **up** to the whole minute.
- **Sleeps, then time**: sleeps until the day, then time left.
- **Done**: timed = target passed; day-only = the whole day passed.
- Styles by type: day-only `auto/sleeps/days`; timed `auto/sleeps/timeLeft/sleepsThenTime`.
  Switching to day-only resets a time style to `auto`.
- **Resolution order**: widget's own setting → countdown's style → device default.
  A level that's `auto` or doesn't fit the countdown is skipped.
- **Device defaults have two slots** (`DeviceCountDefaults.timed` / `.dayOnly`),
  because "time left" has nothing to count to on a day-only countdown. iPhone
  sleeps/sleeps; iPad and watch time left/days. Stored per device in the App Group's
  UserDefaults, **never synced**. Settings > How to count here.
- **Note rotation**: whole days since a fixed reference, mod the list, so every note
  gets a turn. (`ordinality(of: .day, in: .era)` was not stable within a day; don't
  go back to it.) Day-of note takes over on the day; blank notes skipped.

## Widgets

- One `AppIntentConfiguration` widget per extension: pick **which countdown**
  (`CountdownEntity`; empty = next coming up) and **how to count** (`CountStyleOption`,
  Auto default). Each instance is configured separately.
- iOS families: small (the tag, also StandBy), medium (tag + dots + note), large
  (tag + note + 14-day strip + up to 3 unchecked items with `Button(intent:)`),
  Lock Screen circular/rectangular/inline.
- Large widget calendar: weekday letters, then two whole weeks ending with the
  target's week, starting on the device's **Weeks start on** choice (`WeekStart`,
  Settings > How to count here; Automatic follows the region). Past days get one
  soft stroke behind the number (an X on top hid it).
- Getting-ready list on the large widget waits for the countdown's **On widgets**
  choice (`ChecklistWidgetTiming`: always, a week, 3, 2, the day before, on the day;
  counted in sleeps). **Widgets only**: the app and watch always show the list, so a
  kid can look whenever she needs to. Snapshot field is optional so older watch
  payloads still decode.
- Tag title has 8pt extra side padding to clear the punched hole.
- `CountdownTimelinePlanner` (tested) decides entry dates: midnights for sleeps/days
  (a week ahead; also rotates the note), plus the done moment on the day; hourly when
  time left is over a day out, every minute in the last day (capped); with seconds
  on, a live `Text(timerInterval:)` plus the next midnight (note rotation, list
  appearing) and the done moment.
- Smart Stack relevance rises as the day gets close (`relevanceScore`; the entry
  stores a Float because `TimelineEntryRelevance` isn't Sendable).
- All iOS widget SwiftData access goes through `WidgetFetchActor` (one context), and
  it hands out `CountdownSnapshot` values, never models.

## Watch

**Data path: WatchConnectivity snapshot, not watch-side CloudKit.** Decided with
Kyra at the start. Reasons: the watch only reads in v1; counting happens at draw
time, so an old snapshot still counts correctly; watch widgets get no clean signal
after a watch CloudKit import.

- iPhone `WatchSyncService` builds a `WatchSnapshotPayload` (upcoming + done in the
  last 3 days, max 30) and sends it with `updateApplicationContext`, plus
  `transferCurrentComplicationUserInfo` when a complication is on the face. Pushed on
  every `CountdownChanges.didChange()`, at launch, on foreground, on CloudKit remote
  changes, and when the watch's install state changes. Unchanged lists aren't resent.
- Watch `WatchSessionReceiver` (**`nonisolated`**: WCSession calls back on a
  background queue, and a main-actor default would trap) saves to
  `WatchSnapshotStore` (JSON in the watch App Group) and reloads widgets. The app
  also wakes via `.backgroundTask(.watchConnectivity)`.
- Watch widget reads the file. Families: rectangular (Smart Stack, priority),
  circular, corner, inline. `recommendations()` returns `[]` on purpose: from watchOS
  26 that makes it configurable on the watch.
- Watch app is read-only: list → detail (tag, note, checklist).
- **Diagnostics**: phone Settings > Apple Watch (paired, installed, last sent, last
  problem, Send to Watch Now). Watch list shows grey status lines in **DEBUG only**.
- History: the first device run showed nothing on the watch even after reinstalling;
  it worked on the next run and the cause wasn't confirmed. Likely the phone briefly
  saw the watch app as not installed and had no reason to retry; there's now a
  resend on watch-state change and a forced Send Now.
- **Fallback if WC proves unreliable**: the pattern every sibling watch app uses
  (Quiz Me, Command It, Move It, Jot It): same iCloud container on the watch, SwiftData
  + CloudKit there, watch app writes the snapshot file for the widget. Also the answer
  if her watch turns out to be a Family Setup watch (WC needs a paired iPhone).

## Calendar

- "Pick from my calendar" on New Countdown only. Full access is requested **only on
  tap**, never at launch. Read-only; only the event ID and date are kept.
- There is **no limited/single-event read access** for calendars (unlike Photos):
  none, write-only, or full. The privacy alternative, not built yet: a "Create
  Countdown" App Intent so a Shortcut can pick the event and Shortcuts holds the access.
- Picker is shaped like Simply TBR's Libby import: sectioned list (This week, Next
  week, months), already-linked events greyed out under "Already a countdown".
- Picking **fills the form**; she still taps Save. No live sync.
- `CalendarMoveChecker` runs at launch and on foreground (only if access already
  granted). `decide(...)` is pure and tested. It only asks about changes the
  countdown shows:
  - a new day: always asked
  - same day, new time: asked for exact-time countdowns, recorded quietly for
    just-the-day ones
  - an all-day event that gains a time (known start was midnight): asked as
    "has a time now", and accepting switches the countdown to exact time
  - a timed event that becomes all day: recorded quietly, her time kept
  - under a minute: not a move
- "Keep it as is" records the new date. Several edits before the next check are one
  question about where the event is now; several countdowns queue one at a time.
- The alert's `isPresented` setter must stay a no-op (the buttons answer; acting
  there too answered the next queued move).
- Switching a countdown to exact time while its date sits at midnight sets 9 AM
  (`CountdownDraft.hasTimeChanged`), so it isn't done before the day starts.

## Settings, About and the parent gate

- Settings: Refresh Widgets (forces a watch push too), How to count here, Apple
  Watch, Help > Widgets (`WidgetsHelpView`, written for a kid), For grown-ups > About.
- About is the base package's `BaseAboutView`, **behind `ParentGated`**. Without the
  "other apps" list (`showsMoreApps: false`: live App Store fetch plus store links)
  and without the newsletter sign-up, both deliberate for a kid audience.
- Rule: **anything that leaves the app** (web, email, store) goes behind
  `ParentGated`. Kid-safe settings stay open. The calendar picker's "Open Settings"
  goes to the system Settings app, which is fine.
- `ParentGate.swift`: multiplication in words (6 to 9 tables), typed on a number
  pad. Open only while About is on screen: backing out locks it, opening a link and
  coming back doesn't. Not a lock: an older kid who can answer it is
  trusted. Candidate for the base package when a second app needs it.
- **Not in the Kids Category** (decided Dec 2026). Lifestyle, 4+, described as
  kid-friendly. The Kids Category picks an age band, adds review rules, and Apple
  holds an app to them even after leaving the category. Staying Kids-ready anyway:
  no analytics, no ads, no purchases, links gated, nothing sent to third parties.
- Countdowns are not locked. If parents ask, "lock the important ones" is a
  per-countdown toggle that reuses the same gate to edit or delete (see Later).

## Look

Palette in `CountdownCore/Palette.swift`: mulberry `#60364F`, slate `#405161`,
lavender `#AF9AA7` (**decoration only**, fails contrast as text), ivory `#F6F4F5`,
text `#2A1D24`. No pure black/white in the app (watch faces are black by nature).
The motif is her drawing: `CountdownTagView`, a tag tilted -5° with a hole at the
top left, name in handwriting, big number, small uppercase unit.

Fonts (`CountdownFonts.swift`): Playfair Display (numbers, titles), Nunito (body),
Caveat (names). **Not bundled yet**: `Font.custom` falls back to the system font. To
turn them on, add the .ttf files to each target and list them under `UIAppFonts`.
Lock Screen and watch-face views use system fonts on purpose.

## Testing

- Swift Testing, `xcodebuild … test -only-testing:SimplyCountdownTests`.
- **Boot the simulator first** (`xcrun simctl bootstatus <id> -b`): launching tests
  into a still-booting simulator fails with "Application failed preflight checks".
- Keep a test's `ModelContainer` alive for the whole test (store it on the suite).
  A context whose container was freed traps inside SwiftData.
- The app target defaults to MainActor; test suites touching app types may need
  `@MainActor`.
- Launch arguments (DEBUG): `-seedSampleData` fills an empty store with the preview
  samples; `-simulateDataLoadFailure` shows the failure screen.
- Devices: Kyra's iPhone + paired Apple Watch (same iCloud), a test iPad on its own
  Apple ID (fresh install, denied calendar, iPad defaults; can't test sync), and the
  Mac (Designed for iPad) for sync testing. Her daughter's devices can take
  development builds straight from Xcode.

## Before TestFlight / App Store

- **Deploy the CloudKit schema to production** in the CloudKit Console, or sync
  silently does nothing in the live app.
- Publish the website pages the About screen links to (`urlAppMainPage`,
  `urlPrivacyPolicy`, `urlTermsConditions` in `Extension-StringConstants-App.swift`,
  TBR's slug pattern), and add `appStoreURL` once there's an App Store ID.
- App icon (the asset is empty; the widget gallery shows a blank grid).
- Bundle the fonts (About already credits them).
- `PrivacyInfo.xcprivacy` lives in `CountdownCore/` so it lands in all four bundles
  (checked). Update it if a new required-reason API (file timestamps, disk space,
  boot time) comes in.
- Signing & Capabilities once per target so automatic signing registers the App
  Group and iCloud container.

## Later (not v1)

- Live Activity for the day itself (Lock Screen, Dynamic Island, watch Smart Stack).
- Native Mac app (would need an `EntrySidebar`, AppKit bits).
- Sharing a countdown between family members (revisit relationships vs UUID links).
- "Lock the important ones" so a toddler can't edit or delete them on a shared
  account: a per-countdown toggle, edited behind `ParentGated`. Only if asked.
- "Create Countdown" App Intent / Shortcuts action (also the calendar privacy option).
