# Repo Summary: brixeler-web

## 2026-11-30 pending authenticated gift-claim guard

- Additive migration `20261130140000_restore_gift_claim_account_guard.sql` repairs the regression where `20260829120000_growth_shared_data_model.sql` replaced the earlier suspension-guarded `create_gift_claim(uuid,uuid)` wrapper. It renames the latest Growth implementation to the established internal implementation name, preserves its body and service-role behavior, and recreates the public SECURITY DEFINER wrapper with `current_account_not_suspended()` plus authenticated/service-role grants. The older pre-Growth implementation is retained under a legacy internal name and is not directly executable by authenticated callers.
- Rollback-only coverage is in `supabase/tests/gift_claim_account_guard_contracts.sql`: catalog wrapper/delegation/grant assertions, active owner success and eligibility consumption, cross-owner denial, suspended denial, and no claim/eligibility mutation on denial. No staging or production application occurred; local Docker remains unavailable.

## 2026-11-30 pending initial CIL database contract

- Additive migration `20261130130000_initial_cil_submission.sql` is prepared for root review but has not been applied to staging or production. It adds nullable `deal_stage_entries.project_id` with an `ON DELETE SET NULL` FK so legacy rows/direct inserts remain compatible, a server-only SHA-256 request receipt, and authenticated `submit_initial_cil(uuid, uuid, numeric, text, text, text, text, text[])`.
- The RPC derives project/developer names only from an active, published, approved, non-demo project/developer with current published inventory; binds the agent to `auth.uid()`, requires `current_account_not_suspended()` plus an active/verified profile before any receipt retry return, normalizes/validates amount and client fields, uses server-owned `CIL`/`Submitted`/`bank_transfer`/null-source defaults, and returns only id/project/stage/status/timestamps. Repeated canonical arguments return the original row; a changed fingerprint conflicts. Existing public document buckets are not accepted.
- Optional document paths use a new private `cil-initial-docs` bucket (5 MiB, PDF/JPEG/PNG/WebP) with first-folder/owner policies and an existence/ownership check inside the RPC. The receipt stores a digest rather than client PII. Rollback-only coverage is in `supabase/tests/initial_cil_submission_contracts.sql`; local Docker was unavailable, so execution remains parent-owned.

## 2026-11-30 isolated staging migration replay

- Root replayed the complete post-baseline migration chain against isolated Free staging `fnutkrkyyplefqebottt` with Supabase CLI 2.116.0. Dry-run and `--yes` apply both passed; the dry-run proposed exactly 46 files (45 missing post-baseline migrations plus `20261129120000_restore_users_profile_update_privileges`), the application exited 0, and the staging ledger now has 68 entries.
- Readback showed one synthetic QA `users_profile` row, zero `agent_experience`, `projects`, or `properties` rows, and confirmed that `developer_project_phases`, `project_unit_variants`, and `deal_stage_entries` exist. The QA user is preserved; no real business data was involved and demo-seed review remains outstanding.
- Production project `zihysavpjeyurshpohqf` was untouched. This is an isolated staging replay receipt; SQL and application source were not changed.

## 2026-11-25 final exact developer cleanup receipt

- Root completed the exact canonical cleanup after a rollback-only FK rehearsal and graph correction. The 12 non-protected developer rows, 9 memberships, 21 projects, 25 phases, 20 unit types, 2 variants, and 10 company-owned properties were removed. Two agent-owned properties were retained with full-row checks; only their removed project/phase references were nulled, apart from the expected automatic `updated_at` timestamp. Six non-demo target memberships used the designed service-role flag-only path for the valid prelaunch batch.
- Final live counts: two protected developer companies, 2 memberships, 3 projects, 3 phases, 7 central admins, and 11 mobile profiles. Auth reconciliation was 9 target Auth IDs: one mobile-linked identity retained and 8 exclusive identities retired through supported `deleteUser`, with per-identity preservation checks. No direct Auth SQL, trigger/FK bypass, persistent grant, or app change.
- Protected business fingerprints (148), all profile/admin full rows, retained-property invariants, and timestamp guards passed. Storage deletion is 0; 83 object bytes (60,788,829 bytes) were SHA-256 verified in the private mode-0700/0600 recovery directory `.local/developer-cleanup-20261124/` (backup digest `d870f618cc9e8a601996557a8c7f5dd0c4d463f4994881058ce33748cf25029f`). Storage shared-reference review and any restore remain separate; Auth recovery requires provider recreation plus explicit membership remapping.

## 2026-11-25 Developer upload limit contract (pending rollout)

- `src/lib/storageUploadRules.mjs` is the shared browser/server-safe upload contract. All developer media buckets (logos, project/unit images, brochures, voice notes, and videos) now use a 200 MiB per-file limit; non-developer reward icons remain 5 MiB. The signed route still requires bounded Storage and exact MIME allowlists, while `DeveloperMediaField` rejects oversized picker/drop files before signing. The profile logo preview uses the same shared 200 MiB constant.
- `next.config.ts` raises the Server Action body ceiling to 220 MB for multipart overhead. Additive migration `supabase/migrations/20261125110000_raise_developer_media_bucket_limits.sql` raises all six developer media buckets to `209715200` bytes without changing MIME allowlists. Follow-up migration `supabase/migrations/20261125111500_preserve_non_developer_storage_caps.sql` makes the former 50 MiB project-wide cap explicit for existing NULL non-developer buckets before the global cap is raised. No live migration, deployment, or authenticated boundary upload has been performed in this pass.
- Focused contracts pass 27/27; typecheck, lint, build, and `git diff --check` pass locally. The full release gate and any live rollout remain parent-owned follow-ups. The prior `20261124220551` rollout receipt remains historical and is superseded by this pending 200 MiB contract.

## 2026-11-23 final cleanup receipt

