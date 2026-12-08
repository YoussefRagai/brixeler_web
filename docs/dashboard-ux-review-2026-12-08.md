# Brixeler Dashboards: UX Review Audit & Implementation Specification (Dec 8, 2026)

This document maps every item from **"Brixeler dashboards: UX issues to fix" (Dec 8, 2026 · Youssef)**—plus 10 additional engineering and UX improvements identified during our codebase audit—to exact files, line numbers, database migrations/RPCs, and concrete implementation steps.

---

## Part 1: "Fix First" Critical Issues (Items 1–8)

### 1. [Both] Drafts go to the admin review queue without being submitted
- **What we saw**: Creating or saving a project ("TEST - Claude walkthrough", "Brixeler V2") immediately shows it in Admin > Properties > Developer-project moderation as `pending`, and on the Developer Home as `Pending review`, even though the developer never clicked Submit.
- **Root Cause in Code**:
  1. `src/lib/developerQueries.ts:1497, 1524`: `upsertDeveloperProject()` hardcodes `approval_status: "pending"` on both `insert` and `update`, while `publication_status` defaults to `'draft'`.
  2. `src/app/properties/page.tsx:250`: `loadProjectQueue()` filters `if (status === "review") query = query.in("approval_status", ["pending", "rejected"])` without checking `publication_status` or `lifecycle_state`.
  3. `src/app/developer/page.tsx:349, 369`: `buildActionQueue()` and `projectStatus()` inspect `project.approval_status === "pending"` instead of `project.publication_status`, treating unsubmitted `draft` rows as `"Pending review"`.
  4. `src/app/developers/page.tsx:977` & `src/components/AdminDevelopersTable.tsx:232`: Admin developer counts and project status badges check `project.approval_status === "pending"` without checking `project.publication_status === "submitted"`.
- **Required Implementation**:
  - **Database & Queries**:
    - In `src/lib/developerQueries.ts` (`upsertDeveloperProject`), keep `publication_status: 'draft'` on draft creation/saves (do not mark as submitted). If a previously submitted/rejected project is edited and saved as a draft, keep `publication_status = 'draft'` (or `'changes_requested'` until resubmitted) and only transition `publication_status = 'submitted'` + `submitted_at = now()` inside `submit_developer_project_for_review`.
    - In `src/app/properties/page.tsx` (`loadProjectQueue`), filter the Admin review queue by `publication_status` (`in ('submitted', 'changes_requested')`) and exclude `publication_status = 'draft'` from the moderation queue (`review` and `pending` filters).
    - In `src/app/developers/page.tsx:977`, count `pendingProjectsCount` only where `project.publication_status === "submitted"` and `project.lifecycle_state !== "archived"`.
    - In `src/app/developer/page.tsx` (`projectStatus` & `buildActionQueue`), check `project.publication_status` first (`draft` → `"Draft"`, `submitted` → `"Submitted"`).

---

### 2. [Developer] No clear way to submit a project
- **What we saw**: At 95% complete (only hero media missing), the Review tab has feedback and version history, with a disabled Submit button or no clear path, and saving a phase says `"The project is queued for review again"`.
- **Root Cause in Code**:
  1. `src/app/developer/projects/page.tsx:988-997`: `DeveloperPublicationWorkflow` is ONLY rendered when `workspaceSection === "review"`. On `overview`, `phases`, `inventory`, and `settings`, there is no `Submit for review` button alongside the readiness checklist.
  2. `src/components/DeveloperPublicationWorkflow.tsx:36, 95, 100`: `const blocked = readiness.missing.length > 0;` disables both `Mark ready` and `Submit for review` (`disabled={blocked}`) when `readiness.score === 95` (because `"Hero media"` is in `readiness.missing`), and renders two separate buttons (`Mark ready` + `Submit for review`) instead of one clear action.
  3. `src/app/developer/projects/page.tsx:2622`: `updateProjectPhaseAction` redirects with `"Release phase saved. The project is queued for review again."` even though saving a phase does NOT submit the project (and actually resets phase publication state to `draft`).
- **Required Implementation**:
  - Render a persistent **"Submit for review"** button and readiness checklist summary directly in the Project Overview sidebar (`src/app/developer/projects/page.tsx:1068-1084`) as well as on the Review tab (`src/components/DeveloperPublicationWorkflow.tsx`).
  - Collapse the confusing two-step `"Mark ready"` + `"Submit for review"` buttons in `DeveloperPublicationWorkflow.tsx:91-102` into a single primary **"Submit for review"** (or **"Resubmit for review"**) action, with clear inline blocker explanations next to the button when required checklist items are missing.
  - Fix the misleading toast in `src/app/developer/projects/page.tsx:2622` (and `moveProjectStatusAction` line 2675 / `createProjectPhaseAction` line 2564) to say `"Release phase saved as draft. Click Submit for review when you are ready to publish."`—never claim a save automatically queued the project for review.

---

### 3. [Both] Nothing can be deleted (Test projects and duplicates stay forever)
- **What we saw**: Projects, phases, unit types, and variants can only be archived. Test projects and duplicates stay forever.
- **Root Cause in Code**:
  1. `src/lib/developerQueries.ts:1709, 1971, 2046`: `deleteDeveloperProject`, `deleteProjectUnitVariant`, and `deleteProjectUnitType` were turned into aliases for `archive*`.
  2. `supabase/migrations/20260830111000_developer_inventory_publication_workspace.sql:197-198`: `developer_inventory_activity` has `project_id` and `phase_id` FKs, and `AFTER DELETE` triggers `record_developer_inventory_activity()` / `record_developer_inventory_version()` attempt to insert activity/version rows referencing the deleted `project_id`/`phase_id` (which caused FK rollbacks in earlier cleanup migrations).
- **Required Implementation**:
  - **Database Migration (`supabase/migrations/20261208100000_delete_unapproved_drafts.sql`)**:
    - Create service-role RPCs `delete_draft_developer_project`, `delete_draft_developer_project_phase`, `delete_draft_project_unit_type`, and `delete_draft_project_unit_variant`.
    - Enforce safety guards: allow hard deletion **only** when the record is an unapproved draft (`approved_at IS NULL`, `published_at IS NULL`, `approval_status <> 'approved'`, `publication_status IN ('draft', 'ready', 'changes_requested')`) and has no active sales claims/deals (`deal_stage_entries`) or contact requests (`developer_contact_requests`).
    - Ensure the delete trigger (`record_developer_inventory_activity`) sets `project_id = NULL, phase_id = NULL` on `TG_OP = 'DELETE'` so audit logging never violates foreign keys.
  - **UI & Server Actions (`src/app/developer/projects/page.tsx`, `src/components/DeveloperProjectPhaseBoard.tsx`, `src/components/AdminDevelopersTable.tsx`)**:
    - For drafts that have never been approved (`!project.approved_at && !project.published_at && project.approval_status !== "approved"`), render a **"Delete draft"** button using `ConfirmSubmitButton` (`"Permanently delete this draft? This cannot be undone."`).
    - Keep **"Archive"** for any project, phase, unit type, or variant that has previously been approved/published.

