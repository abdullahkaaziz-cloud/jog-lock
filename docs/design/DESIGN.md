# Race Day · Track

Jog for It's look: warm paper, ink and track red, with your progress drawn round
a 400 m running track. Chosen on 25 November 2026 from three directions and
five Race Day variations (canvas page "Directions"). All 32 screens are on the
canvas page "App screens": https://claude.ai/artifact/LamBcR6W76sUgBGoQqtjHj

## Decisions

- Light look only (`UIUserInterfaceStyle` Light). The paper and ink are the brand.
- Four tabs: Today, Runs, Lock, Settings. The plan opens from the "3 km a day"
  button on Today.
- Card layout: rounded cards and chips on paper.
- The receipt idea lives where it fits: the weekly time on apps report (PAID
  stamp) and a Receipt style for share cards.

## Tokens (`JogLockTracker/Design/Theme.swift`)

| Name | Hex | Use |
|---|---|---|
| `JL.paper` | #F3EFE6 | screen background |
| `JL.card` | #FFFDF8 | cards, lists, sheets |
| `JL.sand` | #E7E1D5 | chips, quiet buttons |
| `JL.infield` | #E9E2D3 | inside the track |
| `JL.line` | #CFC6B6 | hairlines, dashed rules |
| `JL.ink` | #17140F | text, progress, ink buttons |
| `JL.ink2` | #5E584F | secondary text |
| `JL.red` | #C8321A | the track, primary buttons |
| `JL.redText` | #A82A14 | red words on paper |
| `JL.redOnInk` | #E0482C | red marks on ink |

Type: Archivo cut into three fixed fonts (`JogLockTracker/Fonts`, made by
`Tools/fonts/make_fonts.py` from Google's variable Archivo, SIL Open Font
License). `Font.jlDisplay` (black, 122% width) for big numbers,
`Font.jlDisplayItalic` for the unlock moment, `Font.jlHeading` (extra bold,
112% width) for headings and button labels in capitals. Everything else is the
system font (SF Pro). Numbers use tabular digits.

## The track (`JogLockTracker/Design/Track.swift`)

A stadium: red lanes with two thin white lane lines, an infield, and your
progress drawn in ink round the inner lane, clockwise from the white
start/finish line, with a runner dot at the head. Horizontal on Today, tall
during a run. Styles: `track` (red), `done` (full loop, ink infield),
`rest` (sand, dashed lines), `paused` (sand, grey progress), `intervals`
(ink infield, progress as usual, for the 5K plan's runs and walks). The geometry
(`TrackGeometry` in JogLockCore) is tested on Linux.

## Components (`JogLockTracker/Design/`)

- Buttons: `.jlPrimary` (red pill, 58 high, capitals), `.jlInk`,
  `.jlOutline`, `.jlChip` (sand, two lines), `.jlSmall`.
- `JLCard`, `SectionLabel`, `JLListRow`, `AppTiles` (icons of the chosen apps
  from Screen Time), `WeekBars`.
- Tab bar, toolbars and sheets are the system ones: Liquid Glass on iOS 26 and
  later, the classic look on iOS 18.

## After a run

The run screen covers the tabs until the run is saved. A run that unlocked
the apps then shows the unlock moment (red, UNLOCKED in italics, the run's
day, distance and time), otherwise its summary: the route on a muted map,
how it was counted, the shoes, Share card and Make a reel. Share cards come
in three styles, Track, Route and Receipt; the reel is drawn on a paper map
and only opens the lock if the run met its target.

## First launch

Five steps: welcome, apps (Screen Time's picker; websites too), distance
(or the 5K plan) and rest days, permissions (Screen Time, location,
motion, notifications, each with why), and a summary. The apps are only
locked by LOCK MY APPS at the end. Anyone with the lock on, runs saved or a
distance set is marked done and never sees it.

## Outside the app

- Shields: a locked app is track red with the app's mark (a track with the
  run drawn round it and the runner's dot, as on the icon), "TikTok is 1.8 km away" and a line that changes
  each minute, and a paper Run now button. A run-only app is warm paper
  with ink, "Spotify is for runs" and a red Run now.
- Live Activity: on the lock screen, a paper card with the time, "0.57 KM
  TO TIKTOK" and the run as a red lane filling with ink up to the runner.
  In the Dynamic Island, a red dot for running, the distance left, and a
  red progress ring when it's at its smallest. The widget extension carries
  the Display and Heading fonts, and `Theme.swift` lives in `Shared/` so it
  uses the same colours.

## Behaviour the design adds

Onboarding · hold to finish a run · Receipt share card · red shield with
Jog Lock's own icon · run-only switch on the Lock tab · "Run more" on an
unlocked day.

## The app icon

`docs/design/app-icon.svg` (rendered to `AppIcon.png` with `rsvg-convert -w 1024`): warm paper, the red
track with its lane lines and white start line, the run drawn in ink round the inner lane and the runner's
dot at its head. No padlock: padlocks are the default icon of apps that lock other apps.
