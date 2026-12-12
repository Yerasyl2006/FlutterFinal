# Qadam Events REST API Contract

## 1. Public Catalogue via Qadam Backend Proxy (Kindred Events API v1)

Upstream provider: `https://www.kindredoo.com/api/v1` (proxied exclusively by the Qadam backend so `KINDRED_API_KEY` never enters Flutter or Postman).

- `GET /api/catalogue/events` (`Authorization: Bearer <token>`)
  - Query parameters: `q`, `country`, `city`, `category`, `from`, `to`, `page` (1-based), `limit` (1–100), `sort` (`start`, `-start`, `created_at`)
  - Response `200`: `{ "data": [ ... ], "pagination": { "page": 1, "limit": 12, "total": 42, "total_pages": 4, "has_more": true }, "filters": { ... }, "attribution": "Powered by Kindred (https://www.kindredoo.com)" }`
- `GET /api/catalogue/events/{id}` (`Authorization: Bearer <token>`) -> `200` `{ "data": { ... } }` or canonical event object
- `GET /api/catalogue/categories` (`Authorization: Bearer <token>`) -> `200` `{ "data": [ { "slug": "...", "label": "...", "count": 10 } ] }`
- `GET /api/catalogue/countries` (`Authorization: Bearer <token>`) -> `200` `{ "data": [ { "code": "GB", "name": "United Kingdom", "count": 25 } ] }`
- Error mapping: missing backend `KINDRED_API_KEY` -> `503` (safe configuration message without secret); upstream `401/403` -> `502`; upstream `429` -> `429` with the retry delay in the error message; invalid Flutter session -> `401`.

## 2. Weather & Geocoding (Open-Meteo — No API Key)

- Geocoding: `GET https://geocoding-api.open-meteo.com/v1/search?name=<city>&count=5&language=en&format=json`
- Forecast (max 16 days): `GET https://api.open-meteo.com/v1/forecast?latitude=<lat>&longitude=<lon>&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code&timezone=<iana_tz_or_auto>&forecast_days=16`
- Policy: forecasts are matched against `daily.time` in the event's local timezone; events beyond the 16-day forecast window or in the past do not show current weather as an event forecast.

## 3. Course Backend (Auth, Personal Events CRUD, Saves, Registrations, Community)

Every protected endpoint requires `Authorization: Bearer <token>` issued by `/api/auth/login` or `/api/auth/register`. Users manage only their own `events`, `saves`, `registrations`, and session profile.

- `GET /api/health` -> `{ "status": "ok", "storage": "sqlite", "catalogueConfigured": true|false, ... }`
- `POST /api/auth/register` (`{ name, email, password }`) -> `201 { token, user }` (new users start unverified)
- `POST /api/auth/login` (`{ email, password }`) -> `200 { token, user }`
- `POST /api/auth/logout` (`Authorization: Bearer <token>`) -> `204`
- `GET /api/me`, `PUT /api/me` (`{ name, photo? }`) -> `200 user`
- `GET /api/events` -> `200 Event[]` (current user's own events; ownership comes from the session)
- `GET /api/events/{id}` -> `200 Event`
- `POST /api/events` (`Event`) -> `201 Event` (any signed-in user may submit; server assigns `ownerId` and `status: "pending"`)
- `PUT /api/events/{id}` -> `200 Event` (owner only)
- `DELETE /api/events/{id}` -> `204` (owner only; verified missing on subsequent `GET`)
- Saved events: `GET /api/saves`, `POST /api/saves` (`{ id: eventId }`), `DELETE /api/saves/{eventId}`. Likes use the separate `/api/likes` resource with the same methods; a `kind` query does not select the resource.
- `GET /api/registrations`, `POST /api/registrations` (`{ eventId }`), `POST /api/registrations/check-in` (`{ payload, eventId }`)
- `GET /api/community?kind=post|message&parentId=...`, `POST /api/community`, `PUT /api/community/{id}` (`{ likes: [userId, ...], saves: [userId, ...] }`; the server changes only the current user's reaction)
- `POST /api/media` (`application/json`, `{ "base64": "<encoded image>" }`, decoded PNG/JPEG/WebP <= 5,000,000 bytes) -> `201 { id, url }`. Upload requires authentication and an HTTPS `PUBLIC_BASE_URL`; `GET /api/media/{id}` serves the stored image.

Errors return `{ "error": "Human-readable message" }` with `400`, `401`, `403`, `404`, `409`, `422`, `429`, `502`, or `503`.