- Dashboard template/feedback source `49e8bff` remains the released app snapshot; hosted invite correction was verified separately and no new app/mobile deployment is part of this handoff.
- Canonical migrations `20261121215614_safe_demo_cleanup_workflow.sql` and `20261123072926_inventory_delete_audit_fk_safety.sql` are live and root-validated with rollback-only SQL coverage. After fail-closed review, the final conservative business transaction committed 38 rows across 17 groups. Readback found 38/38 candidates absent, 32/32 protected business rows unchanged, 7 admins, 11 profiles, and 26 protected Auth IDs intact; 81 business rows remain: 49 FK-blocked, 24 operator-retained (one company plus 23 inventory), and 8 recent/unknown. Auth remains one supported-API deletion with two blocked super-admin memberships; Storage deletion remains 0 with 135 objects preserved. This is a partial cleanup result with no blanket all-old-data-removed claim.
- Auth receipt remains one supported-Admin-API deletion with 7 admins, 11 mobile profiles, and protected Auth union 26 intact; two old super-admin memberships remain blocked. Storage deletion remains 0, with 135 objects preserved and 26 ambiguous developer-media objects awaiting attribution and byte-level backup. Focused cleanup/identity tests pass 7/7 and the full JavaScript suite passes 191/191. No blanket demo-cleanup-complete claim.

## 2026-11-19 current admin patch verification

- The local-only admin access patch remains uncommitted and undeployed: `20261117194804_admin_access_scope.sql`, `supabase/tests/admin_access_scope.sql`, and `supabase/tests/agent_access_restore.sql`. The companion coverage report is `docs/admin-action-sweep-2026-11-17.md`; the production browser boundary remains documented in `docs/admin-live-sweep-2026-11-17.md`.
- Disposable Supabase stack `supabase_db_brixeler-admin-db.3Ud3NJ` on `127.0.0.1:55441` contains 58 ledger rows (21 frozen baseline + 37 post-baseline) through the admin migration. All 15 SQL suites pass; `transactional_notification_pushes.sql` uses local `supabase_admin` only through the loopback-safe runner path. Error-level database lint is clean; four warning groups remain pre-existing in Growth/webhook preview functions.
- `scripts/test-database-reliability.sh` keeps remote URLs on their supplied role and rejects a mixed remote target/local admin URL. `tests/database-runner.test.mjs` covers local substitution, remote preservation, and unsafe configuration rejection. No production grant, data, migration, deployment, or secret changed.

## 2026-11-11 Current work

- Developer resale portal routes are dormant; developer resale backend and admin data are retained.
- Public inventory template bypasses developer-host rewriting. Pasted media URLs require exact approved HTTPS hosts and portal images suppress referrers.
- Developer plan JSON now carries compound, unit type, standard price, installment distribution, maintenance, finishing fees, and delivery condition fields. Mobile displays these and calculates custom estimates separately.
- Additive resume migration provides owner RLS, private documents, an active-viewer redacted share RPC, and verified history derived from paid non-demo Sales Claims whose details freeze after payment. Transactional deal/support push outbox rechecks opt-in and token ownership before dispatch and retry. Both migrations are live under ledger versions `20261111141109` and `20261111142652`; 13 local SQL suites and DB lint pass.


- 2026-11-09 production user QA: all admin/developer sidebar routes rendered; demo project media upload, draft, phase, unit type, and phase release worked. Project release exposed a `new_release`/`new_launch` database mismatch, and new projects failed to inherit explicit company demo flags. Scoped fixes and copy cleanup passed the 137-test release gate; deterministic admin date formatting prepared after a hydration warning. See TASK_LOG. Demo QA project `b40c13e5-6795-4007-991b-225e2ca0d6dc` was manually flagged under `prelaunch-demo-20260908` and remains draft/mobile-hidden.

- 2026-11-09: Developer project setup/media/release update passed the full 134-test release gate. Production Supabase Storage migration `20261109163240_project_media_bucket_limits.sql` applied; signed image upload/remove succeeded. Dashboard commit `1629674` pushed to GitHub and Railway production deployment `9652b1f9-3d28-4b55-a699-87fc112a602e` succeeded. Login routes and the new authenticated media endpoint verified live. Mobile build remains deferred.

- 2026-09-15: current dashboard/API/database source prepared for GitHub handover with README/HANDOVER, sanitized memory, safe dependency patches (Next.js 16.3.5), zero npm audit findings, build/lint and 131 JS tests passing. Secrets/provider access remain external.

- 2026-09-08: selective release 544164d live (Railway 8c6f6c48-a237-44d7-9572-6831c27ecd29). Shared surface-based dashboard contrast and demo-hidden publication labels; migration 20260908110000 applied and remaining 25 exact-ID demo flags completed without reward changes. Release gate 127 tests and 11 SQL suites pass. Real QA onboarding through phase unit types verified; native tests/release still deferred. See docs/dashboard-contrast-and-demo-completion-2026-09-08.md.

## Current launch verification — September 8 (supersedes older pending entries)

Final release status SUCCESS; all eight live authenticated developer sidebar routes verified with immediate branding. Recovery artifacts persisted in gitignored `.local/launch-20260908/`. Report records deferred demo flags and legacy published-chip wording.

Resend Verified; authorized QA invitation delivered/accepted/login recorded, profile incomplete. Selective release f60153c prepared and Railway deployment 17e165a1-9f4e-4a1d-baa7-cc653ed532ef requested; final status in docs/launch-journey-release-2026-09-08.md. Supabase publication fix 20260908100000 live, ledger up to date. Exact release 116 JS tests/build/lint and ten isolated SQL suites pass. User skipped native testing; mobile 28 tests/type/policies pass, no build/OTA. All existing business data confirmed demo; 25 safe rows flagged, all companies/projects/app profiles now demo. Listing/deal flags and immutable memberships deferred; never suppress reward/permission triggers to force flag updates. No deletion.

## Resend recovery resumed — 2026-09-08

