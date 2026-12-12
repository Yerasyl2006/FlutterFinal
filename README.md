# Qadam Events

Qadam helps students and community members discover events, join an experience and meet the people behind it.

**Team:** Tasbolat Yerassyl and Abiev Bekarys. This is a new Flutter implementation from the supplied product description, organized for the Final Project. It is not a migration verified against the original Android source, because that source was not supplied. Lab 2 is not treated as a separate deliverable.

## Start here

Requires Flutter 3.29 / Dart 3.7 or a compatible newer SDK, Android SDK 35 and Java 17. Exact dependencies are recorded in `pubspec.lock`.

```powershell
cd C:\dev\QadamEvents
flutter pub get
flutter run --dart-define=USE_FAKES=true
```

For a connected phone: `flutter devices`, then `flutter run -d <device-id> --dart-define=USE_FAKES=true`. `run-demo.cmd` starts the same demo. The Android app is the primary target; web has limited device/photo support.

| Demo role | Email | Password |
|---|---|---|
| Verified organizer | organizer@qadam.demo | Qadam2026! |
| Participant | student@qadam.demo | Qadam2026! |

The two buttons on Login fill these credentials; tap **LetРІР‚в„ўs go** to sign in. Demo registration creates an unverified local account. Demo accounts, events, saves, comments, registrations and messages persist on this device. Demo password digests are for local simulation only, not a production authentication design.

## Product

Exactly four tabs, in order: **Create РІвЂ вЂ™ Explore РІвЂ вЂ™ Reels РІвЂ вЂ™ Profile**. Each tab has its own Navigator and retains its stack and draft/search state. Authentication gates the main app.

- Explore: debounced search, country/category/date filters, start-date sorting, pagination, refresh, featured carousel and community posts (sourced from Kindred Events via backend proxy).
- Event details: venue/date/timezone/format/price, organizer, HTTPS and email links, Kindred ticket/event links, local Open-Meteo weather section (strictly capped at 16 days), native sharing, saves, likes, registration, personal QR ticket and event group.
- Organizer tools: shared create/edit form, cover import, date/time pickers, field validation, request locking, moderation status, archive/restore and confirmed permanent deletion.
- Community: persisted posts, likes, comments, organizer follows and content reports. Registered participants can read/send event-group messages; failed sends preserve the composer.
- Reels: bundled original motion-graphic demo video, vertical paging, active-video playback, lifecycle pause, progress, comments, sharing, save and follow actions. The offline video is a brand animation, not footage of a real event.
- Profile: actual created/saved/joined counts, My Events, Saves, Likes, Archived, tickets and Settings. Settings persist theme/default category/update preference; photo files use the documents directory.
- About: package version, build number, mode, environment, catalogue source, weather/backend hosts and licences.

## Screenshots

These are actual Flutter widget-rendered screens, not design mockups. They do not establish real-phone verification.

| Discover | Create |
|---|---|
| ![Explore](docs/screenshots/explore.png) | ![Create](docs/screenshots/create.png) |
| ![Profile](docs/screenshots/profile.png) | ![Event details](docs/screenshots/details.png) |

## Architecture in five lines

1. `main.dart` composes interfaces, fake/HTTPS repositories, Provider and the auth gate.
2. Immutable domain models describe events, venues, users, registrations and community records.
3. Repositories own wire formats and persistence; presentation never sends HTTP requests.
4. ChangeNotifiers own loading/error/data and reject duplicate in-flight operations.
5. Shared widgets render loading/error/empty/content; token, preferences, photos and cache use separate storage.

See [architecture](docs/architecture.md), [Decisions](docs/decisions.md), [API documentation](docs/API_DOCUMENTATION.md), [API contract](docs/api/contract.md), [team allocation](TEAM.md), [defence guide](docs/defence-ru.md), and [final-only status](docs/final-requirements.md).

## Live REST configuration

```powershell
Copy-Item .env.example .env
# Set KINDRED_API_KEY in backend-only .env (never in Flutter, env/prod.json, or Postman).
Copy-Item env/prod.example.json env/prod.json
# Set BACKEND_API_HOST in this ignored local file.
flutter run --dart-define-from-file=env/prod.json
```

