# Qadam course backend

Python 3.10+; standard library only. A separate real HTTP service stores users, opaque sessions, organizer events, saves/likes, registrations, community and images in SQLite. No Firebase or backend SDK is used. This is a **local course mock backend**, allowed by Final F8, not a production identity service.

## Local API

```powershell
python backend/server.py --seed-demo
```

Base URL: `http://127.0.0.1:8787/api`; health: `/api/health`. This binds loopback only. `--seed-demo` deliberately creates organizer@qadam.demo and student@qadam.demo with password Qadam2026!, plus a published local workshop. These are disposable demo accounts, not production credentials. Without this flag no demo accounts are created.

The Flutter live client uses HTTPS. To connect it from Android/web, use the temporary HTTPS runner below, or deploy this same server behind your own trusted HTTPS reverse proxy. Do not disable certificate validation or expose plain HTTP to a public network.

## Temporary HTTPS demo

Only run this after you decide to expose the **demo** backend publicly:

```powershell
python backend/live.py
# keep it running; in a second terminal from the project root:
flutter run --dart-define-from-file=env/live.local.json
```

The runner downloads cloudflared from its official GitHub release, verifies the published SHA-256, starts only this backend behind a temporary Cloudflare HTTPS tunnel, checks health, and writes ignored `env/live.local.json`. It runs hidden child processes and stops them on Ctrl+C. Its URL changes each start and stops working when the runner closes. It is not permanent hosting. Demo credentials are intentionally documented, so do not enter personal data. For a real deployment use private account provisioning, a stable HTTPS hostname, retention policy and operational hardening.

Official tunnel reference: https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/ .

## Kindred catalogue API key (backend-only)

Copy `.env.example` to `.env` in the repository root (`.env` is gitignored) and set `KINDRED_API_KEY`. Never place `KINDRED_API_KEY` inside Flutter, `env/prod.json`, Postman, GitHub, API responses, or logs.

`backend/server.py` automatically loads `.env` if present and proxies authenticated Flutter requests (`/api/catalogue/events`, `/api/catalogue/events/{id}`, `/api/catalogue/categories`, `/api/catalogue/countries`) to `https://www.kindredoo.com/api/v1` using `Authorization: Bearer <KINDRED_API_KEY>`.

If `KINDRED_API_KEY` is missing, the proxy returns `503` with a safe configuration error without exposing secrets, and `/api/health` reports `"catalogueConfigured": false`. Backend CRUD, auth, saves, registrations, community, chat, and Open-Meteo weather in Event Details remain usable independently.

## Verification and moderation

```powershell
# local operator only; never exposed as a self-verification API:
python backend/server.py --verify-email person@example.org
python backend/server.py --publish-event EVENT_ID
```

New accounts cannot set verified=true through registration/profile endpoints. New events are pending; clients cannot promote status or change ownership. The verified owner may edit/archive/delete. These CLI commands act on the same default SQLite file; stop the server first for operator work, then restart. The SQLite file and images under `backend/data/` are private and ignored.

`POST /api/media` accepts `multipart/form-data`, authenticates the user, allows PNG/JPEG up to 2 MB, and returns an opaque HTTPS image URL. Cover/profile uploads use this endpoint. `PUBLIC_BASE_URL` must be the actual HTTPS origin. Public image URLs are intended for shared event images; use demo images only during a public tunnel session.

## Tests and actual evidence

```powershell
python -m unittest discover -s backend -p test_server.py -v
flutter test tool/live_backend_test.dart --dart-define-from-file=env/live.local.json
```

The first command starts real local HTTP servers against isolated temporary SQLite databases. It covers auth, expiry/logout, ownership, profile trust boundaries, CRUD, malformed fields, scoped saves, concurrent uniqueness/capacity, check-in, participant chat, reactions, persistence, image upload, and mocked Kindred proxy forwarding/error mapping. The second command is an **explicit online check** of actual Flutter repositories against the HTTPS endpoint. It is excluded from the fast offline `flutter test` suite. Sanitized results are under `docs/validation/`; no tokens, passwords or API keys are recorded in request traces. Postman screenshots and physical phone checks remain team tasks.

