# Task Log

## 2026-12-02 — Staging agent network summary, email-confirmed preview, build cleanup

- Task: Add staging-only `get_agent_network_summary` RPC migration `20261201100000` returning owner-bound safe JSON with the 15-member limit and metrics, add the public `/preview/email-confirmed` route, and exclude archived recovered functions from the root build.
- Result: The rollback-only SQL contract passed locally and against staging. The migration was applied only to staging ref `fnutkrkyyplefqebottt` with its ledger entry; production was untouched.
- Preview: `/preview/email-confirmed` shows generic success/failure copy, strips query/hash, and sets no-store/no-referrer/CSP. The exact path override in `next.config.ts` was verified via locally built HTTP: the route returns no-referrer while `/admin/login` retains the global policy.
- Build: Archived Deno `recovered-functions` are excluded from the root `tsconfig` so `npm run build` passes.
- Limits: The mobile signup route is not published yet, and the staging built-in email sender's 2/hour cap blocks live signups. No dashboard route deployment is claimed.

## 2026-11-30 — Isolated staging migration replay

- Task: Replay the complete post-baseline migration chain into the isolated Free staging project `fnutkrkyyplefqebottt` and verify the resulting ledger/schema without touching production or application/SQL source.
- Commands: Supabase CLI 2.116.0 `supabase db push --include-all --skip-vault --project-ref fnutkrkyyplefqebottt --password <keychain> --dry-run`, followed by the same command with `--yes`.
- Result: Both commands passed; the dry-run proposed exactly 46 files—45 missing post-baseline migrations plus `20261129120000_restore_users_profile_update_privileges`—and the apply completed with exit 0. The staging ledger now contains 68 entries. Readback showed one synthetic QA `users_profile` row, zero `agent_experience`, `projects`, or `properties` rows, and confirmed that `developer_project_phases`, `project_unit_variants`, and `deal_stage_entries` exist.
- Scope/risks: Only Free staging was changed; production project `zihysavpjeyurshpohqf` was untouched. The synthetic QA user was preserved, no real business data was involved, and demo-seed review remains outstanding. This receipt records the replay only; no SQL or application source changed.
- Verification: `git diff --check` passed after this memory-only update.

## 2026-11-30 — Agent experience staging contract

- Task: Add the minimal owner-scoped `public.agent_experience` migration for the mobile Experience preview and a meaningful rollback-only SQL contract test, ready for first application to isolated staging.
- Files: `supabase/migrations/20261130120000_agent_experience.sql`, `supabase/tests/agent_experience_contracts.sql`, and project memory (`PROJECT_MAP.md`, `DECISIONS.md`, `.context/repo_summary.md`, `.context/file_index.json`).
- Result: The table is one row per `auth.users` identity with the exact years/work-mode checks, timestamp defaults, forced owner RLS, authenticated SELECT plus column-scoped INSERT/UPDATE grants (protecting `user_id`, `created_at`, and `updated_at`), the existing `update_updated_at_column` trigger, and no anonymous/broad relation grants or service-role function. The test checks RLS/policies/ACLs, protected-column denial, owner success, server timestamp behavior, cross-owner denial, invalid values, Auth cascade, and rolls all fixtures back.
- Verification: `git diff --check` passed. Root applied `20261130120000_agent_experience.sql` to isolated Free staging project `fnutkrkyyplefqebottt` via `psql` (PASS), ran `supabase/tests/agent_experience_contracts.sql` rollback-only (PASS), and verified synthetic QA REST auth/read/insert/update statuses `200/200/201/200` (PASS). The QA experience row was deleted and read back at count `0`; the staging ledger records version `20261130120000` / name `agent_experience`.
- Risks/follow-ups: Production was untouched; other pending migrations remain unapplied and this receipt covers only the isolated staging rollout. No local Docker validation was available (`supabase status` could not inspect container health).

## 2026-11-25 — Final exact developer cleanup receipt

- After a rollback-only rehearsal exposed two agent-owned properties linked through target project/phase parents, root reran the guarded canonical Supabase transaction with the graph correction. The exact 12-company complement was removed: 12 developer rows, 9 memberships, 21 projects, 25 phases, 20 unit types, 2 variants, and 10 company-owned properties. Two agent-owned properties were retained; their full rows and all non-parent fields remained unchanged apart from the expected automatic `updated_at` timestamp, with only `project_id`/`phase_id` nulled to detach removed parents. Six non-demo target memberships used the designed service-role flag-only path for the valid prelaunch batch.
- Final readback shows only the two exact protected companies, 2 protected memberships, 3 projects, and 3 phases; 7 central admins and 11 mobile profiles remain. The 9 target memberships reconciled to 9 distinct Auth IDs: one mobile-linked identity was retained, and 8 exclusive identities were retired one at a time through the supported Auth Admin API `deleteUser` boundary after fresh preservation checks. No direct `auth.*` SQL delete, trigger/FK disablement, persistent grant, or unrelated app change occurred.
- The transaction passed 148 protected business fingerprints, full 11-profile/7-admin row checks, retained-property checks, and `expected_updated_at` guards. Storage was intentionally not deleted: 83 target-related object bytes (60,788,829 bytes) were privately backed up and SHA-256 verified; shared-reference ownership review remains separate. Private recovery material is outside Git at `.local/developer-cleanup-20261124/`, mode 0700/0600, with backup SHA-256 `d870f618cc9e8a601996557a8c7f5dd0c4d463f4994881058ce33748cf25029f`. Auth recovery requires supported provider recreation and explicit membership remapping; database row/object restore should be staged in an isolated project first.

## 2026-11-25 — Developer media 200 MiB contract (local, pending rollout)

- Raised the shared browser/server developer-media rule to 200 MiB for logos, project/unit images, brochures, voice notes, and videos. Updated the profile-logo picker and copy to use the same shared limit; reward/tier/gift icon buckets remain 5 MiB.
- Raised the Next Server Action body ceiling to 220 MB for multipart overhead and added `supabase/migrations/20261125110000_raise_developer_media_bucket_limits.sql`, which sets all six developer media buckets to `209715200` bytes while preserving existing MIME allowlists.
- Verification: `node --experimental-strip-types --test tests/project-media-upload.test.mjs tests/contracts.test.mjs` passes 26/26; `npx tsc --noEmit --pretty false`, `npm run lint -- --quiet`, `npm run build`, and `git diff --check` also pass. Live migration, deployment, and authenticated 200 MiB boundary uploads remain parent-owned follow-ups; no production write or secret access occurred.

## 2026-11-25 — Preserve non-developer Storage caps (pending rollout)

- Added additive migration `supabase/migrations/20261125111500_preserve_non_developer_storage_caps.sql`. It sets `file_size_limit` to `52428800` only for existing Storage buckets still using `NULL`, preserving their former project-wide 50 MiB effective cap before the global Supabase setting is raised to 200 MiB. The already-applied developer-media migration remains unchanged.
- Verification: focused upload/contracts tests pass 27/27; no live database write or global Storage setting change was performed here. The parent owns the Supabase UI update and follow-up release.

## 2026-11-25 — Developer media upload-limit release receipt

- Source `149121e` was committed/pushed to `main` and deployed app-first as Railway deployment `38ba7675-7e91-4765-9847-de9bdb2f9506`; Safari verified the deployment active and successful. The app-first order kept existing 25 MiB bucket uploads usable because the bounded signer accepts stricter configured limits.
- After the app deployment, the additive Storage migration was applied through the canonical Supabase MCP under ledger version `20261124220551` (`increase_developer_media_bucket_limits`). The local migration was renamed to `supabase/migrations/20261124220551_increase_developer_media_bucket_limits.sql` with identical SQL contents. Live readback confirmed brochures and voice notes `52428800` bytes, images `10485760`, videos `104857600`, and unchanged MIME allowlists.
- Public login smoke checks returned developer HTTP 200 and admin HTTP 307. The full release gate remains green: 193 JavaScript tests, typecheck, lint, and build passed. No real authenticated 50 MiB boundary upload was performed; that remains an explicit follow-up verification rather than an implied success. No further production writes were made.

## 2026-11-24 — Developer media upload limit contract (local, pending rollout)

- Added the browser-safe shared upload rule module `src/lib/storageUploadRules.mjs` and wired the signed project-media route, server-side Storage validation, and `DeveloperMediaField` picker/drop preflight to the same per-file map. General project brochures and voice notes now use a 50 MiB limit; project images/unit images remain 10 MiB, developer logos and icon buckets remain 5 MiB, and project videos remain 100 MiB. Every current `DeveloperMediaField` `fileName` is explicitly mapped, so the 50 MiB fallback cannot silently relabel a known image field.
- Added CLI-generated migration `supabase/migrations/20261124220551_increase_developer_media_bucket_limits.sql`, which changes only `developer-project-brochures` and `developer-project-voice-notes` to 52,428,800 bytes and leaves existing MIME allowlists, image limits, video limit, and the applied `20261109163240_project_media_bucket_limits.sql` untouched. The signer requires a bounded bucket with the exact allowlist and a configured limit no looser than the application rule; stricter live limits remain usable during rollout while the client/server metadata contract is 50 MiB.
- Verification: `node --experimental-strip-types --test tests/project-media-upload.test.mjs` 5/5, `npx tsc --noEmit --pretty false`, and `npm run lint` (0 errors, six pre-existing unused-variable warnings). An isolated temporary PostgreSQL fixture applied the actual migration and confirmed only the two target limits changed, MIME arrays were preserved, and image/video/unrelated limits stayed unchanged; this was not a full Supabase replay. The parent release gate independently re-ran the full JavaScript suite at 193/193, with build and diff checks passing. The migration still needs a coordinated live Storage update before deployment.
- No live Storage write, deployment, user deletion, mobile/preview change, or security allowlist broadening occurred. Safe rollout is app deployment first (the new signer accepts the existing stricter 25 MiB buckets), then the Storage migration, followed by read-only bucket/MIME verification and authenticated boundary smoke tests at 50 MiB and 50 MiB + 1.

## 2026-11-23 — Inventory delete-audit FK fix and refreshed cleanup handoff

- Added the CLI-generated migration `20261123072926_inventory_delete_audit_fk_safety.sql` (provider ledger version aligned after MCP apply). Its activity trigger uses `NEW` for INSERT/UPDATE and `OLD` only for DELETE, validates project/phase references for every operation, preserves DELETE entity IDs and `metadata.before`, and leaves the required developer owner/version RESTRICT behavior unchanged. No trigger, constraint, or cascade policy is bypassed.
- Added rollback-only `supabase/tests/inventory_delete_audit_fk_safety.sql` covering normal property INSERT/UPDATE, property/unit variant/unit type/phase/project DELETE snapshots, ON DELETE SET NULL audit references, child-first ordering, and developer-owner RESTRICT. A populated direct project cascade is asserted to fail atomically under the existing version-owner guard; the cleanup renderer therefore remains child-first.
- Local port-55441 verification: focused SQL `BEGIN / DO / DO / ROLLBACK`, existing cleanup SQL `BEGIN / DO / DO / DO / ROLLBACK`, and combined cleanup/identity Node tests 7/7 pass. The full JavaScript suite passes 191/191; targeted lint, syntax, and diff checks pass. The migration was applied to canonical Brixeler after root review; no business DML was retried.
- Fresh fixed-cutoff private handoff: `.local/demo-cleanup/manifest-20261123T000000Z.json` mode 600, MD5 `d326d10fb314e2a4a4a35b4f79bdc499`, 119 rows / 111 eligible / 62 unblocked / 49 blocked eligible parents / 85 blocker edges / 8 recent-or-unknown protected; exact backup `.local/demo-cleanup/exact-row-backup-20261123T000000Z.json` mode 600 covers 137 rows across 27 tables and the provider-owned protected Auth union. A review-only safe SQL overlay retains the one unblocked developer parent whose owner history must remain RESTRICT-protected, rendering 61 rows across 20 delete groups; no execution authorization is recorded here.
- Root-approved execution of that exact 61-row safe subset (20 delete groups, manifest MD5 `d326d10fb314e2a4a4a35b4f79bdc499`) was attempted through the canonical Supabase MCP and rolled back atomically on PostgreSQL `23503` / `properties_phase_id_fkey`: a phase still had a property reference. Receipt `.local/demo-cleanup/execution-receipt-20261123T000000Z-safe61.json` records `rolled_back`, 61 approved candidates, and no retry/protection relaxation; the atomic transaction left 0 business deletions persisted. The excluded developer parent remains retained for manual audit/parent-history safety and is not classified as a recent edit. No blanket cleanup-complete claim is made.
- Root-approved 61-row execution was attempted through canonical Supabase MCP and rolled back atomically on `23503` / `properties_phase_id_fkey`: the renderer scheduled two candidate properties after their candidate phase. Private receipt `.local/demo-cleanup/execution-receipt-20261123T000000Z-safe61.json` records SQL/manifest/backup hashes and the exact failure. Post-rollback revalidation shows 61/61 candidate fingerprints, 9 retained/protected business fingerprints, 7 admins, 11 profiles, 26 protected Auth IDs, and the preview MD5 unchanged. No ordering fix or retry was made; the renderer needs root review before another execution.
- After root-reviewed FK ordering, the same 61-row SQL was retried and rolled back at the final blocker snapshot with `P0001`: an inbound `developer_projects` blocker row was itself an approved candidate and was intentionally deleted, so the generic “protected blocker unchanged” check self-conflicted. Receipt `.local/demo-cleanup/execution-receipt-20261123T000000Z-safe61-retry.json` records the failure; all candidate/protected fingerprints, protected identities, and the fixed preview hash remained unchanged. No blocker relaxation or further retry was made.
- Root then approved an independently safe 38-row target (17 delete groups; target digest `9a4a2c0d35ec8099a3fdd22cd353705366da81bee4c0b857b29845c3a96bed56`) after retaining one company and 23 inventory rows to avoid changing retained projects or their inventory. The exact fixed-cutoff transaction committed through the canonical Supabase MCP. Receipt `.local/demo-cleanup/execution-receipt-20261123T000000Z-safe38.json` records 38/38 candidate rows absent, 32/32 protected business fingerprints unchanged, 7 admins, 11 profiles, 26 protected Auth IDs, 81 remaining business rows, and Storage 0 deleted / 135 preserved. Remaining scope is 49 FK-blocked rows, 24 operator-retained rows, and 8 recent/unknown rows; no Auth/admin/profile/Storage deletion occurred and no blanket all-old-data-removed claim is made.

## 2026-11-22 — Approved single old Auth retirement receipt and business handoff

- After fresh live revalidation and a private mode-600 pre-delete backup, used only the supported Supabase Auth Admin API `deleteUser` boundary for one old non-mobile developer membership. Expected cascade effects were one Auth session, one Auth identity, and one `public.developer_accounts` row; no business row was referenced. No direct `auth.*` SQL delete, email, user creation, or access grant occurred.
- Post-delete receipt confirmed the Auth user, developer membership, identity, session, refresh-token, and account-event rows are absent; Auth Admin API readback returned `user_not_found` (404). Admins (7), mobile profiles (11), phone-valued Auth users (3), push-token rows (2), recent memberships (7), base protected union (20), and corrected retention union (26) remain intact. The two dependency/owner-guard-blocked super-admin rows remain active and untouched.
- Private mode-600 artifacts contain the pre/post-delete receipts, recovery evidence, and business-cleanup handoff. The earlier business-cleanup manifest is stale because it overlapped the deleted membership; the handoff requires a fresh fixed-cutoff preview, exact-row backup, 26-ID retention union, exclusion of the deleted identity, and root review before any business mutation.
- Verification: `node --test tests/auth-identity-retirement-plan.test.mjs` (2/2), targeted ESLint, JSON/artifact PII-secret scan, mode-600 checks, split live post-delete SQL receipt, Auth Admin API readback, and `git diff --check` passed. The business cleanup test is parent-owned; no business mutation was authorized by this identity checkpoint.

## 2026-11-22 — Business demo cleanup preflight and exact backup

