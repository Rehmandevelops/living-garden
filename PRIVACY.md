# Living Garden — privacy

**Short version: your data never leaves your phone.**

## What the app stores, and where

Everything you enter — due date and how it was worked out, journal
logs (symptoms, weight, mood, notes), appointments, questions for
your doctor, kick-count and contraction sessions, and your settings
(theme, Face ID lock, notification preference, paused state) — is
stored in a single JSON file in the app's Application Support folder
on this device. The home-screen widget reads only the due date and
paused flag from the app's shared App Group container on the same
device.

## What the app does not do

- No account, no sign-in, no email collection.
- No network requests in v1 — nothing is uploaded, synced or shared.
- No analytics, no advertising, no tracking, no third-party SDKs.
- No selling or sharing of data, de-identified or otherwise.
- No employer, insurer or health-plan channel.
- Face ID (if you turn it on) is checked by iOS on-device; the app
  never sees your face or biometric data.

## Your controls

- **Pause tracking** stops week updates and cancels every pending
  notification immediately, while keeping your data in case you
  return to it.
- **Delete everything** erases all stored data from the device,
  including the widget's copy, in one step. There is no server copy
  to delete because there is no server.
- **Export** creates a summary you choose to share (e.g. with your
  midwife) through the iOS share sheet. Nothing is sent unless you
  send it.
- **Discreet notifications** (on by default) keep pregnancy wording
  off your lock screen.

## If this changes

Any future feature that would move data off the device (sync,
backup, sharing) will be opt-in, explained before it is enabled,
and reflected in an updated version of this document and the App
Store privacy label before release.

## Medical disclaimer

Living Garden provides general information only, sourced from the
NHS and ACOG with links and review dates shown in the app. It is
not medical advice and does not diagnose, screen or reassure. For
anything that worries you, contact your midwife, doctor or
maternity unit — or emergency services if it is severe.
Content requires review by a qualified clinician before public
release (see DESIGN.md).
