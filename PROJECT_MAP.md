# Project Map: brixeler-web

- Staging-only agent network summary (2026-12-02): `supabase/migrations/20261201100000_*` adds `get_agent_network_summary` with owner-bound safe JSON limited to 15 members and aggregate metrics. Its rollback-only SQL contract passed locally and against staging, and it was applied only to staging ref `fnutkrkyyplefqebottt` with a ledger entry; production is untouched.
- Public email-confirmed preview (2026-12-02): `src/app/preview/email-confirmed` uses generic success/failure copy, strips query/hash, and sets no-store/no-referrer/CSP. The exact path override in `next.config.ts` was verified via locally built HTTP: the route carries no-referrer while `/admin/login` retains the global policy.
- Build and signup limits (2026-12-02): archived Deno `recovered-functions` are excluded from the root `tsconfig` so `npm run build` passes. The mobile signup route is not published yet, and the staging built-in email sender's 2/hour cap blocks live signups; no dashboard route deployment is claimed.
- Current cross-surface contracts: `supabase/migrations/20261111141109_agent_lifetime_resume.sql` owns private resume rows, document storage, and redacted share RPCs; `src/app/resume/[token]/page.tsx` bridges share links into the app. `supabase/migrations/20261111142652_transactional_notification_pushes.sql` queues and safely retries opt-in deal/support Expo pushes. `src/lib/externalMediaUrl.ts` validates pasted developer media; `src/proxy.ts` preserves the public developer inventory template asset. `DeveloperProjectCreateForm.tsx` and `src/app/developer/projects/page.tsx` capture extended structured payment-plan terms.
- Gift-claim account guard (pending parent review): `supabase/migrations/20261130140000_restore_gift_claim_account_guard.sql` moves the Growth `create_gift_claim(uuid,uuid)` implementation behind an internal name and restores the authenticated/service-role wrapper with `current_account_not_suspended()`; `supabase/tests/gift_claim_account_guard_contracts.sql` covers grants, active owner success, cross-owner denial, suspended denial, and no persisted suspended claim. No database or deployment application has occurred.
- Initial CIL submission contract (pending parent review): `supabase/migrations/20261130130000_initial_cil_submission.sql` adds a nullable compatibility `deal_stage_entries.project_id` FK, a server-only request-fingerprint receipt, the authenticated `submit_initial_cil` RPC, and a separate private `cil-initial-docs` bucket. The RPC binds `agent_id` from `auth.uid()`, enforces `current_account_not_suspended()` and an active verified profile before receipt reconciliation, requires an approved/published non-demo project/developer with current inventory, derives display names server-side, stores PII only in the existing owner/admin deal row, and returns only safe identifiers/status/timestamps. Legacy direct table writes and public document buckets are unchanged; private document paths are optional and must already belong to the caller in the new bucket. Rollback-only coverage is in `supabase/tests/initial_cil_submission_contracts.sql`; no staging or production application has occurred.
- Staging-validated mobile profile contract: `supabase/migrations/20261130120000_agent_experience.sql` adds one owner-scoped `public.agent_experience` row per Auth user with the mobile years/work-mode keys, protected timestamp/identity columns, and the shared `update_updated_at_column` trigger; `supabase/tests/agent_experience_contracts.sql` passed rollback-only coverage for the schema, forced RLS, narrow column ACLs, owner denial, validation, timestamp behavior, cascade, and fixture rollback. Root applied it only to isolated Free staging `fnutkrkyyplefqebottt`; synthetic REST checks passed and the QA row was deleted. Production is untouched; other pending migrations remain unapplied.
- Isolated full-chain staging replay (2026-11-30): Supabase CLI 2.116.0 dry-run and `--yes` apply both passed for Free project `fnutkrkyyplefqebottt`; exactly 46 files were proposed (45 missing post-baseline migrations plus `20261129120000_restore_users_profile_update_privileges`), the apply exited 0, and the ledger now has 68 entries. Readback preserved one synthetic QA `users_profile`, found zero `agent_experience`, `projects`, or `properties` rows, and confirmed `developer_project_phases`, `project_unit_variants`, and `deal_stage_entries`. Production `zihysavpjeyurshpohqf` was untouched; demo-seed review remains outstanding.
- Recovered mobile registration source: `supabase/recovered-functions/register-agent/index.ts` is an archival copy of production Edge Function version 5; its README marks it unsafe and the path is intentionally outside `supabase/functions` so Supabase CLI discovery cannot deploy it. It retains unauthenticated service-role creation, auto-confirmation, first-1,000-user scan, short referral codes, wildcard CORS, and no abuse limit for hardening review.
- Fresh-bootstrap privilege repair: `supabase/migrations/20261129120000_restore_users_profile_update_privileges.sql` normalizes relation and existing column UPDATE ACLs on `users_profile` and restores only the production 14-column authenticated allowlist; `supabase/tests/users_profile_update_privileges.sql` verifies the behavior rollback-only. The frozen baseline and global default privileges remain unchanged.
- Project publication contract: `supabase/migrations/20261125123000_relax_project_type_publication_requirement.sql` treats phase-scoped active `project_unit_types` as the mobile inventory type requirement; the optional project-level `project_types` marketing array no longer blocks project submission/publication, while active-developer, description, location, hero, phase, and label/positive-price checks remain enforced. Unit area and description remain optional, matching the save/mobile contract.