- Applied provider-assigned read-only migration `20261121215614_safe_demo_cleanup_workflow` to the authoritative Brixeler project; it performs no persistent DML. Added strict business-row eligibility validation, FK-family blocker snapshots/fingerprint checks, and rollback-only synthetic coverage for recent-created, recent-edited, non-demo, and old-unknown history children.
- Private fixed-cutoff manifest `.local/demo-cleanup/manifest-20261114T085156Z.json` (mode 600, MD5 `5cf8c335f76e86701c546d0549018418`) records 120 business rows: 112 old-by-policy, 8 recent/unknown protected, 63 eligible/unblocked, and 85 FK-blocked; all 7 admins and 11 mobile profiles remain protected. The business preview records 20 protected Auth IDs; the provider/Auth owner’s separate union of 26 supersedes it for any later identity stage.
- Private SDK exact-row backup `.local/demo-cleanup/exact-row-backup-20261114T085156Z.json` (mode 600) covers all 120 manifest rows plus 7 admins and 11 mobile profiles: 138 rows across 27 tables, with 120 reviewed fingerprint metadata entries and matching source manifest MD5. Auth membership retirement remains a separate owner-reviewed stage; no production deletion or identity mutation occurred.
- Verification: focused cleanup/identity tests 6/6 via parent combined run; this worktree cleanup tests 4/4, local rollback SQL contract passes on port 55441, Node syntax checks, bash syntax check, and `git diff --check` pass. History blockers remain conservative old-unknown where schema lacks `updated_at` and immutability enforcement; no execution authorization was inferred.
- Post-Auth refresh: the approved Auth membership/Auth row is absent in the live read-only recheck; the fixed-cutoff business manifest was regenerated with MD5 `d326d10fb314e2a4a4a35b4f79bdc499` (119 business rows, 111 eligible, 62 unblocked, 49 unique blocked eligible parents / 85 blocker edges, 8 protected recent/unknown). The exact-row backup now covers 137 rows across 27 tables and records the provider-owned 26-ID protected Auth union. No business DML has run; the refreshed execution SQL contains 21 delete groups and no `developer_accounts` delete.
- Approved business execution was attempted through the canonical project MCP and rolled back atomically on PostgreSQL `23503` / `developer_inventory_activity_phase_id_fkey`: deleting `developer_project_phases` fired `record_developer_inventory_activity()` and tried to insert an activity row retaining the deleted phase. No trigger/constraint was disabled and no retry was made. Private receipt `.local/demo-cleanup/execution-receipt-20261114T085156Z.json` is mode 600. Post-rollback revalidation: 62/62 candidate fingerprints, 8/8 protected business fingerprints, 7/7 admins, 11/11 profiles, and 26/26 protected Auth IDs intact; one eligible phase belongs to the eligible project, so excluding phases alone would not make that project deletion safe.

## 2026-11-22 — Read-only old developer identity retirement checkpoint

- Added `scripts/render-auth-identity-retirement-plan.mjs` guardrails and `tests/auth-identity-retirement-plan.test.mjs`. The renderer emits review candidates separately from execution candidates, preserves mobile/admin/recent/shared Auth links, reports last-owner/FK blockers, treats session/token timestamps as non-protective, requires owner review, and forbids direct `auth.*` SQL deletion.
- Live fixed-cutoff snapshot (`2026-11-14T08:51:56.215083Z`) found 3 old nonmobile/nonphone/nonpush/nonadmin demo memberships: 1 eligible-after-review candidate and 2 dependency/owner-guard-blocked rows. The candidate’s Auth `deleteUser` effects are explicitly enumerated (one session, one identity, one membership cascade); execution was owner-reviewed and revalidated. Dependency-retained rows use the supported service-only admin revoke boundary and retain stubs.
- The live cleanup preview’s 20-ID mobile/admin base union was corrected to 26 by adding six recent Auth/membership IDs; shared Auth IDs remain 0. This earlier checkpoint was read-only; the subsequent approved Auth receipt is recorded above, and the business cleanup handoff uses the extended union.
- Restricted mode-600 ignored artifacts contain the identity manifest, plan, and recovery evidence. No unauthorized production/Auth/database mutation, email, or access grant occurred. Checks: focused retirement tests 2/2, combined cleanup/retirement tests 6/6, ESLint targeted files, `git diff --check`.

## 2026-11-22 — Dashboard release and safe cleanup handoff

- Dashboard source `49e8bff` is the tested template/feedback release; Railway deployment `8c0eabe0-f980-4645-b25f-ec41a9ac6e75` was verified active on the canonical Brixeler service. The app-side hosted-invite correction canonicalizes known portal aliases to `https://admin.brixeler.com/developer/accept`. In the verified Brixeler Supabase session, the Invite user body changed only the displayed `{{ .SiteURL }}` occurrence to literal `https://admin.brixeler.com`; the `{{ .ConfirmationURL }}` CTA, subject, shared Site URL, all 8 redirects, SMTP, and other templates were unchanged. Save/reopen/preview verified the result; no invite was sent. Private mode-600 evidence is under `.local/provider-20261121/invite-template-change.md`.
- Fixed-cutoff retention is explicit: all 7 admins, 11 mobile profiles, 3 phone-valued Auth users, 2 push-token rows, 7 recent memberships, 6 recent Auth users, and the corrected 26-ID protected Auth union remain protected. One old Auth user/membership was removed through the supported Admin API; two old super-admin memberships remain blocked by final-owner/recent-business dependencies.
- Business cleanup was attempted as one atomic transaction and rolled back on PostgreSQL `23503` (`developer_inventory_activity_phase_id_fkey`) when the phase-delete activity trigger tried to retain a deleted phase. Result: 0 business rows deleted; 62/62 candidate fingerprints, 8/8 protected fingerprints, all 7 admins, 11 profiles, and all 26 protected Auth IDs revalidated intact. The refreshed handoff contains 119 rows, 111 old-by-policy, 62 unblocked execution rows across 21 delete groups, 49 unique blocked eligible parents / 85 blocker edges, and 8 recent/unknown protected rows. No trigger/constraint bypass or retry was made; a minimal additive activity-writer fix is under separate review and requires root approval plus fresh revalidation before any live retry. No blanket demo-cleanup-complete claim is made.
- Storage deletion remains 0: all 135 objects are preserved, including 37 mobile/admin protected-owner objects; 26 ambiguous developer-media objects remain a review queue pending attributable ownership and a byte-level backup. No Storage object was deleted.
- Validation: isolated `npm run test:database` passed, focused cleanup/retirement tests passed 6/6, targeted lint/syntax checks passed, and no private manifest, PII, secret, mobile, WhatsApp, or deployment artifact is part of the intended source commit. See `docs/demo-cleanup-release-2026-11-22.md`.

## 2026-11-11 — Dormant resale, developer media, payment plans, and resume contracts

- Hid developer resale portal entry routes while retaining backend and data. Fixed the public inventory XLSX on the developer host by exempting the exact asset from host rewriting. Restricted pasted media URLs to exact approved hosts and suppressed referrers in portal images.
- Expanded structured project payment plans/offers with compound, unit type, standard price, distribution, maintenance, finishing fees, and exclusive delivery conditions in both creation and editing. Added private agent resume tables/storage and redacted authenticated share RPCs; Brixeler-verified rows derive from paid non-demo Sales Claims whose details now freeze after payment.
- Added transactional Expo pushes for admin deal updates and support replies. Generic lock-screen copy, opt-in checks, source ownership, active-account checks, token revalidation, and retry cancellation protect privacy. Legacy campaign behavior remains compatible.
- Checks: full web release gate passed, including lint/build and 141 JS tests. A disposable Supabase database applied the baseline and every pending migration; all 13 rollback-only SQL suites passed and `supabase db lint --level error` found no errors. The resume and push migrations were applied to production under ledger versions `20261111141109` and `20261111142652` and their objects/job were verified. Dashboard deployment remains pending at this checkpoint.


## 2026-09-15 — GitHub handover publication

- Prepared the complete current admin/developer dashboard, mobile APIs, authoritative Supabase migrations/tests, operational documentation and a new handover guide for `main`. Removed local Serena state and personal inbox/account identifiers from the publishable documentation; `.env`, recovery and local tool artifacts remain excluded.
- Applied safe dependency patches including Next.js 16.3.5 and patched XML/YAML/archive/image dependencies. `npm audit` reports zero vulnerabilities; lint, production build and all 131 JavaScript contract tests pass.
- Repository remains public by its existing GitHub setting; no visibility or provider ownership was changed. GitHub does not contain Railway/Supabase/Cloudflare/Resend/Twilio secrets.

## 2026-09-08 — Contrast release and remaining demo maintenance

- Released selective commits a743387 + 544164d; Railway deployment 8c6f6c48-a237-44d7-9572-6831c27ecd29 SUCCESS. Shared dashboard surface contrast, disabled/wrapping labels, wizard labels, image scrims and truthful demo publication labels. Applied migration 20260908110000; linked dry-run up to date.
- Flagged remaining 25 exact-ID demo records with unchanged reward state; no deletion. Real QA profile/project/phase/type journey completed; customer RLS hides QA project; impersonation exited.
- Checks: release:check PASS (127 tests, lint, build), 11 isolated SQL suites PASS, 20 live admin route contrast scans and eight local developer route scans report no visible-action failures. Public developer login HTTP 200; admin login redirects. Native/device/full live inquiry journey deferred, no mobile build/OTA or WhatsApp release.
- Files and recovery details: docs/dashboard-contrast-and-demo-completion-2026-09-08.md. Restricted exact-ID restore/schema artifacts in ignored .local/launch-20260908; review before restoring. Main dirty worktree preserved.

## 2026-09-08 — Approved portal release and journey verification

- Final: Railway SUCCESS; eight authenticated live sidebar routes show immediate branding/correct headings/no error alerts. Anonymous project requests on admin/developer domains redirect to login. Recovery copies retained in gitignored `.local/launch-20260908/` with restrictive permissions. No deletion. Remaining demo-status chip wording inconsistency documented in report.

- Selective clean release `f60153c` on `codex/portal-release-20260908`, based on deployed `b426d68`; worktree `/tmp/brixeler-portal-release-20260908`. Includes server-hydrated developer navigation, retry-safe invitation form, project/phase/inventory flow and publication guard. Preserved unrelated dirty changes; no mobile/WhatsApp release or GitHub push.
- Exact release `npm run release:check`: lint/build/type validation and 116 JS tests passed. Ten isolated SQL suites passed, including customer inquiry/inbox, cross-tenant and role denials. Mobile 28 reliability tests/policies/typecheck passed; native testing skipped explicitly by user.
- Linked Supabase migration `20260908100000` applied; pre-dry-run exactly one migration, post-dry-run up to date. Schema backup `/tmp/brixeler-pre-portal-release-20260908-schema.sql` mode600. Railway requested deployment `17e165a1-9f4e-4a1d-baa7-cc653ed532ef`; final provider/browser status in report.
- Resend now Verified; confirmed demo invitation Delivered, accepted, and login recorded. QA company/member demo flags present, profile still incomplete at inspection. Supersedes older pending/failed email entries below.
- User confirmed all current business data is demo. Exact-ID/hash-guarded transaction flagged 25 rows: 5 developers, 8 projects, 11 app profiles, 1 gift. Existing batches preserved, new batch `prelaunch-demo-20260908`; no deletion or trigger suppression. All companies/projects/profiles now flagged. Listings/deals and immutable memberships deferred to avoid reward side effects; system Verified badge not relabeled. Manifest/restore artifacts `/tmp/brixeler-demo-flags-20260908.2masav` are restricted and must be preserved before later cleanup.
- Evidence and remaining launch gates: `docs/launch-journey-release-2026-09-08.md`, `docs/launch-cleanup-recovery-2026-09-08.md`.

## 2026-09-08 — Resend sender-domain DNS recovery

- User signed into existing Resend `brixeler` team as `Brixeler infrastructure account`. Domain `auth.brixeler.com` (ID `363d90b2-a916-40f5-b7f6-844b325fbcb7`) was created April 24, not newly introduced. Resend showed failed DKIM/SPF/MX and a stale GoDaddy provider label.
- Infrastructure skill verified authoritative Cloudflare account `3a9f4f5603831d434fb745bac573fdf8`, active zone `418987b63f170b2f25a9c76d14c2fabb`, nameservers keaton/kim. Added only exact public records from Resend: TXT `resend._domainkey.auth`, MX `send.auth` priority 10 to `feedback-smtp.us-east-1.amazonses.com`, TXT `send.auth` with Amazon SES SPF. TTL automatic, DNS-only. No overwrite/delete, root Microsoft 365/mail/dashboard/verification records unchanged. No new credentials, SMTP change, deployment or migration.
- Restarted Resend verification. Current provider state Pending. DKIM resolves at 1.1.1.1 and 8.8.8.8; MX/SPF resolve at authoritative Cloudflare and public resolvers. Do not claim mail delivery until provider verification plus a real send succeeds. Existing user authorization is for one demo developer-super-admin invitation to `[redacted QA inbox]`, new `Brixeler Portal QA (Demo)` company only; do not grant access to existing clients.

## 2026-09-08 — Developer project-flow audit and implementation (local only)

- Request: inspect and repair unintuitive project creation/workspace using Luna Max subagents. Email recovery paused.
- Evidence/plan: fresh authenticated production and local walkthroughs; before/after screenshots and numbered findings in `docs/developer-project-flow-2026-09-08.md` and `output/audits/2026-09-08-project-flow/`.
- Changed in this task: `src/app/developer/projects/page.tsx`, `src/components/{ProjectWizard,DeveloperProjectCreateForm,DeveloperPhaseForm,DeveloperProjectPhaseBoard,DeveloperPhaseMerchandisingFields,DeveloperPublicationWorkflow,ProjectWorkflowSubmitButton,DeveloperInventoryGrid}.tsx`, `src/lib/developerProjectFlow.ts`, `tests/project-{create,phase,inventory,publication,workspace}-flow.test.mjs`, package test script, audit and project memory. Workspace already had unrelated edits; no blanket reset/stage/commit.
- Result: short details/materials/review creation with template-aware browser drafts and retained existing fields; real open/focus phase controls; separate unit types and individual inventory; phase-aware destinations; next action and visible Review; accurate draft/publication copy; pending controls and auto-selected edited rows. Removed redirecting server dry-run UI because it discarded payloads. Server validation on real writes remains.
- Commands: all `tests/*.test.mjs` (117/117); `npm run test:project-flow`; full `npm run lint` (0 errors, one unused variable subsequently removed and scoped lint rerun); `npx tsc --noEmit --pretty false`; `npm run build` passed; `git diff --check`; `scripts/test-database-reliability.sh` with isolated local DB (all ten SQL suites passed). Logs `/tmp/brixeler-project-flow-*-final*.log` and `*-last.log`. Build preceded final minor phase-link/hidden-field refinements, which received focused tests/type/lint checks.
- Browser checks: three-step forward/back summary, required-name error focus, Add phase opening/focus, type-vs-unit navigation, changed row auto-selection and reload discard, dedicated Review blockers, desktop and 390px setup layout. No business forms submitted or uploads sent; no full screen-reader test. Temporary viewport restored. Isolated Docker test container stopped, data preserved.
- Remaining limits: full write/upload end-to-end testing requires isolated application data. Existing commission-rule/media save atomicity and comma-only legacy listing URL parsing were noted by review but not changed. Frontend readiness intentionally matches current server archived-type semantics rather than silently changing DB rules. Production migration/deployment/commit and native build not performed. Resend invitation recovery still pending.
- Final acceptance: added explicit workspace routing tests; all 120 JS tests pass. Final production build rerun after phase-link refinements passed (`/tmp/brixeler-project-flow-build-accepted.log`), final typecheck and scoped lint passed. Local production-mode preview retained on 127.0.0.1:4173 with process-only signing secrets; no secrets persisted. `test:project-flow` is part of `security:all`.

## 2026-09-08 — Email architecture clarification (read-only)

- User recalled a Railway-based alternative to paid Supabase email. Historical mobile `SUPABASE_PRO_AUTH_ROLLOUT.md` (present in commit `0b61c01`, 2026-08-19) explicitly records Resend SMTP and a no-cost callback strategy avoiding the paid Supabase custom-domain add-on, not a Railway mail server.
- Verified current Railway project has one dashboard service and no mail/SMTP/provider environment variable names. Deployed `b426d68` invitation helper calls Supabase Auth invite/reset-password APIs. Supabase configuration remains Resend SMTP with sender `no-reply@auth.brixeler.com`. No alternate direct-email implementation found in scoped web/mobile code/history searches.
- Current flow: Railway dashboard → Supabase Auth → Resend SMTP. Earlier successful email delivery and when/how domain verification broke remain unverified. No account creation, configuration changes, email send, deploy or migration. Do not assume Resend was newly introduced or ask user to start a replacement account before explaining historical evidence.

## 2026-09-08 — Developer navigation and invitation journey

- Luna Max implementation, parent review: split DeveloperLayout into verified server hydration and interactive DeveloperLayoutClient; preserve invitation inputs/idempotency on errors. Added mocked navigation, invitation form and rollback SQL journey tests. Follow-up migration `20260908100000_fix_inventory_publication_guard.sql` fixes table-specific trigger record access blocking publication.
- Parent checks: `npm run lint`, all `tests/*.test.mjs` (103/103), `npx tsc --noEmit --pretty false`, `npm run build`, `scripts/test-database-reliability.sh` against isolated port 55441 (ten suites), `git diff --check` passed. Local authenticated browser confirms first-render branding/navigation. Live read-only project/phase/inventory journey works.
- One explicitly authorized demo invitation failed with Supabase Auth SMTP 550 (Resend sending domain unverified). Read-only production counts confirm no matching company/membership. Sender `no-reply@auth.brixeler.com`; authoritative DNS lacks provider verification records. Existing Resend account authentication is the remaining blocker; do not invent DKIM values or broaden API permissions. No retry/DNS edit/deploy/live migration/mobile build. Details: `docs/developer-journey-verification-2026-09-08.md`.
- Preserve unrelated dirty workspace and WhatsApp work. Previous temporary release worktree no longer exists; release branch commits remain. New migration is local only.