Database backup: stop the backend, then copy the entire `backend/data/` folder privately. Never commit it. All SQL parameters are bound; passwords use salted PBKDF2-HMAC-SHA256; only session token digests are stored server-side, with a seven-day expiry. The service does not provide production email verification/password reset, automated moderation, push delivery or a permanent hosting subscription.

## Permanent HTTPS hosting configuration

To avoid relying on `127.0.0.1` or a temporary laptop tunnel in production, `backend/Dockerfile`, `render.yaml` (repo root), and `backend/render.yaml` package `backend/server.py` for TLS-terminating cloud hosts (such as Render, Fly.io, or Railway):

### Variable alignment (Flutter ↔ Backend ↔ Docker ↔ Render)

| Variable | Where used | Value / format |
|---|---|---|
| `KINDRED_API_KEY` | `.env` / `render.yaml` / `server.py` | Backend-only Kindred bearer API key (never placed in Flutter or Postman) |
| `KINDRED_BASE_URL` | `.env.example` / `render.yaml` / `server.py` | `https://www.kindredoo.com/api/v1` |
| `BACKEND_API_HOST` | `env/prod.example.json` / `lib/core/env.dart` | Bare deployed backend hostname (e.g. `qadam-events-backend.onrender.com`, no `https://`) |
| `BACKEND_API_PATH` | `env/prod.example.json` / `lib/core/env.dart` | `/api` |
| `WEATHER_API_HOST` | `lib/core/env.dart` (optional `--dart-define`) | `api.open-meteo.com` (no API key required) |
| `GEOCODING_API_HOST` | `lib/core/env.dart` (optional `--dart-define`) | `geocoding-api.open-meteo.com` (no API key required) |
| `USE_FAKES` | `env/prod.example.json` / `lib/core/env.dart` | `false` in production; `true` for offline demo |
| `ENV_NAME` | `env/prod.example.json` / `lib/core/env.dart` | `production` |
| `HOST` | `backend/Dockerfile`, `render.yaml`, `server.py` | `0.0.0.0` in containers (`127.0.0.1` locally) |
| `PORT` | `backend/Dockerfile`, `server.py` | `8787` locally/Docker; injected by cloud platform |
| `QADAM_DB_PATH` | `backend/Dockerfile`, `render.yaml`, `server.py` | `/data/qadam.sqlite3` on persistent volume |
| `QADAM_SEED_DEMO` | `backend/Dockerfile`, `render.yaml`, `server.py` | `false` in production (`true` only for staging demo) |
| `PUBLIC_BASE_URL` | `render.yaml` / `server.py` | `https://<your-service-domain>` (falls back to Render's `RENDER_EXTERNAL_URL` or `https://$BACKEND_API_HOST`) |

### Step-by-step Render deployment

1. Create a Web Service on Render connected to the GitHub repository (Render auto-detects root `render.yaml`, which builds `./backend/Dockerfile` with persistent 1 GB disk mounted at `/data` and health check `/api/health`).
2. In the Render dashboard environment settings, supply `KINDRED_API_KEY` (your Kindred API key) and `PUBLIC_BASE_URL` (`https://<your-service>.onrender.com`, or rely on `RENDER_EXTERNAL_URL`). Keep `QADAM_SEED_DEMO=false` for real usage, or set `true` temporarily if seeding demo accounts.
3. Verify health from any network: `curl -i https://<your-service>.onrender.com/api/health` (must return `200` with `{"status":"ok","storage":"sqlite","catalogueProvider":"kindred","catalogueConfigured":true,...}`).
4. Copy `env/prod.example.json` to ignored `env/prod.json`, set `BACKEND_API_HOST` to `<your-service>.onrender.com` (bare hostname), then run/build Flutter with `--dart-define-from-file=env/prod.json`.

No live public URL is claimed until deployed and verified by the team.