- Handover entry points: `README.md` and `HANDOVER.md` describe the two dashboards, database ownership, required environment names, verification and external provider transfers.

- Dashboard contrast: `src/app/globals.css` nearest-surface tokens, `tests/dashboard-contrast.test.mjs` palette/source guards. Demo flag maintenance: migration `20260908110000_safe_demo_metadata_maintenance.sql`, SQL test `supabase/tests/demo_metadata_maintenance.sql`. Release/recovery evidence: `docs/dashboard-contrast-and-demo-completion-2026-09-08.md`.

- Latest release: `f60153c` (2026-09-08), Railway `17e165a1-9f4e-4a1d-baa7-cc653ed532ef` SUCCESS; Supabase through `20260908100000`. Server-hydrated shell and project-flow revamp below are now deployed. Eight live sidebar destinations verified. Launch evidence: `docs/launch-journey-release-2026-09-08.md`; restricted recovery artifacts under gitignored `.local/launch-20260908/`.

- Local project-flow revamp (2026-09-08): `DeveloperProjectCreateForm` + `ProjectWizard` provide three-step draft creation; `DeveloperPhaseForm` powers explicit phase editing; `developerProjectFlow.ts` centralizes section/phase/inventory-view links. `DeveloperPublicationWorkflow` owns dedicated review controls, `ProjectWorkflowSubmitButton` provides pending buttons, and `test:project-flow` guards these contracts. Audit: `docs/developer-project-flow-2026-09-08.md`. Not deployed.

- Developer shell: `DeveloperLayout.tsx` verifies session and hydrates brand/capabilities server-side; `DeveloperLayoutClient.tsx` provides navigation interaction and optional project count. Journey checks: `supabase/tests/developer_journey_contracts.sql`, `tests/developer-navigation-reliability.test.mjs`, `tests/developer-invitation-form.test.mjs`.