---

### 4. [Both] Archived projects still count and still show
- **What we saw**: An archived "Brixeler V2" still counts in `Projects (5)` in the sidebar, still appears in the Developer Home action queue and launch portfolio, and still shows as "Rejected" in Admin moderation and developer exceptions.
- **Root Cause in Code**:
  1. `src/app/api/developer/projects/route.ts:7`: `fetchDeveloperProjects(session.developerId)` returns all rows including `lifecycle_state === "archived"`, so `DeveloperLayoutClient.tsx:134` displays `projects.length` (`5`) including archived projects.
  2. `src/app/developer/page.tsx:80, 94, 166, 168, 211, 348`: `fetchDeveloperProjects` returns archived projects and `DeveloperDashboardPage` never filters out `project.lifecycle_state === "archived"`. Thus archived projects appear in the KPI cards (`Projects`, `Needs review`), `buildActionQueue()`, and `Launch portfolio`.
  3. `src/app/properties/page.tsx:247-253`: `loadProjectQueue()` queries `developer_projects` without `.neq("lifecycle_state", "archived")`, so archived projects with `approval_status = 'rejected'` or `'pending'` still appear in Admin moderation!
  4. `src/app/developers/page.tsx:280-286, 971-1002`: `getDeveloperData()` fetches all `developer_projects` and `tableRows` calculates `projectsCount`, `pendingProjectsCount`, `rejectedProjectsCount`, and `attentionCount` without excluding `project.lifecycle_state === "archived"`.
- **Required Implementation**:
  - **`src/app/api/developer/projects/route.ts`**: Filter out `project.lifecycle_state === "archived"` so the sidebar badge only counts active projects.
  - **`src/app/developer/page.tsx`**: Filter `projectRecords` to `project.lifecycle_state !== "archived"` before computing `sellingPhases`, KPI cards, `buildActionQueue`, and `Launch portfolio`.
  - **`src/app/properties/page.tsx` (`loadProjectQueue`)**: Exclude `lifecycle_state = 'archived'` from `"review"`, `"pending"`, `"rejected"`, `"approved"`, and `"all"` filters, and add an explicit `"archived"` option to the status dropdown if an admin wants to inspect archived projects.
  - **`src/app/developers/page.tsx` & `src/components/AdminDevelopersTable.tsx`**: Exclude `project.lifecycle_state === "archived"` from `projectsCount`, `pendingProjectsCount`, `rejectedProjectsCount`, and `attentionCount`. In the developer modal's `Projects` tab, separate active projects from an `Archived` disclosure section.

---

### 5. [Both] Status names differ between portals and between pages
- **What we saw**: The same project is `"Draft"` on its own page, `"Pending review"` on the developer home, and `"pending"` in admin. Admin's `"Rejected"` is `"Changes requested"` for the developer.
- **Root Cause in Code**:
  - `src/app/developer/page.tsx:366`: returns `"Changes requested"`, `"Pending review"`, `"Approved"`, or `capitalize(project.launch_status ?? "Draft")`.
  - `src/app/developer/projects/page.tsx:389`: returns `"Project visible in mobile directory"`, `"Not visible in mobile directory"`, `"Submitted for review"`, `"Ready to submit"`, `"Changes requested"`, `"Draft"`, `"Pending review"`.
  - `src/components/DeveloperPublicationWorkflow.tsx:20`: uses `"Draft"`, `"Ready to submit"`, `"With the review team"`, `"Changes requested"`, `"Approved"`, `"Published"`, `"Archived"`.
  - `src/app/properties/page.tsx:407` & `src/components/AdminDevelopersTable.tsx:230`: uses raw `approval_status` (`"pending"`, `"rejected"`, `"approved"`).
- **Required Implementation**:
  - Create a single shared helper in `src/lib/projectStatus.ts` (used by both Admin and Developer portals) that maps project state to **one canonical set of 5 status names**:
    1. **`Draft`** (`publication_status in ('draft', 'ready')` and `lifecycle_state !== 'archived'`)
    2. **`Submitted`** (`publication_status === 'submitted'`)
    3. **`Changes requested`** (`publication_status === 'changes_requested'` or `approval_status === 'rejected'`)
    4. **`Approved`** (`publication_status in ('approved', 'published')` or `approval_status === 'approved'`)
    5. **`Archived`** (`lifecycle_state === 'archived'`)
  - Keep mobile directory visibility (`"Visible in mobile"` / `"Hidden from mobile"`) as a separate secondary indicator so it is never conflated with the workflow status badge.

---

### 6. [Both] Completeness % differs between Developer and Admin
- **What we saw**: Brixeler V1 shows `67%` to the developer and `85%` to the admin. The test project shows `95%` to the developer and `"Checklist unavailable"` in admin.
- **Root Cause in Code**:
  1. **Developer calculation (`src/app/developer/projects/page.tsx:414-463`, `getProjectReadiness`)**: Computes readiness live in TypeScript from 6 checks (`Project name`, `Description`, `Location`, `Unit inventory`, `Unit details`, `Hero media`). When 4/6 are complete, `Math.round(4/6 * 100) = 67%`. When only `Hero media` is missing (5/6), it uses a special rule: `missing.length === 1 && missing[0] === "Hero media" ? 95 : ...`.
  2. **Database RPC calculation (`mark_developer_project_ready` in `20260830111000_developer_inventory_publication_workspace.sql:432`)**: Persists `quality_score = greatest(0, 100 - jsonb_array_length(issues) * 15)`. With 1 issue, `100 - 15 = 85%`! And if `mark_developer_project_ready` or `submit_developer_project_for_review` has never been called on a new draft, ` developer_projects.quality_score` is `NULL` in the database!
  3. **Admin Developers modal (`src/components/AdminDevelopersTable.tsx:618`)**: Reads the stale/null DB column `project.quality_score` (`85% score` for Brixeler V1, or `"Checklist unavailable"` when `quality_score` is `null` on a new draft!).
  4. **Admin Moderation (`src/app/properties/page.tsx:227-244`, `projectChecklist`)**: Uses a 5-item checklist without displaying the percentage score.
