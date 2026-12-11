# DayFlow build plan

Source of truth: [`PRD.md`](../PRD.md). The repository currently stores the PRD
at the project root rather than `docs/PRD.md`; this plan intentionally links to
that single source and does not create a second copy.

## Phase 1 — Foundation

- [x] Project configuration, Android API 26 support, linting, Clean Architecture
  folders, bundled Inter assets (configured via `AppTypography`, see `ASSUMPTIONS.md`),
  app-wide Material 3 light/dark themes, shared accessible components, GoRouter
  five-tab shell, Clock abstraction, and Drift-ready schema/migration skeleton.

No FR is completed solely in this phase; it supplies the shared foundations for
all requirements below.

## Phase 2 — Core UI (mock repositories behind real contracts)

- [x] FR-ON-1 — splash UI and database-initialisation loading state
- [x] FR-ON-2 — three-slide onboarding UI, indicators, Skip, and Get Started
- [x] FR-ON-3 — notification-permission rationale and non-blocking UI flow
- [x] FR-ON-4 — optional display-name UI
- [x] FR-HM-1 — dashboard header
- [x] FR-HM-2 — daily-progress card and animated ring UI
- [x] FR-HM-3 — chronological today's-schedule card/list UI and complete control
- [x] FR-HM-4 — upcoming-activities UI
- [x] FR-HM-5 — quick-action UI
- [x] FR-HM-6 — Home empty state
- [x] FR-SC-1 — date-selector, timeline and schedule-list UI
- [x] FR-SC-2 — category-filter chip UI
- [x] FR-SC-3 — add-schedule entry point
- [x] FR-SC-4 — schedule-card, occurrence-actions and edit/delete entry UI
- [x] FR-CR-1 — create/edit form and inline-validation presentation
- [x] FR-CR-2 — live-preview presentation
- [x] FR-CR-5 — overlap-warning presentation
- [x] FR-CR-6 — duplicate-warning presentation
- [x] FR-CR-8 — dirty-form discard-confirmation presentation
- [x] FR-SD-1 — schedule-detail presentation
- [x] FR-SD-2 — statistics/history presentation
- [x] FR-SD-3 — upcoming-occurrences presentation
- [x] FR-SD-4 — pause action presentation
- [x] FR-SD-5 — resume action presentation
- [x] FR-SD-6 — end action presentation
- [x] FR-SD-7 — delete/confirmation presentation
- [x] FR-MO-1 — Daily/Weekly/Monthly segmented-control UI
- [x] FR-MO-2 — daily-monitoring presentation
- [x] FR-MO-3 — weekly-monitoring chart presentation
- [x] FR-MO-4 — monthly-monitoring presentation
- [x] FR-MO-5 — accessible completion-calendar presentation and legend
- [x] FR-MO-6 — day-detail navigation UI
- [x] FR-RP-1 — report date-range UI
- [x] FR-RP-2 — overview-card presentation
- [x] FR-RP-3 — average-metric presentation
- [x] FR-RP-4 — consistency/streak presentation
- [x] FR-RP-5 — productive-day presentation
- [x] FR-RP-6 — category-chart presentation
- [x] FR-RP-7 — missed-task-analysis presentation
- [x] FR-RP-8 — metric-explanation sheet UI
- [x] FR-PR-1 — profile/name/image presentation
- [x] FR-PR-2 — notification-settings presentation
- [x] FR-PR-3 — appearance presentation
- [x] FR-PR-4 — planning-preferences presentation
- [x] FR-PR-5 — data-export presentation
- [x] FR-PR-6 — backup/restore presentation
- [x] FR-PR-7 — clear-data confirmation presentation
- [x] FR-PR-8 — About, Privacy Policy and Terms presentation

Phase 2 delivers the screen inventory with realistic mock data. The behavioural
portions of these requirements are completed in later phases below.

## Phase 3 — Scheduling engine