- Current release: `b426d68` (isolated release branch/worktree; see TASK_LOG.md). `/analytics/app` is the super-admin mobile usage report. Integration routes/UI are removed; `20260907134000_retire_developer_integrations.sql` preserves history and disables external access without changing contacts or CSV inventory imports.
- 2026-11-23 cleanup receipt: live migrations `20261121215614_safe_demo_cleanup_workflow.sql` and `20261123072926_inventory_delete_audit_fk_safety.sql` are root-validated. The final conservative transaction committed 38 rows across 17 groups; 38/38 candidates are absent, 32/32 protected business fingerprints, 7 admins, 11 profiles, and 26 protected Auth IDs remain intact. 81 business rows remain (49 FK-blocked, 24 operator-retained—one company plus 23 inventory—and 8 recent/unknown); Storage remains deletion-disabled with 135 objects preserved and 26 ambiguous developer-media objects queued for attribution/backup review. This is partial cleanup only; see `docs/demo-cleanup-release-2026-11-22.md` and `TASK_LOG.md`.
- 2026-11-22 release/cleanup checkpoint: dashboard source `49e8bff` is verified on Railway deployment `8c0eabe0-f980-4645-b25f-ec41a9ac6e75`. The app canonicalizes developer invite aliases to `/developer/accept`, and the hosted Invite body/preview was verified with the provider-owned CTA and eight unchanged redirects. One old non-mobile Auth identity was removed through the supported Admin API, two old super-admin memberships remain blocked, and the 26-ID protected Auth union is retained. The 62-row business attempt rolled back atomically on the phase activity-trigger FK guard, leaving 0 business deletions and all fingerprints intact. Storage deletion is 0, with 135 objects preserved and 26 ambiguous developer-media objects queued for attribution/backup review. Public aggregate handoff: `docs/demo-cleanup-release-2026-11-22.md`.

Generated by codex-init on 2026-08-16.

## Stack

- Next.js 16.3.1, React, TypeScript, Supabase JS, signed-cookie admin/developer sessions, Railway deployment.

## Main Folders

.
- .local
- .next
- .next/build
- .next/cache
- .next/dev
- .next/diagnostics
- .next/server
- .next/static
- .next/types
- .playwright-cli
- output
- output/playwright
- public
- public/templates
- scripts
- scripts/security
- sql
- src
- src/app
- src/components
- src/data
- src/lib
- supabase
- supabase/baseline
- supabase/.temp
- supabase/migrations

## Important Files

- `src/app/analytics/app/page.tsx`: super-admin first-party app usage dashboard; `src/lib/appUsageAnalytics.ts`: filter/metric types; migration `20260907133000_app_usage_analytics.sql`: consent, events, aggregate RPC and retention.
- `src/lib/developerImpersonationAuth.ts`, `src/lib/csv.ts`: shared remediated security boundaries.
- `src/components/DeveloperSupportConversation.tsx`, `AdminDeveloperSupportQueue.tsx`: tenant-scoped shared developer support.
- `docs/audit-fixes-2026-09-07.md`, `docs/app-usage-analytics.md`: rollout contracts and remaining prerequisites.