User signed into existing Resend Brixeler team (`youssefraouf@brixeler.com`). Restored provider-exact DKIM TXT plus send.auth SPF TXT/MX to authoritative Cloudflare zone; public DNS verified, existing Microsoft 365/dashboard records untouched. Resend domain `auth.brixeler.com` verification restarted, currently Pending. No invitation retry yet, no new key/account/SMTP changes. Next: check Resend verification then finish authorized demo invitation (new Brixeler Portal QA (Demo), youssefragai99@gmail.com, no existing-client access). Supersedes earlier account-login blocker below.

## Local project-flow revamp — 2026-09-08

Resend recovery paused by user. Luna Max agents implemented 3-step draft creation, phase form disclosure/focus, separate unit-type/individual-unit views, phase-preserving routing, and dedicated Review; parent integrated review state/pending buttons/auto-selected edits. 117 JS tests and ten isolated SQL suites passed; full lint had no errors (one unused variable subsequently removed); build passed, final scoped checks recorded in TASK_LOG. No live writes/deploy/migration/mobile build. Preview uses production reads: do not submit QA forms. Audit/screenshots in docs/developer-project-flow-2026-09-08.md. Existing unrelated dirty changes remain intact.

## Local follow-up — 2026-09-08 (not deployed)

Server-hydrated developer shell and retry-safe invitation form implemented; 103 JS tests, lint/type/build and ten isolated SQL suites pass. New publication trigger fix migration `20260908100000` is LOCAL ONLY. One authorized demo invitation failed: Resend SMTP domain unverified, no matching company/member created. Cloudflare has no Resend verification records; exact records require existing Resend account login, currently unavailable. No DNS changes/retry/mobile build. See journey verification doc. Previous temporary release worktree is gone; release commits remain.

## Latest production release — 2026-09-07

- Web snapshot `b426d68`, branch `codex/integration-retirement-release`, Railway SUCCESS `5b23006f-ca38-4fd5-85da-675216773616`. Release worktree `/tmp/brixeler-retirement-release-20260908`; main remains dirty intentionally, no GitHub push.
- Supabase ledger through `20260907134000`: audit deal/support fixes, opt-in app analytics and integration retirement live. Optional developer integrations removed; historical tables retained read-only, external credentials/imports/webhooks disabled. Core APIs and inventory CSV remain.
- No mobile build/OTA; app usage requires future instrumented mobile release and consent. Unfinished WhatsApp migration/source excluded. Latest release evidence/caveats are in TASK_LOG.md; this entry supersedes older local/undeployed status below.

Generated by codex-init on 2026-08-16.

## Current Understanding

- Audit remediations implemented locally (2026-09-07), not deployed: shared developer support, edit preservation, operational reporting, versioned approval/session security, mobile atomic transitions and outbound webhook worker. Four new migrations 20260907130000–133000 passed isolated SQL suites. Provider-specific imports and webhook scheduler/secret still external prerequisites. `/analytics/app` is opt-in first-party mobile usage aggregation; see docs/app-usage-analytics.md and docs/audit-fixes-2026-09-07.md. Web 100 tests and mobile 28 reliability tests passed; device/write E2E remains a rollout gate.

- 2026-09-07 read-only audit: 12 functional defects/gaps plus four validated security findings; report `output/audits/2026-09-07-cross-surface-audit.md`. Web 80 tests/lint/types, mobile checks and five rollback SQL suites pass, but support/reporting linkage, edit preservation, approval schema/version and session/OTP/CSV controls need fixes. Security scan `85de0c65-6565-4831-8cb1-a12c802afa89` completed with partial coverage; no fixes/deploy in audit. Native/device and full role/write flows remain untested.

- Next.js 16 admin and developer portal for Brixeler, with 35 API routes and server actions.
- Uses signed local admin/developer cookies and a Supabase service-role client for privileged operations.
- Supplies mobile OTP and developer contact-request APIs used by `brixeler-mobile`.
- Supplies shared support-ticket tables with forced owner-only RLS for authenticated mobile agents, service-role dashboard access, and automatic latest-message synchronization.
- Intended Railway target is `Brixeler-Web / production / brixeler_web` under `youssefraouf@brixeler.com`.

## Relevant Conventions

- `npm run lint` and `npm run build` are the current static release checks.
- Server mutations must enforce roles/tenant ownership inside the route or server action, never only in page rendering.
- Database migrations must be checked against live RLS, grants, and SECURITY DEFINER execution privileges.
- Applied migration files mirror the live ledger exactly; never edit an applied migration. New empty projects use the dated schema-only baseline plus its frozen migration-version manifest.

## Open Questions

- `developer.brixeler.com` is attached to Railway but still has no resolving DNS record; repair the DNS/provider mapping separately.
- Which historical Supabase project, if any, contains the data from the version that worked months ago?

## 2026-08-16 Audit State

- Lint and production build pass; no automated test suite is present.
- `admin.brixeler.com` and the Railway hostname return the login page; `developer.brixeler.com` does not resolve.
- Remaining authorization/storage fixes are implemented and verified against the live Supabase catalog; the production migration is applied.
- GitHub PR #1 is merged into `main` at `96f0aeeaceb286700da3b26ea1afb87a182b9603`; post-merge Gitleaks and web-security checks pass and Railway reports a successful deployment for that commit.

## 2026-08-26 Baseline and dashboard audit state

- The live catalog was captured as `supabase/baseline/20260826_current_schema.sql`; a clean execution reproduced the production counts for tables, views, functions, enums, indexes, triggers, policies, and storage buckets.
- `scripts/bootstrap-supabase-baseline.sh` refuses populated targets, applies the snapshot transactionally, and repairs only the frozen historical versions.
- Web and mobile relation references all exist live. The developer dashboard's `developer_dashboard_metrics` RPC is missing, so its four top-line statistics currently fall back to zero.
- The audit originally identified placeholder admin workflows and developer listing gaps; the completion pass below supersedes those findings.

## 2026-08-26 Dashboard completion state

