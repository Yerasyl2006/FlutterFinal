# Architecture

The composition root chooses fake or HTTPS implementations once at startup. Settings load before runApp. AuthGate waits for restoration, displays Login for anonymous users and creates a disposable SessionScope for an authenticated user. Logging out removes the token and destroys that scope; preferences survive.

Domain models have serialization and explicit nested Venue parsing. `RegisteredEvent` joins a catalogue Event and a Registration; TicketScreen consumes this joined model. Repositories contain persistence and API behavior. A shared ApiClient creates HTTPS URIs, separates public/protected authentication, decodes JSON, translates transport/status failures and logs only method/path/status/duration in debug.

ChangeNotifiers accept interfaces, guard in-flight actions and suppress notifications after disposal. Query revision checks discard old results when the search/filter changes. `AsyncView` provides the same four states to catalogue, collections, comments and chat; cached catalogue fallback adds a stale timestamp banner.

Each of four bottom tabs owns a Navigator. IndexedStack keeps the tab tree and scroll/search/form state. A NavigatorObserver and ValueNotifier stop Reel playback when the tab or route becomes inactive; app lifecycle changes pause playback too. Video controllers are owned and disposed by their player widgets.

Fake repositories use stable seeded catalogue/community records and explicitly scoped persistent JSON. Controlled `failNext` fields drive tests. Registration identifiers use secure randomness; content remains reproducible while ticket identifiers remain unpredictable. The bundled video is original generated motion graphics, so video playback requires no network.

Live clients expect server-side owner checks, unique registrations, capacity checks and atomic check-in. Client-side guards improve UX but do not replace service authorization. The service must assign authoritative ids/status and respond with the actual saved representation. No hosted live service is claimed in this repository.

The mobile target uses dart:io for persistent files. Demo web can explore the UI, but persistent imported photos are intentionally restricted to mobile; production web cache requires a browser-storage adapter.


Live identity restoration caches a basic profile with a SHA-256 session fingerprint. It can accompany only that same secure session during a connection failure; 401 deletes both. Forced expiry bypasses request locking. Reels track foreground state even during asynchronous initialization, listen for mid-stream errors and reset the page when feed categories change.