## 2026-09-07 — Integration retirement production release

- User requested Luna Max implementation, removal of optional provider CRM imports/API credentials/webhooks and production migration/deployment. Two Luna Max agents removed UI/routes/helpers and added safe database retirement; parent reviewed and shipped. Core first-party APIs, contacts, support, inventory CSV and business data remain.
- Exact release commit `b426d68` on `codex/integration-retirement-release`, isolated worktree `/tmp/brixeler-retirement-release-20260908`. Main dirty worktree and unfinished WhatsApp changes preserved. No GitHub push. Release includes prior audit repairs and app analytics backend/UI, not a mobile build/OTA.
- Supabase `zihysavpjeyurshpohqf`: applied `20260907130000`, `20260907131000`, `20260907133000`, `20260907134000`. Follow-up linked dry-run up to date. Historical integration data retained/read-only; credentials/endpoints revoked, imports disabled, queues stopped and enqueue helper no-op. Production had zero configured credentials/endpoints/import schedules. Schema/flag backups: `/tmp/brixeler-pre-retirement-20260908-schema.sql` and `...-state.json`.
- Railway deployment `5b23006f-ca38-4fd5-85da-675216773616`: SUCCESS. Fresh baseline plus 30 post-baseline migrations, all nine SQL suites and db lint error-level passed. Exact snapshot `npm run release:check`: lint/type/build and 94 tests passed; three existing moderate dependency advisories remain, no high/critical gate failure. Logs `/tmp/brixeler-retirement-*.log`.
- Live checks: old developer cookie redirects to login; fresh login succeeds; authenticated brand/projects/contacts/support return 200; removed page/credential endpoint return 404. Admin App usage renders honest empty state. Database confirms RLS, blocked retired RPC, preserved contact RPC, service-only analytics; real aggregate call succeeds. Railway startup logs clean.
- Caveats: CUA browser blocked `/api/developer/brand` with ERR_BLOCKED_BY_CLIENT and showed fallback sidebar, while direct authenticated HTTP returned correct brand/eight capabilities. Therefore full browser-navigation validation is not claimed. No live business writes or native-device tests. Mobile instrumentation remains local and needs a future app release plus opt-in before events populate.


## 2026-09-07 — Implement audit fixes and app usage analytics

- Implemented F1–F11 audit remediations, four security controls, and generic outbound webhook portion of F12; see `docs/audit-fixes-2026-09-07.md` for exact scope and limitations. Independent security candidate review found no surviving bypass. Added negative numeric CSV control to preserve financial number cells while escaping user text.
- App analytics: opt-in mobile event collection, authenticated identity binding, allowlisted no-PII payload, deduplicated bounded batching, consent deletion, 90-day cleanup, demo-account exclusion, and super-admin `/analytics/app`. Definitions and rollout in `docs/app-usage-analytics.md`.
- Applied four new migrations only in isolated Docker; all nine SQL suites pass. Web 100 tests, lint/typecheck/build; mobile 28 reliability tests, typecheck/security policies. Native/browser write flows, real OTP, invitations and webhook receiver delivery not exercised.
- No commit, production migration, deploy or native build/OTA. Webhook activation requires worker secret/scheduler; vendor imports still need source credentials/API/mapping. Old developer cookies intentionally require one fresh login on rollout. Preserve unrelated dirty WhatsApp work.

## 2026-09-07 — Cross-surface read-only audit

- Report: `output/audits/2026-09-07-cross-surface-audit.md`; 12 functional defects/gaps and four security findings (three medium, one low). No application fixes or deployment.
- Web tests 80/80, lint, typecheck; mobile typecheck/policy check and reliability 8/8; five isolated rollback SQL suites passed. Production RLS/schema/cron metadata and authenticated dashboard navigation inspected read-only. No device available, no production mutation tests, no complete visual/a11y signoff.
- Security scan `85de0c65-6565-4831-8cb1-a12c802afa89` completed with partial coverage. Isolated test container restored to stopped state. Preserve existing dirty work; prioritize support/reporting linkage, edit data loss, approval consistency and security regression tests.

Append meaningful work after each task.

## 2026-08-16 - codex-init

- Task: Bootstrap project memory files.
- Files touched: AGENTS.md, PROJECT_MAP.md, DECISIONS.md, TASK_LOG.md, COUNCIL_PROTOCOL.md, .context/repo_summary.md, .context/file_index.json.
- Commands run: codex-init.
- Result: Project memory scaffold ready.
- Risks/follow-ups: Fill project-specific commands, architecture notes, and do-not-touch areas.

## 2026-08-16 - production readiness and integration audit

- Task: Review the full Next.js admin/developer service and its interaction with mobile, Supabase, Railway, and public domains.
- Files touched: project memory only; the combined report is at `/Users/youssefragai/Documents/MCP/brixeler-mobile/PRODUCTION_READINESS_AUDIT.md`.
- Commands run: `npm run lint`, `npm run build`, dependency audit, rendered login smoke tests, DNS/HTTP checks, read-only Supabase catalog/advisor checks, and a completed Codex Security scan.
- Result: Build and lint pass, but deployment is unavailable and high-impact role, session, RLS, and tenant-isolation issues block production.
- Risks/follow-ups: Restore hosting only after the leaked Supabase key and P0/P1 authorization findings are fixed and retested.

## 2026-08-16 - production remediation patch

- Task: Patch web authorization, tenant isolation, sessions, private KYC access, API reliability, and shared Supabase functions while preserving workflows.
- Files touched: admin/reward/gift routes, verification UI/page, developer session/queries/impersonation, phone verification route, storage helpers, Supabase hardening migrations, dependency locks, and project memory.
- Commands run: `npm audit fix`, `npx tsc --noEmit`, `npm run lint`, `npm run build`, live Supabase migrations/advisor/privilege/RLS/bucket checks, and `codex-init`.
- Result: Migrations `security_hardening_20260816120000`, `security_policy_cleanup_20260816121000`, and `impersonation_grants_20260816122000` applied successfully; typecheck/lint/build pass; web audit reports zero vulnerabilities.
- Risks/follow-ups: Configure production secrets and Railway/DNS externally; authenticated SECURITY DEFINER RPC advisor warnings are intentional because the RPCs enforce identity internally. Supabase Auth leaked-password protection remains an account-level setting to enable.

## 2026-08-16 - Railway deployment preflight

- Task: Deploy the admin/developer dashboard service to the transferred Railway account.
- Files touched: None in application code.
- Commands run: `RAILWAY_API_TOKEN=... railway whoami`, `railway list`, `npm run lint`, and `npm run build`.
- Result: Local lint and production build pass. Railway authentication was rejected before project access or deployment; no external deployment was started.
- Blocker: The supplied UUID-shaped value is not accepted as a Railway API token by CLI 4.30.2. A Railway account/API token (normally the long `rw_...` token from Railway account settings) is required. The local Railway session is also unauthorized/expired.
- Risks/follow-ups: The production build logs that local session/impersonation secrets are absent; verify the corresponding Railway variables exist before shipping so dashboard authentication can sign cookies.

### Credential follow-up

- The follow-up UUID was tested as both `RAILWAY_API_TOKEN` and `RAILWAY_TOKEN`; Railway CLI rejected both, and the Railway GraphQL project-token check returned `Project Token not found`. No deployment or project mutation occurred.

## 2026-08-16 - Railway target verified

- Task: Verify and restore the existing GitHub-backed Railway dashboard deployment using the transferred account credential.
- Files touched: `TASK_LOG.md` and generated project memory index only; no application source was deployed.
- Commands run: Railway account authentication, project/service status, deployment metadata, domain listing, and HTTP smoke checks for the custom/Railway URLs.
- Result: Account authentication succeeded as `Brixeler infrastructure account`. `Brixeler-Web / production / brixeler_web` is already deployed successfully from `YoussefRagai/brixeler_web` `main` at commit `bb5677b`. `admin.brixeler.com` and the Railway hostname return the login page with HTTP 200.
- Risks/follow-ups: `developer.brixeler.com` remains DNS-unresolvable despite being attached in Railway. The working tree contains 25 uncommitted security/remediation changes, so no GitHub redeploy or push was performed; redeploying now would reuse the existing GitHub commit rather than those local changes. A production admin session secret was accidentally emitted during a preflight variable inspection and must be rotated.

## 2026-08-16 - production release gate and live database hardening

- Task: Close the remaining authorization, upload-validation, and shared gift/renewal database gaps before publishing the web dashboard.
- Files touched: `src/lib/adminAuth.ts`, legacy admin API routes, `src/lib/storageServer.ts`, `sql/gifts_rules.sql`, `supabase/migrations/20260816124000_production_authorization_hardening.sql`, project memory, and the existing remediation files listed by `git status`.
- Commands/tools run: `npm run security:all`, `git diff --check`, secret-pattern scan, live Supabase migration/catalog/policy/grant checks, and Railway `ADMIN_SESSION_SECRET` rotation with deploy skipped.
- Result: Lint, TypeScript/build, and `npm audit --audit-level=high` pass with zero vulnerabilities; the live migration ledger now contains `production_authorization_hardening_20260816124000`; gift tables expose only active gifts and own eligibility/claims to authenticated clients; renewal review is service-role-only and requires an active listing/super admin; legacy routes reload active admin identity and roles from the database; upload buckets enforce server-side size/type limits; the exposed Railway admin session secret was rotated.
- Risks/follow-ups: Rotating the session secret invalidated existing admin cookies. Railway must complete a new deployment from the published commit before the rotated secret is used by running processes. `developer.brixeler.com` remains DNS-unresolvable and requires DNS/provider correction separately.

## 2026-08-16 - GitHub release validation

- Task: Publish the production candidate and validate the repository’s remote security gates.
- Files touched: `.github/workflows/security.yml` and generated project memory index hygiene.
- Commands run: GitHub branch push/PR creation, Gitleaks, GitHub dependency audit/lint/build checks, Railway service/domain/HTTP smoke checks, and a production-variable name check without reading values.
- Result: Draft PR `https://github.com/YoussefRagai/brixeler_web/pull/1` is open from `agent/production-readiness`; remote Gitleaks and web-security checks pass; Railway service is `SUCCESS`, both admin login endpoints return HTTP 200, and required production secret variable names are present.
- Result: PR #1 merged into `main` at `96f0aeeaceb286700da3b26ea1afb87a182b9603`; the post-merge GitHub Security workflow passed both Gitleaks and web-security checks; Railway deployment `d3a310e6-6755-43dc-ba55-1528d37e7800` reports `SUCCESS` for that exact commit; admin and Railway-host login smoke checks return HTTP 200.
- Risks/follow-ups: The rotated admin secret is intentionally not printed or read back. `developer.brixeler.com` still needs DNS correction.

## 2026-08-26 - support schema and migration-ledger reconciliation

- Task: Restore the shared mobile/dashboard support schema with least-privilege RLS and reconcile local Supabase migrations with the live ledger.
- Files touched: `supabase/migrations/*`, `supabase/README.md`, `PROJECT_MAP.md`, `DECISIONS.md`, `TASK_LOG.md`, and `.context/repo_summary.md`.
- Commands/tools run: live Supabase ledger/catalog inspection, `apply_migration`, rollback-only authenticated RLS smoke tests, live/local version-name-SQL hash comparison, `npm run security:all`, `git diff --check`, and a linked `supabase db dump --dry-run` permission check.
- Result: `support_tickets` and `support_ticket_messages` are live with forced RLS; agents can select/insert only their own records, anonymous access is absent, dashboard service-role access is intact, message inserts synchronize ticket activity, smoke-test rows rolled back, and all 21 local migration files match the live ledger by version, name, and normalized SQL hash.
- Risks/follow-ups: The production schema predates the first tracked migration. Empty-project recreation still needs a privileged pre-ledger schema baseline dump; the current Supabase account receives HTTP 403 for database login-role access. Local dashboard session secrets remain intentionally absent, so the build emits non-fatal authentication warnings.

## 2026-08-26 - deterministic baseline and dashboard integration audit

- Task: Solve empty-project database reproduction and assess admin/developer dashboard functionality against the live database and mobile app.
- Files touched: `supabase/baseline/*`, `scripts/bootstrap-supabase-baseline.sh`, `supabase/README.md`, project memory, and dashboard audit screenshots under `output/playwright/dashboard-audit-2026-08-26`.
- Commands/tools run: live PostgreSQL catalog DDL extraction, clean PostgreSQL baseline execution, live/local object-count comparison, web/mobile Supabase relation and RPC contract comparison, authenticated-route source audit, `bash -n`, `git diff --check`, and `npm run security:all`.
- Result: A guarded schema-only cutover workflow now reproduces all 43 tables, 5 views, 45 functions, 16 enums, 151 indexes, 27 triggers, 122 public/storage policies, and 18 buckets. Web security checks, lint, typecheck, and production build pass. The audit identified a missing developer metrics RPC, a no-op visibility action, and multiple inert admin workflows.
- Risks/follow-ups: Internal dashboard visual inspection remains limited to login screens until explicit permission is given to submit saved credentials. The baseline was validated with Supabase auth/storage stubs on PostgreSQL 14; production's `MAINTAIN` grants require the newer PostgreSQL version used by Supabase.

## 2026-08-26 - dashboard operations, synchronization, and removable demo data

- Task: Replace the audited admin/developer dashboard placeholders with working operations, connect the mobile notification/property experience, and seed safely removable demonstration workflows.
- Files touched: admin notifications/exports/content/support/deals/properties/agents/analytics/settings pages and APIs; developer dashboard/listing/project flows; `src/lib/adminExports.ts`; `src/lib/developerQueries.ts`; shared UI controls; three additive Supabase migrations; and mobile notification/property mapping in `brixeler-mobile`.
- Commands/tools run: web lint/typecheck/production build/audit, mobile `security:all`, clean local PostgreSQL migration execution, live Supabase migrations/ledger checks, demo count checks, pg_cron inspection, rollback-only demo cleanup execution, and security/performance advisors.
- Result: Notifications dispatch in-app on schedule, CSV/XLSX exports download, content/macros/support replies/assignment/statuses/admin notes/tasks/bulk property imports work, developer visibility and metrics are real, demo data is visibly marked across surfaces, and Settings can delete an entire demo batch. Live migrations are aligned through `20260826145845_index_dashboard_operations_foreign_keys`; the notification cron is active; the rollback-only cleanup selected 15 demo records across 9 resource types and left production unchanged. All static/security checks pass with zero npm vulnerabilities.
- Risks/follow-ups: `in_app_push` records are dispatched to the in-app inbox but external OS push delivery still needs a configured push-token/provider pipeline. Local production builds intentionally warn when dashboard cookie secrets are absent; production must retain those secrets. Supabase still reports pre-existing intentional authenticated SECURITY DEFINER RPC warnings and account-level leaked-password protection remains disabled.

## 2026-08-26 - Expo phone push pipeline

- Task: Replace the push-provider placeholder with working device registration and scheduled phone-alert delivery while keeping the mobile app unbuilt.
- Files touched: `src/app/notifications/page.tsx`, `supabase/migrations/20260826153529_expo_push_notification_pipeline.sql`, and project memory; companion mobile registration code is in `brixeler-mobile`.
- Commands/tools run: official Expo/Supabase documentation review, live migration application, authenticated rollback-only token/campaign/batch test, cron inspection, Supabase security/performance advisors, web lint/build/audit, and mobile `security:all`.
- Result: Agents can register Expo push tokens through identity-bound RPCs; campaigns batch up to 100 tokens per Expo request; pg_cron processes send responses and retries temporary network/429/5xx failures up to three times; uninstalled devices are disabled when Expo reports `DeviceNotRegistered`. The live migration/cron are active and no rollback-test data persisted.
- Risks/follow-ups: A real-device delivery test requires the next native mobile build because the currently installed binary does not contain `expo-notifications`. Authenticated SECURITY DEFINER advisor warnings for token RPCs are intentional: each function derives ownership exclusively from `auth.uid()` and the underlying tables remain inaccessible to clients.

## 2026-08-26 - cross-surface dashboard completion