- [x] FR-CR-1 — enforce form validation
- [x] FR-CR-2 — calculate live end-date/occurrence preview
- [x] FR-CR-3 — transactional occurrence generation
- [x] FR-CR-4 — enforce unique occurrence key
- [x] FR-CR-5 — detect overlapping schedules
- [x] FR-CR-6 — detect exact duplicates
- [x] FR-CR-7 — apply future-only edit scopes without rewriting history
- [x] FR-CR-8 — persist dirty-form confirmation behaviour
- [x] FR-SC-1 — load selected-date timeline/list from stored occurrences
- [x] FR-SC-2 — apply category filtering
- [x] FR-SC-4 — connect occurrence actions and schedule edit/delete actions
- [x] FR-SD-1 — load schedule lifecycle details
- [x] FR-SD-2 — load schedule history statistics
- [x] FR-SD-3 — load upcoming occurrences
- [x] FR-SD-4 — pause schedules and cancel future reminders (UI/repository; notification alarm cancellation in Phase 5)
- [x] FR-SD-5 — resume without paused-date backfill
- [x] FR-SD-6 — end schedules and remove future pending occurrences
- [x] FR-SD-7 — soft-delete templates and optionally delete history

## Phase 4 — Monitoring and status engine

- [x] FR-HM-2 — calculate live daily progress
- [x] FR-HM-3 — persist one-tap completion and refresh dashboard
- [x] FR-HM-4 — calculate next three pending occurrences
- [x] FR-HM-7 — refresh at midnight and app resume
- [x] FR-ST-1 — record completion timestamps
- [x] FR-ST-2 — record deliberate skips and optional reason
- [x] FR-ST-3 — evaluate Pending to Missed after grace period
- [x] FR-ST-4 — permit and flag late completion inside 48 hours
- [x] FR-ST-5 — protect records older than 48 hours
- [x] FR-ST-6 — prohibit future completion/skipping
- [x] FR-ST-7 — five-second undo
- [x] FR-ST-8 — clock-safe status evaluation without historical mutation
- [x] FR-MO-2 — calculate daily metrics
- [x] FR-MO-3 — calculate weekly metrics and seven-day chart data
- [x] FR-MO-4 — calculate monthly metrics, heatmap and trend data
- [x] FR-MO-5 — calculate labelled/icon completion day states
- [x] FR-MO-6 — load tapped-day occurrence details

## Phase 5 — Notifications and persisted preferences

- [x] FR-ON-1 — initialise the production database during splash
- [x] FR-ON-2 — show onboarding only on first launch
- [x] FR-ON-3 — request Android notification permission at onboarding completion
- [x] FR-NT-1 — task reminders before start
- [x] FR-NT-2 — at-start reminders
- [x] FR-NT-3 — overdue notifications
- [x] FR-NT-4 — daily summary scheduling
- [x] FR-NT-5 — schedule-expiry reminder
- [x] FR-NT-6 — notification actions for done and skip
- [x] FR-NT-7 — Android 13+ permission/settings-deep-link flow
- [x] FR-NT-8 — notification channels
- [x] FR-NT-9 — reschedule on app launch, resume, and preference/schedule changes (WorkManager background task deferred until `workmanager` package is resolved)
- [x] FR-NT-10 — seven-day / 400-alarm rolling window
- [x] FR-NT-11 — opt-in precise-reminder setting
- [x] FR-PR-2 — persist notification settings
- [x] FR-PR-3 — persist appearance selection
- [x] FR-PR-4 — persist target, grace period and week-start preferences

## Phase 6 — Analytics, profile, and data management

- [ ] FR-ON-4 — persist and use display name
- [ ] FR-RP-1 — apply date-range filtering
- [ ] FR-RP-2 — compute overview cards from occurrences
- [ ] FR-RP-3 — calculate weekly and monthly averages
- [ ] FR-RP-4 — calculate consistency and streaks
- [ ] FR-RP-5 — calculate qualifying most-productive day
- [ ] FR-RP-6 — calculate category performance
- [ ] FR-RP-7 — calculate missed-task analyses
- [ ] FR-RP-8 — connect formula explanations to stored-data metrics
- [ ] FR-RP-9 — enforce occurrence-only reporting
- [ ] FR-PR-1 — local profile-image selection/storage
- [ ] FR-PR-5 — JSON/CSV export via Android share sheet
- [ ] FR-PR-6 — versioned backup/restore validation
- [ ] FR-PR-7 — cancel notifications and reset data after two-step confirmation
- [ ] FR-PR-8 — package version and in-app policy/support links

## Phase 7 — QA and release verification

- [ ] Regression-verify every P0/P1 requirement above, including database
  migrations, accessibility states, offline operation, lifecycle recovery, and
  all required unit/widget/integration/device tests.