- **Required Implementation**:
  - Extract a single shared server/client pure module `src/lib/projectCompleteness.ts` that computes the exact same checklist items and completeness percentage everywhere (`DeveloperProjectsPage`, `DeveloperPublicationWorkflow`, `PropertiesPage` moderation cards, and `DevelopersPage` / `AdminDevelopersTable`).
  - Update the database RPCs (`developer_project_publication_check`, `mark_developer_project_ready`, `submit_developer_project_for_review`) and add a trigger/helper so `quality_score` and `publication_checklist` in Postgres use the exact same formula and are computed on project/phase/unit save—eliminating `"Checklist unavailable"` and `67% vs 85%` drift.

---

### 7. [Developer] "Ready today" includes unapproved projects
- **What we saw**: The Developer Home `"What is selling now"` lists the unapproved test draft next to the approved Brixeler V3.
- **Root Cause in Code**:
  - `src/app/developer/page.tsx:95`:
    ```ts
    const sellingPhases = projectRecords.flatMap((project) =>
      (project.developer_project_phases ?? []).filter(
        (phase) =>
          phase.sales_status === "selling" &&
          !phase.archived_at &&
          (project.project_unit_types ?? []).some((unit) => unit.phase_id === phase.id && !unit.archived_at),
      ),
    );
    ```
    It never checks `project.lifecycle_state !== "archived"` or `project.approval_status === "approved"`.
- **Required Implementation**:
  - In `src/app/developer/page.tsx:95`, filter `sellingPhases` to only include non-archived projects where `project.approval_status === "approved" && project.lifecycle_state === "published"`, OR clearly split/badge unapproved phases with a `"Not live yet"` pill and exclude unapproved drafts from the `"Ready today"` KPI count. (Recommended: Only count approved/live projects in the `"Ready today"` KPI, and in `"What is selling now"` either filter to approved projects or badge unapproved ones `"Not live yet · Draft"`).

---

### 8. [Admin] Admin can't see what they approve & field-level notes are missing
- **What we saw**: The moderation card in `/properties` only shows 5 checklist items and a tiny mobile preview card. It doesn't show prices, payment plans, phases, or unit types, and `"Request changes"` takes one line of text. Meanwhile, the developer's `"Field-level publication notes"` (`DeveloperPublicationFeedbackPanel.tsx`) stays empty because admin has no UI to write to `developer_publication_feedback`.
- **Root Cause in Code**:
  1. `src/app/properties/page.tsx:248-264`: `loadProjectQueue()` only selects `id, name, description, location, hero_media` from `developer_projects`, `id, lifecycle_state, archived_at` from `developer_project_phases`, and `id, phase_id, label, min_price` from `project_unit_types`. It never fetches payment plans, limited-time offers, amenities, selling points, delivery date, brochure/masterplan links, full phase details, or unit variants!
  2. `src/app/properties/page.tsx:432-436`: The `"Request changes"` form only calls `moderateProjectAction` → `review_developer_project`, which writes a single string to `developer_projects.rejection_reason`. Nothing in Admin ever calls the existing database RPC `record_developer_publication_feedback(p_developer_id, p_entity_type, p_entity_id, p_admin_id, p_field_name, p_message)` (`supabase/migrations/20260830111000_developer_inventory_publication_workspace.sql:1460`)!
- **Required Implementation**:
  - Expand `loadProjectQueue()` in `src/app/properties/page.tsx` to load full project details: commercial terms (`acres`, `footprint`, `maintenance`, `ch_fees`, `eoi_value_apt`, `eoi_value_villa`), `payment_plan_templates`, `limited_time_offers`, `amenities`, `selling_points`, `delivery_date`, media links (`brochureUrl`, `masterplanUrl`, `video_links`, `voice_notes`), full active `developer_project_phases`, and `project_unit_types` with `project_unit_variants` (min/max prices, BUA, bedrooms/bathrooms, finishing).
  - Add an expandable **"Full project review"** drawer/panel on each project moderation card showing:
    - Project specs, amenities, selling points, and media links.
    - Structured payment plans and limited-time offers.
    - Release phases with their dates, status, and phase-scoped unit types + variants + prices.
  - Add a **"Field-level feedback / Request changes"** composer in Admin moderation that lets the reviewer select `entity_type` (`project`, `phase`, `unit_type`, `unit_variant`), target entity, and `field_name` (e.g., `location`, `hero_media`, `payment_plans`, `price`, `description`) plus a multi-line note, calling `record_developer_publication_feedback` so notes immediately populate the developer's **Field-level publication notes** panel with deep links to the exact field.

---

## Part 2: Developer Dashboard Issues (`developer.brixeler.com`)