- Task: Close all eight dashboard/mobile gaps: durable suspension, managed mobile content, actionable notifications, support threads, developer project moderation, lead management, Expo delivery receipts, and integration contracts.
- Files touched: suspension/mobile API boundaries, admin notification/property pages, developer overview/projects/queries, mobile-action allowlist, contract tests, and live-aligned migrations through `20260826165644_cross_surface_release_guards`.
- Commands/tools run: web lint/build/audit/contracts, mobile security suite, live Supabase migrations/catalog/advisor checks, migration-ledger reconciliation, and a fresh read-only security review.
- Result: Suspensions now block active tokens at RLS/RPC/API/Auth boundaries and can be reactivated; project/listing edits return to moderation; agent leads have developer status controls and two-way notifications; managed content, in-app notification read/deep-link behavior, and support replies reach mobile; Expo receipts determine delivery; all release checks pass.
- Risks/follow-ups: Real OS push delivery still requires the next native build and an Android/iOS device test. Supabase leaked-password protection remains an account-level setting to enable. Local builds intentionally warn when dashboard cookie secrets are absent.

## 2026-08-26 - dashboard usability and accessibility pass

- Task: Implement the practical dashboard audit fixes across shared navigation, responsive layout, project setup, verification, analytics, rule builders, and mobile-facing previews.
- Files touched: shared admin/developer shells and navigation types, global styles, project wizard and preview/filter builder components, analytics/content/notifications pages, verification queue, and gift/reward rule builders.
- Commands run: `npm run lint`, `npm run build`, `npm run test:contracts`, `npm audit --audit-level=high`, and `git diff --check`.
- Result: All checks pass; no backend APIs, schema, authorization, or deployment files changed. Existing server actions remain the submit boundary.
- Risks/follow-ups: Browser-local wizard progress is intentionally client-only; mobile previews are illustrative and do not publish data. Build emits existing warnings when local dashboard session secrets are absent.

## 2026-08-26 - desktop dashboard visual revamp

- Task: Reduce desktop density/noise across admin and developer dashboards while preserving existing actions, data contracts, routes, branding, and mobile behavior.
- Files touched: `src/components/AdminLayout.tsx`, `src/components/DeveloperLayout.tsx`, `src/app/globals.css`, `src/app/page.tsx`, and `src/app/developer/page.tsx`.
- Commands run: `npm run lint`, `npm run build`, `npm run test:contracts`, `npm audit --audit-level=high`, and `git diff --check`.
- Result: Shared shells now provide a desktop-only compact command-center rhythm; admin overview uses dense KPI/list bands, links recent deals directly to their records, and provides a two-column verification queue; developer overview combines metrics into a restrained snapshot and pairs inbox/resales with a compact project panel. All checks pass with zero high-severity vulnerabilities.
- Risks/follow-ups: Build retains existing warnings when local dashboard session secrets are absent. Authenticated visual inspection was limited to the local login shell because no dashboard session was available in the browser harness.

## 2026-08-27 - developer profile, resale, and inventory UX

- Task: Simplify developer profile, resale, project, and unit creation while preserving the shared mobile/database workflows and making agent-origin resale units developer-visible but read-only.
- Files touched: developer listing/profile/project pages and client flows, tenant query guards, contract tests, live-aligned Supabase migration, audit screenshots, and project memory.
- Commands/tools run: signed-in production audit, local lint/contracts/build/dependency audit, live Supabase migration and trigger/advisor verification, Git diff checks, and responsive browser QA.
- Result: Resales are separated by source; developer controls only appear for developer inventory; server mutations and renewal inserts reject agent-owned rows; listing create/update rejects cross-developer project IDs; profile and creation flows are compact and progressive; live/local migrations align through `20260826211237_developer_resale_source_guard`.
- Risks/follow-ups: Local dashboard login cannot reuse production cookies, so final authenticated visual QA is performed against the deployed production build. Existing Supabase advisor notices remain unchanged and intentional except account-level leaked-password protection.

## 2026-08-27 - external-council dashboard audit

- Task: Perform a fresh-eyes security, UX, and visual audit of the signed-in production developer dashboard without changing product behavior.
- Files touched: `TASK_LOG.md`; fresh audit captures are stored under `output/external-council-audit-2026-08-27/`.
- Commands/tools run: three-member External Council attempt, signed-in production journey inspection, live response-header check, targeted authorization/storage/session review, `npm run lint`, `npm run test:contracts`, `npm run security:deps`, and `npm run build`.
- Result: Tenant and resale-source mutation boundaries remain intact, upload size/type validation is present, all seven contract tests pass, the production build passes, and npm reports zero vulnerabilities. Confirmed follow-ups are missing global response-security headers, misleading project-wizard persistence copy, unconfirmed unit-type/variant deletion, and excessive duplication/density in the project workspace.
- Risks/follow-ups: External Council produced one opinion from Ollama Cloud; Antigravity was denied file access and local Qwen timed out. The surviving council's upload and mobile-navigation claims were rejected after source verification. Accessibility evidence is limited to source/accessibility-tree and visual review; no screen-reader session was run.

## 2026-08-27 - developer dashboard audit remediation

- Task: Implement every confirmed security, usability, accessibility, and visual follow-up from the fresh-eyes developer-dashboard audit.
- Files touched: `next.config.ts`; developer profile, resale, project, and listing pages; project/listing/profile/tab/confirmation components; `src/components/LocalStorageCleanup.tsx`; contract tests; and project memory.
- Commands/tools run: GPT-5.6 Luna xhigh implementation, security-boundary investigation, and patch review; `npm run lint`; `npm run build`; `npm run test:contracts`; `npm run security:deps`; `git diff --check`; local production response-header checks; and authenticated desktop/mobile browser QA using live-backed developer data.
- Result: Global hardening headers and a bounded upload-compatible Server Action limit are configured; profile/resale/project flows are compact and accessible; developer drafts are tenant-scoped, storage-safe, and cleared after confirmed success; agent resales remain visibly read-only; project sections navigate reliably; destructive inventory actions require confirmation and surface failures. Lint/build pass, all nine contract tests pass, npm reports zero vulnerabilities, and authenticated browser QA produced no console errors or warnings.
- Risks/follow-ups: CSP is intentionally deferred until nonce and external-origin compatibility can be validated. HSTS omits `includeSubDomains` while `developer.brixeler.com` remains unresolved. The 110 MB Server Action ceiling matches the existing 100 MB upload contract plus multipart overhead, but upstream proxy limits were not changed. No destructive action or upload was executed against production during QA.

## 2026-08-27 - cross-surface reliability audit

- Task: Identify current dashboard/mobile bugs and design mechanisms that prevent runtime, authorization, and shared-contract regressions.
- Files touched: project memory only; mobile findings are recorded in `brixeler-mobile/TASK_LOG.md`.
- Commands/tools run: three GPT-5.6 Luna max read-only audits, a three-member External Council attempt, targeted source verification, `npm run lint`, `npm run test:contracts`, and `npm run build`.
- Result: Confirmed that settings Server Actions lack their page's super-admin enforcement, revoked developer memberships can be reactivated without a pending-state check, project uploads precede ownership validation, several multi-step mutations ignore failures or report partial success, and network failures can strand claim controls. Lint, all nine source-contract tests, and the production build pass.
- Risks/follow-ups: Existing contract tests mostly assert source text and are not executable authorization/database behavior tests. External Council returned no usable opinion; only locally verified Luna findings were accepted. No application fix, database mutation, commit, or deployment was performed.

## 2026-08-27 - cross-surface reliability remediation

- Task: Implement the confirmed dashboard/mobile reliability recommendations and make regressions harder to ship.
- Files touched: dashboard authorization and mutation routes, developer project/storage operations, support/contact transactional paths, claim controls, global error handling, release scripts/CI, contract tests, `supabase/migrations/20260827223000_reliability_transactions.sql`, database test/type-generation scripts, and companion mobile reliability code.
- Commands run: `npm run release:check`, `npm run lint`, `npm run test:contracts`, `npm run build`, `npm audit --audit-level=high`, `bash -n scripts/generate-database-types.sh scripts/test-database-reliability.sh`, and `git diff --check`.
- Result: Settings now fail closed to super admins; revoked invites cannot be reactivated; tenant ownership is checked before uploads; abandoned uploads are compensated; mutation/network failures are visible and controls recover; support/contact workflows use atomic RPCs; branded crash recovery and sanitized operational logging are installed; all 12 dashboard contracts and the production build pass with zero high-severity dependency findings.
- Risks/follow-ups: The new migration is prepared locally but was not applied live. Executable database contracts and generated Supabase types require an isolated migration-built `BRIXELER_DATABASE_URL`; the linked type-generation API rejected the current Supabase account for insufficient privileges. Remote error collection still requires choosing/configuring a monitoring provider. No commit or deployment was performed.

## 2026-08-29 - Growth Studio implementation

- Task: Replace the ambitious Growth placeholders with operational, non-technical tooling for gifts, rewards, tiers, badges, reusable audiences, campaigns, managed content, approval, scheduling, versions, evaluation, and fulfillment.
- Files touched: Growth pages/components and APIs; gift/reward routes; analytics/navigation; `src/lib/growthContracts.ts`; `supabase/migrations/20260829120000_growth_shared_data_model.sql`; Growth contracts; and companion mobile gift/profile/content integrations.
- Commands run: `npm run release:check`, `git diff --check`, companion mobile `npm run release:check`, and targeted TypeScript/lint/build/contract checks throughout integration.
- Result: Admins have guided builders, named audience previews, bilingual mobile previews, lifecycle scheduling, independent approvals, immutable history/restore, evaluation, claims fulfillment, and removable draft demo data. Database boundaries deny unapproved/inactive/out-of-audience resources; creator self-approval and privileged-function public execution are blocked. Fresh previews are payload-bound, conflict-aware, and required before launch; tier progress and analytics share exact status contracts with mobile. The full web release gate passes with zero high-severity dependency findings, 12 platform contracts, 11 Growth contracts, lint, TypeScript, and production build.
- Risks/follow-ups: Local builds warn only because signing secrets are intentionally absent. Production database push is blocked because the currently authenticated Supabase account returns HTTP 403 for login-role credentials; do not deploy the web UI before the schema.

## 2026-08-29 - deterministic database verification

- Task: Execute the baseline cutover and all pending reliability/Growth migrations against a disposable local Supabase database, then close every database lint error.
- Files touched: baseline migration manifest, baseline bootstrap guard, Growth badge award function, additive commission lookup repair, platform contract tests, and project memory.
- Commands run: Supabase CLI 2.116.0 upgrade; disposable `supabase db start/reset`; baseline bootstrap; `supabase db push`; reliability and Growth SQL suites; `supabase db lint --level error`; both web/mobile release gates; migration ledger comparison; and `git diff --check`.
- Result: A clean Supabase database reproduces through all 34 local migrations. Both SQL suites pass transactionally, database lint reports zero errors, the ledger aligns locally, web passes 13 platform and 11 Growth contracts plus build/lint/audit, and mobile passes Doctor 21/21 plus its complete release gate. The bootstrap now validates 14-digit manifest entries and matching files and recreates the pre-tracking `pg_cron` prerequisite.
- Risks/follow-ups: The linked production project rejects login-role credential access with HTTP 403 for the current Supabase account, so no production migration or web deployment was performed. Obtain owner-level database access or a database password, apply pending migrations first, then deploy the web commit. No mobile build or OTA update was created.

## 2026-08-29 - System and developer-invitation audit

- Task: Audit the signed-in production System tabs, trace their database/mobile effects, recover available Brixeler Supabase access, and exercise the developer invitation journey without creating live records before confirmation.
- Files touched: `output/system-audit-2026-08-29/AUDIT.md`, audit screenshots, and project memory.
- Commands/tools run: signed-in in-app-browser inspection of Exports, Settings, Admins, Admin activities, Developers, and member details; targeted source/RLS review; read-only live Supabase service-role catalog/data checks; anonymous mobile commission RPC probe; historical credential search with secret redaction.
- Result: recovered valid application-level service-role access from the ignored web environment and verified live counts/auth-admin access. Confirmed System control-plane gaps: conflicting legacy Growth settings, unsafe immediate role changes and missing last-super-admin guards, raw/incomplete activity logs, export permission mismatch, mobile developer visibility without publication state, non-transactional/silent invitation failures, and mobile commission resolution failing with PostgreSQL 42501 before falling back locally. The live invitation form is prepared with clearly labeled demo values but not submitted.
- Risks/follow-ups: The service role does not provide migration deployment; the CLI account still receives 403 and historical database credentials did not authenticate. A controlled inbox and action-time confirmation are required to complete invite delivery, acceptance, login, resend/revoke, and cleanup testing. No production mutation, commit, or deployment was performed.

## 2026-08-29 - System admin controls hardening

- Task: Harden admin role assignments, account lifecycle controls, activity review, and operational exports without changing the database schema.
- Files touched: admin role/query/export libraries; admin settings, activity, and export pages; admin role editor; admin update/export routes; admin invite acceptance flow; admin login messaging; navigation; focused contract tests.
- Commands run: targeted ESLint, `npx tsc --noEmit`, `npm run test:contracts`, `npm run release:check`, and `git diff --check`.
- Result: Runtime role input is allowlisted; changes require staged review and a reason with rollback on failure; self-demotion/self-suspension and last-active-super-admin removal are blocked; suspend/reactivate is available; admin creation uses expiring Supabase invites; activity is named, filterable, readable, and paginated; exports are role/type scoped, filterable, sensitivity-labeled, and audit-recorded.
- Risks/follow-ups: Local builds retain the repository's expected warnings when dashboard/session secrets are absent; invite delivery still depends on the configured Supabase Auth email provider and redirect allowlist. No database mutation, deployment, or commit was performed.

## 2026-08-29 - Developer invitation lifecycle hardening

- Task: Make developer invitations explicit, transactional on the database side, auditable, idempotent, demo-safe, and recoverable across invite, acceptance, login, resend, and revoke.
- Files touched: `src/app/developers/page.tsx`, `src/components/AdminDeveloperInviteForm.tsx`, `src/components/AdminDevelopersTable.tsx`, `src/lib/developerAccountInvites.ts`, developer invitation/activation/login API routes, `supabase/migrations/20260830090000_developer_invitation_reliability.sql`, `supabase/tests/reliability_contracts.sql`, `tests/contracts.test.mjs`, and `PROJECT_MAP.md`.
- Commands run: `npx tsc --noEmit`, `npm run lint -- --quiet`, `npm run test:contracts`, `npm run build`, and disposable PostgreSQL syntax/function/cleanup checks for the new migration.
- Result: Server-action and member-action failures now surface visibly; new developer/member creation uses a transactional RPC after Auth delivery with marker-checked Auth compensation; existing developer contact data is never changed by member invitation; lifecycle RPCs record invite/resend/accepted/login/revoke events with request keys; client retries reuse the same key until success; revoked members cannot be reactivated; demo flags/batches are enforced and cleaned through the existing exact-batch path.
- Risks/follow-ups: The schema migration is local only and was not deployed; Auth email delivery still depends on the configured provider; demo cleanup removes newly-created, marker-verified Auth users from the Settings action while intentionally preserving pre-existing Auth users, so any failed Auth deletion is surfaced for follow-up. No live invitation, data mutation, commit, or deployment was performed.

## 2026-08-30 - System control-plane integration

- Task: Implement the complete System-area audit remediation across admin controls, developer invitations, exports/activity, referral settings, database publication rules, and mobile commission/developer synchronization.
- Files touched: System/admin/developer pages and routes; admin/developer invite helpers and clients; export/activity/query/role libraries; mobile commission API and consumers; `20260830090000_developer_invitation_reliability.sql`, `20260830091000_developer_publication_contract.sql`, `20260830092000_system_referral_band_integrity.sql`; SQL/source contracts; and project memory.
- Commands run: three GPT-5.6 Luna Max implementation passes with root integration review; disposable Supabase database start, deterministic baseline bootstrap, migration push through `20260830092000`, both SQL contract suites, `supabase db lint --level error`, web and mobile `npm run release:check`, and `git diff --check`.
- Result: Admin access changes are reviewed and guarded; admin/developer invitations are expiring, idempotent, auditable, demo-safe, and recoverable; activity and exports are scoped and readable; referral bands validate and cannot overlap; developer/project publication is explicit; mobile filters unpublished/demo metadata and retrieves commission through a bearer-authenticated fail-closed API. All three new migrations execute on a clean database, SQL suites roll back cleanly, database lint reports zero errors, web passes 17 platform and 11 Growth contracts plus production build, and mobile passes Doctor 21/21, seven reliability tests, typecheck, policies, and web export.
- Risks/follow-ups: No live migration, real invitation email, deployment, commit, mobile OTA, or native build was performed. Supabase email delivery/redirect configuration and an end-to-end invitation with a controlled inbox still require staging or action-time production testing; native interactive mobile testing remains separate. Local web build warnings are expected because signing secrets are absent in the build environment.

## 2026-08-30 - Workspace, People, and Inventory audit

