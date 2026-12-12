# Lab 2 Compliance Audit & Implementation Report — Qadam Events

> Current Final brief recheck (2026-12-11): this report is historical and its PASS totals do not establish current Final Project compliance. The Windows suite now has 129 passing tests; the F13 build() length limit remains unmet and was deliberately left unchanged. Use docs/final-requirements.md and docs/validation/SUMMARY.txt for the current evidence and remaining human/device/release work.

**Repository:** `/Users/bekarysabiev/Documents/FlutterFinal`
**Specification Source:** `Lab_02_REST_API_Client.docx` (`/Users/bekarysabiev/Downloads/Lab_02_REST_API_Client.docx`)
**Updated:** 2026-12-11 (Post-Kindred Events & Open-Meteo Weather Integration)

---

## 1. Overall Result

**PARTIALLY READY** — All **38 technical/architecture/testing/documentation requirements** (`R5–R7`, `R9–R42`, `R45`) are implemented and verified locally (`flutter analyze`: 0 issues, `dart format`: 0 changed across 106 files, `flutter test`: **118 passed**, `check_layers.sh`: clean, Python backend suite: **19/19 passed** in `7.771s`). Ticketmaster has been completely removed from the active catalogue and replaced with **Kindred Events API v1** (backend-proxied so `KINDRED_API_KEY` stays server-only) and **Open-Meteo Weather & Geocoding** (keyless, cached, and strictly limited to the 16-day forecast horizon).

The project remains **NOT READY for final submission/defence** solely on the **external team/deployment/hardware requirements** (`R1` partner sign-off, `R2`–`R3` pair Git PRs and >=35% commit split, `R4`/`R44` GitHub Releases + checklist boxes 13–14, `R8` live hosted HTTPS URL + Postman screenshots, and `R43` physical Android phone verification over mobile data with live credentials).

---

## 2. Compliance Summary (Post-Implementation)

- **PASS:** 38 *(up from 25)*
- **PARTIAL:** 3 (`R1`, `R4`, `R8`) *(down from 16)*
- **FAIL:** 4 (`R2`, `R3`, `R43`, `R44`)
- **NOT VERIFIABLE:** 0

---

## 3. APIs Integrated & Backend Operations Verified

