# Living Garden — native iOS pregnancy app

A calm, private pregnancy tracker built around a living garden that
grows week by week. Native SwiftUI, iOS 17+, no account, no ads, no
tracking, no paywall on safety tools. All data stays on the device.

## ⚠️ Safety flag — clinician review required

Week-by-week content (`LivingGarden/Content/WeekContent.swift`) is
general information drawn from the NHS week-by-week guide and ACOG's
"How Your Fetus Grows During Pregnancy", with source name, URL and
review date on every entry. It does **not** diagnose, screen or
reassure. **It must be reviewed and signed off by a qualified
clinician (midwife/obstetrician) before any public release.**
Warning-signs copy must route users to their maternity team /
emergency services, never to in-app reassurance.

## What's here

| Path | What |
|---|---|
| `LivingGarden/Models/Models.swift` | Codable models: `PregnancyProfile`, `LogEntry`, `Appointment`, `DoctorQuestion`, `KickSession`, `ContractionSession`, `DatingMethod` |
| `LivingGarden/Logic/WeekEngine.swift` | All date maths: gestational age, due date from LMP (+280d) or scan, trimester, days remaining. Calendar-day math, timezone/DST-safe. Foundation-only; also compiled into the widget |
| `LivingGarden/Content/WeekContent.swift` | Weeks 4–40, sourced (NHS/ACOG) with review dates |
| `LivingGarden/Store/GardenStore.swift` | `@MainActor ObservableObject`, JSON persistence in Application Support, pause/resume, delete-all, flagged sample data, App Group mirror for the widget |
| `LivingGarden/Views/`, `App/`, `Design/`, `Services/` | SwiftUI screens, app entry, design system, notification/Face ID services |
| `LivingGardenWidget/` | WidgetKit home-screen widget (week, drawn sprout, countdown) |
| `LivingGardenTests/` | Unit tests: date maths, DST/timezones, content coverage, store behaviour |
| `project.yml` | XcodeGen spec (app + widget + tests) |
| `codemagic.yaml`, `ci/` | Cloud-Mac build + tests + light/dark screenshots of every screen |

## Build

On a Mac:

```bash
brew install xcodegen
xcodegen generate
open LivingGarden.xcodeproj
```

Or push this folder to its own GitHub repo and run the Codemagic
workflow **"Living Garden iOS build, test and screenshots"**
(simulator build, no signing, no Apple Developer account needed).
Screenshots use `-screen <name>` launch arguments with flagged
sample data (week 24); see `ci/screens.txt`.

Bundle ID `com.example.livinggarden` and App Group
`group.com.example.livinggarden` are placeholders — change both
together before a signed release.

## Privacy in one line

On-device only: one JSON file in Application Support, no network,
no account, no analytics. Delete-everything is instant. Full text in
[PRIVACY.md](PRIVACY.md); design and safety rules in
[DESIGN.md](DESIGN.md).

## Tested / not tested

- **TESTED (static, this machine):** file structure, YAML validity,
  content coverage (weeks 4–40, sources present), CI script syntax,
  screen list. See the build report for the exact checks run.
- **NOT TESTED:** compilation, unit-test execution, simulator
  screenshots, widget rendering, Face ID, notifications — these need
  the Codemagic cloud-Mac run (no Xcode on the authoring machine).
  Nothing here is claimed working until that build is green.