- Task: Audit every Workspace, People, and Inventory tab for functionality, mobile/database impact, security, responsive UX, and accessibility risks.
- Files touched: `output/workspace-people-inventory-audit-2026-08-30/AUDIT.md`, nine current-run screenshots, and project memory.
- Commands/tools run: signed-in production browser capture of Overview, Deals, Agents, Verification, Support, Properties, Renewals, Developers, and developer invitation; targeted web/mobile source tracing; read-only live Supabase aggregates, migration ledger, and security/performance advisors.
- Result: Confirmed real cross-surface workflows but found canonical metric drift, unsafe agent deletion, unconstrained payment/verification decisions, inconsistent mobile notifications, clipped People tables, unreadable selected/primary controls, category-overbroad support access, incomplete listing/project publication review, and a rejected-renewal tab that can never receive data. Live has one legacy deal versus ten pipeline stage entries, nine pending verifications including one suspended account, three pending properties, one pending project, and no renewal requests.
- Risks/follow-ups: The live migration ledger ends at `20260826211237`; validated local reliability/Growth/System migrations remain undeployed. No live mutation was performed. Real keyboard/screen-reader, approval, payment, email, upload, and device behavior remain untested.

## 2026-08-30 - Workspace, People, and Inventory remediation

- Task: Implement every confirmed Workspace, Deals, Agents, Verification, Support, Properties, Projects, Imports, and Renewals audit fix while preserving mobile and developer-dashboard contracts.
- Files touched: Workspace/Deals/People/Inventory pages and components; guarded API routes; shared UI tokens; release scripts/CI; `20260830100000_workspace_deal_operations.sql`, `20260830101000_people_operations_hardening.sql`, `20260830102000_inventory_operations_hardening.sql`; focused source contracts; and project memory.
- Commands run: three GPT-5.6 Luna Max implementation tracks with root integration/security review; focused ESLint/TypeScript/contracts; full web and mobile `npm run release:check`; clean disposable Supabase baseline bootstrap and complete migration push; reliability/Growth SQL suites; `supabase db lint --level error`; and `git diff --check`.
- Result: Workspace now uses canonical `deal_stage_entries` with live/demo separation; sales-claim payment requires positive evidence and independent active-admin approval with atomic notification/outbox history. People uses canonical Growth tiers, responsive queues, recoverable lifecycle controls, retained snapshots and independently approved purge, locked verification review, scoped atomic support, and versioned macros. Inventory has publication checklists/mobile previews, duplicate/media validation, pending/inactive dry-run imports, paginated moderation, and complete renewal history with explicit feedback and developer/agent notifications. The clean migration chain through `20260830102000` applies successfully, database lint is clean, web release passes, and mobile passes Doctor 21/21, typecheck, policies, reliability tests, and web export.
- Risks/follow-ups: No production migration, dashboard deployment, commit, real approval/payment/upload/purge action, mobile OTA, or native build was performed. Database migrations must be deployed before dependent dashboard code. The Developer-management tab remains the next planned audit/remediation pass.

## 2026-08-30 - Developers administration and portal audit

- Task: Audit the complete admin Developers area and signed-in developer portal for functionality, mobile/database integration, security, responsive UX, and operational usability.
- Files touched: `output/developers-full-audit-2026-08-30/AUDIT.md`, thirteen current-run screenshots, and project memory.
- Commands/tools run: signed-in in-app-browser inspection of the developer directory/detail/member/project/listing/invitation flows and developer overview/profile/resale/project flows; targeted web/mobile source, migration, grant, and RLS review.
- Result: Confirmed strong ownership separation for agent versus developer resale, substantially improved creation wizards, coherent dashboard summaries, and pending mobile publication gates. Found a release-blocking `developer_accounts_update_own` policy that can permit sensitive membership/tenant mutation, unmoderated public profile edits, hard-delete history loss, an overloaded project workspace, shallow admin portfolio/access views, live/local deployment drift, and several undeployed narrow-view fixes.
- Risks/follow-ups: The RLS finding was verified statically but not exploited against production. No live mutation, invitation email, upload, approval, commit, deployment, mobile build, or OTA was performed. Real keyboard/screen-reader, controlled-inbox invitation, and native mobile behavior remain untested.

## 2026-08-30 - Developers administration and portal remediation

- Task: Implement every Developers audit recommendation across the admin console, developer overview/profile/projects/resales, database authorization, publication, archive, and mobile compatibility contracts.
- Files touched: developer admin/portal pages and components; profile-review API; developer session/query helpers; `supabase/migrations/20260830103000_developer_portal_security_and_profile_review.sql`; executable/static contracts; database test runner; and project memory.
- Commands run: three GPT-5.6 Luna Max implementation tracks with root architecture/security/integration review; targeted TypeScript/ESLint/contracts; clean baseline bootstrap and full migration push; executable reliability/Growth/developer SQL contracts; database lint; web `npm run release:check`; mobile `npm run release:check`; and `git diff --check`.
- Result: Direct authenticated membership mutation and stale tenant-write policies are removed; executable tests deny cross-tenant/self-reactivation updates. Public profile changes are private, versioned, service-submitted, admin-reviewed, audited, and published atomically. Admin Developers is paginated and exception-driven; the developer command center has aging actions and reliable inbox feedback; projects/resales have focused workspaces, clearer launch/publication semantics, validation/mobile previews, and recoverable project/listing/unit/variant archives. A clean database reproduces through `20260830103000`, database lint is clean, web passes 19 platform plus all focused contracts/build/audit, and mobile passes Doctor 21/21 plus its complete release gate.
- Risks/follow-ups: No production migration, dashboard deployment, commit, real profile approval, invitation email, upload, archive, mobile OTA, or native build was performed. Database-first deployment and controlled live/staging browser flows remain required; local web builds retain expected warnings when signing secrets are absent.

## 2026-08-30 - Developer onboarding, branding, and phase inventory

- Task: Implement the client-facing developer journey from mandatory company-profile onboarding through a branded company workspace and dedicated project → phase → inventory portal, with flexible media inputs and mobile-safe synchronization.
- Files touched: developer authentication/profile/brand routes and components; developer project/listing pages, queries, media/storage helpers, phase/import components; `20260830104000_developer_onboarding_and_branding.sql`; `20260830105000_developer_project_phases.sql`; executable/static contracts; release scripts; and companion mobile project/phase types and Supabase mapping.
- Commands run: GPT-5.6 Luna Max implementation and read-only security tracks with root integration review; targeted ESLint and TypeScript; `npm run release:check`; mobile `npm run typecheck`; disposable Supabase/Postgres baseline bootstrap and full migration push; `npm run test:database`; `supabase db lint --level warning`; `git diff --check`.
- Result: First-login clients cannot see past profile completion; submitted complete profiles unlock the tenant while public identity stays reviewed. Company and project chrome use client branding. Projects open as dedicated portals with ordered phases, active/archived phase management, readiness-gated publication, phase-scoped units/resales, and atomic imports. All developer attachments accept drag/drop, picker, or safe URL input; uploads avoid overwrite collisions and compensate failed listing writes. Mobile contracts carry optional project logos, phases, and phase ids. The full web release gate, mobile typecheck, complete migration chain, executable SQL suites, and database lint pass.
- Risks/follow-ups: No production migration, dashboard deployment, commit, native mobile build, live upload, or real client walkthrough was performed. Database migrations must ship before the web code. Existing public storage buckets remain part of the current mobile URL contract; converting documents/audio to private signed delivery needs a coordinated later migration and client rollout.

## 2026-08-30 - Developer company operations and role model

- Task: Implement the full developer-portal improvement set with developer super admin, project manager, and sales manager as the only company roles.
- Files touched: developer RBAC/session/team helpers and routes; capability-aware portal navigation; team, contacts, activity, support, integrations, inventory, publication, version, pricing, template, and feedback UI; three additive migrations; static and executable database contracts; release scripts; and project memory.
- Commands run: three GPT-5.6 Luna Max implementation tracks plus independent read-only review; TypeScript, ESLint, dependency audit, all focused contracts, production build, `git diff --check`; fresh baseline bootstrap and full migration push through `20260830111500`; executable database suite; Supabase database lint.
- Result: Company/team/profile control is limited to developer super admins; project creation and full project structure belong to project managers; sales managers can update inventory and operate the contacts inbox without project creation or company administration. The portal adds real publication/version/hold/pricing/import/template workflows, a sales CRM and support center, and a secured integration/outbox foundation. Project managers no longer receive lead PII. Final review also corrected RPC argument ordering, serialized concurrent final-admin changes, rejected expired-hold conversion and unsafe bulk sales states, gated mobile leads to available inventory, preflighted upload ownership, and hardened integration URLs/secrets. Full release checks and two clean database reconstructions pass; runtime tests confirmed the role matrix and concurrent final-admin guard.
- Risks/follow-ups: No production migration, commit, deployment, external webhook worker, real email invitation, or mobile build was performed. Integration delivery remains intentionally queued/configured until a provider worker is selected. Database lint contains only the pre-existing Growth warnings.

## 2026-08-30 - Production Supabase migration

- Task: Migrate the verified local database chain to the live Brixeler Supabase project `zihysavpjeyurshpohqf`.
- Files touched: `supabase/migrations/20260829120000_growth_shared_data_model.sql`, `tests/growth-contracts.test.mjs`, and project memory.
- Commands run: authenticated Supabase ledger comparison and dry-run; pre-migration public schema/data dump; live `supabase db push`; active-admin disposable reconstruction; executable database contracts; Growth tests; remote ledger/dry-run/lint; service-role and anonymous read-only API checks.
- Result: All migrations through `20260830111500_developer_team_rbac.sql` are live and local/remote ledgers match with zero pending migrations. The first push exposed two Growth demo-seed paths that empty-database tests could not exercise: a PL/pgSQL `entity_id` ambiguity and a missing tier description value. Growth rolled back transactionally, both defects were fixed and reproduced with an active admin, and the remaining chain then applied successfully. New Growth, RBAC, inventory, sales, activity, and integration relations return successfully through PostgREST; seeded demos remain draft and invisible to anonymous/mobile readers.
- Risks/follow-ups: The web dashboard code is still undeployed, so database-first compatibility is in place but the new UI is not live. Remote lint reports only the three previously known Growth warnings in preview helpers/unused variables. A fresh local pre-migration public schema/data dump remains under `/tmp/brixeler-pre-migration-20260830.uc27ic`; Supabase also showed a scheduled backup from eight hours before migration.

## 2026-08-30 - Dashboard and developer portal production release

- Task: Commit and deploy the database-compatible admin/developer dashboard release without building or publishing the mobile app.
- Files touched: the complete staged dashboard, API, migration, contract-test, CI, and project-memory release set; generated browser/council audit captures were excluded from version control.
- Commands run: staged credential-pattern scan; `npm run release:check`; `git diff --check`; GitHub push and Security workflow; Railway GitHub deployment status; unauthenticated production HTTP smoke tests.
- Result: Commit `5da8a99` was pushed to `main`; local and GitHub dependency audit, lint, contract suites, TypeScript, build, and secret scans passed. Railway deployment `6167714344` reached `success`, and production returned the expected responses for admin/developer login, admin invitation acceptance, developer team/integration authentication boundaries, and the bearer-protected mobile commission API.
- Risks/follow-ups: The Railway CLI login is expired, so deployment evidence came from the GitHub deployment integration and live service rather than CLI runtime logs. Controlled-inbox invitation delivery/acceptance and authenticated role-specific browser walkthroughs remain action-time checks. No mobile build, OTA update, or app-store action was performed.

## 2026-08-30 - DNS ownership recovery and developer-domain staging

- Task: Diagnose the missing `developer.brixeler.com` mapping and recover safe control of `brixeler.com` DNS without interrupting the live site, dashboard, or Microsoft mail.
- Commands/tools run: authoritative `dig`/HTTP checks; Railway production networking inspection; Cloudflare account, pending-zone, and DNS record inspection; official Cloudflare recovery and account-move documentation review.
- Result: Confirmed GoDaddy remains the registrar, the live zone is still authoritative on `keaton.ns.cloudflare.com` and `kim.ns.cloudflare.com`, `admin.brixeler.com` remains healthy on Railway, and `developer.brixeler.com` is the only missing dashboard hostname. The signed-in Cloudflare profile has only one account and did not own the authoritative zone; a new pending zone was created with assigned nameservers `alexia.ns.cloudflare.com` and `braden.ns.cloudflare.com`. In that pending zone, added the Railway-required DNS-only CNAME `developer` to `nrik9b29.up.railway.app` and TXT `_railway-verify.developer` with Railway's verification token.
- Risks/follow-ups: The pending zone's automated scan copied Cloudflare anycast IPs as apparent origins for the root, `www`, `admin`, and mail-related hostnames, so it must not be activated or used for a nameserver cutover until the original zone/account is recovered or every true origin is reconstructed. The live nameservers were not changed, DNSSEC has no published DS record, and production remains unaffected. Cloudflare's official forgotten-email recovery or access to the GoDaddy registrar is required for the next safe step.

## 2026-08-30 - Authoritative developer-domain restoration

- Task: Restore `developer.brixeler.com` through the original authoritative Cloudflare account without changing nameservers or disturbing the live site, admin dashboard, or mail records.
- Commands/tools run: authenticated Cloudflare zone inspection; targeted CNAME/TXT creation; public `dig`, TLS, HTTP redirect, Railway networking-status, and browser login-page checks; official Railway custom-domain guidance review.
- Result: Confirmed the recovered account owns the authoritative `brixeler.com` zone on `keaton.ns.cloudflare.com` and `kim.ns.cloudflare.com`. Added `developer` CNAME to Railway target `nrik9b29.up.railway.app` and the Railway ownership-verification TXT record. After Railway accepted the DNS and began renewing its expired origin certificate, aligned the first-level developer hostname with the working admin configuration by enabling Cloudflare proxying under the zone's existing Full encryption mode. `https://developer.brixeler.com` now serves valid HTTPS, redirects to `/developer/login`, and returns the Brixeler Developer Console with HTTP 200.
- Risks/follow-ups: Railway may continue showing certificate issuance briefly while it replaces the expired origin certificate; Cloudflare currently provides the valid public edge certificate and Full-mode encrypted origin connection. No nameserver, root, `www`, admin, MX, SRV, mail, Worker, application-code, deployment, or database changes were made. The unused pending duplicate Cloudflare zone remains isolated and must not be activated.

## 2026-08-30 - Persistent Brixeler infrastructure access skill

- Task: Create reusable, project-specific Codex access for Brixeler Railway, Supabase, and Cloudflare without requiring repeated dashboard login.
- Files touched: global `brixeler-infrastructure` skill with provider references, Keychain credential helpers, authenticated access checks, public status checks, and project decision/task memory.
- Commands/tools run: skill initializer and validator; provider dashboard token creation; macOS Keychain storage; Railway project-token GraphQL verification; Supabase CLI project verification; Cloudflare account-token verification; public DNS/HTTPS checks.
- Result: `$brixeler-infrastructure` now routes future deployment, database, and DNS work to canonical Brixeler resources. Railway access is scoped to project `3b108019-cb80-4118-9ae3-d3be65d8e7f9` production environment, Cloudflare access is limited to DNS read/write in its authoritative one-zone account, and Supabase access is verified against project `zihysavpjeyurshpohqf`. All token values reside only in macOS Keychain. The skill validator and three-provider identity check pass; root, admin, and developer HTTPS checks return 200.
- Risks/follow-ups: Supabase personal access tokens are account-scoped and the account also exposes inactive Futnet, so helpers require the exact Brixeler ref instead of selecting by position. The generated Supabase token expires on 2026-09-29 and must be rotated before then. No production provider configuration, deployment, DNS, database, or application data was changed while establishing access.

## 2026-08-30 - Twilio WhatsApp Verify production wiring

- Task: Restore the existing WhatsApp OTP path, configure production credentials, and attempt a live verification to the user-authorized Egyptian test number.
- Commands/tools run: Twilio Verify/service/template inspection; restricted API-key creation with only verification-create and verification-check-create permissions; macOS Keychain storage; direct Verify API request; Railway production variable validation and redeploy; production authentication-boundary smoke test.
- Result: The `Brixeler Auth` Verify service, `Brixeler auth` Messaging Service, and WhatsApp sender are connected. A least-privilege production API key was stored in Keychain and all required Twilio variables were installed on Railway. Deployment `ee755ef9-f1cb-47ef-b890-5e948534d553` succeeded, and the protected mobile start endpoint returns the expected unauthenticated `401` boundary.
- Risks/follow-ups: The live WhatsApp send was rejected by Twilio with error `60242`. Both Arabic and English `verify_auto_created` WhatsApp authentication templates show `Rejected` in Content Template Builder, so no OTP was delivered. Twilio documents that these templates are auto-created by Verify and must not be duplicated or deleted; Twilio/Meta must approve or re-review them before WhatsApp OTP delivery can succeed. No template was deleted, duplicated, or bypassed.

## 2026-08-30 - Twilio WhatsApp template escalation

