# Decisions and review responsibilities

These implementation choices require acceptance by the named team member and partner. Names assign review/defence responsibility; they do not claim those people authored an unreviewed decision.

1. Provider + ChangeNotifier make state changes visible and testable; reject a global mutable singleton. Responsible: Tasbolat Yerassyl.
2. A single HTTPS client handles statuses/timeouts; reject per-screen HTTP calls. Responsible: Tasbolat Yerassyl.
3. Open-Meteo calls (`geocoding-api.open-meteo.com`, `api.open-meteo.com`) omit Bearer credentials; Qadam backend proxies Kindred Events (`kindredoo.com/api/v1`) behind user authentication so `KINDRED_API_KEY` stays server-only; reject bundling a provider secret in Flutter or sending the Qadam session to a public weather API. Responsible: Tasbolat Yerassyl.
4. Kindred Events (`kindredoo.com/api/v1`) is the primary public catalogue proxied by the Qadam backend, enriched with Open-Meteo weather forecasts strictly capped to the 16-day forecast horizon; reject using current weather as a forecast for a distant event or depending on a single public provider for both resources. Responsible: Tasbolat Yerassyl.
5. Fakes persist device records and explicitly label demo behavior; reject local writes masquerading as server confirmation. Responsible: Abiev Bekarys.
6. Secure storage holds sessions; preferences hold lightweight settings; reject token storage in plain preferences. Responsible: Abiev Bekarys.
7. Imported photos and cache use documents storage; reject temporary file paths for permanent UI data. Responsible: Abiev Bekarys.
8. A per-user provider scope is disposed on logout; reject stale account state leaking into another session. Responsible: Abiev Bekarys.
9. Four independent Navigators preserve tab state; reject replacing the whole home screen on every tab selection. Responsible: Abiev Bekarys.
10. New organizer events enter moderation; reject automatic unverified publication. Responsible: Abiev Bekarys.
11. QR payloads contain opaque registration ids and event ids; reject embedding names/email. Responsible: Abiev Bekarys.
12. Reel playback follows tab, route and application lifecycle; reject background audio from an inactive feed. Responsible: Tasbolat Yerassyl.
13. Registration + Event are joined in a tested presentation model; reject joining raw JSON in widget build. Responsible: Tasbolat Yerassyl.
14. Release signing requires a dedicated local keystore; reject debug-key fallback in release. Responsible: Abiev Bekarys.
15. Required evidence remains unchecked until actually produced; reject fabricated GitHub releases, reviews, phone tests or instructor approval. Responsible: both members.
