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

- Explore: debounced search, city/category/topic filters, date-first sorting, pagination, refresh, featured carousel, interest selectors and community posts.
- Event details: venue/date/format/price, organizer, HTTPS and email links, native sharing, saves, likes, registration, personal QR ticket and event group.
- Organizer tools: shared create/edit form, cover import, date/time pickers, field validation, request locking, moderation status, archive/restore and confirmed permanent deletion.
- Community: persisted posts, likes, comments, organizer follows and content reports. Registered participants can read/send event-group messages; failed sends preserve the composer.
- Reels: bundled original motion-graphic demo video, vertical paging, active-video playback, lifecycle pause, progress, comments, sharing, save and follow actions. The offline video is a brand animation, not footage of a real event.
- Profile: actual created/saved/joined counts, My Events, Saves, Likes, Archived, tickets and Settings. Settings persist theme/default category/update preference; photo files use the documents directory.
- About: package version, build number, mode, environment, catalogue/backend host and licences.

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

See [architecture](docs/architecture.md), [Decisions](docs/decisions.md), [API contract](docs/api/contract.md), [team allocation](TEAM.md), [defence guide](docs/defence-ru.md), and [final-only status](docs/final-requirements.md).

## Live REST configuration

```powershell
Copy-Item env/prod.example.json env/prod.json
# Set CATALOGUE_API_KEY and BACKEND_API_HOST in this ignored local file.
flutter run --dart-define-from-file=env/prod.json
```

The catalogue adapter uses [Ticketmaster Discovery v2](https://developer.ticketmaster.com/products-and-docs/apis/discovery-api/v2/). It sends actual `keyword`, `city`, `startDateTime`, `page`, `size` and `sort` parameters. Its nested mapper handles venues, images, classifications, prices and dates. Kazakhstan coverage has **not** been verified without an API key; test the intended city before choosing this provider for the live defence. Nearby means the selected city, not GPS distance. Relevance is the providerРІР‚в„ўs ranking, not a computed popularity score. Online/Hybrid is an organizer-event field; the public provider does not offer that filter in this adapter.

The second source is the runnable Python/SQLite course backend in [backend/](backend/README.md), implementing [the documented contract](docs/api/contract.md). The actual Flutter HTTP repositories completed login, image upload, CRUD, scoped saves, registration, chat and 401 handling over a temporary trusted HTTPS endpoint; sanitized evidence is in `docs/validation/https-backend-smoke.json`. A permanent hostname is not provisioned. The public Ticketmaster catalogue still requires the team's private key and live coverage validation. Missing catalogue configuration is shown honestly. No Firebase SDK is used.

## Checks

```powershell
flutter analyze --no-pub
dart format --output=none --set-exit-if-changed .
flutter test --no-pub
powershell -ExecutionPolicy Bypass -File tool/check_layers.ps1
# Git Bash alternative:
sh tool/check_layers.sh
```

There are **105 passing automated tests**, including model, repository, ChangeNotifier, HTTP and widget coverage. The final full run reported **00:06** offline. `flutter analyze` reports **No issues found**, `dart format .` reports **0 changed**, and the layer checker prints nothing. See the actual logs in `docs/validation/`. Documentation rendering is a separate offline check: `flutter test tool/render_screenshots_test.dart --no-pub`.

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

The independent SQLite HTTP backend is now implemented and tested: [backend setup](backend/README.md). A trusted HTTPS tunnel is available as an explicitly started **temporary demo**, not stable hosting. Actual Flutter repository HTTPS evidence is in `docs/validation/https-backend-smoke.json`. The public Ticketmaster adapter still needs the team's private API key and a live coverage/Postman check. Offline release APKs deliberately use `USE_FAKES=true`; source can run with the real backend using the generated live config. The screenshot/video provided earlier show offline emulator mode.

Photo covers/profile images in live mode now upload to the backend and persist as HTTPS URLs. Separate Python HTTP integration tests are under `backend/test_server.py`; offline Flutter tests remain the required fast suite. The online tool is intentionally excluded from default tests.

**Personal submission tasks:** [Russian checklist for Yerassyl and Bekarys](docs/SUBMISSION_TEAM_RU.txt). This includes instructor approval, real pair PR reviews/contribution history, API/Postman evidence, real-phone/mobile-data checks and individual defence practice. Those cannot be replaced by generated documents or artificial commits. Final Project remains a new app, while the brief explicitly carries over common technical criteria R1вЂ“R45 from Lab 2.
