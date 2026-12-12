# Final Project evidence map (F1–F18)

Rechecked on 2026-12-11 against Final_Project_Brief (2).docx. The Final brief also carries over Lab 2 R1–R45; its original text must be checked separately. The project is not claimed fully compliant. The user requested preserving the existing UI and build() sizes.

| Item | Current implementation/evidence | Remaining |
|---|---|---|
| F1 features/owners | Auth, catalogue, community and other feature modules; TEAM owner allocation | Human acceptance and genuine contribution evidence |
| F2 seven reachable screens | Auth gate, four tabs and supporting routes; widget navigation tests | Whole-app physical-device walkthrough |
| F3 auth/storage/401 | SecureStore, AuthGate, logout and 401 callback; offline tests | Live/device session evidence |
| F4 growing list | API paging/query, debounce and query revisions; tests | Real Kindred response evidence |
| F5 resource join | RegisteredEvent joins Event and Registration; tests | Live demonstration |
| F6 adaptive/dark/font | Explore and details adapt at 600 px; dark mode and 2x catalogue-font test | Whole-app largest-font/device review |
| F7 states/forms/confirmations | Shared AsyncView, validators, busy guards and confirmations; widget tests | Physical keyboard/permission walkthrough |
| F8 public API and CRUD | Kindred proxy, Open-Meteo and included Python/SQLite CRUD backend; no Firebase | Live catalogue and Postman screenshots. The Final brief permits a local mock backend; permanent hosting is not imposed here |
| F9 cache/offline/retry | File cache, stale banner and collection error/Retry tests | Actual device cache fallback |
| F10 errors | Typed exceptions, specific messages, 401 teardown and BadResponse debug logging | Live status walkthrough |
| F11 fake end-to-end | Persistent demo repositories and bundled media; offline widget tests and earlier emulator evidence | Complete exam-machine/device rehearsal |
| F12 tests | 129/129 offline Flutter tests, runner 00:10 on Flutter 3.29.0; auth gate included | Each owner must understand the tests and defence rules |
| F13 style/layers | Analyzer 0; scratch formatting 116 files/0 changed with original hashes unchanged; shell layer check empty/exit 0 | NOT MET: Explore build() 157 lines, ReelPlayer 122, Create Event 206. These remain unchanged by request; no exception from the instructor is claimed |
| F14 decisions | 15 decisions with owner and rejected alternative in docs/decisions.md | Actual pair review/acceptance |
| F15 two Releases | v1.0.0 and v1.1.0 with arm64 APKs/symbols exist | Existing release tags predate the current main; updated signed final release and week-15 timing evidence remain |
| F16 branding/signing/checklist | Application identity/resources and prior signed-build evidence | README checklist still has 2 unchecked evidence items; a fresh final APK/symbol archive is needed |
| F17 physical phone | About screen implemented; emulator evidence retained | Real Android phone over mobile data and docs/screenshot_about_release.png not verified |
| F18 README/screens/video | Run/build instructions, four screenshots, team/architecture, updated test count and emulator recording | Refresh evidence for the final release; the emulator video does not establish F17 |

## Pair workflow and approval

At this review, GitHub PRs #1–#5 existed but their formal review lists were empty. Both authors need real partner reviews. Commit ratios depend on the required counting method: merge-inclusive history puts Yerassyl below 35%; excluding merges gives a different ratio and is not silently substituted for the brief's command. No artificial history, approvals, phone checks or releases have been created to close these requirements.

PROPOSAL.md now reflects the implemented Kindred/Open-Meteo data sources. Instructor approval of the initial proposal and scope changes is still pending evidence. A missing week-15 milestone cannot be repaired retroactively by a new release.