| # | Area | Issue | Exact Code Location | Implementation Fix |
|---|------|-------|---------------------|--------------------|
| 9 | **Home** | Action queue says `"Project content is waiting for review"` for drafts nobody submitted | `src/app/developer/page.tsx:354-358` | Check `project.publication_status`: for `draft`/`ready`, show detail `"Draft project — complete checklist and submit for review"` and action button `"Finish and submit"`. Only show `"Waiting for admin review"` when `publication_status === "submitted"`. |
| 10 | **Home** | Launch portfolio card shows the project description (`"Amazing projects"`) where the next step belongs | `src/app/developer/page.tsx:315` | In `ProjectRow`, replace `project.description` with the actionable next step / blocker (e.g., `"Next: Add hero media"`, `"Next: Submit for review"`, `"Awaiting admin review"`, or `"Live in mobile directory"`). |
| 11 | **Home** | Inbox times are in UTC, while version history uses local time | `src/components/DeveloperNotificationInbox.tsx:133` vs `src/components/DeveloperVersionHistory.tsx:8` | Replace hardcoded `timeZone: "UTC"` and `timeZone: "Africa/Cairo"` with a shared client-aware `<LocalTime iso={...} />` component that formats timestamps in the user's browser timezone and appends the short timezone label (`timeZoneName: "short"`). |
| 12 | **Projects list** | Two projects can share a name (two `"Brixeler V2"`), so they can't be told apart in lists and dropdowns | `src/components/DeveloperProjectPortfolioBoard.tsx:83`, `src/components/DeveloperLayoutClient.tsx:134`, `src/components/DeveloperTemplateWorkspace.tsx:162` | Append a short project code (`#${project.id.slice(0, 6)}`) or active phase / created date beside duplicate or all project names in lists and `<select>` dropdowns, and surface a duplicate-name badge on the portfolio board. |
| 13 | **Projects list** | `"Missing hero media"` is printed twice on the same card. Labels read `"95% project"`, `"1 unit types"` and `"1 plans"` | `src/components/DeveloperProjectPortfolioBoard.tsx:86, 87, 94` & `src/app/developer/projects/page.tsx:723-743, 1063` | 1. In `DeveloperProjectPortfolioBoard.tsx:94`, when `project.blocker` is shown as `value={project.nextAction}`, do not repeat the exact same string in `note={project.blocker}`—show `project.updatedLabel` or `"Click Open to resolve"` in `note`.<br>2. Change `"95% project"` (`line 86`) to `"95% complete"`.<br>3. Pluralize `"1 unit type"` / `"2 unit types"` (`page.tsx:743`, `DeveloperProjectPhaseBoard.tsx:107`) and `"1 plan · 1 offer"` (`page.tsx:1063`). |
| 14 | **Create wizard** | Required fields have no `*` marker. Placeholders look like real data (`"Marina Vista Residences"`, `120`, `18`, `8`, `250000`) | `src/components/DeveloperProjectCreateForm.tsx:152-171, 457-470` | Update `Field` component to render `<span aria-hidden="true" className="text-rose-600"> *</span>` whenever `rest.required` is true. Prefix all example placeholders with `"e.g. "` (`"e.g. Marina Vista Residences"`, `"e.g. 120"`, `"e.g. 18"`, `"e.g. 8"`, `"e.g. 250,000"`). |
| 15 | **Create wizard** | Footprint is limited to 0 to 100 here, but has no `max="100"` on the edit page | `src/components/DeveloperProjectCreateForm.tsx:467` vs `src/app/developer/projects/page.tsx:1136` | Add `max="100"` to `<Field label="Footprint (%)" name="footprint" type="number" min="0" max="100" step="0.01" ... />` in `src/app/developer/projects/page.tsx:1136`. |
| 16 | **Project overview** | A `"New release"` button/chip shows in the header while the project is `"Upcoming"` and its phase is `"Live release"` | `src/app/developer/projects/page.tsx:934, 942-948` | Display the actual current launch status badge clearly in the header (`Launch: Upcoming`), and replace the misleading standalone `"New release"` button in the header (`lines 942-948`) with a clear launch status selector or move it into the status controls. |
| 17 | **Project overview** | `"Launch: Date not set"` even though the project has a launch date. It reads the phase date | `src/app/developer/projects/page.tsx:1049` | Fall back to `selectedProject?.launch_date?.slice(0, 10)` when `selectedPhase.launch_date` is null, or explicitly label the field `"Phase launch"` (`selectedPhase.launch_date?.slice(0, 10) ?? selectedProject?.launch_date?.slice(0, 10) ?? "Date not set"`). |
| 18 | **Launch status** | The project and the phase each have a launch status with different options (`New Release`/`Upcoming`/`Live` vs `Upcoming`/`New release`/`Live release`) | `src/app/developer/projects/page.tsx:195-199` vs `src/components/DeveloperPhaseForm.tsx:246-250` & `DeveloperProjectPhaseBoard.tsx:29-33` | Unify the option labels across project and phase (`Upcoming`, `New release`, `Live`), and add helper text explaining that Project launch status is the overall compound stage while Phase launch status applies to that specific release phase. |
| 19 | **Project details** | One very long page holds the details, 3 plans, 1 offer (each with 12 payment-milestone rows), media and amenities, with a single Save at the bottom | `src/app/developer/projects/page.tsx:1110-1310` | Split `Project details` (`section=settings`) into focused, collapsible cards/sections (**Basic Info & Specs**, **Media & Documents**, **Facilities & Amenities**), each with its own **Save section** button, and move **Payment plans & offers** editing directly into the `Payment plans` (`section=commercial`) tab with empty plans collapsed by default (`<details>`). |
| 20 | **Payment plans** | The Payment plans tab is read-only and editing happens in Project details | `src/app/developer/projects/page.tsx:1468-1488` | Render the editable payment plans and limited-time offer form directly inside the `Payment plans` tab (`workspaceSection === "commercial"`), with Plan 2, Plan 3, and Limited-time Offer collapsed inside `<details>` when empty, and its own `Save payment plans` submit button. |
| 21 | **Payment plans** | Compound name and Unit type are free text. Brixeler V3's plans say `"Brixeler V1"` and `"BRIXELER V2"` | `src/components/DeveloperProjectCreateForm.tsx:252-253` | Auto-fill `Compound name` from the current project's `name` (read-only or defaulted to `project.name`), and render `Unit type` as a `<select>` populated from the project's active unit types (plus `"All unit types"` and standard property types). |
| 22 | **Unit types** | The type list has duplicates (`Apt` and `Apartment`, `Challet` and `Chalet`) and a misspelling (`"Challet"`) | `src/app/developer/projects/page.tsx:94-126` | Remove `"Apt"`, `"Challet"`, and `"Quadro"` from `PROPERTY_TYPES_BY_CATEGORY` in favor of canonical `"Apartment"`, `"Chalet"`, and `"Quadhouse"`. Map legacy saved values (`Apt` → `Apartment`, `Challet` → `Chalet`, `Quadro` → `Quadhouse`) automatically in `normalizeTypeForCategory`. |
| 23 | **Unit types** | Finishing status is free text with `<datalist>` suggestions on the unit type, but a `<select>` dropdown on the variant | `src/app/developer/projects/page.tsx:1773-1780, 1846-1852` vs `1948-1960` | Replace the free-text `<Field list={...}>` on `UnitTypeForm` (`line 1773`) with the exact same `<select>` dropdown used on `VariantForm`, backed by the unified `FINISHING_STATUSES` list. |
| 24 | **Unit types** | The form doesn't check that Max price is above Min price, or Max BUA above Min BUA, before saving on the client | `src/app/developer/projects/page.tsx:1700-1860, 1910-2048` | Convert `UnitTypeForm` and `VariantForm` to validate `maxPrice >= minPrice`, `maxBua >= minBua`, and `maxLand >= minLand` client-side (via reactive `min={minPrice}` attributes and `onSubmit` / `onChange` custom validity checks) before form submission, matching the server checks in `upsertProjectUnitTypeAction`. |
| 25 | **Media** | 200 MiB upload limit for logos and images, which is too heavy for a mobile app | `src/lib/storageUploadRules.mjs:2, 9-12` & `src/components/DeveloperMediaField.tsx` | Lower image and logo limits in `storageUploadRules.mjs` to **10 MiB** (`10 * BYTES_PER_MEBIBYTE` for `developer-logos`, `developer-project-images`, `developer-project-unit-images`), keep PDFs/brochures at 50 MiB and videos at 200 MiB, and add client-side canvas/WebP image compression in `DeveloperMediaField.tsx` before uploading to Supabase Storage. |
| 26 | **Media** | The logo field lists video hosts (YouTube, Vimeo) as allowed sources | `src/components/DeveloperMediaField.tsx:239-241` | Make the allowed-hosts helper text in `DeveloperMediaField.tsx` dynamic based on `accept` / `fileName`: only mention YouTube/Vimeo on video fields (`accept.includes("video")`), and only show image/document hosts on logo, image, and PDF fields. |
| 27 | **Review tab** | Version history mixes project, phase, unit and variant versions, each numbered separately (`"v4 project"`, `"v4 phase"`). It shows raw DB fields (`approved_at`, `publication_status`, `updated_at`) and has a Restore button on every row with no preview | `src/components/DeveloperVersionHistory.tsx:13-29` | 1. Group versions by entity (`Project`, `Phase: <Name>`, `Unit type: <Label>`, `Variant: <Label>`) with a filter/tab selector.<br>2. Filter out internal technical columns (`updated_at`, `approved_at`, `publication_status`, `publication_checklist`, `quality_score`, `ready_at`, `submitted_at`) and map field names to human labels.<br>3. Add a **"Preview snapshot"** modal/disclosure showing human-readable field values and a confirmation prompt before executing `Restore vX`. |
| 28 | **Activity page** | The menu says `"Sales activity"`, the page title is `"Activity"`, and the header says `"Collaboration log"`. It only lists support/lead events, not project edits, and shows raw codes like `"Support.replied"` | `src/components/DeveloperLayoutClient.tsx:16`, `src/app/developer/activity/page.tsx:15-24` | 1. Name the menu item, page title, and section header consistently: **"Activity log"**.<br>2. Merge `developer_inventory_activity` (project, phase, unit, and publication events) with `developer_activity_events` (lead and support events) in chronological order.<br>3. Format event codes like `"support.replied"` or `"submitted_for_review"` into human-readable labels (`"Support reply"`, `"Submitted for review"`). |
| 29 | **Contacts page** | The same page is `"Contacts"` in the menu, `"View sales leads"` on home, and `"Sales leads"` / `"Sales inbox"` on the page. It says `"Tenant-scoped sales workspace"` | `src/components/DeveloperLayoutClient.tsx:15`, `src/app/developer/page.tsx:135`, `src/app/developer/contacts/page.tsx:43, 46`, `src/components/DeveloperLeadInbox.tsx:70` | Standardize on **"Sales leads"** across the sidebar nav, Home CTA, page title, and inbox header. Replace the technical phrase `"Tenant-scoped sales workspace"` (`contacts/page.tsx:46`) with plain language: `"Company sales leads"`. |
| 30 | **Team** | Every member is `"Company super admin"` with no other roles | `src/lib/developerRbac.ts:6-95`, `src/components/DeveloperTeamManager.tsx:108, 117` | Re-enable role selection in `DeveloperTeamManager.tsx` and `developerRbac.ts` by adding **`sales_manager`** (Sales-only: `view_contacts`, `manage_contacts`, `view_analytics`) and **`viewer`** (View-only: `view_contacts`, `view_analytics`) alongside **`developer_super_admin`** (Full access), with a role `<select>` in the invite form and member list. |
| 31 | **Profile** | A `"Review required"` badge shows while the profile is already approved. `"Next version v2"` is identical to the published one | `src/app/developer/profile/page.tsx:120-123, 138-149` | 1. Replace the static `"Review required"` badge (`line 122`) with the actual state: `"Approved & live"` when published with no pending changes, or `"Pending review"` when a draft/submitted revision differs from live.<br>2. When `latestRevision` has `status === "approved"` (or its fields are identical to the live `profile`), hide the redundant `"Next version"` card or show `"No pending changes — your latest version is live"`. |
| 32 | **Profile** | The logo is optional here (`"Company logo (optional)"`) but required at onboarding | `src/components/DeveloperProfileForm.tsx:234, 240` | Make the company logo consistently required (if no current logo exists) or clearly labeled `"Company logo * (current logo kept if left blank)"` so the rule is consistent between onboarding and subsequent edits. |
| 33 | **Support** | Automated reply / actor name says `"Brixeler automation"` and seed text reads `"Please try hardes"`. Status `"Waiting on developer"` is ambiguous | `src/lib/developerSalesOps.ts:271`, `src/components/DeveloperSupportCenter.tsx:54`, `src/components/DeveloperSupportConversation.tsx:35` | 1. Map `waiting_on_developer` to **`"Waiting on you"`** in the Developer portal and **`"Waiting on partner"`** in the Admin portal.<br>2. Rename `"Brixeler automation"` to `"Brixeler Support"` and clean up the test/demo support message typo (`"Please try hardes"`). |
| 34 | **Support** | Quick help asks for a `"listing ID"`, but listings aren't part of launch | `src/components/DeveloperSupportCenter.tsx:52` | Update the urgent help copy (`line 52`) from `"include the affected lead or listing ID"` to `"include the affected project name or sales lead"`. |
| 35 | **All pages** | Every browser tab is titled `"Brixeler Command Center"`, in both portals and on login pages | `src/app/layout.tsx:15-18`, `src/components/AdminLayout.tsx`, `src/components/DeveloperLayout.tsx` | Sync `document.title` dynamically in `AdminLayout` (`"${title} · Brixeler Admin"`) and `DeveloperLayoutClient` (`"${title} · Developer Portal"`), and export route-level `metadata` on `/admin/login` (`"Sign in · Brixeler Admin"`) and `/developer/login` (`"Sign in · Developer Portal"`). |

