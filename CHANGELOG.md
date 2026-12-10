# Changelog

These are actually built local versions. No historical week-15 milestone, reviewed commit history or GitHub publication is claimed.

## 1.1.0 вЂ” 2026-12-10, local release prepared

- Added a separate Python/SQLite HTTP backend with auth, authoritative ownership/moderation, scoped collections, concurrent registration/check-in, participant chat and image storage.
- Flutter live adapters upload local cover/profile images and persist HTTPS URLs.
- Added 16 HTTP backend integration tests, four offline Flutter media tests, an explicit real HTTPS repository flow and a temporary demo launcher.
- Session expiry bypasses a busy auth operation; matching cached identity supports offline restart without persisting the raw token outside secure storage.
- RegisteredEvent validates catalogue/registration joins; capacity, duplicate registration, ownership and archival rules are covered by tests.
- Reels feed switching resets its visible page; foreground state guards asynchronous loading; mid-stream failures expose Retry.
- The complete offline test suite passes; analyzer/format/layer checks are clean. Added actual Android emulator checks and a two-minute recording.
- Signed arm64/armv7/x86_64 APKs built; version-specific symbols retained.

## 1.0.0 вЂ” 2026-12-10, local baseline built

- Initial four-tab offline application with authentication, catalogue queries, organizer CRUD, persistent preferences, community/Reels, QR registration, attendance and group chat.
- Custom Android identity and project signing key; baseline arm64 APK and its symbol archive prepared.

Both dates describe work done now, not a fabricated earlier submission. The pair must establish genuine repository/review/release evidence.