- Task: Pursue the supported recovery path for rejected Verify-managed WhatsApp authentication templates and keep the OTP recovery moving without unsafe template workarounds.
- Commands/tools run: Twilio WhatsApp Sender/WABA inspection; Meta WhatsApp Manager appeal navigation; Twilio Help Center escalation chat and P2 ticket submission; recurring approval/ticket monitor creation.
- Result: Confirmed the sender is Online at 80 MPS and identified WABA `947034888074419`. Meta's appeal UI requires a separate Meta Business login that was not active in the browser. Submitted Twilio P2 ticket `#29270806` with the account, Verify service, Messaging Service, WABA, sender, error `60242`, and rejected Arabic/English template SIDs. Created the `Brixeler WhatsApp OTP recovery` monitor to watch the ticket and templates hourly and send exactly one authorized test OTP when approval is restored.
- Risks/follow-ups: Resolution now depends on Twilio/Meta re-reviewing the Verify-managed templates. The monitor must not send repeated OTPs; it stops sending after the first accepted request. A Meta Business administrator can still accelerate the appeal by signing into the WABA-linked Meta account and requesting review from Business Support.
- Follow-up diagnosis: The Twilio Content API exposed the rejection detail hidden by the Console: Meta OAuthException code `10`, subcode `2388185`, stating that WABA `947034888074419` does not have permission to create message templates. Arabic and English remain rejected under category `AUTHENTICATION`. This is an account/entitlement or asset-permission failure, not a template-copy or locale failure; remediation must focus on Meta Business verification/restrictions/payment and Twilio's WABA management authorization, without deleting or duplicating Verify-managed templates.

## 2026-08-31 - WhatsApp OTP recovery takeover check

- Task: Continue the Twilio/Meta WhatsApp OTP entitlement recovery and verify that production remains ready for one post-approval test.
- Commands/tools run: Brixeler infrastructure access check; least-privilege Twilio Content API probes; Twilio Help Center and Console session checks; Meta Business portfolio access check; Railway production variable-name validation; heartbeat monitor inspection and cadence correction.
- Result: Railway, Supabase, and Cloudflare project access remains healthy. All four required Twilio variables remain present in Railway production. The restricted Twilio key correctly refuses Content-template reads because it intentionally lacks `content-templates/read`; no key permissions were broadened. Neither available browser is signed into Twilio. The available Meta session exposes only the unrelated Morganz asset and cannot access Business Manager `922228513226235`. The existing `Brixeler WhatsApp OTP recovery` heartbeat remains active and now runs hourly rather than every four hours.
- Risks/follow-ups: Ticket `#29270806` and current template approvals cannot be re-read until Twilio login is restored. Meta inspection requires login to the Brixeler-linked account and a fresh authenticator code. No OTP was sent, and no WABA, sender, Verify-managed template, credential, or production configuration was changed.

## 2026-08-31 - Cross-surface regression audit and developer workflow repair

- Task: Audit the signed-in admin dashboard, developer portal, mobile web export, and live Supabase contracts together, then fix confirmed workflow defects without deploying.
- Files touched: `src/app/developer/page.tsx`, `src/app/developers/page.tsx`, `src/components/AdminDevelopersTable.tsx`, `src/components/ProjectWizard.tsx`, developer-operation contracts, shared UI tests, audit captures under the mobile workspace output folder, and project memory.
- Commands/tools run: signed-in production browser walkthroughs; Railway runtime log inspection; live Supabase ledger and read-only data checks; both web/mobile `npm run release:check`; isolated cutover-baseline Supabase reconstruction through every local migration; executable database contracts; database lint; focused TypeScript/ESLint/tests; and `git diff --check`.
- Result: Identified the production Admin → Developers crash as a server-to-client function serialization defect and removed the invalid prop boundary. The project wizard now blocks skipping invalid steps and only marks genuinely validated steps complete. Developer overview inventory metrics now use the same project/phase/listing publication predicate as the mobile app instead of counting approved children under unpublished parents. The production database ledger matches the repository through `20260830111500`; only the intentionally separated phone-verification migration remains local. A fresh isolated Supabase database applies the baseline and all migrations, all executable database contracts pass, database lint returns no errors, and full web/mobile release gates pass.
- Risks/follow-ups: Production remains on the pre-fix dashboard until the later coordinated deployment. Several legacy records containing “Demo” are not flagged as demo data, including the active legacy gift and Atlas demo project/listing records; flagging or removing them needs an explicit data-cleanup decision because mobile deliberately excludes flagged demo inventory. Native mobile interaction remains untested because no Android device/emulator is connected. The old developer-domain credential no longer authenticates, although the existing developer session on `admin.brixeler.com` allowed the full portal audit.

## 2026-08-31 - Dashboard regression production release

- Task: Ship the verified Admin Developers, project-wizard, and developer/mobile inventory-visibility repairs while keeping the separate Twilio OTP work out of the release.
- Files committed: `src/app/developer/page.tsx`, `src/app/developers/page.tsx`, `src/components/AdminDevelopersTable.tsx`, `src/components/ProjectWizard.tsx`, `src/lib/developerQueries.ts`, and focused contract tests.
- Commands/tools run: two GPT-5.6 Luna Max read-only reviews; focused TypeScript, ESLint, and developer-operation tests; full release gate in the dirty workspace and again from a clean detached worktree at the exact commit; staged secret/scope checks; GitHub push; Railway deployment monitoring; signed-in production browser smoke tests for Admin Developers, developer overview, and project creation.
- Result: Luna review caught and closed the final availability-state mismatch before release. Commit `7ea2f08` is on `main`; Railway deployment `97927c8d-7dd5-4439-b6de-e0fd8b05d524` succeeded. Admin Developers renders instead of crashing, the developer overview reports zero live and three hidden Atlas listings under the same company/project/phase/availability rules enforced for mobile, and the deployed project wizard is present with the guarded five-step flow.
- Risks/follow-ups: Twilio OTP files and its pending migration remain uncommitted and were not part of this deployment. Legacy demo-looking rows still need an explicit keep/flag/remove decision. Native mobile interaction remains untested without a connected device or emulator.

## 2026-08-31 - Compact developer project portfolio board

- Task: Rework the developer Projects landing view around the selected Priority Portfolio Board concept while preserving the detailed project portal, permissions, and mobile publication logic.
- Files touched: `src/components/DeveloperProjectPortfolioBoard.tsx`, `src/components/DeveloperLayout.tsx`, `src/app/developer/projects/page.tsx`, and visual QA artifacts under `output/project-density-redesign-2026-08-31/`.
- Commands/tools run: focused ESLint and TypeScript; contract suite; production build; authenticated local admin-to-developer impersonation walkthrough; desktop/mobile viewport checks; search/status/expansion interaction checks; combined reference-versus-implementation visual QA; console inspection; `git diff --check`.
- Result: Projects are now summarized in one dense, searchable, filterable portfolio surface with a two-item attention strip, publication status, mobile readiness, truthful inventory counts, compact inline project detail, and direct workspace/inventory/settings actions. The global sidebar now exposes one Projects item with a count and add shortcut instead of repeating status groups and every project. All five Atlas demo projects fit in the first desktop viewport; mobile uses compact two-column row metadata and a horizontal detail rail.
- Verification: focused lint and TypeScript pass; contract tests pass 20/20; production build passes; browser console reports no errors; `design-qa.md` records `final result: passed`.
- Risks/follow-ups: This change is local and undeployed. The separate Twilio OTP working tree remains untouched and must stay out of any future dashboard-only commit unless explicitly included.

## 2026-08-31 - Developer project workspace UX audit

- Task: Audit the opened project portal across Overview, Inventory, Commercial, Settings, mobile responsive layout, and the built-in mobile preview before another redesign pass.
- Evidence: seven accepted screenshots and the full report under `output/project-workspace-audit-2026-08-31/`.
- Result: The project workflow and data model are functionally strong, but tabs are not compositionally exclusive: phase editing, publication workflow/readiness, and a repeated project record remain in unrelated sections. Inventory has two competing editing surfaces, Commercial is mostly read-only while its fields live in Settings, Settings is one very long form, and the mobile preview does not yet represent the actual project experience. The recommended direction is a compact project shell with exclusive task-focused tabs, a dedicated Phases tab, drawer-based edits, a real Commercial editor, sectioned Settings, and a richer app preview.
- Accessibility findings: missing `aria-current` on project tabs, unclear disabled-action reasons, horizontal inventory-table risk, duplicate immediate project headings, and unverified dialog focus behavior.
- Limits: No saves, uploads, archive actions, destructive actions, screen-reader runs, or full keyboard traversal were executed during this read-only audit.

## 2026-08-31 - Compact developer project portal · Option 3

- Task: Implement the selected Option 3 project-portal direction after the workspace audit, keeping the Atlas data, permissions, server actions, and publication contract intact.
- Files touched: `src/app/developer/projects/page.tsx`, root `design-qa.md`, project memory, and visual QA artifacts under `output/project-portal-option-3/`.
- Commands/tools run: focused TypeScript and ESLint; 20 contract tests; production build; `git diff --check`; authenticated local developer walkthrough; 1440×1024 and 390×844 responsive checks; exclusive-tab navigation checks; console inspection; combined reference-versus-implementation review.
- Result: The selected project now opens as a branded portal with a focused hero, one action/overflow pattern, accessible Overview/Phases/Inventory/Commercial/Settings navigation, a compact phase command card, recent changes, operational summary, and a truthful mobile-readiness preview. Phases are no longer repeated across every tab, inventory/commercial/settings remain functionally intact, and the repeated project-record block is removed from Overview.
- Verification: typecheck, focused lint, contract tests 20/20, production build, and diff check pass. All five tabs expose exclusive content; desktop/mobile visual QA and browser console QA pass. Root `design-qa.md` records `final result: passed`.
- Risks/follow-ups: The real Atlas project has no hero media, so the portal intentionally shows the missing-media action instead of a fabricated architectural image. This redesign remains local and undeployed; unrelated Twilio OTP working-tree changes were not modified.

## 2026-09-07 - Project, phase and inventory information

- Task: Support project-wide materials/facts, phase selling status/facilities/highlights/masterplans/delivery, inventory-derived starting prices/areas, staged deposits, and EV Charger.
- Changes: Added typed project/phase fields and an additive migration; extended existing tenant/role-checked phase RPCs and clone/restore. Project creation/settings capture selling points, custom shared facilities and delivery dates; existing brochure/masterplan/HD-original video upload/URL fields remain shared per project. Phase cards distinguish currently selling, upcoming, paused and sold out with labels/colors, show scoped type starting price/area and link to detailed inventory. Additional payment percentages/months persist inside existing structured plans/offers; server validation rejects incomplete stages, unordered dates and totals over 100%. EV Charger is selectable. Mobile types, query mapping and project detail presentation carry the new data.
- Files: `src/app/developer/projects/page.tsx`, `src/lib/developerQueries.ts`, `src/lib/projectMerchandising.ts`, `src/components/{DeveloperProjectPhaseBoard,DeveloperPhaseMerchandisingFields,DownPaymentStages}.tsx`, `supabase/migrations/20260907120000_developer_project_merchandising.sql`, phase SQL contracts, and `tests/project-merchandising.test.mjs`.
- Checks: Focused lint/typecheck; project-merchandising tests 5/5, phase contracts 5/5, general contracts 20/20, production build, mobile typecheck; isolated Supabase/Postgres baseline plus migrations and all four database suites passed. No production writes or native build.
- Rollout: Apply the merchandising migration before deploying the dashboard/mobile query changes, because their SELECTs now reference the new fields. Native device/browser end-to-end upload interaction was not exercised this pass. HD videos retain original uploads/hosted links; no transcoding service added.

## 2026-09-07 - Production merchandising release

- Committed dashboard scope as `6a441c5` and deployed an isolated clean worktree via Railway CLI; unrelated WhatsApp code/migration and mobile changes excluded. Commit remains local; no GitHub push performed.
- Supabase `zihysavpjeyurshpohqf`: applied only `20260907120000_developer_project_merchandising.sql`; follow-up dry-run reports up to date. Verified seven new columns and single 14-argument phase RPC signatures, service-role execute only. Pre-change public schema backup: `/tmp/brixeler-pre-merchandising-20260907.sql` (schema only).
- Railway production deployment `b2505f83-a4f0-48a4-a369-9888824a0259`: SUCCESS. Exact snapshot `npm run release:check` passed (71 contract tests, lint, production build); new merchandising suite 5/5. Dependency gate reported three moderate advisories, no high/critical blockers. Log: `/tmp/brixeler-release-20260907-check.log`.
- Live checks: authenticated developer login, project Overview, Phases and Commercial render; new phase facilities, selling points, delivery, sales status and masterplan fields visible. Public login pages respond and unauthenticated protected routes redirect to login. No production save/upload test or mobile build/OTA performed.
## 2026-11-08 - Developer project setup, media, and release controls

- Task: Make project setup easier to finish, remove resale entry points from the developer dashboard, expose project/phase releases and ready-today inventory, and stop project media from crashing the save flow.
- Files: developer overview/project pages, project wizard/media/phase components, project-flow and storage helpers, signed-upload API, Storage bucket-limit migration, and project media tests.
- Result: Project and phase media upload directly to Supabase via short-lived signed tokens; draft project creation can finish after the essentials, with materials optional. Resale links/panel/navigation are hidden while routes and backend remain. The overview shows selling phases with inventory, and project/phase new-release actions are visible. A project missing only hero media shows 95% while publication remains blocked until the image is supplied.
- Verification: `npm run test:project-flow` 32/32, `npm run test:developer-phases` 5/5, `npm run test:developer-operations` 17/17, TypeScript, lint, production build, and diff check passed. A disposable signed upload and removal passed against the Brixeler Supabase Storage project.
- Risks: Browser-authenticated project upload has not been run against the new code; local developer session secrets and Docker are unavailable. The media migration was subsequently applied on 2026-11-09. No mobile build was performed.

## 2026-11-09 - Developer dashboard release

- Task: Release the project setup, media, readiness, and resale-visibility updates to the production dashboard.
- Database: Applied the project-media Storage limits migration to Brixeler Supabase project `zihysavpjeyurshpohqf`; Supabase assigned ledger version `20261109163240`, and the local filename was aligned. Read-back confirmed bucket MIME and byte limits. A signed image upload and removal succeeded against production Storage.
- Verification: `npm run release:check` passed with 134 tests, lint, typecheck, production build, and dependency audit at the high-severity threshold. `git diff --check` and the renamed-migration contract test passed. `npm audit fix` updated the lockfile to remove critical/high advisories; eight moderate development-tool advisories remain.
- Deployment: Commit `1629674` was pushed to GitHub `main`; GitHub Security workflow passed. Railway production deployment `9652b1f9-3d28-4b55-a699-87fc112a602e` succeeded after a delayed build queue. Both dashboard hosts returned HTTP 200 on developer login. Protected project/profile pages redirected to developer login, and the new media signer returned HTTP 401 to an unauthenticated POST, confirming the route is live. No mobile build or update was included.
- Remaining validation: A signed-in browser upload through the new project form and a complete project/phase save were not exercised in production. Local Docker was unavailable. The Supabase global Storage limit may be lower than the 100 MB video bucket limit; confirm project plan limits before relying on 100 MB videos.

## 2026-11-09 - Live admin and developer user QA

- Task: Use the production dashboards as a super admin and an Atlas developer, verify navigation and complete the demo project setup path.
- Browser checks: All 19 admin sidebar destinations and all six developer sidebar destinations rendered. Admin live/demo mode changed the counts and export scope. Existing-company invitation selection disabled company identity fields; developer details opened Overview, Members, Projects, and Listings. Developer login, profile, team, contacts, support, project wizard, signed image upload, draft project creation, phase creation, unit type save, and phase new-release action worked. Ready-today count changed 0→1. Admin Developers showed the new QA project in the demo Atlas portfolio with zero mobile-visible items.
- Production QA data: Created `Portal QA Flow Demo 2026-11-09` (`b40c13e5-6795-4007-991b-225e2ca0d6dc`) under Atlas, with a tiny logo, default phase, `QA Launch Phase` (`7de19721-f748-48b1-b741-22f8e5c48945`), and one Studio unit type. Project was explicitly flagged `is_demo=true`, batch `prelaunch-demo-20260908` after creation. It remains a draft and is hidden from mobile.
- Confirmed defects: Project-level New release wrote `new_release` into a column constrained to `new_launch`, then exposed raw SQL constraint text. New projects under demo developers were not explicitly demo flagged. Project Materials instructions contradicted direct upload behavior, and the overview exposed raw database source names. Minor copy issues include singular/plural counts and a demo profile preview that says approval will make it visible.
- Fixes prepared: Map project release status to the database value for creation and status actions, hide the action when already selected, show a generic failure message, inherit demo flags from the company on project insert, and correct the upload and demand-funnel copy. `npm run release:check` passed 137 tests, dependency gate, lint, TypeScript, and build. GitHub/Railway release and signed-in confirmation follow this entry.
- Remaining scope: No invitation email, role-specific login, customer inquiry, support ticket, review submission, or mobile device journey was performed. Admin reload recorded one React hydration warning; repeatability and user impact remain to be investigated.
- Hydration follow-up: The Admin Developers client table formatted timestamps using each runtime's default locale and time zone, which can differ between Railway and a Cairo browser and reproduce React error #418 after a hard reload. Set explicit `en-US`/`Africa/Cairo` formatting in the table and admin shell. Focused TypeScript, ESLint, and diff checks pass; a live browser reload after deployment is the verification step.