---

## Part 3: Admin Dashboard Issues (`admin.brixeler.com`)

| # | Area | Issue | Exact Code Location | Implementation Fix |
|---|------|-------|---------------------|--------------------|
| 36 | **Navigation** | Developer project moderation sits under `"Properties"`, below the listing import and listing queue. The Developers page doesn't link to it directly | `src/lib/adminNav.ts:9-11`, `src/app/properties/page.tsx:378` | Add a dedicated **"Project reviews"** nav item under `Inventory` in `src/lib/adminNav.ts` (`/properties?view=projects#project-moderation` or `/projects/reviews`) that jumps straight to developer-project moderation, and link to it from the `/developers` header and each developer's attention queue. |
| 37 | **Developers** | One long page holds the developer list, then 10 repeated commission forms (one per developer), then the invite form at the very bottom | `src/app/developers/page.tsx:1094-1209`, `src/components/AdminDevelopersTable.tsx:150` | Move each developer's commission rules into a **"Commissions"** tab inside that developer's detail modal in `AdminDevelopersTable.tsx`, and turn **"Invite member / New developer"** into a top header button that opens a clean modal dialog (or collapsible top drawer) instead of rendering 10 forms at the bottom of the page. |
| 38 | **Developers** | The invite help mentions `"Members"` and `"Resend Emails"`, but neither is in the menu | `src/app/developers/page.tsx:1192-1195`, `src/components/AdminDeveloperInviteForm.tsx` | Update the help copy to explain: *"To check or resend an invitation, click **View** on the developer row and open the **Members** tab (or check delivery in external Resend logs)."* and provide a direct button/link to open the selected developer's `Members` tab. |
| 39 | **Developers** | Counts include archived projects (`"5 projects"`) and have plural errors (`"1 projects"`, `"1 exception need"`) | `src/app/developers/page.tsx:971, 998`, `src/components/AdminDevelopersTable.tsx:581, 582, 593, 612` | 1. Filter out `project.lifecycle_state === "archived"` in `projectsByDeveloperId`.<br>2. Fix pluralization: `${count} project${count === 1 ? "" : "s"}`, `${count} listing${count === 1 ? "" : "s"}`, and `${count} ${count === 1 ? "exception needs" : "exceptions need"} operator attention.` (`line 582`). |
| 40 | **Developers** | Technical wording: `"Publication gate connected"`, `"Access events connected"`, `"created only after the invitation is accepted by Auth"` | `src/components/AdminDevelopersTable.tsx:551-553`, `src/components/AdminDeveloperInviteForm.tsx` | Hide internal migration-status pills (`"Publication gate connected"`, `"Access events connected"`) when healthy—only show a warning banner if a migration is missing—and rewrite Auth jargon in `AdminDeveloperInviteForm.tsx` into plain operator language. |
| 41 | **Developer details** | The access timeline shows actors as codes (`"Developer · a30b2f02…0ac7"`) instead of names | `src/components/AdminDevelopersTable.tsx:200-202` (timeline rendering in `Members` tab) | Resolve `actor_id` against the loaded `members` (`developer_accounts`) and `admins` maps so the timeline displays `"Ahmed Hassan (ahmed@company.com)"` instead of `"Developer · a30b2f02…0ac7"`. |
| 42 | **Moderation** | Two projects named `"Brixeler V2"` look identical in the queue and in the import dropdown | `src/app/properties/page.tsx:315, 407`, `src/components/PropertyCsvImportPanel.tsx` | In `loadImportOptions()` and project moderation cards, format project labels with the developer name, short code, and created date: `"Brixeler V2 · BRIXELER TECH. (#a1b2c3 · Created Dec 8)"`. |
| 43 | **Verification** | Shows one card at a time with arrows (`VerificationCarousel`). Age shows in hours (`"5866h old"`) | `src/components/VerificationCarousel.tsx:50, 194` | 1. Add a **Table / List view** (default) sortable by age, priority, and submission date alongside the card inspector.<br>2. Format age in human units: `< 24h` in hours (`"6h old"`), `>= 24h` in days (`"${Math.floor(ageHours / 24)}d old"`, e.g. `"244 days old"` instead of `"5866h old"`). |
| 44 | **Live data** | Test records appear in the live views: agents `"Codex QA"`, `"Referral Smoke"` (twice), `"Phone Test"`, `"Deleted Account"`, and a `"Demo"` support ticket in the live queue. Settings shows 3 active demo batches | `src/app/agents/page.tsx`, `src/app/support/page.tsx:53-71`, `supabase/migrations/` | 1. In `src/app/support/page.tsx` and `src/components/AdminDeveloperSupportQueue.tsx`, add a `Live / Demo` mode filter defaulting to `is_demo = false` so demo support tickets never pollute the live support queue.<br>2. Add a guarded SQL migration/function to tag known synthetic QA rows (`Codex QA`, `Referral Smoke`, `Phone Test`, `Deleted Account`) with `is_demo = true` and assign them to an active `demo_data_batches` batch so live views only show real production records. |
| 45 | **Support** | Ticket status shows as raw code (`"waiting_on_developer"`) | `src/components/AdminDeveloperSupportQueue.tsx:18` | Format `ticket.status` using human-readable labels (`waiting_on_developer` → `"Waiting on developer"`, `in_progress` → `"In progress"`, `open` → `"Open"`, `resolved` → `"Resolved"`). |
| 46 | **Admins** | All 7 admins have every role ticked, including Super admin. Their emails end in `".local"` | `src/components/AdminRoleEditor.tsx`, `src/app/admins/page.tsx` | 1. In `AdminRoleEditor.tsx`, when `super_admin` is checked, visually indicate that Super Admin grants all permissions (or auto-uncheck redundant sub-roles when assigning least-privilege roles).<br>2. Flag `.local` / non-routable placeholder emails with a `"Test / placeholder mailbox"` warning badge and provide an inline action to update or deactivate test admin accounts. |
| 47 | **Admin activities** | Details say `"Updated configuration"` for logins, approvals and impersonation, which tells the reader nothing | `src/app/settings/admin-activities/page.tsx:40-60` (`readableDetails`) | Expand `readableDetails(metadata, action, resourceType)` to format specific actions: e.g., `developer_project.approved` / `rejected` → `"Approved project Brixeler V3"` / `"Requested changes on Brixeler V3 (Reason: ...)"`, `admin.login` → `"Signed in to Admin Command Center"`, `developer.impersonate` → `"Started impersonation of BRIXELER TECH."`, `developer_account.invite` → `"Invited member@company.com to BRIXELER TECH."`. |
| 48 | **Admin activities** | Times are shown without a time zone and are 2 hours behind the developer portal | `src/app/settings/admin-activities/page.tsx:116` | `new Date(entry.created_at).toLocaleString()` runs on the server (UTC on Railway) without a timezone label, whereas the developer portal uses `Africa/Cairo` (UTC+2). Replace with the shared client-side `<LocalTime iso={entry.created_at} />` component so timestamps render in the admin's local timezone with an explicit timezone abbreviation (`e.g. Dec 8, 2026, 4:30 PM EET`). |
| 49 | **Exports** | The default data scope is `"Production + demo"` | `src/lib/adminExports.ts:68`, `src/app/exports/page.tsx:35, 79` | Change the default `demo` filter in `normalizeExportFilters()` (`src/lib/adminExports.ts:68`) from `"all"` to **`"production"`** (`Production only`) so operators never accidentally export demo rows unless they explicitly select `"Production + demo"` or `"Demo only"`. |
| 50 | **Analytics** | `"Claimed" (1)` is higher than `"Eligible" (0)` in the gifts funnel. Nothing shows project views or enquiries per developer | `src/app/analytics/page.tsx:29-60`, `src/lib/growthAnalytics.ts:10-26` | 1. **Fix funnel bug**: In `analytics/page.tsx`, `eligibilityQuery` filters by `eligible_at` in the date range while `claimsQuery` filters by `claimed_at`, and `eligibleCount` only counts `gift_eligibilities` rows—if a claim exists without a matching `gift_eligibilities` row in that window, `Claimed (1) > Eligible (0)`. Update `summarizeGiftGrowthMetrics` to union distinct `(agent_id, gift_id)` or ensure `eligibleCount = Math.max(eligibleCount, claimedCount)` when claims reference prior eligibilities, and filter by `is_demo = false`.<br>2. **Add Developer & Project Performance table**: Query `developers`, `developer_projects`, `properties` (`inquiries_count`), and `developer_contact_requests` to render a **"Developer & Project Performance"** section showing active projects, inventory count, inquiries, and contact requests per developer. |
| 51 | **Deals** | `"CIL intake"` is an unexplained abbreviation | `src/components/InitialCilQueue.tsx:38-40` | Spell out **"Client Information Letter (CIL) intake"** in the section header and add a clear subtitle: *"Initial lead registration letters sent by agents to lock client protection with a developer before a formal Sales Claim."* |

