# Qadam Events — API Documentation

This document covers the three data sources used by Qadam Events:
1. **Kindred Events API v1** (public event catalogue, proxied via Qadam backend)
2. **Open-Meteo API** (geocoding & 16-day weather forecasts, called directly without an API key)
3. **Qadam Backend** (SQLite-backed REST service for authentication, personal event CRUD, favorites, registrations/QR check-in, media uploads, community posts, and event chat)

---

## 1. Environment Variables & Secret Management

| Variable | Location | Purpose |
|---|---|---|
| `KINDRED_API_KEY` | Backend only (`.env` locally, Render env vars in production) | Bearer token for `https://www.kindredoo.com/api/v1`. **Never** placed in Flutter, `env/prod.json`, Postman, GitHub, API responses, or logs. |
| `KINDRED_BASE_URL` | Backend optional env (defaults to `https://www.kindredoo.com/api/v1`) | Override upstream Kindred API base URL if needed. |
| `HOST` | Backend env (defaults to `127.0.0.1` locally, `0.0.0.0` in Docker/Render) | Bind host for `backend/server.py`. |
| `PORT` | Backend env (defaults to `8787` locally) | Bind port for `backend/server.py`. |
| `QADAM_DB_PATH` | Backend env (defaults to `backend/data/qadam.sqlite3`, `/data/qadam.sqlite3` in Docker) | SQLite database file path. |
| `QADAM_SEED_DEMO` | Backend env (`false` in production; `--seed-demo` or `true` for local demo accounts) | Seeds disposable demo accounts (`organizer@qadam.demo`, `student@qadam.demo`). |
| `PUBLIC_BASE_URL` | Backend env (`https://<your-service>` or Render's `RENDER_EXTERNAL_URL`) | Origin used when building uploaded media HTTPS URLs. |
| `USE_FAKES` | Flutter `--dart-define` / `env/prod.json` | `true` for offline fake repositories; `false` for live HTTP repositories. |
| `ENV_NAME` | Flutter `--dart-define` / `env/prod.json` | `development`, `demo`, or `production`. |
| `BACKEND_API_HOST` | Flutter `--dart-define` / `env/prod.json` | Bare hostname of the Qadam backend (no `https://`). |
| `BACKEND_API_PATH` | Flutter `--dart-define` / `env/prod.json` | Backend path prefix (`/api`). |
| `WEATHER_API_HOST` | Optional Flutter `--dart-define` (default `api.open-meteo.com`) | Open-Meteo forecast hostname. |
| `GEOCODING_API_HOST` | Optional Flutter `--dart-define` (default `geocoding-api.open-meteo.com`) | Open-Meteo geocoding hostname. |

---

## 2. Kindred Events API (via Qadam Backend Proxy)

Flutter does **not** hold `KINDRED_API_KEY`. Instead, authenticated Flutter clients call Qadam backend's `/api/catalogue/*` routes over HTTPS (`Authorization: Bearer <qadam_session_token>`), and `backend/server.py` forwards requests to `https://www.kindredoo.com/api/v1` with `Authorization: Bearer <KINDRED_API_KEY>`.

### Endpoints
- `GET /api/catalogue/events`
  - **Query parameters:** `q`, `country`, `city`, `category`, `from` (ISO-8601), `to` (ISO-8601), `page` (1-based), `limit` (1–100), `sort` (`start`, `-start`, `created_at`)
  - **Response `200`:**
    ```json
    {
      "data": [
        {
          "id": "evt_123",
          "title": "London Tech Summit",
          "category": "conference",
          "category_label": "Conference",
          "start": "2026-12-15T09:00:00Z",
          "end": "2026-12-15T17:00:00Z",
          "time_known": true,
          "timezone": "Europe/London",
          "venue": "TechSpace",
          "city": "London",
          "country": "GB",
          "country_name": "United Kingdom",
          "latitude": 51.5074,
          "longitude": -0.1278,
          "is_free": false,
          "price_min": 45,
          "currency": "GBP",
          "summary": "...",
          "description": "...",
          "image_url": "https://...",
          "ticket_url": "https://...",
          "kindred_url": "https://www.kindredoo.com/events/..."
        }
      ],
      "pagination": { "page": 1, "limit": 12, "total": 100, "total_pages": 9, "has_more": true },
      "filters": {},
      "attribution": "Powered by Kindred (https://www.kindredoo.com)"
    }
    ```
- `GET /api/catalogue/events/{id}` -> Returns a single Kindred event (`{"data": {...}}`).
- `GET /api/catalogue/categories` -> Returns available category slugs and labels (`{"data": [{"slug": "music", "label": "Music", "count": 42}]}`).
- `GET /api/catalogue/countries` -> Returns supported countries (`{"data": [{"code": "GB", "name": "United Kingdom", "count": 25}]}`).

### Proxy Error Handling
| Condition | HTTP Status | Behavior |
|---|---|---|
| Invalid or expired Qadam session | `401` | Triggers `UnauthorizedException` and clears session in `AuthGate`. |
| Missing/invalid backend `KINDRED_API_KEY` | `503` / `502` | Returns clear configuration error JSON without exposing secret values. |
| Event ID not found | `404` | Mapped to `NotFoundException`. |
| Kindred upstream rate limit | `429` | Includes the retry delay in the error message; mapped to `RateLimitException`. The backend does not forward a `Retry-After` response header. |
| Network failure / offline | — | Mapped to `NoConnectionException`; `HttpCatalogueRepository` serves documents-dir cached page with stale indicator only on offline failures. |

---

## 3. Open-Meteo Weather & Geocoding API

Open-Meteo requires **no API key**. Requests omit Bearer tokens and run through `ApiClient(protected: false)`. Both geocoding coordinates and weather forecasts are cached locally in `getApplicationDocumentsDirectory()`.

### Endpoints
1. **Geocoding:**
   `GET https://geocoding-api.open-meteo.com/v1/search?name=<city>&count=5&language=en&format=json`
   - Matches optional country code (`GB`, `KZ`, etc.) or country name when selecting among candidate cities.
2. **Forecast:**
   `GET https://api.open-meteo.com/v1/forecast?latitude=<lat>&longitude=<lon>&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code&timezone=<iana_tz_or_auto>&forecast_days=16`

### Displayed Metrics & Forecast Horizon Policy
- Displays: current/forecast condition label, current temperature (`°C`), apparent temperature (`Feels like`), relative humidity (`%`), wind speed (`km/h`), precipitation probability (`%`), daily high/low (`°C`), local timezone, and `"Weather data by Open-Meteo"` attribution.
- **16-Day Forecast Rule:** The event start timestamp is shifted to the forecast's UTC offset (`utc_offset_seconds`) to compare calendar dates in the event's local timezone:
  - **Same local calendar day (`today`):** displays current conditions alongside today's daily high/low and precipitation probability.
  - **Within `daily.time` (days +1..15, `forecastDay`):** displays the daily forecast (min/max temperature, precipitation probability, WMO condition) without claiming current temperature is that future day's weather.
  - **Beyond 16 days (`beyondHorizon`):** explicitly informs the user that Open-Meteo forecasts cover up to 16 days (avoiding misleading current-weather substitution).
  - **Past events (`past`):** informs the user that forecast data is not shown for past events.

---

## 4. Qadam Backend Endpoints

All protected endpoints require `Authorization: Bearer <token>`.

- **Health:** `GET /api/health` -> `200` with `service: "qadam-course-backend"`, `storage: "sqlite"`, `status: "ok"`, `catalogueConfigured: true|false`, and `mediaBaseConfigured: true|false`.
- **Auth:** `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/me`, `PUT /api/me`.
- **Personal Events CRUD (Organizer):** `GET /api/events`, `GET /api/events/{id}`, `POST /api/events` (`201`, enters `pending` moderation), `PUT /api/events/{id}`, `DELETE /api/events/{id}` (`204`).
- **Favorites & Likes:** separate `/api/saves` and `/api/likes` resources, each with `GET`, `POST` (`{ id: eventId }`), and `DELETE /{eventId}`. The current session scopes ownership.
- **Registrations & QR Check-in:** `GET /api/registrations`, `POST /api/registrations`, `POST /api/registrations/check-in`.
- **Community & Chat:** `GET /api/community?kind=post|message&parentId=...`, `POST /api/community`, `PUT /api/community/{id}` for likes/saves; only the current user's reaction changes.
- **Media Upload:** authenticated `POST /api/media` with JSON `{ "base64": "<encoded image>" }`, decoded PNG/JPEG/WebP <= 5,000,000 bytes -> `201 { "id": "...", "url": "https://..." }`. The backend requires an HTTPS public base URL. `GET /api/media/{id}` returns the stored image.
