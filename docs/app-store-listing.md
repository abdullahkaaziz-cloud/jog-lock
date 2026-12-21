# App Store listing for Jog for It 1.0 (build 4)

What App Store Connect should say once the free plan locks one app (15 Dec 2026). Changed from build 3's listing:
the subtitle and the first two screenshots no longer echo "RunFirst: Walk to Unlock Apps" ("Run first. Scroll
later."), the keywords drop "app blocker" and "focus" (Tilawah Key's 4.3 lesson), and the description marks what Plus
adds, with its terms.

**In App Store Connect on 15 Dec 2026:** everything below is saved. Build 1.0 (4), archived from `d7ad82c`, is
uploaded and attached to version 1.0 in place of build 2. The five screenshots are replaced. Both subscriptions' review
screenshot is build 4's paywall. Release stays manual. Abdullah presses Add for Review and Submit.

## App Information
- **Name:** Jog for It
- **Subtitle (25 of 30):** A running app with a deal

## Version 1.0
**Promotional text (155 of 170):**
Pick the app that eats your day. It stays closed until you've run today's distance, checked against your steps, so a drive or a shaken phone doesn't count.

**Keywords (96 of 100):**
running,5k,run tracker,jogging,run plan,screen time,habit,treadmill,doomscrolling,GPS,motivation

**Description:**
```
Jog for It is a running app with a deal: the app you choose stays closed until you've run today's distance.

THE DEAL
• Pick the app that eats your day. It stays closed until today's run is done, then stays open until 4 am.
• Every kilometre past your target banks 15 minutes for a day you can't run.
• A daily distance, a weekly one, or a nine-week 5K plan with a voice coach calling your run and walk intervals. Rest days included.

DISTANCE YOU CAN TRUST
• GPS cleaned the way serious running apps do it.
• Every metre is checked against your steps and motion: a car, a bike or a shaken phone doesn't count.
• On a treadmill, your steps count at your own stride, learned from your outdoor runs.

MORE THAN A LOCK
• A running track that fills as you go, on screen and on the lock screen.
• Route maps, and your runs by week, month and year.
• A share card for every run.
• Lock buddies: run with a friend, and your apps open when you've both run.

JOG FOR IT PLUS (OPTIONAL)
The free plan locks one app at a time. Plus, a subscription, adds:
• Every app, category and website you want to lock
• Run-only apps: a podcast or music app that opens only while you run
• Coach voices: Chipmunk, Robot and Movie trailer
• Kilometre splits, your month in review, 10-second run reels and shoe mileage
Plus is monthly or yearly, with a 7-day free trial for new subscribers. Payment is charged to your Apple Account when you confirm, or when the free trial ends. It renews automatically unless cancelled at least 24 hours before the end of the current period. Manage or cancel it in your Apple Account's subscriptions.

PRIVATE BY DESIGN
• Your runs and routes stay on your iPhone. No account, no ads. A lock buddy sees only your first name and today's distance.
• Usage data is shared only if you say yes, and never your runs, routes or apps.
• Screen Time keeps the apps you lock private, even from us.

Terms of Use: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://abdullahkaaziz-cloud.github.io/jog-lock/privacy/
```

**Screenshots (6.3-inch, 1206 × 2622):** made by `.github/workflows/screenshots.yml` (one made-up locked site, as on
the free plan) and framed by `Tools/frame_screenshots.py`: 1 "THE DEAL / Your app opens when you've run.", 2 "KM DONE /
Today's run counted. Open till 4 am.", 3 "HONEST KM", 4 "YOUR RULES" (run-only apps carry the PLUS badge), 5 the welcome
screen (a runner, no padlock). They're under Product Page Information → App Previews and Screenshots → iPhone with
Dynamic Island (medium display). That tab only shows when the window is wide; in a narrow one only "Header and Search
Results" is visible. Screenshots now live in Asset Library: removing one from the version keeps it there (build 2's
five are still in it, unused).

**App Review Information → Notes:** `docs/app-review.md`. Attach a short screen recording of a real run that ends in an
unlock, if there is one.

**Subscriptions with this version:** the version page no longer has an In-App Purchases section. The first
subscription group goes in with an app version: press Add for Review on Plus Yearly and Plus Monthly (or on the group),
then on version 1.0, then Submit for Review.

## Subscriptions (group "Jog for It Plus")
- Display names: "Jog for It Plus Yearly", "Jog for It Plus Monthly". Description (44 of 55): "Every app and website,
  voices, splits, reels".
- Review notes, on each: "The free plan locks one app at a time. Plus locks more apps, whole categories and websites,
  and adds run-only apps, coach voices (Chipmunk, Robot, Movie trailer), kilometre splits, the month in review, run
  reels and shoe mileage. To find it: on the Lock tab, add a second app; or Settings tab > the Jog for It Plus card; or
  open a run > Make a reel. Running and unlocking never depend on it. The screenshot is the paywall."
- Review screenshot, on each: build 4's paywall (`raw/6-paywall.png` on the `screenshots` branch, 1320 × 2868).

## App Privacy
Data Collection: Purchases → Purchase History (App Functionality, Analytics); Identifiers → Device ID (App Functionality,
Analytics); Usage Data → Product Interaction (Analytics) and Other Usage Data (Analytics); Diagnostics → Other Diagnostic
Data (Analytics). Each **not linked** to the user and **not** used for tracking. Nothing else.

## TestFlight (15 Dec 2026)
- Test Information saved: beta description, feedback email, privacy policy, contact, the build 4 review notes, no sign-in.
- Groups: "Internal" (needed before an external group can exist; no testers) and "Testers" (external).
- Build 1.0 (4) is in "Testers" with What to Test, sent to Beta App Review on 15 Dec.
- Public link, open to anyone, no tester limit: https://testflight.apple.com/join/jY78BxYY. It works once Beta App Review
  approves the build. Later builds of 1.0 added to the group usually need no new review.