- The prior audit gaps are implemented: developer metrics/visibility/listing validation, scheduled in-app campaigns, real CSV/XLSX exports, managed content, full support reply/assignment/status flows, agent notes, admin deal tasks, bulk property import, and date-filtered analytics export/print.
- Mobile reads the same approved developer inventory and notification rows; demo properties are tagged in mobile and demo records are labeled throughout both dashboards.
- Demo resources are grouped under `dashboard-demo-20260826`; the super-admin Settings screen invokes the service-role-only `cleanup_demo_batch` RPC. A rollback-only live test proved the batch can be removed without affecting non-demo rows.
- Live/local migrations continue after the frozen baseline and are aligned through `20260826153529_expo_push_notification_pipeline`.
- Web lint/typecheck/build/audit and the mobile `security:all` suite pass. Expo phone-push delivery is implemented and scheduled; it begins receiving real tokens after the next mobile native build is installed and users grant notification permission.

## 2026-08-26 Cross-surface completion state

- Live/local migrations align through `20260826170118_push_ticket_cardinality_guard`; project moderation, developer lead inboxes, agent support replies, managed mobile content, and receipt-backed push statuses are live.
- Suspension is enforced across Auth, service APIs, RLS, storage, and agent mutation RPCs; mobile renders a suspended-account boundary while retaining access to the profile status needed to explain the block.
- `npm run lint`, `npm run build`, `npm audit`, and `npm run test:contracts` pass. Mobile remains intentionally unbuilt.

## 2026-08-26 Dashboard usability state

- Shared admin/developer shells now use the available content width, grouped admin domains, explicit mobile menus, skip links, visible focus states, and overflow-safe controls.
- Developer project creation is a five-step client-side flow that keeps the existing multipart server action and all field names; browser-local step state is the only new client state.
- Verification supports client-side queue search and progress feedback; analytics adds derived completion bars from existing deal/referral/listing data.
- Gift/reward rule builders expose existing filter keys through a guided field builder while keeping advanced JSON optional. Content, notifications, and project setup include local mobile previews that do not add persistence or APIs.

## 2026-08-26 Desktop visual system state

- Admin and developer shells share a desktop-only command-center rhythm above 1024px: a narrower sidebar, tighter top bar and content spacing, restrained radii/shadows, and compact navigation while preserving the accepted mobile layout.
- The admin overview presents KPIs as compact cards and operational records as divided, scan-friendly lists; the developer overview consolidates inventory and pipeline metrics, pairs inbox with resales, and truncates verbose project content.
- The visual pass changes presentation only. Existing server actions, routes, authorization, forms, database contracts, and mobile integration remain unchanged.

## 2026-08-27 Developer workspace state

- Resales now have explicit agent-submission and developer-inventory views. Agent-origin inventory is read-only in the dashboard; developer mutations also fail closed in server queries and renewal requests are blocked by a live database trigger.
- Developer resale creation is a four-step project/unit/payment/media flow. Profile editing includes a clearly illustrative mobile brand preview and no longer exposes raw logo URLs.
- Project creation uses a compact wizard shell with progressive optional payment plans; drafts persist non-file values under developer-scoped storage keys, tolerate unavailable browser storage, and clear only after server-confirmed success.
- Project workspaces use compact Overview, Inventory, Commercial, Leads, and Settings navigation; destructive unit-type and variant actions require confirmation, expose pending state, and surface server errors.
- Global responses disable framework branding and add nosniff, referrer, frame, permissions, and production HSTS protections. Server Actions accept at most 110 MB to support the existing 100 MB upload contract. CSP remains deferred pending a nonce/origin-compatible policy.
- Live/local migrations align through `20260826211237_developer_resale_source_guard`.

## 2026-08-27 Reliability audit state

- Lint, the nine current source-contract tests, and the production build pass, but the GitHub workflow does not run `test:contracts` and the tests do not execute database or role behavior.
- Confirmed priority defects include missing super-admin enforcement inside Settings Server Actions, invite activation without a pending-membership check, uploads before project ownership validation, ignored mutation/notification errors, and client controls stranded by rejected network requests.
- Neither dashboard client nor mobile uses generated Supabase database types. Executable migration/RLS/RPC tests, failure-path route tests, authenticated Playwright staging smoke tests, and sanitized production error reporting remain to be added.

## 2026-08-27 Reliability remediation state

- Settings authorization, invite activation, developer project ownership/upload cleanup, mutation error handling, and claim-control recovery now fail closed and surface errors.
- Support replies and mobile/developer contact creation/status transitions are represented by atomic, narrowly granted RPCs in `20260827223000_reliability_transactions.sql`; the migration remains local and unapplied.
- CI/release checks now include 12 cross-surface contracts. Isolated-database tests and type-drift scripts are present, but need `BRIXELER_DATABASE_URL`; linked type generation is blocked by current Supabase account privileges.
- A root error boundary and sanitized operational logger prevent blank crashes and redact common secrets/PII. A remote monitoring backend is intentionally not invented without provider credentials.

## 2026-08-29 Growth Studio state

- Gifts, reward rules, tiers, badges, campaigns, and dashboard content now use reusable `growth_audiences`, canonical lifecycle/scheduling metadata, version snapshots, audit entries, and approval-aware mobile visibility.
- Guided admin builders support server-persisted drafts, bilingual previews, recipient counts/samples, independent approval, evaluation, restore, claim evidence, fulfillment references, and SLA indicators.
- `20260829120000_growth_shared_data_model.sql` is additive and contains restrictive audience/lifecycle/approval RLS, explicit SECURITY DEFINER grants, localized notification dispatch, demo cleanup, and scheduled evaluation. It executes successfully after the cutover baseline on a disposable local Supabase database.
- A complete clean rebuild through `20260829230234_qualify_commission_rate_lookup.sql`, both executable SQL suites, and database lint pass. `npm run release:check` passes dependency audit, lint, 13 platform contracts, 11 Growth contracts, TypeScript, and production build. Production migration/deployment remains blocked by Supabase login-role HTTP 403 for the current account.

## 2026-08-29 System audit state