- .DS_Store
- .env.local
- .local/admin-credentials.txt
- .next/BUILD_ID
- .next/app-path-routes-manifest.json
- .next/build-manifest.json
- .next/export-marker.json
- .next/fallback-build-manifest.json
- .next/images-manifest.json
- .next/next-minimal-server.js.nft.json
- .next/next-server.js.nft.json
- .next/package.json
- .next/prerender-manifest.json
- .next/required-server-files.js
- .next/required-server-files.json
- .next/routes-manifest.json
- .next/trace
- .next/trace-build
- .next/turbopack
- .playwright-cli/console-2026-04-13T18-12-55-602Z.log
- .playwright-cli/console-2026-04-13T18-16-09-869Z.log
- .playwright-cli/console-2026-04-13T18-16-57-211Z.log
- .playwright-cli/console-2026-04-13T18-17-15-639Z.log
- .playwright-cli/console-2026-04-13T18-20-13-677Z.log
- .playwright-cli/console-2026-04-13T18-27-32-571Z.log
- .playwright-cli/console-2026-04-13T18-29-30-481Z.log
- .playwright-cli/page-2026-04-13T18-12-57-155Z.yml
- .playwright-cli/page-2026-04-13T18-13-53-625Z.yml
- .playwright-cli/page-2026-04-13T18-14-37-636Z.yml
- .playwright-cli/page-2026-04-13T18-14-46-533Z.yml
- .playwright-cli/page-2026-04-13T18-16-11-472Z.yml
- .playwright-cli/page-2026-04-13T18-16-44-743Z.yml
- .playwright-cli/page-2026-04-13T18-16-58-384Z.yml
- .playwright-cli/page-2026-04-13T18-17-16-745Z.yml
- .playwright-cli/page-2026-04-13T18-20-14-657Z.yml
- .playwright-cli/page-2026-04-13T18-22-44-610Z.yml
- .playwright-cli/page-2026-04-13T18-23-14-794Z.yml
- .playwright-cli/page-2026-04-13T18-23-51-176Z.yml
- .playwright-cli/page-2026-04-13T18-24-14-649Z.yml
- .playwright-cli/page-2026-04-13T18-24-43-032Z.yml
- .playwright-cli/page-2026-04-13T18-27-33-733Z.yml
- .playwright-cli/page-2026-04-13T18-28-02-421Z.yml
- .playwright-cli/page-2026-04-13T18-29-14-378Z.yml
- .playwright-cli/page-2026-04-13T18-29-31-622Z.yml
- .playwright-cli/page-2026-04-13T18-30-16-171Z.yml
- .playwright-cli/page-2026-04-13T18-30-39-365Z.yml
- .playwright-cli/page-2026-04-13T18-31-44-163Z.yml
- .playwright-cli/page-2026-04-13T18-32-08-125Z.yml
- .playwright-cli/page-2026-04-13T18-32-57-362Z.yml
- .playwright-cli/page-2026-04-13T18-38-28-925Z.yml
- .playwright-cli/page-2026-04-13T18-39-07-340Z.yml
- .playwright-cli/page-2026-04-13T18-39-18-749Z.yml
- .playwright-cli/page-2026-04-13T18-39-51-967Z.yml
- .playwright-cli/page-2026-04-13T18-40-23-787Z.yml
- .playwright-cli/page-2026-04-15T19-43-54-831Z.yml
- .playwright-cli/page-2026-04-15T19-44-57-927Z.yml
- .playwright-cli/page-2026-04-15T19-45-30-376Z.yml
- .playwright-cli/page-2026-04-15T19-46-07-088Z.yml
- AGENTS.md
- README.md
- SECURITY_SCANNING.md
- eslint.config.mjs
- next-env.d.ts
- next.config.ts
- package-lock.json
- package.json
- postcss.config.mjs
- public/file.svg
- public/globe.svg
- public/next.svg
- public/vercel.svg
- public/window.svg
- sql/admin_rbac.sql
- sql/developer_project_type_variant_fields.sql
- sql/developer_project_variant_fields_stage2.sql
- sql/gifts_rules.sql
- sql/gifts_storage_buckets.sql
- sql/rewards_rules.sql
- sql/rewards_storage_buckets.sql
- src/.DS_Store
- src/proxy.ts
- tsconfig.json
- tsconfig.tsbuildinfo

## Entry Points

