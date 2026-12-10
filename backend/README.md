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

## Public catalogue key

Copy `env/prod.example.json` to ignored `env/prod.json`. Put your Ticketmaster key in `CATALOGUE_API_KEY`, not in a tracked example, README or chat screenshot. The runner forwards it privately as `TICKETMASTER_API_KEY` to the server and to the ignored Flutter config. Restart the runner and rebuild/relaunch Flutter after changing the key. Direct hosted deployments set `TICKETMASTER_API_KEY` and `PUBLIC_BASE_URL=https://your-host` on the backend, and fill `BACKEND_API_HOST` in the local Flutter config.

The public catalogue adapter calls Ticketmaster directly; the independent backend verifies referenced provider ids using Ticketmaster and caches canonical snapshots for registration/saves. With no key the catalogue is honestly unconfigured; there is no fabricated live event response. Backend CRUD remains testable via My Events and the seeded workshop.

## Verification and moderation

```powershell
# local operator only; never exposed as a self-verification API:
python backend/server.py --verify-email person@example.org
python backend/server.py --publish-event EVENT_ID
```

New accounts cannot set verified=true through registration/profile endpoints. New events are pending; clients cannot promote status or change ownership. The verified owner may edit/archive/delete. These CLI commands act on the same default SQLite file; stop the server first for operator work, then restart. The SQLite file and images under `backend/data/` are private and ignored.

`POST /api/media` accepts JSON `{base64: ...}`, authenticates the user, allows PNG/JPEG/WebP up to 5 MB, and returns an opaque HTTPS image URL. Cover/profile uploads use this endpoint. `PUBLIC_BASE_URL` must be the actual HTTPS origin. Public image URLs are intended for shared event images; use demo images only during a public tunnel session.

## Tests and actual evidence

```powershell
python -m unittest discover -s backend -p test_server.py -v
flutter test tool/live_backend_test.dart --dart-define-from-file=env/live.local.json
```

The first command starts real local HTTP servers against isolated temporary SQLite databases. It covers auth, expiry/logout, ownership, profile trust boundaries, CRUD, malformed fields, scoped saves, concurrent uniqueness/capacity, check-in, participant chat, reactions, persistence and image upload. The second command is an **explicit online check** of actual Flutter repositories against the HTTPS endpoint. It is excluded from the fast offline `flutter test` suite. Sanitized results are under `docs/validation/`; no tokens, passwords or API keys are recorded in request traces. Postman screenshots and physical phone checks remain team tasks.

Database backup: stop the backend, then copy the entire `backend/data/` folder privately. Never commit it. All SQL parameters are bound; passwords use salted PBKDF2-HMAC-SHA256; only session token digests are stored server-side, with a seven-day expiry. The service does not provide production email verification/password reset, automated moderation, push delivery or a permanent hosting subscription.
