# Changelog

All notable changes to **Art Seminar** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

- Verify signed `v1.1.0` APK on a physical Android phone over mobile data (`docs/screenshot_about_release.png`).
- Attach a two-minute walkthrough screen recording of the full 7-screen flow.

## [1.0.0] — in preparation

### Added

- `lib/features/agenda/` (`AgendaSlot`, `SlotFormat`, `AgendaTiming`, `AgendaRepository`, `HttpAgendaRepository`, `FakeAgendaRepository`, `AgendaModel`, `AgendaScreen`, `SlotFormScreen`) with 45-minute seminar limit/overtime calculation, artwork join via `getByIds`, adaptive `600 px` layout, field validation, unsaved-changes confirmation, and 14 new unit/widget/integration tests.
- `lib/core/storage/` concrete implementations (`DeviceSession`, `DeviceProfile`, `DeviceCatalogue`) with 3 unit tests preserving keys `seminar.session`, `seminar.profile`, and `artworks.json`.
- Third bottom-navigation tab («Программа») and `onAdd` flow from `DetailScreen` to `SlotFormScreen` in `AppShell`, plus `AGENDA_HOST` / `AGENDA_PATH` in `Env` and `AboutScreen`.
- `env/local.json`, `env/prod.json`, debug-only `network_security_config.xml`, gallery launcher icons, Android 12+ splash, release signing setup in `android/app/build.gradle.kts`, and `docs/keytool_cert.txt`.

### Fixed

- Serialize agenda updates and refreshes, recover interrupted reordering when the server is reachable, and clear missing museum entries.
- Validate calendar dates, protect pending saves, return the saved server record and support individual slot reads.
- Require release signing credentials and prevent requests to an unconfigured production host.
- Extracted device storage implementations out of feature folders into `lib/core/storage/` for shared use across `account`, `artworks`, and `agenda`.