- `src/app/admin/login` and `src/app/api/admin-login`: admin authentication.
- `src/app/admin/accept`: expiring admin-invite password setup before first login.
- `src/app/developer/login` and `src/app/api/developer-login`: developer authentication.
- `src/app/api/admin/**`: privileged admin mutations.
- `src/app/api/mobile/**`: bearer-authenticated mobile OTP and contact-request integration.
- `src/proxy.ts`: request proxy/middleware boundary.
- `src/lib/supabaseServer.ts`: service-role Supabase client used by trusted server code.
- `src/lib/adminAuth.ts`, `src/lib/adminSession.ts`: admin request identity and signed cookies.
- `src/lib/developerAuth.ts`, `src/lib/developerSession.ts`: developer request identity and tenant membership.
- `src/lib/developerQueries.ts`: developer tenant data operations.
- `src/components/ProjectWizard.tsx`, `src/components/DeveloperListingWizard.tsx`, and `src/components/DeveloperProfileForm.tsx`: focused client-side developer setup flows and live brand preview over existing server actions; browser drafts are developer-scoped and omit file inputs.
- `src/components/AdminDeveloperInviteForm.tsx`, `src/app/developers/page.tsx`, and `src/lib/developerAccountInvites.ts`: explicit, idempotent developer-member invitations with demo-batch labeling, Auth compensation, and lifecycle feedback.
- `src/components/LocalStorageCleanup.tsx`: removes a tenant-scoped wizard draft only after the server confirms a successful mutation.
- `src/components/RuleFilterBuilder.tsx`: guided builder for the existing reward/gift filter JSON contract.
- `src/lib/adminExports.ts` and `src/app/api/admin/exports/download`: role-gated CSV/XLSX generation and export audit history.
- `src/app/notifications`, `src/app/content`, `src/app/support`: operational campaign, managed-content, and support cockpits backed by shared Supabase tables.
- `src/app/gifts`, `src/app/rewards`, `src/app/growth/audiences`: Growth Studio surfaces for guided gift/reward rules, tier/badge catalogs, reusable audiences, approval, versions, evaluation, and fulfillment.
- `src/app/api/admin/growth/**` and `src/lib/growthContracts.ts`: validated Growth CRUD, preview, evaluation, approval, and version/restore boundaries.
- `src/app/page.tsx`, `src/app/deals/**`, and `src/components/DealsClaimsTable.tsx`: canonical Workspace and sales-claim operations over `deal_stage_entries`, including guarded payment evidence and task workflows.
- `src/app/agents`, `src/app/verification`, and `src/app/support`: paginated People operations, recoverable account lifecycle/purge, transactional verification review, scoped support queues, and versioned macros.
- `src/app/properties`, `src/components/PropertyCsvImportPanel.tsx`, and `src/app/properties/renewals`: listing/project publication review, dry-run imports, mobile previews, and renewal history/actions.
- `supabase/baseline/20260826_current_schema.sql`: schema-only cutover snapshot for bootstrapping a new Supabase project.
- `scripts/bootstrap-supabase-baseline.sh`: guarded empty-project bootstrap and historical-ledger repair.

## Data Flow

- Browsers authenticate to Next.js; signed local cookies carry admin/developer session identifiers.
- Server routes and actions use the Supabase service-role client for privileged reads and writes.
- Mobile calls `/api/mobile/phone-verification/*` and `/api/mobile/developer-contact-requests` with a Supabase bearer token.
- Shared Supabase tables, storage, RPCs, Auth users, and edge functions connect this service to `brixeler-mobile`.
- `support_tickets` and `support_ticket_messages` are shared support resources: authenticated agents can read/create only their own records through RLS, dashboard mutations use the service role, and message inserts synchronize ticket activity fields.
- `demo_data_batches` groups all disposable demo records; `cleanup_demo_batch` is service-role-only and the super-admin Settings screen is the intended removal surface.
- `notification_campaigns` is dispatched into mobile-readable `notifications` rows by a pg_cron worker; `dashboard_content`, `support_macros`, `admin_tasks`, `admin_agent_notes`, and `admin_export_jobs` persist dashboard operations.
- `growth_audiences` is the reusable targeting source for gifts, rewards, campaigns, and managed content; database lifecycle, approval, date, and audience checks determine evaluation and mobile visibility.
- `device_push_tokens` stores authenticated Expo device tokens; `push_delivery_batches` tracks Expo submission responses and bounded retries, with pg_cron processing every minute.
- `developer_projects.approval_status` gates project/unit visibility in mobile; `/properties` is the admin moderation queue and developer edits automatically return content to review.
- `developer_notifications` is the developer lead inbox; contact status changes notify the requesting agent through `notifications`.
- Resales linked to a developer project are separated by origin: agent-submitted rows are visible but read-only, while rows with no `listed_by_agent_id` remain developer-managed inventory.
- Expo ticket IDs are mapped back to device tokens and receipt processing, not ticket acceptance, determines delivered/partial/failed state.
- Railway is intended to host this service at the admin/developer custom domains.

