# Live API configuration and contract

## Catalogue

Root: `https://app.ticketmaster.com/discovery/v2/`. Official reference: https://developer.ticketmaster.com/products-and-docs/apis/discovery-api/v2/ .

- `GET /events.json?apikey=…&keyword=…&city=…&page=0&size=12&sort=relevance,desc`
- `GET /events/{id}.json?apikey=…`
- Optional upcoming date: `startDateTime=YYYY-MM-DDTHH:mm:ssZ`.

The parser reads `_embedded.events`, nested `_embedded.venues[].city/address/location`, `dates.start/end`, `classifications[].genre`, `images[].url`, `priceRanges[].min/currency` and the provider URL. Missing dates are tagged Date TBA. The service response is mapped into the internal Event, then cached per query/page with a timestamp. Only connection failures use the actual cache; malformed/server responses remain errors.

No API key was supplied, so no successful live response screenshots or coverage claims are included. Capture Postman evidence after providing a key. The accompanying collection is runnable configuration, not proof of execution.

## Independent collection/auth/community backend

Configure a bare hostname in `BACKEND_API_HOST` and an optional path prefix (`/api` by default). HTTPS is enforced. The following is the client contract, not a claim that a service is already deployed.

| Method/path, after prefix | Request | Response |
|---|---|---|
| POST /auth/login | email, password | 200 or 201 `{token,user}` |
| POST /auth/register | name, email, password | 201 `{token,user}` |
| GET /me | Bearer session | 200 AppUser |
| PUT /me | AppUser editable fields | 200 saved AppUser |
| POST /verification-requests | `{}` | 201 request |
| GET /events?ownerId=… | query | 200 array of Event |
| GET /events/{id} | | 200 Event |
| POST /events | Event without authoritative id | 201 saved Event, status pending |
| PUT /events/{id} | edited Event | 200 saved Event |
| DELETE /events/{id} | | 204 or 200 |
| GET /saves, /likes?userId=… | | 200 array of Event |
| POST /saves, /likes | Event snapshot | 201 saved representation |
| DELETE /saves/{eventId}, /likes/{eventId} | | 204 or 200 |
| GET /community?kind=…&parentId=… | kind: post/reel/comment/message/follow/report | 200 array of CommunityItem |
| POST /community | CommunityItem | 201 saved CommunityItem |
| PUT /community/{id} | updated reactions | 200 saved CommunityItem |
| GET /registrations?userId=… | | 200 array of Registration |
| POST /registrations | eventId | 201 server-generated Registration |
| POST /registrations/check-in | eventId, payload | 200/201 attended Registration |

Use 401 for expired/missing sessions, 403/422 for denied/invalid operations, 404 for gone records, 409 for duplicates/capacity conflicts and 5xx for server failures. Collection lists must filter by the authenticated owner rather than trusting arbitrary userId query parameters. Only verified owners may mutate their events; clients cannot self-verify, change owners, promote moderation state, register twice or confirm attendance twice. Enforce unique `(userId,eventId)` and atomic capacity/check-in on the server.

Media: event `cover` can be an HTTPS URL from an upload service; a local imported path is only valid on its device. The current adapter has no remote upload endpoint. Configure an upload service before sharing imported photos across devices. Reel `media` is an HTTPS video URL in live mode; fake mode uses a bundled asset.

AppUser: `{id,name,email,verified,photo?}`. Event fields are documented by `Event.toJson()`, including nested venue, ownerId, price/currency, tags, status and archived. CommunityItem and Registration schemas are similarly round-trippable. All returned numbers may be integer or decimal JSON numbers.

The default HTTP service is not configured and no authentication credentials are invented. A generic MockAPI event resource alone will cover CRUD, but not this full auth/community/atomic registration contract; use a service/mock configured for those routes.