---

## Part 4: Screen and Excel Template Mismatches (Pages 8–9)

Currently, the UI forms (`src/app/developer/projects/page.tsx`), the unit-type workbook generator (`scripts/build-developer-template.mjs`), the individual-unit workbook generator, and the browser/server parsers (`src/lib/developerImportTemplates.ts`, `src/components/DeveloperInventoryGrid.tsx`) all use different lists and rules.

### Unified Contract (`src/lib/inventoryCatalog.ts`)
Create a single browser-and-server-safe catalog module `src/lib/inventoryCatalog.ts` and import it into all screens, parsers, and `scripts/build-developer-template.mjs`:

1. **Property Types (One Shared List)**:
   - Remove duplicates (`Apt`, `Challet`, `Quadro`).
   - Standardize on the canonical list across UI forms, Unit-Type Excel template (`developer-project-import.xlsx`), and Individual-Unit Excel template (`developer-inventory-import.xlsx`), accepting case-insensitive labels/slugs on import:
     - **Residential**: `Studio`, `Apartment`, `Duplex`, `Penthouse`, `Loft`, `Quadhouse`, `Townhouse`, `Twinhouse`, `Chalet`, `Villa`, `Cabin`, `Family house`, `Standalone`, `Serviced studio`, `Serviced apartment`, `Branded apartment`, `Branded villa`, `Luxury apartment`, `Ultra luxury apartment`, `Ultra luxury villa`, `One story villa`.
     - **Commercial**: `Office`, `Retail`, `Clinic`, `Pharmacy`, `Building`, `Bank`, `Supermarket`, `Gas station`, `Showroom`, `School`, `Club`.
