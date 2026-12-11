# Qadam Events вЂ” pair agreement

Members: **Tasbolat Yerassyl** and **Abiev Bekarys**, as supplied by the user.

This is a proposed responsibility and review allocation for the Final Project, not a statement of past authorship. The implementation was prepared with Codex assistance. Each named owner must study, modify, test and accept their area before the defence; neither commit counts nor reviews have been invented.

## Owners

| Responsibility / folders | Owner | Reviewer |
|---|---|---|
| catalogue, weather: models, mappers, repositories, Explore, Weather section and tests | Tasbolat Yerassyl | Abiev Bekarys |
| community, reels and comments, including their tests | Tasbolat Yerassyl | Abiev Bekarys |
| event_details, favourites and cross-resource ticket join review | Tasbolat Yerassyl | Abiev Bekarys |
| core/api, errors, theme, shared widgets; test/core/api_client_test.dart | Tasbolat Yerassyl | Abiev Bekarys |
| core/env.dart, core/state/, core/storage, core/navigation, main.dart, test/core/live_media_test.dart | Abiev Bekarys | Tasbolat Yerassyl |
| auth: user model, repositories, auth gate and test/features/auth/ | Abiev Bekarys | Tasbolat Yerassyl |
| my_events, create_event: CRUD, ownership, moderation and test/features/my_events/, create_event/ | Abiev Bekarys | Tasbolat Yerassyl |
| registration, chat, attendance and test/features/registration/, chat/ | Abiev Bekarys | Tasbolat Yerassyl |
| profile, settings, about, persistence and test/features/profile/, settings/, about/ | Abiev Bekarys | Tasbolat Yerassyl |
| Android/iOS/web host configuration, signing, release, CI | Abiev Bekarys | Tasbolat Yerassyl |
| Documentation and whole-app regression/screenshots | Tasbolat Yerassyl | Abiev Bekarys |

Both members own feature work end-to-end and a shared technical area. Tests mirror the corresponding feature owner; `test/support` and screenshots are shared under the last row.

## Workflow

Create real branches named `feature/<name>` and pull requests reviewed by the partner. Each reviewer makes at least one substantive change-request comment and verifies the change. Keep main protected. Before defence, each member implements a real change in their allocated area under their own configured Git name/email. Do not split generated commits artificially to fabricate contribution percentages.

Repository: https://github.com/Yerasyl2006/FlutterFinal . Source and signed releases are published during the current preparation. Genuine two-member PR reviews and acceptance signatures must still be added by the team.

| Acceptance | Status |
|---|---|
| Tasbolat has reviewed/accepted allocated features | Pending |
| Abiev has reviewed/accepted allocated features | Pending |
| Instructor proposal approval | Pending; no evidence supplied |
| Repository URL and reviewed pull requests | Repository published; human pair PR reviews pending |

## Contributions

Current `git shortlog -sn --all` output (prior to Abiev Bekarys adding human feature PRs):

```text
     2  Erasyl
     1  Yerasyl2006
```

Before defence, neither contributor may fall below the brief's 35% minimum, and both must be able to explain the partner's decisions.

## Data sources

Public catalogue: `https://www.kindredoo.com/api/v1` (Kindred Events API v1), proxied through `backend/` (`/api/catalogue/*`) so `KINDRED_API_KEY` remains exclusively on the backend and is never bundled into the Flutter client.

Weather & geocoding: Open-Meteo (`https://api.open-meteo.com/v1/forecast` and `https://geocoding-api.open-meteo.com/v1/search`), requiring no API key, cached locally and capped strictly at Open-Meteo's 16-day forecast window in the event's local timezone.

Collection/auth/community/proxy REST: local SQLite-backed HTTP service included in `backend/`. Local loopback URL **http://127.0.0.1:8787/api**; Flutter connects through a trusted HTTPS reverse proxy, cloud container deployment (`backend/Dockerfile` / `backend/render.yaml` / `render.yaml`), or the temporary tunnel in `backend/README.md`. The ignored `env/prod.json` (or `env/live.local.json`) supplies `BACKEND_API_HOST`, while backend `.env` / Render env supplies `KINDRED_API_KEY`. No permanent public URL is claimed until deployed and verified.

## Decisions

See `docs/decisions.md` for assigned decision-review owners, alternatives and tradeoffs. Add acceptance dates after each owner and reviewer actually verify the decision. See `docs/defence-ru.md` for each personвЂ™s demonstration and study plan.
