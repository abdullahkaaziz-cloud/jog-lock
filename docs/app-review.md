# App Review: notes and replies for Jog for It 1.0 (3)

Pasted into App Store Connect → 1.0 → App Review Information → Notes (under 4,000 characters).

## Review notes

```
Jog for It is a running app: the apps and websites a person picks stay closed until they've run their daily distance. It uses Screen Time (FamilyControls, individual authorization) on the user's own iPhone, for their own self-control only. It has no parental controls and no account or sign-in.

TO TEST WITHOUT RUNNING
1. Finish the welcome screens. On "Locked by Apple's Screen Time", tap Continue and allow Screen Time, then choose one or two apps or type a website.
2. Open a chosen app: the shield says how many km are left, with Run now and Close.
3. In Jog for It, Lock tab > Borrow 30 min opens the locked apps at once (it adds 1 km to tomorrow's target).
4. A treadmill run (Today > Outdoor > Treadmill > Start run) counts steps, so walking around with the iPhone adds distance without GPS.

TO LIFT EVERY RESTRICTION
iPhone Settings > Screen Time > Apps with Screen Time Access > Jog for It > off, or delete the app. Either removes every shield at once.

PERMISSIONS, EACH ASKED IN CONTEXT
- Screen Time: to lock the apps the user picks (after one Continue screen in onboarding).
- Notifications: to say when apps open, and so a shield's Run now button can bring the user to the app.
- Location While Using: only during a run the user starts. Background location keeps measuring with the screen locked (shown by the location indicator). It never leaves the iPhone.
- Motion & Fitness: steps are checked against GPS so a drive, a bike ride or a shaken phone doesn't count. If refused, runs are recorded but don't unlock apps; the app says so and offers Settings.
- Background audio: only the optional voice coach during a run.
- Background remote notifications: silent CloudKit updates for lock buddies.
- Photos (add only): saving a run card or reel when the user taps Save.

JOG FOR IT PLUS (submitted with this version)
An optional auto-renewing subscription, monthly or yearly, with a 7-day free trial for new subscribers. It adds coach voices (Chipmunk, Robot, Movie trailer), kilometre splits, the month in review, run reels and shoe mileage. Everything the lock does is free: Plus doesn't sell Screen Time access (4.10), and a missing or lapsed purchase never keeps an app locked. To see the paywall: Settings tab > the Jog for It Plus card, or open a run and tap Make a reel. It shows the plan, its length and billed price, the free trial's terms, Restore, Terms of Use (Apple's standard EULA) and the Privacy Policy. Purchases go through the App Store; RevenueCat records them (the receipt and a random ID).

LOCK BUDDIES (optional) use each person's own iCloud through CloudKit sharing, so testing them needs two devices with different iCloud accounts. There is no server of ours.

iPhone only.
```

## Replying to App Review

Answer in Resolution Center the same day, in one message. Answer the question first, then the three standing facts. Never argue: if a change is asked for, say what changed and in which build.

```
Hello,

Thank you for reviewing Jog for It.

[The answer to their question, in one or two sentences.]

To test without running: Lock tab > Borrow 30 min opens the locked apps straight away, and a treadmill run (Today > Treadmill > Start run) counts steps, so walking around adds distance.
To remove every restriction: iPhone Settings > Screen Time > Apps with Screen Time Access > Jog for It > off, or delete the app.
Jog for It Plus is optional. It adds coach voices, splits, the month in review, reels and shoe mileage; the app lock is free and never depends on a purchase.

If it would help, I can send a screen recording of a real run, a lock and an unlock.

Best regards,
Abdullah Aziz
```

Lines for the usual questions:
- **4.3(a), spam or a copy of another app:** "Jog for It unlocks apps by distance that's checked against steps and motion, so a drive or a shaken phone doesn't count. It also measures treadmill runs at the runner's own stride, has a nine-week 5K plan with a voice coach, and lock buddies who unlock together. The other app on this account, Tilawah Key, is a Qur'an reading app with its own code for reading and recognition."
- **5.1.1(iv), permission screens:** "The only screen before a permission request is the Screen Time page in onboarding. It has one Continue button, which always opens iOS's request. Location and Motion & Fitness are asked for when the first outdoor run starts. If a permission is refused, the app carries on and offers Settings."
- **2.1, the subscriptions couldn't be found:** "Settings tab > the Jog for It Plus card opens the paywall. Both subscriptions are attached to this version."
- **4.10:** "Plus sells the app's own running features: coach voices, splits, the month in review, reels and shoe mileage. Every Screen Time feature is free."
- **5.1.3, health data:** "The app doesn't use HealthKit. Motion & Fitness steps are read during a run to check distance, stay on the iPhone and are never used for advertising. Lock buddies share only today's distance, which the user chooses to share, through their own iCloud."
