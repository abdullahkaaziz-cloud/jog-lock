# Jog for It Plus

Build 1.0 (3) adds Jog for It Plus, an optional auto-renewing subscription, ported from Tilawah Key's F1. This page covers
what the app does, what's set up outside it, what's declared to Apple, and the review notes.

## What the app does
| | Free | Plus (£3.99 a month, £24.99 a year; 7 days free as an App Store offer) |
|---|---|---|
| Locking apps and websites, run-only apps, targets, rest days, the 5K plan, banking and borrowing, lock buddies, runs, maps, share cards | yes, always | the same |
| The voice coach | Normal | also Chipmunk, Robot and Movie trailer |
| A run's kilometre splits | behind a blur | yes |
| The month in review, run reels, shoe mileage | no | yes |

- **Where it's offered:** only where someone taps a Plus feature (a Plus voice, a run's splits, the month in review's
  Watch, Make a reel, Settings → Shoes), or Settings' Plus card. Never in onboarding, after an unlock or on a shield.
- **Who decides what someone has:** StoreKit on the iPhone, which works offline (`PlusAccess` in JogLockCore, tested by
  `PlusAccessTests`). While it hasn't answered, and in a build without the key, what Plus adds is on. An Apple Account
  that bought Plus keeps what was last seen to the end of its term (three days past it if it renews). A refund ends it at once.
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
   Monthly" and "Jog for It Plus Yearly", with a review screenshot (the paywall) and notes. Family Sharing off. The product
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
  random ID). Both are not linked to identity and not used for tracking, for App Functionality and Analytics. These match
  `JogLockTracker/PrivacyInfo.xcprivacy`.
- **Description:** Plus features marked, and the Terms of Use link (Apple's standard EULA).
- **Privacy policy** (the website's /privacy/): RevenueCat, what it gets and when, its DPA, how long it's kept and how to
  delete it.

## On the iPhone (sandbox)
A build installed from Xcode or TestFlight buys in Apple's sandbox: nothing is charged, and renewals are fast (a week is 3
minutes, a month 5, a year an hour). Sign in under Settings → Developer → Sandbox Apple Account.
