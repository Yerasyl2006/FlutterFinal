# Qadam Events — final project proposal

**Status:** prepared for instructor review; no approval is claimed. **Pair:** Tasbolat Yerassyl and Abiev Bekarys.

**User and purpose.** A student or community member finds a relevant professional event, joins it, receives an entry ticket and meets other participants. A verified organizer submits and manages events.

**Features and owners.** Tasbolat: catalogue/discovery, event details, community, Reels, favourites and core/API. Abiev: auth, organizer CRUD, registration/attendance, group chat, profile/settings, storage/navigation and release. The partner reviews each area.

**Screens.** Login/register (validation/loading/error), Explore (loading/error/empty/data/stale), event details (nested data/action feedback), Create/Edit (validation/in-flight/error), verification request (request feedback), Reels (loading/playback/error), comments (four states), Profile/My Events/Saves/Likes/Archived (four states), QR ticket (registration data), attendee scanner (permission/success/error), event chat (four states/send feedback), Settings (persistent choices), About (package/environment/licences).

**Data.** Read-only Ticketmaster catalogue with query/paging and nested Venue; a separately configured HTTPS REST collection for personal Event records and JSON auth/community/registration resources. Models include nullable media/URL/capacity and date/venue objects. Live service URL/API key remain to be supplied; offline repositories cover the demo. No Firebase SDK.

**Persistence and device.** Token → secure storage. Preferences and local demo records → shared preferences. Live catalogue cache and imported photos → application documents directory. Device features: photo gallery/camera, QR scanner, native sharing and external links.

**Risks.** The intended country may have limited catalogue coverage: verify the real city with the key before provider acceptance. A live backend is not supplied: use deterministic offline mode for development, then connect a contract-compatible HTTPS mock/service and capture evidence. Phone/network/release-account evidence must be produced by the real pair.

**Scope changes and approval.** Add the instructor’s written approval and any later agreed changes here. Implementation does not itself establish approval.