## 2026-11-19 - Isolated SQL runner role safety

- Task: Make the isolated database-contract runner execute the rollback-only `transactional_notification_pushes.sql` fixture with local `supabase_admin` without ever substituting a privileged role for remote targets.
- Files touched: `scripts/test-database-reliability.sh`, `tests/database-runner.test.mjs`, `supabase/README.md`, `docs/admin-action-sweep-2026-11-17.md`, and project memory.
- Result: Loopback URLs automatically derive the local `supabase_admin` URL for only the network-stub suite; an optional `BRIXELER_DATABASE_ADMIN_URL` is accepted only when both URLs are loopback. Remote URLs remain unchanged, and unsafe mixed remote/admin configuration exits before invoking `psql`. No production grants, data, migration, deployment, or secrets changed.
- Verification: `bash -n scripts/test-database-reliability.sh`; runner behavior tests pass 4/4; the real runner passes all 15 SQL suites against the disposable port-55441 database; database lint is clean at error level; `npm run release:check` passes 154/154 tests with lint, TypeScript, build, and dependency audit clean.
- Remaining scope: The new migration and admin SQL fixtures remain local and undeployed. Warning-level database lint retains the four pre-existing Growth/webhook warning groups documented in the admin action report.

## Released verification — 2026-11-19

- Source commit `0333378` pushed to GitHub; Railway deployment `98f6e18d-3aac-492b-9a03-797001ea4fe2` ACTIVE / Deployment successful.
- Supabase migration applied through project-specific connector as `20261118221855_admin_access_scope`; authenticated callers cannot execute access/restore RPCs; service-role access verified. Exact prior support function retained in ignored mode-600 rollback artifact.
- Post-release authenticated browser: verification SOP and change reason expand, incomplete-document approval disabled; renewal Approved link navigates to correct status; claim detail warning absent; live Overview excludes demo applicants and export uses `demo=production`.
- Validation: 154 JS tests, 15 SQL suites, 10/10 synthetic browser journeys, lint/types/build, zero dependency vulnerabilities. Real payment approvals, purge, customer broadcast, and concurrency load tests were not performed in production.
- Hotmail QA invitation Delivered, accepted, activated, and login recorded; demo project_manager membership only. Sukoon invitation failure was a nonexistent mailbox followed by provider suppression. Existing Gmail identity was preserved.

## 2026-11-20 — Developer secondary portal action sweep

- Task: Finish the profile/team/contact/support/layout/media secondary-surface review and record exact live versus isolated coverage without deployment, new access grants, or customer messaging.
- Files: `src/components/DeveloperSupportConversationForm.tsx`, `DeveloperSupportConversation.tsx`, `DeveloperSupportCenter.tsx`, `DeveloperTeamManager.tsx`, `DeveloperProfileForm.tsx`, `src/app/api/developer/support/route.ts`, `tests/developer-secondary-portal-sweep.test.mjs`, `docs/developer-action-sweep-2026-11-19.md`, and `PROJECT_MAP.md`.
- Result: Support replies now expose pending/status/error feedback, preserve failed drafts, clear only successful replies, and expose read state; support request creation has a retry action and generic API errors; team mutations distinguish post-mutation refresh failures; demo profile preview wording is truthful; contact/support route checks exercise tenant scope and validation.
- Verification: Secondary sweep 11/11; developer operations 19/19; developer phases 5/5; contracts 20/20; focused ESLint passed. The live primary evidence and untested controls are cross-referenced in `docs/developer-live-sweep-2026-11-20.md`. Workspace lint/build/typecheck retain unrelated project-flow/inventory errors documented in the action-sweep report.
- Risks/follow-ups: No live lead detail or team mutation was available; no support attachment UI exists; Mark read needs a post-fix live confirmation; the new support conversation feedback needs deployment/browser confirmation. Confidence 0.88 for isolated secondary behavior and contracts, 0.65 for unverified live mutation/read feedback.

## 2026-11-20 — Developer project/phase/inventory sweep

- Task: Preserve project-creation context and draft isolation, make phase-aware publication actions stable, align inventory CSV validation with the server contract, preserve failed import previews/errors, normalize browser-local timestamps, and remove stale inventory UI after mutations.
- Files: `src/app/developer/projects/page.tsx`, `src/components/{ProjectWizard,DeveloperInventoryGrid,DeveloperPublicationWorkflow,DeveloperPhaseMerchandisingFields,DeveloperProjectPortfolioBoard,DeveloperActivityTimeline,DeveloperVersionHistory,DeveloperPriceHistoryPanel,DeveloperPublicationFeedbackPanel,ConfirmSubmitButton}.tsx`, `src/lib/developerProjectFlow.ts`, and focused project-flow tests.
- Result: Server pages now use the neutral draft-key helper; new project success clears only the account-scoped draft; review/new-release actions retain selected section and phase; CSV/XLSX preview rejects missing/invalid descriptions, property types, photos and numeric fields before commit while server row errors remain visible; datetime-local hold/effective dates are converted to ISO before server writes; inventory remounts from returned row revisions; action menus escape hero clipping and expose accessible names; project activity/history uses Cairo formatting.
- Verification: `npm run test:project-flow` 34/34; `npm run lint -- --quiet`; `npx tsc --noEmit`; `git diff --check`. No production build, deployment, commit, secrets, or live data write performed in this pass; parent is using the loopback dev server for rendered verification.
- Risks/follow-ups: Browser-local time conversion assumes the browser's selected local timezone; parent should confirm hold/effective-date readback in the loopback browser. The mobile preview's “Open … in Brixeler” tile remains intentionally illustrative text, not a navigation link. Confidence 0.9 for source/tests, 0.8 pending rendered loopback confirmation.

## 2026-11-20 — Archive recovery regression triage

- Task: Trace the archived-project redirect that rendered an empty portfolio after the archive confirmation.
- Finding: The page already passes `lifecycle_state: "archived"` through `archiveDeveloperProject`, includes archived rows when `status=archived`, and passes them to `DeveloperProjectPortfolioBoard`. Loopback database readback showed the row returned to `lifecycle_state='draft'`/`publication_status='draft'` after the write, so this is a publication-trigger/API-layer defect rather than a page or portfolio filter defect.
- Files: Added a focused archive-recovery contract to `tests/developer-live-qa-regressions.test.mjs`; no page/portfolio behavior change was made because masking the SQL trigger would make archived state semantically unsafe.
- Follow-up: API/SQL owner should fix the publication timestamp trigger to preserve explicit archive transitions and add a database regression covering archive → archived readback → restore.

## 2026-11-20 — Developer API, tenant, and inventory contract hardening

- Task: Audit developer team identity fallback, role/tenant boundaries, batch atomicity, demo metadata inheritance, and mobile inventory publication visibility without live writes or deployment.
- Files: `src/lib/developerTeam.ts`, `tests/developer-team-rbac-contracts.test.mjs`, `supabase/migrations/20261121083326_harden_developer_inventory_contracts.sql`, `supabase/tests/developer_role_tenant_contracts.sql`, `tests/developer-operations-contracts.test.mjs`, and `.context/file_index.json`.
- Result: Team rows now select `auth_user_id` and fall back to Auth email/name metadata when account profile fields are empty. Project-linked inventory is restricted to published phases for public reads; mixed commit-mode bulk/import responses roll back all writes while preserving row diagnostics; internal partial RPC helpers are no longer executable by API roles; project/developer inventory inherits active demo metadata and rejects mismatched tenants while preserving agent resales and unowned legacy flags.
- Verification: `npm run test:database` passes all 16 rollback-only SQL suites against loopback port 55441, including role/capability, cross-tenant, import/bulk atomicity, demo inheritance, and anonymous mobile-RLS checks; developer operations 19/19, phases 5/5, project-flow 34/34, and `npm run lint` pass. Supabase CLI 2.116.0 generated the migration; advisors reported only pre-existing view/search-path warnings. No production DB, migration, deployment, commit, or secret changes.
- Risks/follow-ups: The generated migration remains pending in the remote ledger and needs owner-reviewed rollout/backfill for existing demo-owned properties; the parent agent has separately repaired the observed Atlas fixture under service-role maintenance. The Casablanca local-time changelog warning reinforces browser ISO normalization for holds; no live mutation was performed here. Confidence 0.92 for isolated contracts and source behavior.


## 2026-11-21 — Developer sweep integration and final verification

- Continued Luna Max project and secondary UI patches; API and independent review agents hit their usage limits. Parent reviewed saved changes and finished archive semantics and server import media validation. Independent review did not complete.
- Fixed project archive being silently reset to draft by the moderation timestamp trigger; archive/restore query updates explicitly reset publication status. Added a rollback SQL archive/restore readback assertion. Preserved existing demo flags while inheriting demo parent metadata; narrowed internal RPC grants and default-phase trigger execution.
- Real patched loopback browser: create draft/clear saved wizard; team email fallback; support reply pending/persist/clear; unclipped action menu; missing-photo and server duplicate import diagnostics retained; noon Cairo hold readback; release immediately shows released. See docs/developer-live-sweep-2026-11-20.md.
- All 16 SQL suites pass after final migration edits; TypeScript and diff check pass. Full release gate and rollout remain in progress in this entry; later entries supersede this checkpoint. No mobile build/update.

- Final release gate PASS: 171/171 JS tests, lint, TypeScript, build, zero dependency vulnerabilities; 16/16 SQL suites pass. Applied only `20261121083326_harden_developer_inventory_contracts.sql`; provider-assigned timestamp aligned immediately. Unfinished WhatsApp migration excluded. Production readback confirms service wrapper allowed, authenticated wrapper denied, internal helper denied even to service API, and anonymous default-phase trigger execution denied. No unflagged demo-owned developer units remain. Private pre-change RPC/policy/trigger snapshots in ignored `.local/release-20261120/`. Dashboard commit/deployment verification follows.


## 2026-11-21 — Developer portal release completed

- Source `4afe9ed` pushed; Railway `08818b05-831f-43ef-b907-522c6c6fdc71` ACTIVE/Deployment successful. Supabase `20261121083326_harden_developer_inventory_contracts` live with verified narrow grants and demo visibility. Both hosts respond (developer login200/admin login307).
- Final checks:171JS tests,16SQL suites,lint/types/build,audit0; provider-assigned migration filename reconciled and focused contract rerun passed. Actual production service-role archive/readback/restore assertions passed on the exact demo fixture, restored draft/demo.
- Live browser confirmed released menu, then CDP stalled at confirmation; fresh-tab recovery did not complete archive UI. This specific UI rerun is unverified. Earlier patched loopback wizard/import/hold/support flows passed. No native/mobile release, new invitation/access grant, or real customer mutation. Luna API/review turns hit usage limits; parent finished review/integration and reports the independent review as incomplete.
- Evidence and recovery: docs/developer-live-sweep-2026-11-20.md; private pre-change definitions in ignored .local/release-20261120/. This entry supersedes earlier pending/concurrent-error notes.

## 2026-11-21 — Developer templates, imports, and feedback workspace

- Task: Add a visible, project-first Templates & imports workspace; polish the editable developer workbook; share the existing unit-type and inventory parsers; and make redirect/import feedback prominent and accessible without changing publication semantics.
- Files: `src/components/DeveloperTemplateWorkspace.tsx`, `src/components/FeedbackBanner.tsx`, `src/lib/developerImportTemplates.ts`, `scripts/build-developer-template.mjs`, `public/templates/developer-project-import.xlsx`, `src/app/developer/projects/page.tsx`, `src/components/{ProjectImportPanel,DeveloperInventoryGrid}.tsx`, and `tests/project-template-feedback.test.mjs`.
- Result: Both blank downloads remain available with no projects: a unit-type workbook and a matching individual-unit workbook with the actual row-import fields (`property_name`, `property_type`, `description`, `photos`, price/area, and optional inventory fields). Upload requires explicit project, active release phase, and template type; previews real records only and routes to the existing server actions. Both workbooks have Instructions/Import sheets, frozen/styled headers, widths, numeric formats, validations, and no example rows. Redirect success/errors use focusable `alert`/`status` banners with reduced-motion-aware focus/scroll and generated ids; “Submit for review” wording remains unchanged.
- Verification: focused ESLint passed; `npx tsc --noEmit` passed; the template/feedback and existing template URL tests passed 9/9. Both generated workbooks were read back with `read-excel-file` and filled rows round-tripped through the exact shared parsers. No build, deployment, shared database write, commit, or secrets.
- Risks/follow-ups: Parent should run final release checks and rendered browser verification. `scripts/build-developer-template.mjs` is an optional authoring helper and now requires an explicit `BRIXELER_ARTIFACT_TOOL_PATH`; production installs/tests/builds do not depend on that private runtime. Confidence 0.9 for source/contracts; 0.75 pending parent browser verification.
- Follow-up: Individual-unit workbook instructions now state that photos must use Brixeler uploads or approved media hosts; arbitrary HTTPS hosts are rejected by the server validator. The executable workbook fixture uses three approved `images.unsplash.com` URLs. Focused template/URL tests remain 9/9.
- Final UI QA: fixed the focused inventory test loader to stub the new `FeedbackBanner` and shared parser aliases, updated the workspace contract to assert both current download labels, and removed the unguarded synthetic `src/app/preview/template-workspace` route after use. Four focused suites pass 17/17. Local rendered QA at `127.0.0.1:3137/preview/template-workspace` showed both feedback banners, both downloads, project/phase/template selectors, and the template-type copy at desktop and 390px mobile; changing project to Marina Court updated the phase, and switching to Individual units updated the upload affordance. Browser console reported zero errors/warnings. No build, deployment, database write, or secrets.
- Compactness follow-up: kept the Templates & imports heading and both blank-download buttons visible while moving the instructional panel, selectors, and upload controls into a closed native `Upload a filled template` disclosure, so the full portfolio remains compact until the user opts in. Added a static regression contract; focused template/workspace/import tests pass 18/18 and the focused ESLint run is clean.
- Import-submit follow-up: replaced both plain import submits with the existing `ProjectWorkflowSubmitButton`, disabling duplicate submissions and showing `Saving…`/`Importing…` while the server actions are pending. The regression contract now covers both pending labels; the same 18 focused tests and ESLint run remain clean.

## 2026-11-25 — Developer single-role production release receipt

- Task: Collapse developer membership/invitation authorization to one canonical company super-admin role, remove browser role/demo controls, preserve tenant/final-admin boundaries, and repair moderation service-role recognition for JSON JWT claims.
- Files: `src/lib/developerRbac.ts`, `src/lib/developerAuth.ts`, `src/lib/developerTeam.ts`, `src/components/DeveloperTeamManager.tsx`, `src/components/AdminDeveloperInviteForm.tsx`, `src/app/api/developer/team/invite/route.ts`, `src/app/api/admin/developers/resend-invite/route.ts`, `src/app/developers/page.tsx`, `supabase/migrations/20261125084445_developer_single_role.sql`, and focused role/invite/SQL contracts.
- Result: All developer members/invites use `developer_super_admin`; legacy roles normalize safely while unknown/prototype keys and invalid statuses reject; the team role route is removed; central commission controls remain central-admin-only; production demo metadata is fixed server-side; JSON service claims preserve the supplied central reviewer while non-service claims remain denied. Migration `20261125084445_developer_single_role` is live.
- Verification: 197 JS tests, TypeScript, lint, and production build pass. Local fixture and rollback migration/RBAC checks pass; live fake-project HTTP RPC with valid central claims reaches `Project not found`, while invalid/non-service claims remain `Active listing admin required`. Media cleanup preserved 73 retained media objects after purging 83 targets; live counts remain 2 developers, 2 developer super admins, 7 admins, and 11 mobile users. Source commit `460bf25` pushed; Railway deployment `a74eaf87-f394-4a50-80bd-327b923210f0` is active.
- Follow-up: Root owns final release handoff. No mobile build/update or additional live data mutation was performed.

## 2026-11-25 — Project publication type-contract correction