- The ignored web `.env.local` still has a valid Brixeler service-role credential for project `zihysavpjeyurshpohqf`; read-only PostgREST and Auth Admin verification succeeds. The current Supabase CLI account still lacks project access, and recovered historical database credentials do not authenticate.
- System settings currently edit legacy `referral_bonus_rules` and `badges` separately from canonical Growth tiers/badges. Live has three referral bonus rules, one legacy active badge, and zero canonical tiers.
- Mobile directly invokes `resolve_commission_rate`, but the hardened function is not executable by anonymous/authenticated clients; a live anon probe returns PostgreSQL `42501`, causing mobile to use its fallback commission rate.
- Admin role updates need a strict allowlist, last-super-admin/self-demotion guards, reauthentication/review, suspension controls, and real last-active data. Admin activity needs actor enrichment, filters, readable diffs, security context, pagination, and complete invitation lifecycle events.
- Developer invitations have sound role/tenant and pending-membership checks, but creation is non-transactional and failures are largely silent. Developers/accounts lack demo-batch flags, and mobile fetches all developers/projects without publication filtering, so incomplete test records can leak into app metadata.
- Admin control-plane hardening now allowlists roles at runtime, stages role/scope/status changes behind a required reason with rollback, blocks self-demotion/self-suspension and removal of the final active super admin, and exposes suspend/reactivate controls. Admin invites use Supabase's expiring invite flow with a dedicated password-setup page; account last-active data uses Auth sign-in/activity timestamps rather than `created_at`.
- Admin activity review is paginated and filterable with actor enrichment and readable action/diff summaries. Exports are role/type scoped, carry date/status/demo filters and sensitivity context, and persist filter scope in the export audit record.
- Developer invitations now use transactional, idempotent, auditable lifecycle RPCs with explicit invite/resend/accept/login/revoke events, safe Auth compensation, and exact demo-batch cleanup. Developer and project metadata now requires explicit publication and excludes demo rows before reaching mobile.
- Referral payout bands remain separate from canonical Growth tiers/badges and are protected by server validation plus a database exclusion constraint against overlapping ranges. Mobile commission resolution now uses a bearer-authenticated web API over the service-only resolver and fails visibly instead of silently using stale or invented rates.
- A disposable Supabase rebuild applies the deterministic baseline and all migrations through `20260830092000_system_referral_band_integrity.sql`; reliability/Growth SQL contracts and database lint pass. Web and mobile release gates pass. These changes remain local and undeployed.
- The 2026-08-30 Workspace/People/Inventory audit found that the live UI is backed by real shared workflows but the overview mixes legacy `deals` with operational `deal_stage_entries`, agent deletion is irrecoverable, verification/payment state transitions lack sufficient server preconditions, support access is category-overbroad, and the renewal page can never show rejected history because it loads pending rows only. Narrow-view selected and primary controls repeatedly render with unreadable dark-on-dark text, and the agent roster is clipped instead of adapting to cards.
- Live Supabase currently has 10 deal-stage records versus one legacy deal, nine pending verification profiles including one suspended account, three pending properties, one pending developer project, and no renewal requests. The live migration ledger still ends at `20260826211237`; database-first deployment remains mandatory before the local reliability/Growth/System dashboard code.
- Workspace/Deals remediation now derives operations from `deal_stage_entries`, separates live/demo metrics, enforces locked claim transitions and positive two-person payment approval, and writes audit/outbox/mobile notifications atomically.
- People remediation now provides paginated responsive agent/verification/support queues, canonical Growth tiers, suspend/archive/restore plus retained-snapshot and independent fresh-session purge approval, transactional verification review, category-scoped support, unread/ownership/concurrency history, and versioned macros.
- Inventory remediation now provides paginated listing/project moderation, completeness/duplicate/media checks, mobile previews, dry-run CSV imports that commit pending/inactive rows, and server-driven renewal history with explicit reasons and agent/developer notifications.
- A fresh disposable Supabase rebuild applies every post-baseline migration through `20260830102000_inventory_operations_hardening`; reliability/Growth SQL suites and database lint pass. Full web and mobile release gates pass. These changes remain local and undeployed; Developer-management is the next planned pass.
- The 2026-08-30 Developers audit confirms the developer portal's resale ownership split, overview, and creation wizards are directionally strong, while the admin Developers area lacks operational portfolio/publication/access health and the project workspace remains overloaded. Public developer profile edits still lack draft/version/approval publication controls.
- A release-blocking authorization defect remains in `developer_accounts_update_own`: an authenticated member can satisfy RLS while changing sensitive membership fields such as `developer_id` or `status`. Revoke direct membership updates or expose narrowly validated RPCs, require active membership in every ownership policy, invalidate revoked sessions, and add executable cross-tenant/self-reactivation RLS tests before deployment.
- Developer remediation closes the membership defect by revoking authenticated writes and dropping self/stale mutation policies; executable SQL now proves a developer cannot change tenant membership or status. Existing signed dashboard sessions are backward-compatible and are rehydrated with the active membership id.
- Public developer profile changes now use immutable numbered revisions submitted by an active developer account and approved/rejected through a service-only, role-checked, audited RPC. Mobile-visible `developers` fields change only on approval; failed uploaded logos are compensated.
- The admin Developers area is now server-paginated and exception-driven with publication/mobile health, member/invite lifecycle, readable access events, project/listing context, and a profile-review lane. The developer dashboard exposes aging action queues and failure-aware notifications; project/resale workspaces distinguish marketing launch from mobile publication and add responsive previews/validation.
- Developer projects, developer-created listings, unit types, and variants now archive/restore instead of hard deleting. Archived listing activation is database-blocked, archived resources are excluded by restrictive read boundaries, and dashboard metrics ignore archived inventory.
- A fresh cutover-baseline database applies every migration through `20260830103000_developer_portal_security_and_profile_review.sql`; reliability, Growth, and developer behavior SQL suites plus database lint pass. Web and mobile full release gates pass. All changes remain local and undeployed.

## 2026-08-30 Developer onboarding and phase workspace state

