# App Review: notes and replies for Jog for It 1.0 (4)

Pasted into App Store Connect → 1.0 → App Review Information → Notes (under 4,000 characters; this is 3954).
The free-plan wording follows Tilawah Key's, which App Review accepted on 14 Dec 2026.

## Review notes

```
Jog for It is a running app with a deal: the apps a person picks stay closed until they've run their daily distance. It uses Screen Time (FamilyControls, individual authorization) on the user's own iPhone, for their own self-control only. No parental controls, no account and no sign-in.

The app is free to use. The free plan locks one app at a time; running, distance checks, unlocking, borrowing, banked minutes, plans, lock buddies and time on apps are all free. Jog for It Plus is an optional subscription (monthly or yearly, with a 7-day free trial for new subscribers). It locks more apps, whole categories and websites, and adds run-only apps, coach voices, kilometre splits, the month in review, run reels and shoe mileage. A missing, failed or lapsed purchase never locks or unlocks anything: the limit applies only when apps are chosen, and when Plus ends what's locked stays as it was.

TO TEST WITHOUT RUNNING
1. Finish the welcome screens. On "Locked by Apple's Screen Time", tap Continue and allow Screen Time, then choose an app. On the distance page, the minus button goes down to 0.2 km.
2. Open the chosen app: the shield says how far is left, with Run now and Close.
3. In Jog for It, Lock tab > Borrow 30 min opens the locked app at once (it adds 1 km to tomorrow's target).
4. To unlock by walking indoors: Today tab > switch Outdoor to Treadmill > Start run, and walk about 300 steps. A treadmill run counts steps, without GPS.
5. To see Plus: on the Lock tab, add a second app; or Settings tab > the Jog for It Plus card; or open a run > Make a reel. The paywall shows each plan's length and billed price, the free trial's terms, Restore, Terms of Use (Apple's standard EULA) and the Privacy Policy.

TO LIFT EVERY RESTRICTION
iPhone Settings > Screen Time > Apps with Screen Time Access > Jog for It > off, or delete the app. Either removes every shield at once.

HOW IT DIFFERS FROM STEP-COUNT BLOCKERS
It's a GPS run tracker first. Distance is checked against steps and motion, so a drive, a bike ride or a shaken phone doesn't count. Treadmill runs count at the runner's own stride, learned from outdoor runs. Daily, weekly and nine-week 5K plans with a voice coach; kilometres past the target bank time for a day off; run-only apps (say, a podcast app that opens only during a run); and lock buddies, whose runs open each other's apps through their own iCloud.

PERMISSIONS, EACH ASKED IN CONTEXT
- Screen Time: to lock the apps the user picks (after one Continue screen in the first run).
- Notifications: to say when apps open, and so a shield's Run now button can bring the user to the app.
- Location While Using: only during a run the user starts. Background location keeps measuring with the screen locked (shown by the location indicator). It never leaves the iPhone.
- Motion & Fitness: steps are checked against GPS. If refused, runs are recorded but don't unlock apps; the app says so and offers Settings.
- Background audio: only the optional voice coach during a run.
- Background remote notifications: silent CloudKit updates for lock buddies.
- Photos (add only): saving a run card when the user taps Save.

USAGE DATA
The first run asks once whether to share usage data, with two equal buttons; nothing is sent before a yes, and Settings > Privacy turns it off. Events go to PostHog in the EU with a random ID. Never runs, routes, location, distances, steps, health data, app names or the IP address.

LOCK BUDDIES (OPTIONAL)
Two people link their locks through their own iCloud; there is no server of ours. To try it: two iPhones on different iCloud accounts, Lock tab > Lock buddy > Make a team, then open the link on the second iPhone. Each phone shares only a first name the user types and today's distance. Either person can leave at any time, which puts their lock back on their own running; a team never locks apps already open that day. Without iCloud, the screen says so and the rest of the app works.
```

## Replying to App Review

Answer in Resolution Center the same day, in one message. Answer the question first, then the three standing facts. Never
argue: if a change is asked for, say what changed and in which build.

```
Hello,

Thank you for reviewing Jog for It.

[The answer to their question, in one or two sentences.]

To test without running: Lock tab > Borrow 30 min opens the locked app straight away, and a treadmill run (Today > Treadmill > Start run) counts steps, so walking around adds distance.
To remove every restriction: iPhone Settings > Screen Time > Apps with Screen Time Access > Jog for It > off, or delete the app.
The app is free to use: the free plan locks one app at a time, and running and unlocking never depend on a purchase. Jog for It Plus is optional.

If it would help, I can send a screen recording of a real run, a lock and an unlock.

Best regards,
Abdullah Aziz
```

Lines for the usual questions:
- **4.3(a), spam or a copy of another app:** "Jog for It is a GPS run tracker first: distance is checked against steps and
  motion, so a drive or a shaken phone doesn't count. It also measures treadmill runs at the runner's own stride, has
  daily, weekly and nine-week 5K plans with a voice coach, run-only apps, and lock buddies who unlock each other's apps.
  The other app on this account, Tilawah Key, is a Qur'an reading app with its own code for reading and recognition."
- **5.1.1(iv), permission screens:** "The only screen before a permission request is the Screen Time page in the first
  run. It has one Continue button, which always opens iOS's request. Location and Motion & Fitness are asked for when the
  first outdoor run starts. If a permission is refused, the app carries on and offers Settings. The question on usage data
  is the app's own, with two equal answers, and nothing is sent before a yes."
- **2.1, the subscriptions couldn't be found:** "Settings tab > the Jog for It Plus card opens the paywall, as does adding
  a second app on the Lock tab. Both subscriptions are attached to this version."
- **4.10:** "Plus is a bundle of the app's own features: more apps, categories and websites to lock, run-only apps, coach
  voices, kilometre splits, the month in review, run reels and shoe mileage. The free plan locks an app, and running,
  unlocking, borrowing and the plans are free. A lapsed or failed purchase never locks or unlocks anything." (If 4.10 is
  still raised: the extras-only model, where every lock feature is free, is in build 1.0 (3) and can come back in a day.)
- **5.1.3, health data:** "The app doesn't use HealthKit. Motion & Fitness steps are read during a run to check distance,
  stay on the iPhone and are never sent anywhere, including usage data. Lock buddies share only today's distance, which
  the user chooses to share, through their own iCloud."
- **5.1.2, usage data:** "Usage data is sent only after the user says yes, events only, to PostHog in the EU with a random
  ID: no runs, routes, location, steps, health data, app names or IP address. Settings > Privacy turns it off."