The public catalogue uses [Kindred Events API v1](https://www.kindredoo.com), proxied through Qadam's Python backend (`/api/catalogue/events`, `/api/catalogue/events/{id}`, `/api/catalogue/categories`, `/api/catalogue/countries`) so `KINDRED_API_KEY` stays strictly server-side. Search sends `q`, `country`, `category`, `from`, `page` (1-based), `limit`, and `sort`. Event details also query [Open-Meteo](https://open-meteo.com) geocoding (`geocoding-api.open-meteo.com`) and forecasts (`api.open-meteo.com`, no API key required), caching responses locally and strictly restricting forecasts to Open-Meteo's 16-day horizon in the event's local timezone.

The third component is the runnable Python/SQLite course backend in [backend/](backend/README.md), implementing [the documented contract](docs/api/contract.md). The actual Flutter HTTP repositories completed login, image upload, CRUD, scoped saves, registration, chat and 401 handling over a temporary trusted HTTPS endpoint; sanitized evidence is in `docs/validation/https-backend-smoke.json`. A permanent hostname is not provisioned yet, and `KINDRED_API_KEY` must be configured in the backend environment before live catalogue searches return events (`503` otherwise without leaking secrets). No Firebase SDK is used.

## Checks

```sh
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test
sh tool/check_layers.sh
python3 -m unittest discover -s backend -p test_server.py -v
```

Latest Windows recheck on 2026-12-11 (Flutter 3.29.0 / Dart 3.7.0):

```text
$ flutter analyze --no-pub
No issues found! (ran in 5.2s)

$ flutter test --no-pub --reporter expanded
00:10 +129: All tests passed!
```

The Save/Like widget regression now matches the OutlinedButton contract across SDKs rather than an exact private runtime type. The 129-test offline suite covers models, HTTP fixtures, notifiers, auth gate, and widgets. A byte-identical scratch copy of 116 Dart files passed formatting with 0 changes; all original-file hashes stayed unchanged. tool/check_layers.sh printed nothing and exited 0. Full output: [Windows test run](docs/validation/windows-flutter-tests-2026-12-11.txt). The same review verified 19/19 Python HTTP/SQLite backend tests; this does not establish live Kindred connectivity or a physical-phone run. CI is configured for Flutter 3.47.3; this local recheck does not claim that unpushed edits have run on GitHub.

Current requirement status is in [the final evidence map](docs/final-requirements.md). Passing tests and analysis do not mean complete Final Project compliance: the F13 limit of 60 lines per build() is still exceeded and has been left unchanged at the user's request. Documentation rendering remains a separate offline check: `flutter test tool/render_screenshots_test.dart`.

## Team

| Member | Owned features & layers | Reviewer |
|---|---|---|
| Tasbolat Yerassyl | `catalogue`, `weather`, `community`, `reels`, `event_details`, `favorites`, `core/api`, `core/theme`, `core/widgets` | Abiev Bekarys |
| Abiev Bekarys | `auth`, `my_events`, `create_event`, `registration`, `chat`, `profile`, `settings`, `about`, `core/env.dart`, `core/state`, `core/storage`, `core/navigation`, `main.dart`, release | Tasbolat Yerassyl |

## Decisions

1. `Provider` + `ChangeNotifier` manage feature loading, error, and data state instead of global mutable singletons (Tasbolat Yerassyl).
2. A single `ApiClient` enforces `Uri.https`, a 10-second timeout, debug-only logging, and `ApiException` mapping rather than per-screen HTTP calls (Tasbolat Yerassyl).
3. Public Open-Meteo requests omit Bearer headers while protected backend clients (including Kindred catalogue proxy routes) inject session tokens from `SecureStore` (Tasbolat Yerassyl).
4. Kindred Events API v1 serves as the primary event catalogue via a backend proxy so `KINDRED_API_KEY` stays server-only and never enters Flutter or Postman (Tasbolat Yerassyl).
5. `HttpCatalogueRepository` and `HttpWeatherRepository` cache responses in `getApplicationDocumentsDirectory()` and `WeatherForecast` enforces a strict 16-day forecast limit in the event's timezone (Tasbolat Yerassyl).
6. `SecureStore` encapsulates raw session tokens and SHA-256 fingerprints so repositories and screens never handle token strings (Abiev Bekarys).
7. `SettingsNotifier` reads `SharedPreferences` before `runApp` so dark mode and default category load without a theme flash (Abiev Bekarys).
8. `AuthGate` tears down `SessionScope` on sign-out or `401` revocation so user state never leaks across sessions (Abiev Bekarys).
9. `AppShell` uses four independent `Navigator` tabs inside `IndexedStack` plus `ReelsObserver` to preserve form state and pause inactive video playback (Abiev Bekarys).
10. Release signing requires a dedicated local keystore via `android/key.properties` with zero fallback to debug signing (Abiev Bekarys).

## Android release

```powershell
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=release/1.1.0/symbols --dart-define-from-file=env/demo.json
# Once live credentials and the service are ready:
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=release/1.1.0-live/symbols --dart-define-from-file=env/prod.json
```

A project signing key is generated locally at `android/qadam-release.jks`; passwords are in ignored `android/key.properties`. Back these files up privately; losing the key prevents compatible updates. Certificate information contains no private key and is in `docs/release/signing-certificate.txt`. Release configuration never falls back to debug signing. A missing key must be generated/configured on another machine before release builds.

GitHub Releases **v1.0.0** and **v1.1.0** contain signed arm64 APKs and symbol archives. They are published during the current preparation and do not prove an on-time week-15 milestone. Do not publish API secrets, the keystore or key.properties. See [release instructions](docs/release/README.md).

## Fourteen-item release checklist

Unfinished external evidence is deliberately left unchecked.

- [x] Product scope and routes documented: `PROPOSAL.md`.
- [x] Pair responsibilities assigned: `TEAM.md` (acceptance/review still required).
- [x] Four-tab offline path implemented and covered by tests.
- [x] Secure token deletion and restoration tested.
- [x] Server-side query/paging adapter and nested parsing implemented.
- [x] Persistent preferences and demo collection implemented and tested.
- [x] Destructive confirmations and duplicate-operation guards implemented.
- [x] More than fifteen offline automated tests pass: `docs/validation/tests.log`.
- [x] Final analyzer, formatting and layer-check evidence recorded: `docs/validation/`.
- [x] Application ID, custom icon, Android 12 splash and name configured.
- [x] Local signing key generated; certificate recorded; secrets ignored.
- [x] Both local signed release versions built and symbols archived: `release/1.0.0/` and `release/1.1.0/`; signatures/hashes in `docs/validation/apk-metadata.json`.
- [ ] Live APIs verified and both GitHub Releases have arm64 APK attachments.
- [ ] Real-phone mobile-data install, release About screenshot and two-minute flow recording completed.

The last two items still require the real service/account/device. A real two-minute **emulator** recording is already available below; it does not substitute for the phone/mobile-data requirement.


## Verified release demonstration

[Watch the actual two-minute Android emulator flow](docs/qadam-demo-emulator.mp4). It shows event discovery, a persisted QR ticket, a sent group message, bundled video playback, profile statistics, dark mode, release About and the organizer form. This is offline demo mode, not live API evidence.

The final signed x86_64 APK was installed successfully on the API-35 emulator. Session/theme restoration, logout after force-stop, saved events and registration persistence were checked. See `docs/validation/emulator-smoke.json`. The real-phone/mobile-data check, physical camera/photo cases and external sharing destinations remain unverified. Emulator camera preview and off-tab pause were checked.

About shows the **actual per-ABI Android versionCode**, e.g. the x86_64 build is 4002; the Flutter source base is `1.1.0+2`. Both arm64 APK versions use the same verified signing certificate.

The last verified live profile is cached with a hash of the corresponding session, allowing offline catalogue access after a restart without caching the raw token. A profile cached for a different token is rejected. A protected 401 revokes the UI session even when an auth request is already in flight.

Project layout: `lib/core/` for API, storage, environment, state, theme, navigation and shared widgets; `lib/features/` for product modules; `test/` for offline checks; `tool/` for architecture/screenshots; `docs/` for evidence and guides; `env/` for configuration; `release/` for local APK/symbol archives. Full listing: [project structure](docs/project-structure.txt).

iOS scaffolding and usage descriptions are included, but no iOS build was performed on Windows. The Android release is the verified target.


## GitHub delivery and runnable backend

Repository: https://github.com/Yerasyl2006/FlutterFinal . Signed arm64 APKs and symbol archives: [v1.0.0](https://github.com/Yerasyl2006/FlutterFinal/releases/tag/v1.0.0) and [v1.1.0](https://github.com/Yerasyl2006/FlutterFinal/releases/tag/v1.1.0). Both are published now; neither publication proves that the week-15 deadline was met.

The independent SQLite HTTP backend is now implemented and tested: [backend setup](backend/README.md). It hosts auth, organizer CRUD, saves, registrations, community, chat, and the authenticated Kindred Events proxy (`/api/catalogue/*`) so `KINDRED_API_KEY` stays strictly in backend env. Actual Flutter repository HTTPS evidence is in `docs/validation/https-backend-smoke.json`. Supplying `KINDRED_API_KEY` on the deployed backend and running live Postman/device verification still remain manual team actions. Offline release APKs deliberately use `USE_FAKES=true`; source can run with the real backend using `env/prod.json`. The screenshot/video provided earlier show offline emulator mode.

Photo covers/profile images in live mode now upload to the backend and persist as HTTPS URLs. Separate Python HTTP integration tests are under `backend/test_server.py`; offline Flutter tests remain the required fast suite. The online tool is intentionally excluded from default tests.

**Personal submission tasks:** [Russian checklist for Yerassyl and Bekarys](docs/SUBMISSION_TEAM_RU.txt). This includes instructor approval, real pair PR reviews/contribution history, API/Postman evidence, real-phone/mobile-data checks and individual defence practice. Those cannot be replaced by generated documents or artificial commits. Final Project remains a new app, while the brief explicitly carries over common technical criteria R1вЂ“R45 from Lab 2.