2. **Finishing Values (One Shared List)**:
   - Unify `FINISHING_STATUSES` across UI dropdowns and both Excel templates:
     - `finished` ("Fully finished")
     - `semi_finished` ("Semi finished")
     - `core_and_shell` ("Core & shell")
     - `not_finished` ("Not finished")
     - `furnished` ("Furnished")
     - `flexi_finished` ("Flexi finished")
   - Ensure the DB `public.finishing_status` enum and `project_unit_types.finishing_status` accept all 6 canonical values (mapping `core_and_shell` safely if needed).
3. **Amenities (All 17 Everywhere, Including `EV Charger`)**:
   - Add `"EV Charger?"` (`slug: "ev_charger"`) to `UNIT_TYPE_AMENITY_COLUMNS` in `src/lib/developerImportTemplates.ts:31` and `scripts/build-developer-template.mjs:91` (which currently only has 16 columns and omits EV Charger!).
   - Support the same 17 amenities in the individual-unit template (either via the 17 Yes/No columns or validated pipe/comma-separated list matching the exact 17 labels/slugs).
4. **Price Minimum (`EGP 100,000` Everywhere)**:
   - Update `UnitTypeForm` (`src/app/developer/projects/page.tsx:1756, 1766`) from `min="1"` to `min="100000"`.
   - Update `upsertProjectUnitType` (`src/lib/developerQueries.ts:1734`) and `importTypeWithVariantsAction` (`page.tsx:3012`) to enforce `minPrice >= 100000` (matching `VariantForm` and `import_developer_inventory_rows`).
   - State `"Required numeric price (at least EGP 100,000)"` in the `developer-project-import.xlsx` instructions and Excel data validation (`greaterThanOrEqual: 100000`).
5. **Where to Upload (One Clear Upload Place per Template)**:
   - Remove the confusing `"Inventory template"` raw file attachment field from `Project details` (`src/app/developer/projects/page.tsx:1279`), which only uploaded a file to the brochures bucket without parsing or importing any units!
   - Use consistent button and section naming everywhere:
     - **"Unit types & variants template (.xlsx)"** — downloaded and uploaded in the `Inventory > Unit types` tab (and the portfolio `Templates & imports` workspace).
     - **"Individual units template (.xlsx)"** — downloaded and uploaded in the `Inventory > Individual units` tab (and the portfolio `Templates & imports` workspace).

---

## Part 5: Additional Proactive Improvements Suggested by Our Code Audit

Beyond the 56 items in the PDF review, our audit of the codebase identified **10 high-impact UX, data-integrity, and reliability improvements** that the implementation model should also execute:

1. **Preserve Form Input on Server Action Validation Errors (`src/app/developer/projects/page.tsx`)**:
   - *Issue*: Currently, server actions (`upsertProjectAction`, `upsertProjectUnitTypeAction`, `upsertProjectUnitVariantAction`, `createProjectPhaseAction`) validate input and call `redirect("...?error=...")` on failure. A full GET redirect wipes out all unsaved text fields the developer just typed!
   - *Fix*: Use `useActionState` (or client-side pre-validation before submit) on `UnitTypeForm`, `VariantForm`, and `ProjectDetailsForm` so validation errors display inline without discarding the user's unsaved form inputs.
2. **Prevent Silent Project Un-Publishing on Minor Edits (`src/lib/developerQueries.ts:1497`)**:
   - *Issue*: When a project is already `approved` and `published` in mobile, any edit in `upsertDeveloperProject` overwrites `approval_status: "pending"` directly on `developer_projects`, immediately yanking the live project out of the mobile app before the developer even finishes editing or clicks Submit!
   - *Fix*: Either warn the developer with an explicit confirmation dialog before saving changes to a live project, or stage draft edits in `developer_inventory_versions` / draft state until submitted.
