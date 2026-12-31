# Living Garden — design & safety spec

## The idea

One living garden, every screen. The pregnancy is a garden that
grows across 40 weeks: a sprout becomes a plant, then a small tree
in bloom. Today shows the garden at this week's growth; Timeline is
the garden through the seasons (trimesters); Log, Tools and More
live inside the same world — same sky, soil, light (day/night by the
user's clock, with Auto/Day/Night override), never plain renamed
lists. Art never sits on text; each screen has one job and one
primary action, reachable in ≤3 taps.

Positioning (from `~/workspace/pregnancy-garden/competitor-study.md`):
calm garden world + fully private on-device + no ads/account/paywall
on safety tools + clinician-sourced content with links/review dates
+ loss pause + discreet notifications + home widget. The big free
apps have ads/tracking; the beautiful ones paywall tools; nobody
owns this combination.

## Tabs

- **Today** — garden at current growth, week/day, size comparison,
  this week's sourced note, countdown.
- **Timeline** — weeks 4–40 as a growing path through three
  trimester seasons; tap a week for its sourced entry.
- **Log** — daily journal: symptoms, weight, mood, note. Personal
  record only; the app never interprets it.
- **Tools** — kick counter, contraction timer, appointments,
  questions for the doctor. Free, always — never paywalled.
- **More** — export summary, settings (theme, Face ID lock,
  discreet notifications), privacy, warning signs, pause/delete.

## Content & safety rules (non-negotiable)

1. **Sources on everything.** Every week entry shows source name
   (NHS / ACOG), a link, and the review date. Content lives in
   `WeekContent.swift`; trusted sources are recorded in the
   competitor study.
2. **General information only.** No measurements, no precise
   developmental claims, no diagnosis, no screening, no reassurance
   ("this is normal" / "nothing to worry about" are banned phrases —
   a unit test enforces this). "Some people notice…" is the register.
3. **Clinician sign-off before release.** ⚠️ All medical-adjacent
   copy — week content, warning signs, kick/contraction guidance —
   must be reviewed by a qualified clinician (midwife/obstetrician)
   before any public release. Until then this is a demo.
4. **Warning signs route out, never in.** Bleeding, fluid leaking,
   reduced/changed movements, severe pain/headache, vision changes,
   sudden swelling, fever, regular contractions before 37 weeks,
   chest pain/breathing difficulty, fainting/seizure, thoughts of
   self-harm → "call your midwife/maternity unit now; emergency
   services if severe". The app never judges a kick count or a
   contraction pattern.
5. **Loss pause.** One tap pauses everything: `GardenStore`
   posts `.gardenPauseTracking`, Services cancel all pending
   notifications, week updates and the widget go quiet. Data is
   kept unless the user separately chooses delete-everything.
   No congratulatory copy can fire after a pause.
6. **Discreet by default.** Notification text never mentions
   pregnancy unless the user turns discreet mode off. Optional
   Face ID lock. Inclusive wording — no assumed partner or gender.

## Data & architecture

- `GardenStore` is the single source of truth (`@MainActor`,
  `ObservableObject`), persisted as one JSON file in Application
  Support. Empty start; sample data is flagged (`isSampleData`)
  and labelled "Sample" in every record.
- `WeekEngine` owns all date maths: calendar-day arithmetic
  (DST/timezone-safe), gestational age clamped 0…294 days,
  LMP + 280 days, scan dating, NHS trimester boundaries
  (≤12 / 13–27 / 28+). The widget compiles the same file.
- Widget reads the due date + pause flag from the App Group suite
  `group.com.example.livinggarden`; without a profile it shows a
  labelled sample week, and while paused it shows no week at all.
- Screenshots: DEBUG `-screen <name>` launch arguments open each
  screen with flagged sample data; CI photographs all of them in
  light and dark (`ci/screens.txt`).

## Tested / not tested

- **TESTED (static):** structure, YAML, content coverage/sources,
  banned-phrase scan, CI syntax.
- **NOT TESTED:** compile, unit tests, screenshots, widget, Face ID,
  notifications — pending the Codemagic cloud-Mac build. Art quality
  against the garden reference is judged from those screenshots,
  not asserted here.