- Incomplete developer companies are server-gated to profile onboarding. A complete name, description, and logo submitted as a pending revision unlocks the internal workspace immediately; public/mobile branding remains admin-approval and publication gated. Existing complete companies unlock every active member without repeating onboarding.
- Developer navigation is company-branded with approved or pending internal logo/name/slogan. The onboarding view hides all other workspace navigation, and the profile accepts drag/drop, picker, or HTTPS logo URLs.
- Projects now open through a dedicated project portal with project name/logo, ordered release phases, phase media, archive/restore, and phase-scoped unit types, variants, imports, and developer listings. Existing projects and inventory receive a default compatibility phase.
- Empty, archived, unapproved, demo, or parent-unpublished phases fail the canonical public predicate. The mobile contact-request boundary now independently verifies developer, project, property, and phase visibility despite using service credentials.
- Developer attachment fields share drag/drop, picker, and URL entry. Storage paths are validated, collision-resistant, non-overwriting, and compensated when listing/project writes fail. Project images, logo, documents, audio, video, and inventory URLs retain server-side validation.
- Mobile data contracts carry project logo, phase metadata, and unit phase ids without requiring a native build. Web `npm run release:check`, mobile `npm run typecheck`, the complete disposable migration chain through `20260830105000`, executable SQL suites, and database lint all pass. Changes remain local and undeployed.

## 2026-08-30 Developer company operations state

- Developer companies use a closed capability model: developer super admins manage company profile and team; project managers create/manage projects, phases, and inventory; sales managers update inventory and operate contacts only.
- Navigation, pages, API routes, service functions, and database RPCs enforce the same capabilities. The final active developer super admin cannot be removed or demoted, and project managers no longer see lead PII in project workspaces.
- Inventory now supports explicit readiness/review/publication states, versions and restore, effective price history, atomic expiring holds, bulk dry-run/import, templates, filters, feedback, and activity history. Mobile continues to receive only approved/published availability.
- Contacts now have a tenant-scoped lifecycle, assignments, notes, mentions, follow-ups, SLA/aging, duplicate metadata, activity, and CSV export. Support remains a real portal surface; the optional developer CRM/API integration surface is no longer exposed.
- A fresh baseline reconstruction applied all migrations through `20260830111500`; executable database contracts, database lint, dependency audit, lint, focused tests, TypeScript, and production build pass. A second post-review reconstruction plus runtime role-dispatch and concurrent-final-admin tests also pass. Expired holds cannot convert, bulk edits cannot invent reserved/contracted/sold state, mobile leads require available inventory, and uploads preflight ownership. Changes remain local and undeployed.

## 2026-08-30 Production migration state

- Brixeler Supabase project `zihysavpjeyurshpohqf` now matches the repository ledger through `20260830111500`; a post-push dry-run reports zero pending migrations.
- Production's active administrator exercised Growth demo seeding and exposed an ambiguous trigger variable plus a missing tier seed value that empty-database tests missed. Both were corrected, replayed against an active-admin disposable database, and covered by static contracts before the live chain completed.
- Read-only live checks confirm Growth audiences, canonical developer roles, inventory holds, sales contacts, activity events, and import schedules. All seeded Growth demos are draft/flagged and invisible through anonymous/mobile access.
- The complete admin/developer dashboard release is now live from `main` commit `5da8a99`; GitHub Security and Railway deployment `6167714344` succeeded, and unauthenticated production smoke tests verify the new invitation route plus developer/mobile authorization boundaries. Remote database lint contains only the established preview-helper cast/unused-variable warnings. No mobile build or OTA was produced.

## 2026-08-30 Infrastructure access state

- Global skill `/Users/youssefragai/.codex/skills/brixeler-infrastructure` is the canonical entry point for Brixeler Railway, Supabase, and Cloudflare operations. It contains provider-specific IDs/invariants plus verified wrappers and public checks.
- Provider tokens are stored only in macOS Keychain as `codex-brixeler-railway-api`, `codex-brixeler-supabase-api`, and `codex-brixeler-cloudflare-api`; never copy their values into repository files or logs.
- Railway token identity is project `3b108019-cb80-4118-9ae3-d3be65d8e7f9`, production environment `faee20f0-3dee-42e9-acf0-5032263b1a00`. Cloudflare token is an account token with DNS read/write plus zone read in authoritative account `3a9f4f5603831d434fb745bac573fdf8`. Supabase access must explicitly target Brixeler ref `zihysavpjeyurshpohqf`; its current personal token expires `2026-09-29` and also sees inactive Futnet because Supabase tokens are account-scoped.

## 2026-08-31 Cross-surface regression state

- Production Admin → Developers currently crashes because the deployed server page passes a `pageHref` function into the client `AdminDevelopersTable`. The working tree removes that prop and lets the client build pagination URLs from serializable search/filter values; regression contracts cover the boundary.
- The developer project wizard previously allowed users to jump from Basics to Media while the required project name was invalid, then displayed skipped steps as complete. The working tree locks future steps, advances through validation, and tracks completion independently from the active step.
- Developer overview inventory counts now reuse the mobile visibility predicate across listing, parent project, and optional phase state. Approved child inventory beneath a draft/unpublished parent no longer appears as “Visible to agents.”
- Signed-in production checks confirm the developer portal exposes company branding, project/phase workspaces, scoped inventory, team roles, contacts, publication readiness, and drag/drop/upload/URL media controls. The admin Growth/content/notification studios remain functional and mobile-aware.
- Live Supabase contains five developers, seven projects, seven compatibility phases, thirteen listings, two gifts, and the seeded Growth/content demo resources. Parent project publication remains the controlling mobile boundary even when a child phase is approved/published.
- Legacy demo-looking rows are inconsistently flagged: the active `Demo Gift`, Atlas demo project/listings, and the Atlas demo developer remain in live mode. Do not bulk-mark them automatically because mobile intentionally excludes `is_demo` inventory; choose whether they are launch fixtures or removable demos first.
- Live/local migrations align through `20260830111500`; the separate Twilio phone-verification migration is the only local-only migration. A clean temporary Supabase stack successfully applies the cutover baseline plus every migration, passes executable database contracts, and reports no lint errors.
- Commit `7ea2f08` deployed successfully to Railway as `97927c8d-7dd5-4439-b6de-e0fd8b05d524`. Production Admin Developers now renders correctly, the project wizard guards future steps, and developer overview visibility includes developer/project/phase publication, active phase inventory, expiry, and availability state so its live count matches mobile RLS. The Twilio work remains separate and unshipped.