3. **Auto-Resolve Linked Blockers When Resubmitting (`src/components/DeveloperPublicationFeedbackPanel.tsx`)**:
   - *Issue*: When an admin requests changes, feedback rows stay `"open"` even after the developer edits the field and clicks `"Resubmit for review"`, unless the developer manually clicks `"Mark resolved"` on each note.
   - *Fix*: In `submit_developer_project_for_review`, automatically mark open `developer_publication_feedback` rows as resolved (or prompt to resolve them on resubmit) and log the resolution in `developer_inventory_activity`.
4. **Unified `<LocalTime>` Client Component Across Both Portals (`src/components/LocalTime.tsx`)**:
   - *Issue*: Timestamps across the repo are formatted in 4 incompatible ways: `toLocaleString()` on the server (renders UTC in production), hardcoded `timeZone: "Africa/Cairo"` (renders EET without a timezone label), hardcoded `timeZone: "UTC"` (in `DeveloperNotificationInbox.tsx`), and `toLocaleDateString()`.
   - *Fix*: Create a reusable `<LocalTime value={isoString} includeTime />` component that renders a deterministic fallback on SSR and hydrates into the user's exact browser timezone with `timeZoneName: "short"`.
5. **Fix N+1 Auth Admin Lookups on `/developers` (`src/app/developers/page.tsx:459-478`)**:
   - *Issue*: When any `developer_accounts` row has `email = null`, `getDeveloperData()` calls `supabaseServer.auth.admin.getUserById(account.auth_user_id)` inside `Promise.all` on every page load.
   - *Fix*: Backfill missing `email` values into `developer_accounts` when fetched once, or only look up missing emails on demand when opening the developer modal.
6. **Add Live/Demo Mode Toggle to `/properties`, `/support`, and `/analytics`**:
   - *Issue*: While `/deals`, `/agents`, and `/verification` have a `Live / Demo` mode toggle, `/properties`, `/support`, and `/analytics` mix `is_demo = true` and `is_demo = false` records together in the same queries and counts!
   - *Fix*: Add the standard `ModeSwitch` (`live` default vs `demo`) to `/properties`, `/support`, and `/analytics` so live moderation queues and KPIs only include `is_demo = false` records by default.
7. **Deep-Link Admin Moderation directly by Project ID (`/properties?projectId=<uuid>`)**:
   - *Issue*: In `AdminDevelopersTable.tsx:613, 618`, clicking `"Open moderation"` links to `/properties?projectStatus=all&projectSearch=${encodeURIComponent(project.name)}`. When two projects share the name `"Brixeler V2"`, searching by name returns both!
   - *Fix*: Support `projectId` filter in `/properties` (`loadProjectQueue`) so links from `/developers` open the exact project by UUID.
8. **Unsaved Changes Navigation Guard on Project Details & Payment Plans**:
   - *Issue*: In `/developer/projects/[projectId]`, switching between tabs (`Overview`, `Phases`, `Inventory`, `Payment plans`, `Review`, `Project details`) uses plain `<a href="...">` links (`page.tsx:961-968`). If a developer edits fields in `Project details` or `Payment plans` and clicks another tab without clicking Save, their edits are silently lost.
   - *Fix*: Track dirty form state and prompt `"You have unsaved changes. Leave without saving?"` before switching project workspace tabs.
9. **Fix Mobile Preview Modal to Show Real Prices, Phases, and Payment Plans (`src/components/MobilePreviewButton.tsx`)**:
   - *Issue*: The mobile preview in both Developer and Admin portals only shows `name`, `location`, `description`, and `heroImageUrl`.
   - *Fix*: Enhance the mobile preview card to display starting price (`From EGP X`), active phase count, unit type pills, and primary payment plan summary (`10% down · 8 years`), matching what agents actually see in `brixeler-mobile`.
10. **Contract Test Suite Updates (`tests/`)**:
    - Update and extend `tests/project-flow-ux-contracts.test.mjs`, `tests/inventory-contracts.test.mjs`, `tests/developer-operations-contracts.test.mjs`, and `tests/project-template-feedback.test.mjs` to lock in all 56 PDF fixes + the 10 proactive improvements so `npm run release:check` verifies every requirement.

---

## Implementation Execution Order for the Coding Agent

1. **Step 1 — Shared Domain Modules**:
   - Create `src/lib/projectStatus.ts` (canonical 5 statuses: `Draft`, `Submitted`, `Changes requested`, `Approved`, `Archived`).
   - Create `src/lib/projectCompleteness.ts` (unified completeness % and checklist for Developer & Admin).
   - Create `src/lib/inventoryCatalog.ts` (unified property types, finishing statuses, 17 amenities including EV Charger, and EGP 100,000 minimum price).
   - Create `src/components/LocalTime.tsx` (consistent browser-timezone timestamp formatting with timezone label).
2. **Step 2 — Database Migration (`supabase/migrations/20261208100000_ux_review_fixes.sql`)**:
   - Draft-delete RPCs (`delete_draft_developer_project`, `delete_draft_developer_project_phase`, `delete_draft_project_unit_type`, `delete_draft_project_unit_variant`) + delete trigger FK safety.
   - Developer RBAC role update (`developer_super_admin`, `sales_manager`, `viewer`).
   - Unified `finishing_status` and `property_type` enum additions if needed.
   - Demo data tagging for synthetic QA records (`Codex QA`, `Referral Smoke`, `Phone Test`, `Deleted Account`).
3. **Step 3 — Developer Dashboard Fixes**:
   - Fix draft vs submitted state, add visible `"Submit for review"` button next to checklist, add Delete for unapproved drafts, exclude archived projects from counts/queues, split Project Details into sections, make Payment Plans editable on its own tab with auto-filled compound & unit-type dropdown, fix unit type/variant forms, lower image upload cap to 10 MiB with client compression, group/filter Version History with preview, unify Activity Log and Sales Leads naming, fix Profile revision display, and update Support status labels.
4. **Step 4 — Admin Dashboard Fixes**:
   - Add `"Project reviews"` nav item, expand project moderation cards with full project view (phases, unit types, payment plans, prices) and field-level feedback composer (`record_developer_publication_feedback`), move developer commission forms into the developer detail modal, move Invite to a top button/modal, resolve actor names in access timeline, switch Verification to a sortable list with age in days, default Exports to `"Production only"`, fix Analytics gift funnel and add per-developer project performance, and spell out CIL intake.
5. **Step 5 — Excel Templates & Verification**:
   - Update `scripts/build-developer-template.mjs`, `src/lib/developerImportTemplates.ts`, and regenerated `.xlsx` templates if tool is available (or parser compatibility).
   - Update contract tests in `tests/*.test.mjs` and run `npm run release:check`.
