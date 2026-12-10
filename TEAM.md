# Qadam Events — pair agreement

Members: **Tasbolat Yerassyl** and **Abiev Bekarys**, as supplied by the user.

This is a proposed responsibility and review allocation for the Final Project, not a statement of past authorship. The implementation was prepared with Codex assistance. Each named owner must study, modify, test and accept their area before the defence; neither commit counts nor reviews have been invented.

## Owners

| Responsibility / folders | Owner | Reviewer |
|---|---|---|
| catalogue: models, mapper, repositories, Explore and search tests | Tasbolat Yerassyl | Abiev Bekarys |
| community, reels and comments, including their tests | Tasbolat Yerassyl | Abiev Bekarys |
| event_details, favourites and cross-resource ticket join review | Tasbolat Yerassyl | Abiev Bekarys |
| core/api, errors, theme, shared widgets; HTTP tests | Tasbolat Yerassyl | Abiev Bekarys |
| auth: user model, repositories, auth gate and tests | Abiev Bekarys | Tasbolat Yerassyl |
| my_events, create_event: CRUD, ownership, moderation and tests | Abiev Bekarys | Tasbolat Yerassyl |
| registration, chat, attendance and business-rule tests | Abiev Bekarys | Tasbolat Yerassyl |
| profile, settings, about and persistence | Abiev Bekarys | Tasbolat Yerassyl |
| core/storage, navigation, main.dart composition | Abiev Bekarys | Tasbolat Yerassyl |
| Android/iOS/web host configuration, signing, release, CI | Abiev Bekarys | Tasbolat Yerassyl |
| Documentation and whole-app regression/screenshots | Tasbolat Yerassyl | Abiev Bekarys |

Both members own feature work end-to-end and a shared technical area. Tests mirror the corresponding feature owner; `test/support` and screenshots are shared under the last row.

## Workflow

Create real branches named `feature/<name>` and pull requests reviewed by the partner. Each reviewer makes at least one substantive change-request comment and verifies the change. Keep main protected. Before defence, each member implements a real change in their allocated area under their own configured Git name/email. Do not split generated commits artificially to fabricate contribution percentages.

No remote repository or two-member commit history was supplied. Real PR links and acceptance signatures must be added by the team.

| Acceptance | Status |
|---|---|
| Tasbolat has reviewed/accepted allocated features | Pending |
| Abiev has reviewed/accepted allocated features | Pending |
| Instructor proposal approval | Pending; no evidence supplied |
| Repository URL and reviewed pull requests | Pending |

## Contributions

Paste the real output of `git shortlog -sn --all` here before defence. Neither contributor should fall below the brief’s 35% minimum, and both must be able to explain the partner’s decisions. Current contribution counts are not asserted.

## Data sources

Public catalogue: `https://app.ticketmaster.com/discovery/v2/`. Selected because it has nested event/venue/media/classification data and official query/paging. City coverage must be verified with the team’s API key; this is a provisional provider selection.

Collection/auth/community REST: configured with `BACKEND_API_HOST` and `BACKEND_API_PATH`; **base URL not yet supplied**. Real adapters implement the contract in `docs/api/contract.md`. Demo repositories persist locally and are explicitly labelled offline demo, not a hosted service.

## Decisions

See `docs/decisions.md` for assigned decision-review owners, alternatives and tradeoffs. Add acceptance dates after each owner and reviewer actually verify the decision. See `docs/defence-ru.md` for each person’s demonstration and study plan.