- Task: Investigate the Mivida Gardens project rejection that reported missing location/property types despite an active Apartment unit type linked to Phase 1.
- Finding: `developer_project_publication_check` treated the optional `developer_projects.project_types` marketing array as a publication blocker. The production checklist had `location=true`, `unit_types=true`, `unit_count=1`, `hero=true`, and `description=true`; only `project_types=false`. Mobile consumes phase-scoped `project_unit_types`, not the redundant project-level array.
- Files: `supabase/migrations/20261125123000_relax_project_type_publication_requirement.sql`, `tests/project-publication-contract.test.mjs`.
- Result: The additive function replacement removes the project-type blocker, preserves moderation/security boundaries and core project checks, and counts only active unit types in non-archived phases. The legacy `checks.project_types` key remains as an alias of unit-inventory readiness. Unit area and description are no longer publication blockers; each active unit still needs a label and positive price, matching the save/mobile contract. Archived inventory can no longer satisfy publication readiness.
- Verification: the focused publication-contract test passes; `npm run test:inventory` 5/5, `npm run test:developer-phases` 5/5, `npm run test:project-flow` 48/48, and `git diff --check` pass. Migration `20261125123000_relax_project_type_publication_requirement` was applied to live Supabase through the connector; the live Mivida Gardens check returns `ready=true`, `issues=[]`, and `unit_count=1`.
- Risk/follow-up: The migration changes the live publication predicate without backfilling project rows; the dashboard UI deployment remains pending. Confidence 0.94 for the SQL contract and live readiness result.

## 2026-11-25 — Developer submission UX status correction

- Task: Clarify rejected-project blockers and separate project-directory visibility from phase/unit inventory readiness in the developer project workspace.
- Files: `src/app/developer/projects/page.tsx`, `src/components/{DeveloperProjectPortfolioBoard,DeveloperPublicationFeedbackPanel,DeveloperPublicationWorkflow}.tsx`, `tests/{project-demo-publication,developer-submission-ux}.test.mjs`.
- Result: Published projects now report directory visibility from the same project-level approved/published predicates used by mobile project-directory queries. Missing phase joins remain unknown; missing or pending phase inventory is shown as `No mobile-visible inventory yet`; prepared unit types do not claim that individual properties are visible because property approval is separate. Reviewer notes are compared with the current saved checklist and retain the resubmission/edit path.
- Verification: `node --test tests/project-demo-publication.test.mjs`; `node --test tests/developer-submission-ux.test.mjs`; `npm run test:project-flow` 48/48; focused ESLint, TypeScript, and `git diff --check` pass. The live publication migration is applied and Mivida Gardens reports `ready=true`, `issues=[]`, `unit_count=1`; dashboard deployment remains pending.
- Confidence: 0.94 for source/contracts; live browser and production migration verification remain outside this pass.

## 2026-11-25 — Central moderation checklist alignment

- Task: Audit central project/listing review against the phase-scoped publication contract and make reviewer feedback failure-aware.
- Files: `src/app/properties/page.tsx`, `src/components/PropertyApprovalQueue.tsx`, `tests/project-publication-contract.test.mjs`, and `tests/inventory-contracts.test.mjs`.
- Result: Project approval now counts only non-archived unit types attached to non-archived phases, requires only active-inventory label/positive-price readiness, and no longer blocks valid submissions on optional project-level property types or legacy area/description thresholds. Listing review reasons enforce the database's five-character minimum in the control and failed mutations render as alerts.
- Verification: Focused inventory/publication contracts 7/7, focused ESLint, TypeScript, and `git diff --check` pass. No live data, migration, deployment, or mobile changes.
- Risks/follow-ups: The full release gate and rendered admin browser confirmation remain parent-owned; database review RPCs remain the final authorization/publication boundary. Confidence 0.93.

## 2026-11-25 — Developer dashboard publication truthfulness audit

- Task: Audit project/phase/inventory readiness, access, and mobile visibility against the phase-scoped publication and mobile developer gates.
- Files: `src/app/developer/projects/page.tsx`, `tests/project-demo-publication.test.mjs`, and `tests/project-workspace-flow.test.mjs`.
- Result: Local readiness now counts only active unit types attached to active phases, matching the server publication RPC; project mobile labels now include the developer's active/published/non-demo gate and fail closed when the profile lookup is unavailable; incomplete-unit guidance is scoped to active phases; malformed inventory imports now return visible feedback instead of failing silently.
- Verification: Focused publication/workspace tests 17/17, targeted TypeScript, and `git diff --check` pass. No live data, migration, deployment, or mobile changes.
- Risks/follow-ups: Parent should include the focused web changes with the concurrent moderation dashboard patch and run the full release gate. Confidence 0.93.

## 2026-11-25 — Mivida publication and release receipt

- Task: Record the final Mivida exception approval and release-gate evidence after the project/publication contract correction.
- Result: The Mivida exception was approved through the review RPC. The project and Phase 1 are both approved and published; anonymous mobile reads now show the project, Phase 1, and its unit type. Individual property visibility remains at 0, as expected because property approval is separate.
- Verification: `npm run release:check` passed end-to-end, including 209 tests and the production build. Dashboard commit `6be9e2b` was pushed to `main`; Railway deployment `75bb8054-719f-490e-ba23-a87524ef20bf` is ACTIVE / Deployment successful.
- Follow-up: Post-deploy browser confirmation remains the only release follow-up. No additional live data mutation was performed in this receipt. Confidence 0.97.

## 2026-11-29 — Developer review-return content preservation

- Task: Keep saved project, phase, unit-type, and variant values reachable after admin requests changes, while separating content completion from the publication review stage.
- Files: `src/app/developer/projects/page.tsx`, `src/components/DeveloperPublicationFeedbackPanel.tsx`, `src/components/DeveloperPublicationWorkflow.tsx`, and focused UX tests.
- Result: The review workflow now renders saved-content checks independently of the `changes_requested` stage, child feedback links reopen the exact persisted phase/unit/variant editor, and open child feedback on an unpublished project restores the resubmission state without altering publication gates or saved data. Published projects do not expose the project-level resubmit RPC, which would intentionally clear publication before review.
- Verification: `npm run test:project-flow` (53/53), `npx tsc --noEmit`, focused ESLint, and `git diff --check` pass. No database, mobile, deployment, or secret changes.
- Risks/follow-up: The direct editor links rely on the existing server-loaded project graph; archived child-editor edge cases remain outside this focused change. Confidence 0.94.

## 2026-11-29 — Recovered `register-agent` Edge Function for isolated staging

- Task: Recover the active production `register-agent` source into the web repository and prepare an explicitly targeted staging deployment without changing production or staging.
- Files: `supabase/recovered-functions/register-agent/index.ts`, `supabase/recovered-functions/register-agent/README.md`, `PROJECT_MAP.md`, `.context/repo_summary.md`.
- Result: Supabase CLI API download recovered production version 5 exactly and the unchanged source is now quarantined outside `supabase/functions`. The archive README marks it unsafe: it uses unauthenticated service-role creation, email auto-confirmation, a first-1,000-user scan, short referral codes, wildcard CORS, and no abuse limit. No production/staging deployment, database write, or secret inspection occurred.
- Verification: `supabase functions list --project-ref zihysavpjeyurshpohqf` confirmed the source metadata (`register-agent`, version 5, `verify_jwt=false`); the archived source hash is unchanged and the deployable function path is absent; `git diff --check` passes. No staging deploy is authorized until hardening is complete.
- Risks/follow-up: Do not deploy or invoke staging until abuse controls are explicitly decided. The recovered public endpoint has no JWT requirement and uses wildcard CORS; it has no rate limit, performs a first-page (up to 1,000 users) email duplicate scan, and relies on database unique constraints for concurrent duplicates. These are preserved deployment behaviors, not changed here. Confidence 0.96 for source recovery and staging-target safety; live staging invocation remains untested.

## 2026-11-29 — Restore fresh-bootstrap `users_profile` UPDATE allowlist

- Task: Add a minimal additive migration so fresh staging bootstraps cannot expose protected `users_profile` fields through Supabase default table ACLs.
- Files: `supabase/migrations/20261129120000_restore_users_profile_update_privileges.sql`, `supabase/tests/users_profile_update_privileges.sql`, `DECISIONS.md`, `PROJECT_MAP.md`, `.context/repo_summary.md`.
- Result: The transaction revokes relation-level UPDATE from `anon`/`authenticated`, clears any current per-column UPDATE ACLs for both roles, grants exactly the production 14-column authenticated allowlist, asserts protected columns remain inaccessible, and preserves service-role UPDATE. The frozen baseline and global default privileges are untouched.
- Verification: The new grant list matches `20260816105828_security_hardening_20260816120000.sql` exactly (14 columns/order); `git diff --check` passed. The SQL contract is rollback-only and was not applied because no database mutation is authorized in this task; execution remains parent-owned after isolated staging bootstrap.
- Risks/follow-up: The migration must be applied before exposing staging Auth/profile UI. Existing production behavior is unchanged; a future global default-privilege policy could still affect unrelated newly-created tables and is intentionally outside this scoped repair. Confidence 0.94 for migration scope and ACL behavior; live execution remains unverified.

## 2026-11-29 — Quarantine recovered registration source pending hardening

- Task: Remove the recovered unsafe registration source from Supabase CLI's deployable function tree without changing its contents or production behavior.
- Files: `supabase/recovered-functions/register-agent/index.ts`, `supabase/recovered-functions/register-agent/README.md`, removed `supabase/functions/register-agent/index.ts` and `tests/register-agent-function.test.mjs`, plus memory/index updates.
- Result: The exact 5,103-byte recovered source is archived outside `supabase/functions`; the README explicitly blocks deployment and records unauthenticated service-role creation, email auto-confirmation, incomplete duplicate scan, weak referral codes, wildcard CORS, and absent abuse limits. The source-mirroring test was removed per review guidance.
- Verification: Archive SHA-256 remains `aa474a5cb599a97d6384fa2be3a255951fe780c173feb345b4d0958612d5124e`; deployable source path is absent; privilege migration/test remain untouched. No database or deployment action was performed by this quarantine pass.
- Staging handoff: Parent applied the profile-privilege migration out-of-band to isolated staging only; its rollback-only SQL suite passed, and app-role runtime checks denied `account_status` UPDATE while allowing `display_name`. The staging ledger still has only the 21 historical entries, so this is pending the full newer migration chain and is not represented as a repository deployment.

## 2026-11-30 — Developer contract rebaseline staging receipt

- Task: Rebaseline the developer journey and role/tenant SQL contracts to the canonical `developer_super_admin` role while preserving tenant-bound denial assertions.
- Files: `supabase/tests/developer_journey_contracts.sql` and `supabase/tests/developer_role_tenant_contracts.sql`.
- Verification: Both rollback-only contracts passed against isolated staging project `fnutkrkyyplefqebottt` after the full migration-chain replay. The hosted push-notification contract remains local-only because it depends on safely stubbing `net.http_post`.
- Scope: No production migration, application code, hosted push suite, deployment, commit, or push changed in this receipt. Confidence 0.98.

## 2026-11-30 — Initial CIL submission contract (pending parent review)

- Task: Prepare an additive, secure initial CIL database contract for the redesigned staging mobile app without changing current production/mobile table writes.
- Files: `supabase/migrations/20261130130000_initial_cil_submission.sql`, `supabase/tests/initial_cil_submission_contracts.sql`, `PROJECT_MAP.md`, `DECISIONS.md`, and `.context/repo_summary.md`.
- Result: Added nullable `deal_stage_entries.project_id` with an `ON DELETE SET NULL` FK/index; a server-only SHA-256 request receipt; authenticated `submit_initial_cil` with `auth.uid()` binding, active/verified profile and published non-demo project/developer/inventory gates, normalized amount/client validation, derived names, server-owned CIL defaults, safe non-PII result fields, canonical retry/conflict handling, and atomic entry/receipt writes. Added private `cil-initial-docs` storage (5 MiB PDF/JPEG/PNG/WebP) with owner-first policies; the RPC rejects legacy/public URLs and only accepts existing caller-owned paths from the new bucket. Existing direct `deal_stage_entries` policies and public buckets are unchanged.
- Verification: `git diff --check` passed; `npm run test:contracts` passed 20/20. The new rollback-only SQL suite passed against a temporary local PostgreSQL catalog harness with auth/storage stubs, including the deferred receipt FK and publication-change retry path. `supabase status`/the full migration-built Supabase database remains blocked by the unavailable Docker daemon, so staging/production application is parent-owned.
- Post-review refinement: `current_account_not_suspended()` plus active/verified profile checks now precede receipt reconciliation, while mutable project/document checks remain after the receipt lookup. The SQL suite seeds the project as pending/draft, inserts inventory, and calls the real service review RPC before exercising CIL; it asserts both project and phase publication status after the publication transition guard and phase sync. It covers suspended-retry denial, publication-change retries, and uses sentinels that fail on unexpected auth/rollback success rather than swallowing their own test errors.
- Risks/follow-up: Parent should run the new SQL suite against an isolated migration-built/staging database, verify the exact Supabase Storage `owner` behavior for the new private bucket, and decide whether the mobile client should upload to `cil-initial-docs` before invoking the RPC. No migration, deployment, commit, or live write was performed. Confidence 0.86 pending database execution.

## 2026-11-30 — Restore authenticated gift-claim account guard (pending parent review)

- Task: Harden the existing authenticated `create_gift_claim(uuid,uuid)` RPC so suspended/banned accounts cannot reach the SECURITY DEFINER Growth claim implementation while preserving valid claim and service-role behavior.
- Files: `supabase/migrations/20261130140000_restore_gift_claim_account_guard.sql` and `supabase/tests/gift_claim_account_guard_contracts.sql`; updated `PROJECT_MAP.md`, `DECISIONS.md`, `.context/repo_summary.md`, and `.context/file_index.json`.
- Result: Moved the latest Growth implementation behind `create_gift_claim_active_impl`, retained the superseded pre-Growth implementation under `create_gift_claim_legacy_impl`, recreated the public wrapper with the existing `current_account_not_suspended()` boundary and authenticated/service-role grants, and added rollback-only active owner, cross-owner, suspended denial, no-mutation, and privilege tests. No claim rules or valid Growth body logic were copied or changed.
- Verification: `npm run test:growth` passed 11/11; `git diff --check` and migration/test static assertions passed. Local Docker was unavailable, so the SQL suite was not applied; staging/production, commit, and publish remain untouched.
- Risks/follow-up: Parent should run the new SQL contract on an isolated migration-built database, confirm the wrapper/implementation rename and real Supabase JWT role behavior, then decide rollout order. Confidence 0.9 for source-level scope and contract coverage; runtime database execution remains pending.

## 2026-12-04 — Owner-bound mobile Insights KPI boundary

- Task: Add the additive owner-only `get_agent_deal_kpis()` RPC and harden the
  legacy KPI view without breaking the still-live legacy mobile caller.
- Files: `supabase/migrations/20261204120000_agent_deal_kpis_owner_boundary.sql`
  and `supabase/tests/agent_deal_kpis_contracts.sql`.
- Result: The RPC derives `auth.uid()`, returns only the three current KPI
  fields, is authenticated-only with a fixed search path, and fails closed for
  missing/inactive/suspended/dashboard identities. The view now requires
  `security_invoker=true` and has public/anonymous access revoked; authenticated
  SELECT is intentionally retained until the legacy caller retires, with an
  explicit authenticated `public.deals` SELECT prerequisite and deferred revoke
  plan in the rollback contract.
- Checks: applied and passed the migration plus rollback-only KPI contract on
  local Docker PostgreSQL 17.6. No hosted Supabase, production, deploy,
  commit, or publish action.
- Risks/follow-up: Parent must apply to isolated staging only, then prove
  owner/other-owner/suspended/anonymous smoke. A later post-retirement
  migration should revoke authenticated view SELECT and may drop the view once
  authorized reporting uses existing deals paths.

## 2026-12-04 — Staging receipt for owner-bound Insights KPI boundary

- Task: Apply only `20261204120000_agent_deal_kpis_owner_boundary.sql` to the
  authenticated Supabase staging project `fnutkrkyyplefqebottt`.
- Preflight: Safari showed the Supabase project URL and labels for Brixeler UI
  Staging; the migration was absent, authenticated `public.deals` SELECT was
  present, the KPI view had no `security_invoker` option, and the owner RPC did
  not yet exist.
- Result: The reviewed migration returned `Success. No rows returned`. The
  matching ledger row was recorded as
  `20261204120000 / agent_deal_kpis_owner_boundary` with `statements NULL`,
  consistent with existing hosted ledger rows.
- Postflight: `security_invoker=true`, authenticated deals SELECT retained,
  anonymous view SELECT revoked, authenticated view SELECT retained,
  authenticated RPC EXECUTE granted, anonymous RPC EXECUTE denied, and the
  function is SECURITY DEFINER. Rollback-only anonymous smoke passed.
- Scope: No business data was seeded, no production project was opened or
  changed, and no deploy, EAS, commit, or publish action occurred. Owner/other
  owner smoke was not run because no test identities/data were available.