## Commands

- `npm run dev`: local Next.js development server.
- `npm run lint`: ESLint.
- `npm run build`: production build and TypeScript validation.
- `npm run test:contracts`: cross-surface route/migration/push-receipt contract tests.
- `npm run test:growth`: Growth schema, privilege, approval, lifecycle, audience, and compatibility contracts.
- `npm run test:workspace-deals`, `npm run test:people`, `npm run test:inventory`, and `npm run test:shared-ui`: focused operational and presentation contracts.
- `npm run test:developer-phases`: developer onboarding, project-phase, phase inventory, media, and listing-association contracts.
- `npm run release:check`: dependency audit, lint, platform/Growth contracts, TypeScript, and production build.
- `npm run test:developer-operations`: developer team RBAC, inventory/publication, sales, PII isolation, and capability-aware navigation contracts.

## Developer Company Operations

- `src/lib/developerRbac.ts` and `src/lib/developerAuth.ts`: canonical three-role capability matrix and server-side membership rehydration.
- `src/app/developer/team`, `contacts`, `activity`, and `support`: role-scoped company operations workspaces.
- `src/components/DeveloperSupportConversationForm.tsx` and `src/components/DeveloperSupportCenter.tsx`: retry-safe support request/reply controls with pending, read-state, and draft-preserving feedback; `tests/developer-secondary-portal-sweep.test.mjs` covers isolated contact/support journeys and secondary UI contracts.
- `src/components/DeveloperInventoryGrid.tsx` and `DeveloperPublicationWorkflow.tsx`: bulk inventory, availability, holds, review, publication, and mobile-preview operations.
- `supabase/migrations/20260830110000_developer_sales_operations.sql`: contact lifecycle, support, and audit contracts.
- `supabase/migrations/20260830111000_developer_inventory_publication_workspace.sql`: publication, versions, holds, pricing, imports, templates, and activity contracts.
- `supabase/migrations/20260830111500_developer_team_rbac.sql`: closed roles, tenant-safe team lifecycle, invitations, and final-super-admin protection.

## Production Audit

- Combined report: `/Users/youssefragai/Documents/MCP/brixeler-mobile/PRODUCTION_READINESS_AUDIT.md`.
- Release gate: `npm run security:all` passes (lint, production build/typecheck, and high-severity npm audit with zero vulnerabilities).
- Live Supabase authorization migration `production_authorization_hardening_20260816124000` is applied and verified.
- Live/local migration ledger versions and names are aligned through `20260826211237_developer_resale_source_guard`. Empty-project recreation uses the validated 2026-08-26 cutover baseline followed by later additive migrations.
- Railway target is healthy at `admin.brixeler.com` and the Railway hostname; `developer.brixeler.com` still needs DNS repair.

## Reliability Controls

- `supabase/migrations/20260827223000_reliability_transactions.sql`: atomic support and developer-contact workflows with explicit role grants.
- `supabase/migrations/20260830090000_developer_invitation_reliability.sql`: transactional developer invite/accept/login/revoke RPCs, lifecycle events, idempotency keys, demo flags, and exact-batch cleanup integration.
- `supabase/tests/reliability_contracts.sql`: executable privilege/function contracts for an isolated migrated database.
- `scripts/test-database-reliability.sh`: database-contract runner; requires `BRIXELER_DATABASE_URL` for a disposable database and uses local `supabase_admin` only for the rollback-only network-stub suite when the URL is loopback. `BRIXELER_DATABASE_ADMIN_URL` is accepted only for an explicitly local target; `tests/database-runner.test.mjs` guards the remote safety boundary.
- `scripts/generate-database-types.sh`: drift-check/update path for generated web/mobile Supabase types from that same isolated database.
- `src/lib/observability.ts` and `src/app/global-error.tsx`: redacted root-error capture and branded recovery UI.
- `npm run release:check`: dependency, lint, contract, and production-build gate.