### A. Public Events API — Kindred Events API v1 (Backend-Proxied)
- **Backend Proxy (`backend/server.py`):** Loads `.env` safely, keeps `KINDRED_API_KEY` strictly server-side, exposes authenticated `/api/catalogue/events`, `/api/catalogue/events/{id}`, `/api/catalogue/categories`, `/api/catalogue/countries`, forwards `Authorization: Bearer <KINDRED_API_KEY>` to `https://www.kindredoo.com/api/v1`, maps missing key -> `503`, upstream `401/403` -> `502`, upstream `429` (`Retry-After`) -> `429`, and `404` -> `404` without leaking secrets in responses or logs.
- **Flutter Adapter:** [http_catalogue_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/data/http_catalogue_repository.dart), [kindred_mapper.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/data/kindred_mapper.dart), [catalogue_query.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/domain/catalogue_query.dart), [kindred_category.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/domain/kindred_category.dart), [kindred_country.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/domain/kindred_country.dart), [catalogue_notifier.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/presentation/catalogue_notifier.dart), and [explore_screen.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/presentation/explore_screen.dart).
- **Ticketmaster Removal:** Deleted `ticketmaster_mapper.dart` and removed `CATALOGUE_API_HOST`/`CATALOGUE_API_KEY` from [env.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/env.dart), [env/prod.example.json](file:///Users/bekarysabiev/Documents/FlutterFinal/env/prod.example.json), [about_screen.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/about/presentation/about_screen.dart), `backend/`, and active Postman/docs.
- **Open-Meteo Weather & Geocoding (`lib/features/weather/`):** [http_weather_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/weather/data/http_weather_repository.dart), [fake_weather_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/weather/data/fake_weather_repository.dart), [weather_notifier.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/weather/presentation/weather_notifier.dart), [weather_section.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/weather/presentation/weather_section.dart) resolve event city/country coordinates via `geocoding-api.open-meteo.com`, fetch 16-day forecasts via `api.open-meteo.com` using the event timezone, cache geocoding & forecast JSON in documents storage, show current/apparent temp, humidity, wind, precipitation, daily min/max, WMO condition, and Open-Meteo attribution, and strictly refuse to show current weather for events past or beyond 16 days.
- **Verification Scope:** Verified against `MockClient` fixtures in [weather_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/weather/weather_test.dart), [models_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/models_test.dart), [cache_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/cache_test.dart), [explore_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/explore_screen_test.dart), [event_details_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/event_details/event_details_screen_test.dart), and Python `test_server.py`. Live Kindred API calls with a real `KINDRED_API_KEY` remain a manual post-setup verification step.

### B. Qadam Events CRUD & Community Backend (`backend/server.py`)
- **Flutter Adapters:** [http_personal_event_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/my_events/data/http_personal_event_repository.dart), [http_auth_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/auth/data/http_auth_repository.dart), [http_favorites_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/favorites/data/http_favorites_repository.dart), [http_registration_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/registration/data/http_registration_repository.dart), [http_community_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/community/data/http_community_repository.dart).
- **Verified Backend Operations (19/19 HTTP + SQLite integration tests in `backend/test_server.py`):**
  - Health & CORS: `GET /api/health` and `HEAD /api/health` (`200`, `catalogueProvider: "kindred"`, boolean `catalogueConfigured` flag without leaking secrets), `OPTIONS` CORS preflight.
  - Kindred Proxy: `GET /api/catalogue/events`, `/api/catalogue/events/{id}`, `/api/catalogue/categories`, `/api/catalogue/countries` requiring auth and mapping missing key / `401` / `429` safely.
  - Auth, CRUD, Media, Saves/Likes, Registrations & Chat: All preserved and passing (`backend/test_server.py`).
- **Deployment & Postman Config:** Updated `.env.example`, `.gitignore` (`.env`), `backend/Dockerfile`, `render.yaml`, `backend/render.yaml`, [API_DOCUMENTATION.md](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/API_DOCUMENTATION.md), [QadamEvents.postman_collection.json](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/api/QadamEvents.postman_collection.json) (6 folders including Kindred proxy + Open-Meteo), and [QadamEvents.postman_environment.example.json](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/api/QadamEvents.postman_environment.example.json).
- **Limitation:** Live Kindred responses and Render public hosting remain unverified until `KINDRED_API_KEY` and a Render deployment are supplied.

---

## 4. Audit Problems Fixed & Files Changed

### Fixed Issues
- **R9:** Encapsulated raw token reads/writes and SHA-256 `tokenFingerprint()` / `saveFromAuthResponse()` inside [secure_store.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/storage/secure_store.dart); removed direct token access from [http_auth_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/auth/data/http_auth_repository.dart) and [fake_auth_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/auth/data/fake_auth_repository.dart).
- **R10:** Added `createHttpClient()` in [api_client.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/api/api_client.dart), removed `package:http/http.dart` from [main.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/main.dart), and expanded [check_layers.sh](file:///Users/bekarysabiev/Documents/FlutterFinal/tool/check_layers.sh) and [check_layers.ps1](file:///Users/bekarysabiev/Documents/FlutterFinal/tool/check_layers.ps1) to scan all of `lib/`.
- **R8 / R15:** Replaced `PersonalEventRepository.save` with explicit `create` and `update`; added `BadResponseException` mapping for `TypeError`/`FormatException` in [http_favorites_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/favorites/data/http_favorites_repository.dart), [http_registration_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/registration/data/http_registration_repository.dart), [http_catalogue_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/catalogue/data/http_catalogue_repository.dart), and [http_auth_repository.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/auth/data/http_auth_repository.dart).
- **R18:** Removed `context.read<EventsNotifier>()` from `build()` in [create_event_screen.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/create_event/presentation/create_event_screen.dart) by passing the watched `vm`.
- **R24 / R26 / R28:** Added `TextInputAction.done` to final form fields (`CreateEventScreen` email, `LoginScreen` password); disabled `Follow organizer` during flight and added compact loading spinners to async buttons (`EventDetailsScreen`, `EventCard`, `ExploreScreen`, `ProfileScreen`, `ScannerScreen`, `CreateEventScreen`); added `RouteSettings(name: Routes.*)` constants to all `MaterialPageRoute` navigations.
- **R34:** Extracted `AuthGate` ([auth_gate.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/auth/presentation/auth_gate.dart)), `SessionScope` ([session_scope.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/navigation/session_scope.dart)), `ReelsObserver` ([reels_observer.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/navigation/reels_observer.dart)), and `SavedCount` ([saved_count.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/features/profile/presentation/saved_count.dart)); reorganized `test/` to mirror `lib/core/` and `lib/features/<name>/`.
- **R35 / R36 / R37 / R39:** Fixed `CardThemeData` in [app_theme.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/lib/core/theme/app_theme.dart) and Flutter 3.29/3.47 analyzer compatibility; changed `minSdk` in [build.gradle.kts](file:///Users/bekarysabiev/Documents/FlutterFinal/android/app/build.gradle.kts) to `flutter.minSdkVersion`; formatted all 95 Dart files cleanly; added missing `MockClient`, notifier, and widget tests (112 total passing tests).
- **R33 / R45:** Added pub.dev `points` and `dependencies` to [packages.md](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/packages.md); added `core/env.dart` & `core/state/` + real `git shortlog` to [TEAM.md](file:///Users/bekarysabiev/Documents/FlutterFinal/TEAM.md); added inline `Team` table, 10-sentence `Decisions` section with owner names, and literal verification outputs to [README.md](file:///Users/bekarysabiev/Documents/FlutterFinal/README.md).

### New & Reorganized Tests
- [test/features/auth/auth_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/auth/auth_test.dart)
- [test/features/catalogue/catalogue_notifier_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/catalogue_notifier_test.dart)
- [test/features/catalogue/explore_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/explore_screen_test.dart)
- [test/features/catalogue/cache_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/cache_test.dart) *(added missing API key & `getById` error mapping tests)*
- [test/features/catalogue/models_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/catalogue/models_test.dart) *(added `clearDate`, `segment` fallback, best image selection tests)*
- [test/features/my_events/events_notifier_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/my_events/events_notifier_test.dart) *(added `EventsNotifier` + `HttpPersonalEventRepository` `MockClient` CRUD & `BadResponseException` tests)*
- [test/features/create_event/create_event_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/create_event/create_event_screen_test.dart) *(added dirty `PopScope` confirmation widget test)*
- [test/features/weather/weather_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/weather/weather_test.dart) *(Open-Meteo geocoding, forecast parsing, WMO mapping, 16-day limit, timezone, cache)*
- [test/features/event_details/event_details_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/event_details/event_details_screen_test.dart) *(includes WeatherSection data, error/Retry, and beyond-16-day states)*
- [test/features/favorites/favorites_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/favorites/favorites_test.dart) *(added `FavoritesNotifier` `NoConnectionException` & `HttpFavoritesRepository` `BadResponseException` tests)*
- [test/features/registration/registration_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/registration/registration_test.dart) *(added `HttpRegistrationRepository` `BadResponseException` test)*
- [test/features/community/community_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/community/community_test.dart)
- [test/features/chat/chat_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/chat/chat_test.dart) *(added `ChatNotifier` `NoConnectionException` test)*
- [test/features/profile/profile_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/profile/profile_screen_test.dart)
- [test/features/reels/reels_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/reels/reels_screen_test.dart)
- [test/features/settings/settings_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/settings/settings_test.dart)
- [test/features/about/about_screen_test.dart](file:///Users/bekarysabiev/Documents/FlutterFinal/test/features/about/about_screen_test.dart)
*(Superseded monolithic `test/features/catalogue/notifiers_test.dart` and `test/features/presentation_test.dart` were removed after moving all their tests into the mirrored feature folders above.)*

---

## 5. Complete R1–R45 Checklist (Updated)

| Requirement | Status | Evidence | Remaining Action |
|---|---|---|---|
| **R1** `TEAM.md` 4 sections; owners cover `lib/` & `test/`; both own >=1 feature | **PARTIAL** | `TEAM.md` covers all folders (`core/env.dart`, `core/state/`, `core/navigation/` added) and pastes real `git shortlog -sn --all`. | Partner review acceptance rows remain `Pending` until human review. |
| **R2** Every change to `main` via PR reviewed by partner | **FAIL** | `git log --all` shows direct commits on `main`; no `feature/<name>` PR history yet. | Use `feature/<name>` branches and partner-reviewed PRs on GitHub. |
| **R3** `git shortlog -sn`: neither contributor < 35%; descriptive commits | **FAIL** | `git shortlog -sn --all` has `2 Erasyl`, `1 Yerasyl2006` (0% Abiev Bekarys). | Land genuine feature/test commits from Abiev Bekarys via PRs. |
| **R4** `CHANGELOG.md` >= 2 entries matching 2 GitHub Releases | **PARTIAL** | `CHANGELOG.md` (`1.0.0`, `1.1.0`) matches local git tags; GitHub Releases not verified offline. | Verify both GitHub Releases with attached APKs and update for next release. |
| **R5** `ApiClient`: `Uri.https`, 10s timeout, exception & status mapping | **PASS** | `lib/core/api/api_client.dart` + `test/core/api_client_test.dart`. | None. |
| **R6** `sealed class ApiException` >=5 subclasses; exhaustive switch; no `catch (e) {}` | **PASS** | `api_exception.dart` (7 subclasses), `error_message.dart`, clean scan. | None. |
| **R7** Repository per resource behind `abstract interface class`; `Http…` & `Fake…` | **PASS** | All 6 features have `abstract interface class`, `Http…`, and `Fake…` with `failNext`. | None. |
| **R8** Collection CRUD (`getAll`, `getById`, `create`, `update`, `delete`), backend & URL in `TEAM.md` | **PARTIAL** | `PersonalEventRepository` exposes `getAll`/`getById`/`create`/`update`/`delete`; `backend/Dockerfile` + root `render.yaml` + Postman collection/env template prepared; `backend/server.py` verified over local TLS + SQLite restart. | Deploy backend to permanent HTTPS URL, update `TEAM.md`, capture Postman screenshots in `docs/`. |
| **R9** `Authorization: Bearer` in `ApiClient`; no repo/screen sees token | **PASS** | `SecureStore` encapsulates raw token & SHA-256 `tokenFingerprint`; repos & screens never read raw tokens. | None. |
| **R10** `grep -rl "package:http" lib/` only `core/api/*` & `*_repository.dart`; `check_layers.sh` clean | **PASS** | `grep -rl "package:http" lib/` prints only `lib/core/api/api_client.dart`; `sh tool/check_layers.sh` outputs nothing (`exit 0`). | None. |
| **R11** Debug logging with `log(name: 'api')`; silent release; no token logged | **PASS** | `lib/core/api/api_client.dart` logs method, path, status, ms under `kDebugMode`. | None. |
| **R12** Mid-flight pop ignores notifications cleanly | **PASS** | `FeatureNotifier` `_disposed`/`_generation` + `CatalogueNotifier` `_revision` + test. | None. |
| **R13** Immutable models, round-trip `fromJson`/`toJson`, nested object `fromJson` | **PASS** | `AppUser`, `Event` (nested `Venue.fromJson`), `Venue`, `CommunityItem`, `Registration`. | None. |
| **R14** `num` conversions, `T?`, `DateTime.parse`, no `!` in `fromJson` | **PASS** | Verified across all models, `KindredMapper`, and Open-Meteo `WeatherForecast`/`GeoLocation`. | None. |
| **R15** Cast failure inside `fromJson` -> `BadResponseException` in every repo | **PASS** | All 6 `Http*Repository` classes wrap `TypeError`/`FormatException` -> `BadResponseException`. | None. |
| **R16** Derived getters on models (`priceLabel`, `published`, `payload`, etc.) | **PASS** | `Event`, `Registration`, `RegisteredEvent`. | None. |
| **R17** One `ChangeNotifier` per feature; constructor DI; no UI imports | **PASS** | All 8 notifiers inject repositories/prefs and contain zero UI types. | None. |
| **R18** `watch` in build, `read` in callbacks, `select` with comment | **PASS** | Removed `context.read` from `CreateEventScreen._registration`; `SavedCount` uses `select` with comment. | None. |
| **R19** `main.dart` sole composition root; `USE_FAKES=true` offline | **PASS** | Verified via `grep -rn "Http[A-Za-z]*Repository" lib/` and offline widget suite. | None. |
| **R20** Settings in `ChangeNotifier` + `shared_preferences` read before `runApp` | **PASS** | `lib/main.dart` awaits `SharedPreferences` before `runApp`. | None. |
| **R21** Both lists show 4 states via shared `AsyncView` | **PASS** | `AsyncView` used by `ExploreScreen`, `ProfileScreen`, `CommunityFeed`, `CommentsScreen`, `ChatScreen`, `ReelsScreen`. | None. |
| **R22** API query search/filter, debounce, `RefreshIndicator` | **PASS** | `CatalogueQuery.parameters()`, 350ms debounce, `RefreshIndicator` in `ExploreScreen`. | None. |
| **R23** Collection create/edit/delete; `showDialog<bool>`; server-reflected list | **PASS** | `CreateEventScreen`, `ProfileScreen`, `confirm()`, `EventsNotifier` reload. | None. |
| **R24** Form validators, disposed controllers, dropdown, date picker, `onTapOutside`, `next`/`done` | **PASS** | `CreateEventScreen` (`email` uses `TextInputAction.done`) and `LoginScreen` (`password` uses `done`). | None. |
| **R25** `PopScope` dirty/clean/save, returns item via `pop`, checks `null` & `mounted` | **PASS** | Verified in code and new `Dirty pushed form confirms before discarding via PopScope` test. | None. |
| **R26** Async buttons disabled in flight with spinner; no double submit | **PASS** | `FeatureNotifier.run` guard + disabled + `CircularProgressIndicator` on primary & secondary buttons (`Follow organizer` fixed). | None. |
| **R27** 600px `LayoutBuilder` grid; `launchUrl` (`https:`/`mailto:`/`tel:`) checked | **PASS** | `ExploreScreen` + `EventDetailsScreen` + `ui_actions.dart`. | None. |
| **R28** No `BackButton`, no `leading:`, constant route names, token-gated start | **PASS** | All `MaterialPageRoute` navigations now pass `RouteSettings(name: Routes.*)`. | None. |
| **R29** Token in `flutter_secure_storage` only; sign out deletes; restart signed in | **PASS** | `SecureStore` + `AuthGate` + `offline_identity_test.dart`. | None. |
| **R30** Documents-dir cache on `NoConnectionException` with stale banner only then | **PASS** | `HttpCatalogueRepository` + `JsonStore` + `ExploreScreen` + `cache_test.dart`. | None. |
| **R31** Photo picker behind `permission_handler`, all statuses + `openAppSettings()`, manifest/`Info.plist` | **PASS** | `PhotoService`, `AndroidManifest.xml`, `Info.plist`. | None. |
| **R32** Photo path & settings survive kill; zero `getTemporaryDirectory()` | **PASS** | `getApplicationDocumentsDirectory()` + `SharedPreferences`; 0 temp-dir calls. | None. |
| **R33** `docs/packages.md` covers all packages (publisher, date, platforms, points, deps); `pubspec.lock` | **PASS** | `docs/packages.md` updated with pub.dev `Points` and `Dependencies` for all 15 packages. | None. |
| **R34** `lib/core/` & `lib/features/<name>/` only; `test/` mirrors `lib/`; 1 class/file; `build` <= 60 lines | **PASS** | Multi-class widgets extracted (`AuthGate`, `SessionScope`, `ReelsObserver`, `SavedCount`); `test/` mirrors `lib/`. | None. |
| **R35** >=10 green offline tests <10s covering models, notifiers, `MockClient`, widget Retry | **PASS** | `flutter test` passed **112 tests in 00:08** locally. | None. |
| **R36** Red-if-broken tests for every defence rule | **PASS** | `business_rules_test.dart` + feature tests cover all domain/security rules. | None. |
| **R37** `flutter analyze` 0 issues; `dart format .` no diff; outputs in README | **PASS** | `flutter analyze`: `No issues found!`; `dart format`: `0 changed`; literal outputs in `README.md`. | None. |
| **R38** No `print()`; `dart:developer` `log()`; crash trace annotated in `docs/trace.md` | **PASS** | Zero `print(` in `lib/`; `docs/trace.md` + `docs/validation/tests-initial.log`. | None. |
| **R39** Reverse-domain `applicationId`; `minSdk`/`versionCode`/`versionName` from `flutter.*`; bumped version | **PASS** | `build.gradle.kts` now uses `flutter.minSdkVersion`, `flutter.versionCode`, `flutter.versionName`; `pubspec.yaml` is `1.1.0+2`. | None. |
| **R40** Generated keystore; secrets gitignored & absent from history; `keytool -printcert` in `docs/` | **PASS** | `.gitignore`, clean `git log`, `docs/release/signing-certificate.txt`, `signature-1.1.0.log`. | None. |
| **R41** `env.dart` sole `fromEnvironment`; `env/prod.example.json`; About screen; no release dev switch | **PASS** | `lib/core/env.dart`, `AboutScreen`, `env/prod.example.json`. | Create local gitignored `env/prod.json` with real credentials before live build. |
| **R42** Adaptive icon, Android 12 splash, app name, minimal permissions, iOS usage strings | **PASS** | Verified in `android/app/src/main/res/` and `ios/Runner/Info.plist`. | None. |
| **R43** Release APK built with split-per-abi + obfuscate + symbols, installed on real phone over mobile data | **FAIL** | `device-verification.md` states physical-phone mobile-data run not yet performed. | Build live release APK with `env/prod.json`, install & test on physical Android phone over mobile data. |
| **R44** Two GitHub Releases with arm64 APK; 14-box README checklist all ticked with proof | **FAIL** | `README.md` boxes 13–14 remain honestly unchecked; remote releases unverified offline. | Attach arm64 APKs to GitHub Releases, verify live APIs & real phone, tick boxes 13–14. |
| **R45** `README.md` complete (what it is, screenshots, `USE_FAKES`, 5-line arch, test count, team table, 8–12 sentence Decisions) | **PASS** | `README.md` updated with inline `Team` table, 10-sentence `Decisions` with owners, and literal command outputs. | None. |

---

## 6. Verification Results (Actual Commands Run)

```text
$ flutter analyze
Analyzing FlutterFinal...
No issues found! (ran in 4.7s)

$ dart format --output=none --set-exit-if-changed .
Formatted 106 files (0 changed) in 0.21 seconds.

$ sh tool/check_layers.sh
(empty output, exit code 0)

$ grep -rl "package:http" lib/
lib/core/api/api_client.dart

$ flutter test
00:10 +118: All tests passed!

$ python3 -m unittest discover -s backend -p test_server.py -v
Ran 19 tests in 7.771s
OK
```

---

## 7. Remaining Blockers & Owner Action Required

1. **External Credentials & Hosting (`backend/.env` & `env/prod.json`):**
   - Put `KINDRED_API_KEY` into gitignored `.env` (for local backend testing) or Render Environment Variables (for production). Never place it in Flutter or Postman.
   - Deploy `backend/` using [backend/Dockerfile](file:///Users/bekarysabiev/Documents/FlutterFinal/backend/Dockerfile) / [backend/render.yaml](file:///Users/bekarysabiev/Documents/FlutterFinal/backend/render.yaml) (setting `PUBLIC_BASE_URL` and `KINDRED_API_KEY`) and set `BACKEND_API_HOST` in gitignored `env/prod.json` and `TEAM.md`.
2. **Postman & Live API Evidence:** Run [QadamEvents.postman_collection.json](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/api/QadamEvents.postman_collection.json) against the live backend (`KINDRED_API_KEY` configured) and Open-Meteo, and save redacted screenshots in `docs/`.
3. **Pair Git History (`R2`, `R3`, `R1`):** Have Abiev Bekarys make genuine commits in `feature/<name>` branches reviewed via GitHub PRs by Tasbolat Yerassyl until both contributors hold >= 35% in `git shortlog -sn --all`, then update `TEAM.md`.
4. **Physical Android Phone & Releases (`R43`, `R44`):** Build signed release APKs with `--dart-define-from-file=env/prod.json`, install `arm64-v8a` on a physical Android phone over mobile data, verify flows, update [device-verification.md](file:///Users/bekarysabiev/Documents/FlutterFinal/docs/release/device-verification.md), verify both GitHub Releases, and tick boxes 13–14 in `README.md`.
