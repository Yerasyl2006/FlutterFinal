# Qadam Events — final project proposal

**Status:** prepared for instructor review; no approval is claimed. **Pair:** Tasbolat Yerassyl and Abiev Bekarys.

**User and purpose.** A student or community member finds a relevant professional event, joins it, receives an entry ticket and meets other participants. A signed-in user submits an event for moderation and manages their own events; verified organizers can use the attendee-scanner UI.

**Features and owners.** Tasbolat: catalogue/discovery, event details, community, Reels, favourites and core/API. Abiev: auth, organizer CRUD, registration/attendance, group chat, profile/settings, storage/navigation and release. The partner reviews each area.

**Screens.** Login/register (validation/loading/error), Explore (loading/error/empty/data/stale), event details (nested data/action feedback), Create/Edit (validation/in-flight/error), verification request (request feedback), Reels (loading/playback/error), comments (four states), Profile/My Events/Saves/Likes/Archived (four states), QR ticket (registration data), attendee scanner (permission/success/error), event chat (four states/send feedback), Settings (persistent choices), About (package/environment/licences).

**Data.** Kindred Events provides the public catalogue with server query/paging through the Qadam backend proxy; Open-Meteo enriches event details with geocoding and weather. The included Python/SQLite REST backend handles personal Event CRUD and auth/community/registration resources. Event includes nested Venue and nullable media/URL/capacity; RegisteredEvent joins Event and Registration. KINDRED_API_KEY stays on the backend. Flutter uses the backend HTTPS host in its local environment; fake repositories support the offline exam demo. No Firebase SDK.

**Persistence and device.** Token → secure storage. Preferences and local demo records → shared preferences. Live catalogue cache and imported photos → application documents directory. Device features: photo gallery/camera, QR scanner, native sharing and external links.

**Risks.** The intended country may have limited catalogue coverage: verify the real city with the key before provider acceptance. The local Python/SQLite backend is supplied, but live public-catalogue evidence remains pending: configure the server key and verify the chosen city. Use deterministic offline mode for development; use a trusted HTTPS endpoint when demonstrating the Flutter HTTP repositories. Phone/network/release-account evidence must be produced by the real pair.

**Scope changes and approval.** The implemented data-source change from Ticketmaster to backend-proxied Kindred, plus Open-Meteo enrichment, is recorded here for instructor review. Written acceptance and its actual date are pending. Add the instructor’s initial approval and any agreed scope changes here; implementation does not establish approval or a past milestone date.