## Growth Controls

- `supabase/migrations/20260829120000_growth_shared_data_model.sql`: additive reusable audiences, lifecycle/scheduling, approval, version/audit, evaluation, claim fulfillment, localized dispatch, restrictive RLS, and removable demo data.
- `supabase/migrations/20260829230234_qualify_commission_rate_lookup.sql`: additive repair for an ambiguous pre-cutover commission lookup identified by database lint.
- `supabase/tests/growth_contracts.sql` and `tests/growth-contracts.test.mjs`: executable/static Growth contract coverage.
- The complete baseline-plus-migration chain passes on a disposable local Supabase database; production application requires owner-level credentials.

## Workspace, People, and Inventory Controls

- `supabase/migrations/20260830100000_workspace_deal_operations.sql`: canonical operational view/metrics, sales-claim state machine, payment evidence and independent approval, atomic notification/outbox, and safe admin tasks.
- `supabase/migrations/20260830101000_people_operations_hardening.sql`: recoverable agent lifecycle, retained snapshots and independently approved purge, transactional verification review, scoped support operations, and versioned macros.
- `supabase/migrations/20260830102000_inventory_operations_hardening.sql`: listing/project publication checks and guards, pending/inactive imports, renewal context/history, and atomic agent/developer notifications.
- `tests/workspace-deals-contracts.test.mjs`, `tests/people-contracts.test.mjs`, `tests/inventory-contracts.test.mjs`, and `tests/shared-ui-contracts.test.mjs`: release-gated source contracts; the full chain also executes on a clean disposable Supabase database.

## Developer Operations Controls

- `supabase/migrations/20260830103000_developer_portal_security_and_profile_review.sql`: removes authenticated membership mutation, drops stale developer inventory mutation policies, adds reviewed/versioned public profile revisions, and provides recoverable project unit, variant, and developer-listing archives with mobile visibility guards.
- `supabase/tests/developer_portal_contracts.sql`: executable denial, profile submission/approval/publication, archive visibility, and audit-history behavior contracts.
- `src/app/developers/page.tsx` and `src/components/AdminDevelopersTable.tsx`: server-paginated developer operations console with portfolio, publication, access, invitation, lifecycle, and profile-review exceptions.
- `src/app/api/admin/developers/profile-review/route.ts`: role- and assignment-scoped profile review boundary over the service-only database RPC.
- `src/app/developer/profile/page.tsx` and `src/components/DeveloperProfileForm.tsx`: private revision editing, upload compensation, public-versus-pending state, and mobile identity preview.
- `src/app/developer/page.tsx` and `src/components/DeveloperNotificationInbox.tsx`: actionable developer command center, aging queue, bounded reads, and failure-aware inbox controls.
- `src/app/developer/projects/page.tsx`, `src/app/developer/listings/**`, `src/components/ProjectWizard.tsx`, `src/components/DeveloperListingWizard.tsx`, and `src/components/MobilePreviewButton.tsx`: focused project/resale workspaces, publication clarity, validation, preview, drafts, and recoverable archive/restore flows.
- `supabase/migrations/20260830104000_developer_onboarding_and_branding.sql`: first-login company-profile completion and reviewed slogan branding.
- `supabase/migrations/20260830105000_developer_project_phases.sql`: ordered release phases, default compatibility backfill, phase-scoped inventory/listings, public visibility gates, archive/restore, and transactional imports.
- `supabase/migrations/20261119231348_harden_developer_inventory_contracts.sql`: published-phase mobile RLS hardening, all-or-none workspace bulk/import wrappers, tenant-consistent demo metadata inheritance, and internal helper privilege closure; `supabase/tests/developer_role_tenant_contracts.sql` exercises the role, tenant, atomicity, demo, and anonymous-read boundaries.
- `src/components/DeveloperMediaField.tsx`, `src/components/DeveloperProjectPhaseBoard.tsx`, and `src/components/DeveloperListingProjectFields.tsx`: reusable attachment entry, phase management, and synchronized project/phase selection.
- `src/app/developer/projects/[projectId]/page.tsx`: dedicated project-portal route over the shared project workspace.
- `src/lib/projectMerchandising.ts` and `src/components/DownPaymentStages.tsx`: validated initial-plus-delayed down payments, calendar dates and bounded facility/highlight lists.
- `src/components/DeveloperPhaseMerchandisingFields.tsx`: phase sales state, facilities, selling points, delivery and masterplan attachment fields.
- `supabase/migrations/20260907120000_developer_project_merchandising.sql`: project/phase merchandising columns with compatible phase RPCs, template cloning and version restore.