## 2026-08-31 Developer project portfolio presentation state

- The developer Projects landing page is now a compact portfolio board: client-side search/status filtering, a two-project attention strip, dense project rows, publication and mobile-readiness signals, truthful unit/unit-type counts, inline phase/inventory/next-action summaries, and direct links into the existing detailed project portal.
- `DeveloperLayout` no longer repeats launch-status sections and every project name in the sidebar. One capability-gated Projects entry carries the total count and a separate add shortcut, preserving the detailed project routes without the visual overload.
- Desktop keeps five projects in the first viewport. Mobile keeps rows compact and moves expanded project details into a horizontal rail. The selected ImageGen Option 3 reference and implementation were compared side by side; design QA passed with no P0/P1/P2 issues.
- The portfolio redesign is local and undeployed. It does not alter database contracts, mobile publication predicates, project permissions, or the unrelated Twilio OTP work.

## 2026-08-31 Developer project portal presentation state

- Selected projects now open in a compact branded portal matching the approved Option 3 direction: project identity/action hero, accessible exclusive tabs, next-release summary, recent activity, operational shortcuts, and a dedicated mobile-readiness card.
- `WorkspaceSection` includes a first-class `phases` route. The full phase editor is exclusive to Phases; inventory, commercial, and settings retain their existing server-backed capabilities without repeating phase/publication/project-record surfaces on Overview.
- Commercial has a focused summary and a safe link into the existing complete project form rather than a partial form that could clear unrelated fields. Settings retains publication workflow, history, templates, feedback, and media/commercial edits.
- Browser verification passed at 1440×1024 and 390×844, with no console errors and no overlapping tab content. The missing Atlas hero remains an explicit truthful blocker. The change is local and undeployed.

## 2026-09-07 Project merchandising state

- Projects retain shared materials, location/acres/footprint/amenities and now store `selling_points`/`delivery_date`. Phases store separate facilities/highlights/delivery/masterplan and a `sales_status` (upcoming/selling/sold_out/paused), independent of publication. Phase cards derive starting prices/areas from their active unit types.
- Plan/offer `down_payment_percent` remains due at booking; `down_payment_stages` are additional `{percent, after_months}` entries. UI/servers validate chronological positive months and total percentages <=100. EV Charger is supported on web/mobile.
- New phase RPC arguments are optional for compatibility, and clone/restore retain merchandising fields. Migration `20260907120000` is live on Supabase; dashboard commit `6a441c5` deployed successfully via Railway CLI on 2026-09-07 (deployment `b2505f83-a4f0-48a4-a369-9888824a0259`). Release gate and authenticated read-only portal smoke checks passed. Commit is local, not pushed to GitHub. Mobile remains local/unpublished; unrelated WhatsApp changes excluded.
## Developer project media and launches — 2026-11-08 (local, not deployed)

The project portal now uses signed browser-to-Supabase media uploads for project/phase fields, with a new migration enforcing bucket byte/MIME limits. The signer fails closed until the migration is applied. Project creation can save a draft immediately after essential details, resale portal entry points are hidden, ready-today selling phases are summarized, and project/phase new-release actions use the existing review-gated data model. Media-only incompleteness displays 95% but still blocks publication. Typecheck/lint/build and focused tests pass; disposable signed upload/cleanup passed. Authenticated browser upload and SQL migration execution remain unverified because local session secrets/Docker are unavailable.

## Developer secondary portal action sweep — 2026-11-20

Secondary portal work now has retry-safe support request/reply controls, visible pending/read/error states, draft preservation after failed actions, truthful demo profile-preview copy, and team refresh-failure messaging. `tests/developer-secondary-portal-sweep.test.mjs` includes 11 checks: static UI contracts, mocked tenant-scoped contact PATCH/notes and support ticket routes, and an isolated virtual render/action journey for support replies. Focused lint, developer operations (19), developer phases (5), contracts (20), and the secondary sweep (11) pass. Live detail/team mutations, attachments (no attachment UI exists), Mark read post-fix behavior, and post-deploy confirmation remain outstanding; see `docs/developer-action-sweep-2026-11-19.md` and `docs/developer-live-sweep-2026-11-20.md`.

## Developer API and inventory contract hardening — 2026-11-20

`src/lib/developerTeam.ts` now falls back from empty developer-account profile fields to the linked Auth email and display metadata without changing tenant-owned rows. Generated migration `20261121083326_harden_developer_inventory_contracts.sql` closes the phase-less project inventory mobile-RLS gap, makes commit-mode bulk/import batches all-or-none while retaining row diagnostics, narrows the old partial RPC helpers, and inherits active demo metadata for project/developer inventory while preserving agent resales and unowned legacy flags. `supabase/tests/developer_role_tenant_contracts.sql` is the executable role/tenant/atomicity/demo/RLS suite. All 16 local SQL suites, developer operations 19/19, phases 5/5, project flow 34/34, and lint pass; migration remains local/pending and no production writes were made.


## 2026-11-21 developer sweep integration checkpoint

Luna project/secondary patches integrated. API and independent-review agents exhausted usage; parent finished/reviewed archive synchronization and server import URL checks. Patched loopback runtime verifies draft cleanup, support reply state, team email fallback, import errors/preview retention, timezone-correct holds and fresh release state. Final SQL suites16/16, types/diff pass. Release gate/rollout checkpoint in TASK_LOG supersedes older concurrent error reports. No mobile release; unfinished WhatsApp migration excluded.

