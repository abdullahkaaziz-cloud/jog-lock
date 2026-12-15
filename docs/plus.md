# Jog for It Plus

Build 1.0 (3) added Jog for It Plus, an optional auto-renewing subscription, ported from Tilawah Key's F1. Build 1.0 (4)
moves to the model Tilawah Key was approved with on 14 Dec 2026 (its D104 and D105): the free plan locks one app at a time,
and Plus locks more. This page covers what the app does, what's set up outside it, what's declared to Apple, and the
sandbox.

## What the app does (Abdullah, 14 Dec 2026)
| | Free | Plus (£3.99 a month, £24.99 a year; 7 days free as an App Store offer) |
|---|---|---|
| Apps to lock | one at a time | as many as Screen Time allows (50), and whole categories |
| Websites, picked or typed in | no | yes |
| Run-only apps | no (ones chosen before stay, and can always be turned off) | yes |
| Running, distance checks, unlocking, banked minutes, borrowing, targets from 0.2 km, rest days, the 5K plan, lock buddies, time on apps, maps, share cards | yes, always | the same |
| The voice coach | Normal | also Chipmunk, Robot and Movie trailer |
| A run's kilometre splits | behind a blur | yes |
| The month in review, run reels, shoe mileage | no | yes |

- **The limit is held only where apps are chosen:** the Lock tab's picker, the first run's, run-only apps and typed
  websites (`ChoiceLimit` in JogLockCore, tested by `ChoiceLimitTests`; `LimitAsk` and `ChoiceLimitSheet` in the app).
  The lock itself (`LockCycle`, `LockShield`, the extensions, the widget) never hears of Plus, and CI fails if it does
  ("Plus stays out of the lock"). So Plus ending, or a store that's down, never locks or opens anything.
- **A pick past one app** asks which app to keep, with "Get Plus instead". If Plus starts from there, the pick is saved
  as it was made. A choice saved before (with Plus, or before this build) stands until it's changed: opening the picker and
  closing it unchanged asks nothing. While the apps are locked a pick can only add, so past the limit it offers "Keep them
  as they are" or Plus, never swapping the locked app for another.
- **Plus ending** opens nothing and locks nothing new. The Lock tab shows "Plus has ended" while more is locked than the
  free plan holds; after today's run, "Choose the app" keeps one and opens the rest.
- **The first run** holds the free plan too, but never offers Plus: its sheet only asks which app to keep. Plus is never
  offered in onboarding, after an unlock or on a shield (Tilawah Key's 4.3 lesson).
- **Where it's offered:** a tap on a Plus feature (a Plus voice, a run's splits, the month in review's Watch, Make a reel,
  Settings → Shoes, run-only apps, websites), the keep-one sheet, the Plus-ended card, and Settings' Plus card.
- **The free week's reminder:** a local notification a day before a free week that will renew turns into the plan, with
  the price. Only if notifications are already allowed; the app never asks for them for this (`PlusReminder`).
- **Who decides what someone has:** StoreKit on the iPhone, which works offline (`PlusAccess` in JogLockCore, tested by
  `PlusAccessTests`). While it hasn't answered, and in a build without the key, there's no limit and everything Plus adds
  is on. An Apple Account that bought Plus keeps what was last seen to the end of its term (three days past it if it
  renews). A refund ends it at once.
- **RevenueCat** only records purchases. Its SDK (`Vendor/RevenueCat`, Tilawah Key's reviewed copy) is linked into the
  app only. It starts only on Start or Restore, or when StoreKit already shows a Plus purchase. `PurchasesGate` then lets
  through only a receipt, the customer's information and attributes, to `api.revenuecat.com`, without the vendor
  identifier. The app never reads offerings or entitlements from it.
- **No key in the repository.** The public SDK key (`appl_…`) goes in `JogLockTracker/Secrets/revenuecat-public-key.txt`,
  which git ignores. Xcode bundles it from there. Without it, a build has no Plus and nothing is limited, so check it's
  there before archiving.

## Setup outside the app
1. **App Store Connect → Jog for It → Subscriptions:** group "Jog for It Plus", and two auto-renewable subscriptions in
   it. `com.abdullahaziz.JogLockTracker.plus.monthly` is £3.99 for 1 month; `com.abdullahaziz.JogLockTracker.plus.yearly` is
   £24.99 for 1 year. Each has an introductory offer, Free for 1 week, in all countries. Display names "Jog for It Plus
   Monthly" and "Jog for It Plus Yearly", description "Every app and website, voices, splits, reels", with a review
   screenshot (the paywall) and notes. Family Sharing off. The product
   IDs can't change: the app looks them up by these names.
2. **RevenueCat:** an App Store app for `com.abdullahaziz.JogLockTracker`, with both products and the entitlement `plus`.
3. **RevenueCat ← the In-App Purchase key** (Abdullah): the `.p8` from App Store Connect → Users and Access →
   Integrations → In-App Purchase, with its Key ID and the Issuer ID. One key serves every app on the account, so
   Tilawah Key's works if it was kept.
4. **App Store Server Notifications:** App Store Connect → App Information → Production and Sandbox Server URL =
   RevenueCat's URL for the app, Version 2.
5. **The public key on the Mac** (Abdullah): RevenueCat → API keys → the App Store app's public key, then
   `mkdir -p ~/Documents/jog-lock/JogLockTracker/Secrets && printf '%s' 'appl_…' > ~/Documents/jog-lock/JogLockTracker/Secrets/revenuecat-public-key.txt`.

## Declared to Apple
- **App Privacy**, which was "Data Not Collected": **Purchases → Purchase History** and **Identifiers → Device ID** (the
  random ID), for App Functionality and Analytics; with usage data (build 4, `docs/analytics.md`) also **Usage Data →
  Product Interaction** and **Other Usage Data**, and **Diagnostics → Other Diagnostic Data**, for Analytics. None is
  linked to identity or used for tracking. These match `JogLockTracker/PrivacyInfo.xcprivacy`.
- **Description:** Plus features marked, and the Terms of Use link (Apple's standard EULA).
- **Privacy policy** (the website's /privacy/): RevenueCat, what it gets and when, its DPA, how long it's kept and how to
  delete it.

## On the iPhone (sandbox)
A build installed from Xcode or TestFlight buys in Apple's sandbox: nothing is charged, and renewals are fast (a week is 3
minutes, a month 5, a year an hour). Sign in under Settings → Developer → Sandbox Apple Account.
