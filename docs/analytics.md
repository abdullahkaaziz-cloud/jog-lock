# Usage data (PostHog)

Added in build 1.0 (4), at Abdullah's request on 14 Dec 2026: how people use the app, how the first run goes, and what goes
wrong. It's Tilawah Key's A1 design (its D102 and D103) with Jog for It's events, and the same reviewed copy of PostHog's
SDK (`Vendor/PostHog`, 3.93.0).

## The rules
- **Only after a yes.** The first run asks once, right after the welcome: "Share usage data" or "Don't share", one tap
  each. Settings → Privacy has the switch. Without a yes the SDK isn't even started, and a no deletes its queue and ID.
- **Events only.** No screen views, taps, session replay, feature flags, surveys, crash reports or person profiles. No
  location lookup, and PostHog's project discards the IP address.
- **Nothing about a run, a place or a person.** Every property is a yes or no, a count, or a word from a fixed list
  (`AnalyticsFilter` in JogLockCore, tested by `AnalyticsTests`). Never a route, location, distance, pace, time, steps or
  health data; never which apps or websites are locked; never a name, buddy, iCloud ID or error text.
- **One way out.** Only `JogLockTracker/Analytics.swift` imports PostHog (CI checks), linked into the app only, never the
  extensions (CI checks the binaries). `AnalyticsGate` lets out only `POST https://eu.i.posthog.com/batch` with a yes.
- **It can't touch a run or the lock.** `Analytics.send` returns nothing, throws nothing and waits for nothing; the SDK
  runs off the main thread.
- **No token, no data.** PostHog's project token (public and write-only) goes in
  `JogLockTracker/Secrets/posthog-project-token.txt`, which git ignores and Xcode bundles. Without it nothing is asked or
  sent. Check it's there before archiving, with the RevenueCat key beside it.
- `variant` is `xcode` for builds run from Xcode and `release` for TestFlight and the App Store: filter on
  `variant = release`.

## The events
| Event | Properties | Sent when |
|---|---|---|
| `app_opened` | | the app comes to the front |
| `onboarding_step_viewed` | `step`: screen_time, apps, distance, ready | a first-run page opens (after the question) |
| `onboarding_completed` | `plan`, `goal` (a band), `lock_set_up`, `rest_days` | the first run ends |
| `screen_time_permission` | `result`, `place` | Screen Time is asked for in the first run |
| `location_permission` | `result`: allowed, refused, approximate | iOS asks, as the first outdoor run starts |
| `motion_permission` | `result`: allowed, refused, unavailable | the run iOS asked during ends |
| `apps_chosen` | `apps`, `categories`, `websites` (counts), `place` | a choice is saved |
| `free_limit` | `kind`, `answer`: kept, plus, closed; `place` | the free plan's one-app question is answered |
| `run_started` | `mode`: outdoor, treadmill; `locked` | a run starts |
| `run_finished` | `mode`, `outcome`: goal_met, stopped_early, not_counted | a run ends |
| `run_problem` | `kind`: location_off, approximate_location, location_stopped, motion_off, no_step_counter, vehicle, steps_dont_match, log_failed | something stops a run counting |
| `apps_unlocked` | `by`: run, buddy | the lock opens for the day |
| `borrowed`, `banked_minutes_used` | | Borrow or Use banked minutes works |
| `lock_stopped` | `reason`: turned_off, access_lost | the lock is turned off, or Screen Time access goes |
| `plan_changed` | `plan`, `goal` (a band) | the plan is saved changed |
| `run_shared` | `kind`: card, reel; `action`: share, save | Share or Save to Photos |
| `buddy_team` | `change`: created, joined, left | lock buddies |
| `paywall_viewed`, `paywall_closed` | `source`; `result`: dismissed, purchased, restored | the paywall opens and closes |
| `trial_started`, `subscription_started`, `subscription_ended` | `plan`; `from_trial`, `was_trial` | Plus starts, a free week turns paid, Plus ends |

Every event also carries `$app_version` ("1.0 (4)"), `$device_model`, `$os_version` and `variant`, and nothing else.

## PostHog's project
EU Cloud, project "Jog for It" in Abdullah's organisation (separate from Tilawah Key's). Settings: Discard client IP data on,
session replay and autocapture off (the app wouldn't send them anyway). Data is kept for PostHog's plan period (a year on
the free plan).

## App Privacy in App Store Connect
Data Collection: these five, each **not linked** to the user and **not** used for tracking, as the app's privacy manifest
says: Purchases → Purchase History (App Functionality, Analytics); Identifiers → Device ID (App Functionality, Analytics);
Usage Data → Product Interaction (Analytics) and Other Usage Data (Analytics); Diagnostics → Other Diagnostic Data
(Analytics). Nothing else: no location, no fitness or health data, no contacts, no user content.