Final developer sweep gate:171JS tests,16SQL suites,lint/types/build,audit0 pass. Supabase migration20261121083326 applied and newfilename aligned; pendingWhatsApp excluded. No unflaggeddemo-ownedunits. Exact prechangeprivatebackup retained. Dashboard release status is in newest TASK_LOG entry.


Developer sweep released:source4afe9ed;Railway08818b05-831f-43ef-b907-522c6c6fdc71ACTIVE;migration20261121083326live.171JS+16SQL,lint/types/build,audit0pass. Productionservice-rolearchive/restorepasses; finalbrowserarchiveUIconfirmationblockedCDP. Exactevidence/recoveryin docs/developer-live-sweep-2026-11-20.md. No mobile build; no independentreviewcompletionclaim (Lunausagecap).

Developer template workspace (2026-11-21, local): `DeveloperTemplateWorkspace` is visible on the developer Projects landing page before project creation and exposes separate blank unit-type and individual-unit XLSX downloads plus explicit project/phase/template-type selectors. The heading and both blank downloads remain visible while the instructional panel, selectors, and upload controls stay behind a closed `Upload a filled template` disclosure, keeping the portfolio compact until opt-in. Parsed type and inventory commits use the existing `ProjectWorkflowSubmitButton` with duplicate-submit protection and `Saving…`/`Importing…` pending labels. `developerImportTemplates.ts` is the shared browser parser for grouped unit-type variants and row-level inventory; the individual-unit workbook includes the actual server-required property name/type, description, photo, price, and area fields. Both generated workbooks have separate Instructions/Import sheets, frozen/styled headers, validations, and no sample records. Individual-unit guidance now limits photos to Brixeler uploads or approved media hosts, matching server validation. `FeedbackBanner` provides persistent accessible alert/status messages and reduced-motion-aware focus/scroll after redirect. The focused template/import/workspace suites pass 18/18, and prior local desktop/390px rendered QA passed with zero console errors/warnings; the temporary unguarded synthetic preview route was removed after QA. No database write.

## 2026-11-25 Developer single-role release receipt

The developer portal uses one canonical `developer_super_admin` role for every company member and invitation. Legacy values are normalized only at trusted boundaries; unknown/prototype role keys and invalid statuses fail closed. The team role-change route is removed, invite/admin-resend metadata is canonical, and the admin Developers page fixes legacy demo RPC arguments server-side while keeping central commission controls central-admin-only. Migration `20261125084445_developer_single_role.sql` is live and updates moderation service-role detection to authoritative JSON JWT claims without granting developers listing-admin authority. The SQL contract now creates its own rollback-only central admin fixture and verifies service JSON claims reach the fake-project `Project not found` path while authenticated claims remain denied. Source `460bf25` is pushed; Railway `a74eaf87-f394-4a50-80bd-327b923210f0` is active. Final gate: 197 JS tests, lint, TypeScript, and build passed; media cleanup preserved 73 retained media objects after 83 purges; live counts remain 2 developers/2 super admins/7 admins/11 mobile users.

## 2026-11-25 Project publication type contract

The pending additive migration `20261125123000_relax_project_type_publication_requirement.sql` replaces the shared project publication check. Active unit types in non-archived phases remain required and must have a label and positive price; area and description are optional to match the save/mobile contract. The redundant project-level `project_types` array no longer blocks readiness, while `checks.project_types` remains as a compatibility alias of unit-inventory readiness. Existing rejected checklists are intentionally not backfilled; resubmission after rollout recalculates the checklist and clears rejection state through the existing service RPC. No live migration or data mutation was performed.

## 2026-11-29 Recovered mobile registration function

The deployed `register-agent` Edge Function source is archived at `supabase/recovered-functions/register-agent/index.ts`, outside Supabase CLI's deployable `supabase/functions` tree. Its README marks it unsafe to deploy pending hardening: it uses unauthenticated service-role account creation, email auto-confirmation, a first-1,000-user scan, short random referral codes, wildcard CORS, and no abuse limit. The recovered source is unchanged; no source-mirroring test remains.

## 2026-11-25 Mivida publication and release receipt

The Mivida exception was approved through the review RPC. Project and Phase 1 are approved/published, and anonymous mobile reads now show the project, Phase 1, and its unit type. Individual property visibility remains 0 because property approval is a separate boundary. `npm run release:check` passed end-to-end, including 209 tests and the production build. Dashboard commit `6be9e2b` was pushed to `main`; Railway deployment `75bb8054-719f-490e-ba23-a87524ef20bf` is ACTIVE / Deployment successful. Post-deploy browser confirmation remains the only release follow-up.

## 2026-11-29 Fresh-bootstrap profile UPDATE boundary

Fresh staging baselines can inherit Supabase default relation ACLs that grant `UPDATE` on `users_profile` to `anon` and `authenticated`, despite the intended production allowlist. Additive migration `20261129120000_restore_users_profile_update_privileges.sql` repairs the existing relation and column ACLs in one transaction, grants exactly the 14 production profile-edit columns to `authenticated`, preserves `service_role`, and leaves the frozen baseline/global defaults untouched. Rollback-only behavioral coverage is in `supabase/tests/users_profile_update_privileges.sql`; no database application or deployment was performed.

## 2026-11-30 Agent experience staging contract

Migration `20261130120000_agent_experience.sql` adds one `public.agent_experience` row per `auth.users` identity, checks the mobile years/work-mode keys, forces owner RLS, grants authenticated SELECT plus column-scoped INSERT/UPDATE after revoking fresh-bootstrap relation ACLs, and uses the existing `update_updated_at_column` trigger. Root applied it only to isolated Free staging project `fnutkrkyyplefqebottt`; the rollback-only `supabase/tests/agent_experience_contracts.sql` passed, synthetic QA REST auth/read/insert/update returned `200/200/201/200`, and the QA row was deleted with count `0`. Staging ledger version/name is `20261130120000` / `agent_experience`; production is untouched and other pending migrations remain unapplied.