## Developer template and feedback workspace — 2026-11-21

- `src/components/DeveloperTemplateWorkspace.tsx` is the visible portfolio-level Templates & imports workspace. It keeps the blank workbook download available before project creation, requires an explicit project, active release phase, and template kind, previews real rows, and submits the existing unit-type or row-level inventory server action contracts.
- `src/lib/developerImportTemplates.ts` is the browser-safe shared parser used by the global workspace, `ProjectImportPanel`, and `DeveloperInventoryGrid`; `public/templates/developer-project-import.xlsx` and `public/templates/developer-inventory-import.xlsx` are generated by `scripts/build-developer-template.mjs` with separate Instructions/Import sheets, frozen/styled headers, widths, formats, and cell validation. Both Import sheets have no example rows; the individual-unit workbook includes the server-required property type, description, photo, price, and area fields.
- `src/components/FeedbackBanner.tsx` provides persistent inline alert/status feedback with focus and scroll after redirect, reduced-motion handling, and unique generated ids. `tests/project-template-feedback.test.mjs` covers workbook structure/blank safety, both import parser contracts, accessible redirect feedback, and project draft persistence.

## Developer single-role and central controls — 2026-11-25

- The developer portal now accepts one canonical `developer_super_admin` role for all company members; the role-change route was removed while the service-only compatibility RPC remains canonicalized for future tiers. See `src/lib/developerRbac.ts`, `src/components/DeveloperTeamManager.tsx`, and `src/app/api/developer/team/invite/route.ts`.
- `src/app/developers/page.tsx` owns central-admin commission defaults/property overrides and sends production invites with `isDemo=false`, legacy demo RPC fields fixed to null, and explicit canonical developer-role metadata.
- `supabase/migrations/20261125084445_developer_single_role.sql` normalizes legacy memberships, rejects unknown roles/statuses, preserves tenant/final-admin guards, and updates the four moderation RPCs to recognize JSON JWT claims. `supabase/tests/developer_team_rbac_contracts.sql` includes a rollback-only JSON claim and fake-project regression fixture.
## 2026-11-25 Developer media upload contract

- `src/lib/storageUploadRules.mjs` is the browser-safe shared per-bucket/per-field upload contract: all developer media (logos, project/unit images, brochures, voice notes, and videos) are 200 MiB; non-developer reward icons remain 5 MiB at the application layer. `src/app/api/developer/project-media/sign/route.ts` signs tenant-scoped uploads only after Storage has a bounded limit no looser than the shared rule and the exact MIME allowlist. The pending rollout migrations are `supabase/migrations/20261125110000_raise_developer_media_bucket_limits.sql` and `supabase/migrations/20261125111500_preserve_non_developer_storage_caps.sql`; the earlier `20261124220551_increase_developer_media_bucket_limits.sql` remains unchanged.
- `src/components/DeveloperMediaField.tsx` uploads project/phase files to Supabase before form submission and writes public URLs into the existing project and phase URL fields. Existing Server Action media handling remains for compatibility.
- `src/app/developer/projects/page.tsx` owns the project and phase new-release actions and the 95% presentation rule; publication continues to use the full missing-field checklist. `src/app/developer/page.tsx` surfaces selling phases with inventory as “Ready today.”
