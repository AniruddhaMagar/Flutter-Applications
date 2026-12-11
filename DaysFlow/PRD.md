DayFlow: Product Requirements Document
Plan Your Day. Track Your Progress. Build Consistency.
Version: 1.0 | Platform: Android (Flutter / Dart) | Category: Productivity | Release target: Google Play Store | AI features: None (all logic is deterministic)
1. Document Control
Item
Detail
Product
DayFlow
Document type
Product Requirements Document
Status
Draft for approval
Audience
Product, Design, Engineering, QA, Release
Related deliverables
UI/UX specification, technical architecture, test plan
Decisions made in this PRD. The source brief left several rules open (missed-task timing, streak handling, paused schedules, targets). Where it did, this document makes an explicit decision, marked [Decision], so engineering can build without guessing. Product owners may change them, but each should be confirmed before Phase 3.
2. Executive Summary
DayFlow is an offline-first Android app for building daily routines and measuring whether the user actually follows them. A user creates a schedule, chooses how many days to follow it (7 to 90 or custom), receives reminders, marks tasks as completed or skipped, and reviews daily, weekly and monthly performance.
It differs from a to-do list in three ways: schedules run for a defined duration, every task occurrence is recorded separately so history is never lost, and monitoring and reports are first-class features built from stored records, not estimates.
3. Problem Statement
People make routines (study, exercise, work blocks) but have no reliable way to see whether they follow them. Generic to-do apps treat tasks as one-off items, cannot say "follow this routine for 30 days," and offer weak history. Users end up unable to answer: Was I consistent this month? Which days do I fail? Which category do I neglect?
4. Goals, Non-Goals and Success Metrics
4.1 Goals
1.  Let users create time-based, recurring schedules with a fixed duration in a few steps.
2.  Generate and track one record per task per day.
3.  Distinguish completed, pending, skipped and missed states accurately.
4.  Deliver reliable local reminders.
5.  Provide transparent daily, weekly and monthly reports.
6.  Work fully offline and preserve history permanently unless the user clears it.
7.  Ship a polished, accessible product that passes Google Play review.
4.2 Non-Goals (v1.0)
• AI recommendations, predictions or auto-scheduling.
• Cloud sync, accounts, social features, sharing or leaderboards.
• Custom categories (planned for a later release).
• iOS, web or wearable apps.
• Collaborative or shared schedules.
• Calendar integration (Google Calendar import/export).
4.3 Success Metrics
Targets apply to the first 90 days after public release.
Metric
Definition
Target
Activation
New users who create at least one schedule in first session
≥ 60%
Day-7 retention
Users active on day 7 after install
≥ 25%
Day-30 retention
Users active on day 30 after install
≥ 12%
Completion action rate
Occurrences marked completed or skipped by the user, of those that are due
≥ 50%
Crash-free sessions
Per Google Play Console / Android vitals
≥ 99.5%
Cold start time
Mid-range device, to interactive Home
≤ 2 s
Store rating
Average Play Store rating
≥ 4.3
Reminder reliability
Test-matrix reminders firing within 60 s of target
≥ 95%
Metrics are measured with Play Console data and opt-in, privacy-respecting measurement only. v1.0 contains no third-party analytics SDK [Decision]; the privacy policy and Data Safety form must say so.
5. Target Users and Personas
Persona
Profile
Needs
Student (Aarav, 19)
Follows a fixed daily study and revision routine for exams
30 to 90 day routines, streaks, missed-task visibility
Working professional (Meera, 31)
Wants gym, reading and deep-work blocks around a job
Weekday-only recurrence, reminders, weekly report
Habit builder (Rohan, 26)
Starting a 21-day wake-up or fitness routine
Duration-based plans, completion calendar, consistency rate
Primary user need: "Show me honestly whether I followed my plan."
6. Scope
6.1 In Scope for v1.0 (MVP = release)
Splash and onboarding; Home dashboard; Schedule (calendar, list, create, edit, details, pause/resume/end/delete); Monitoring (daily, weekly, monthly, completion calendar); Reports; Profile and settings; local notifications; light and dark themes; local export, backup and restore; offline operation.
6.2 Future Releases (Backlog)
Custom categories; home-screen widget; optional cloud sync and accounts; schedule templates; configurable week start; localization; calendar integration; in-progress timers.
7. Core Concepts and Glossary
Term
Meaning
Schedule (template)
The plan: title, time window, category, recurrence, duration, reminder settings
Occurrence
A single dated instance of a schedule (e.g., "Exercise on 12 Mar"). Status lives here
Eligible occurrence
An occurrence that counts toward statistics (see 10.2)
Completion target
The daily percentage a day must reach to count as a "successful day" (default 80%)
Grace period
Time after an occurrence's end time before it becomes Missed (default 0 minutes; configurable)
Key architectural rule: schedule templates and occurrences are stored separately, so changing a task's status never alters the plan and editing a plan never rewrites history.
8. Functional Requirements
Priority: P0 = required for release, P1 = should ship in v1.0, P2 = optional.
8.1 Onboarding and Launch (FR-ON)
ID
Requirement
Pri
FR-ON-1
Splash screen shows logo, name and tagline while the database initialises; maximum 2 s unless migration is running
P0
FR-ON-2
Three onboarding slides (Plan Your Day, Stay Consistent, Track Your Progress) with page indicators, Skip and Get Started; shown only on first launch
P0
FR-ON-3
Notification permission is requested at the end of onboarding with a clear rationale. Denial must not block app use
P0
FR-ON-4
Optional prompt for display name; default "there" when empty
P1
Acceptance: A first-time user reaches an empty Home screen in under 30 seconds with no mandatory account or sign-in.
8.2 Home Dashboard (FR-HM)
ID
Requirement
Pri
FR-HM-1
Header: time-based greeting, display name, current date, profile shortcut
P0
FR-HM-2
Daily Progress card: percentage, completed, remaining and total counts, animated circular indicator
P0
FR-HM-3
Today's Schedule list in chronological order showing title, start and end time, category, status and a one-tap complete action
P0
FR-HM-4
Upcoming Activities: next 3 pending occurrences today
P0
FR-HM-5
Quick Actions: Add Task, View Full Schedule, View Monitoring
P0
FR-HM-6
Empty state: "Your day is waiting to be planned." with a Create Your First Schedule button
P0
FR-HM-7
Home refreshes automatically at midnight and on app resume
P0
Acceptance: Marking a task complete updates the list, progress card and counts within 300 ms, with no page reload.
8.3 Schedule Management (FR-SC)
ID
Requirement
Pri
FR-SC-1
Calendar date selector with a daily timeline and schedule list for the selected date
P0
FR-SC-2
Category filter chips (Personal, Study, Work, Health & Fitness, Household, Other)
P0
FR-SC-3
Floating Add button opens Create Schedule
P0
FR-SC-4
Each card shows title, time range, category and status; tap opens occurrence actions; long-press or menu offers edit and delete
P0
8.4 Create and Edit Schedule (FR-CR)
Fields
Field
Rules
Task Title
Required, 1 to 60 characters, trimmed
Description
Optional, up to 300 characters
Category
Required, default Personal
Start Time / End Time
Required; end must be after start; overnight windows are not supported in v1.0 [Decision] (a task cannot cross midnight; users split it)
Schedule Start Date
Required; default today; may not be earlier than today on creation
Duration
7, 14, 21, 30, 60, 90 days or Custom (1 to 365 days); end date is computed and displayed
Repeat
Every day, Selected weekdays (multi-select), Weekends, Custom pattern (every N days, N = 2 to 30)
Reminder
Off, at start, or 5, 10, 15, 30, 60 minutes before; default 10 minutes
Notes
Optional, up to 500 characters
ID
Requirement
Pri
FR-CR-1
Form validates inline, with messages under each field
P0
FR-CR-2
A live preview shows computed end date and the number of occurrences that will be generated
P0
FR-CR-3
Saving generates all occurrences for the duration and recurrence in a single database transaction
P0
FR-CR-4
Duplicate occurrences are prevented by a unique key on (schedule, date)
P0
FR-CR-5
Warn (not block) when the new task overlaps another on the same day
P1
FR-CR-6
Warn on exact duplicate title, time and recurrence
P1
FR-CR-7
Edit scope for an existing schedule: This and future occurrences or All future occurrences from today. Past occurrences are never changed [Decision]
P0
FR-CR-8
Discard-changes confirmation when leaving a dirty form
P1
8.5 Schedule Details (FR-SD)
ID
Requirement
Pri
FR-SD-1
Shows name, description, start date, end date, duration, state (Active, Paused, Ended)
P0
FR-SD-2
Shows completion statistics (completed, skipped, missed, pending, rate) and daily history list
P0
FR-SD-3
Shows upcoming occurrences
P0
FR-SD-4
Pause: future pending occurrences are removed from active views and their reminders cancelled; history is retained
P0
FR-SD-5
Resume: generates occurrences from the resume date to the original end date; dates missed while paused are not back-filled [Decision]
P0
FR-SD-6
End: stops the schedule today; future occurrences are deleted; history is kept
P0
FR-SD-7
Delete: requires confirmation offering Delete schedule, keep history (default) or Delete schedule and history. The second option requires a second confirmation
P0
8.6 Task Status and Monitoring Actions (FR-ST)
States: Pending, Completed, Skipped, Missed, and In Progress (P2).
ID
Requirement
Pri
FR-ST-1
One tap marks an occurrence Completed and records completedAt
P0
FR-ST-2
Skip is a deliberate action with an optional reason note
P0
FR-ST-3
An occurrence becomes Missed automatically when end time + grace period passes while it is still Pending
P0
FR-ST-4
Late completion: a Missed occurrence can be marked Completed within 48 hours of its end time. It keeps its original due date, stores the actual completedAt, and is flagged "Completed late" [Decision]
P0
FR-ST-5
Occurrences older than 48 hours are locked. Edits require an explicit "Edit past record" action with confirmation
P1
FR-ST-6
Future occurrences cannot be completed or skipped [Decision]
P0
FR-ST-7
Undo for a status change is available for 5 seconds via snackbar
P1
FR-ST-8
Status is derived from stored timestamps compared with the device clock at evaluation time; changing the device date must never rewrite stored history (see 10.5)
P0
8.7 Monitoring (FR-MO)
ID
Requirement
Pri
FR-MO-1
Segmented control: Daily, Weekly, Monthly
P0
FR-MO-2
Daily: date picker, total, completed, pending, skipped, missed, completion %
P0
FR-MO-3
Weekly: seven-day bar chart, per-day %, totals, weekly completion %
P0
FR-MO-4
Monthly: completion %, active days, completed and missed counts, calendar heatmap, daily trend line
P0
FR-MO-5
Completion calendar day states: High (≥ target) Green, Partial Lavender, Low or missed Red, None/Future Grey. Each cell also carries a text or icon indicator, and a legend is shown
P0
FR-MO-6
Tapping a day opens that day's occurrence list
P0
8.8 Reports and Analytics (FR-RP)
ID
Requirement
Pri
FR-RP-1
Date-range filter: Last 7 days, Last 30 days, This month, All time, Custom
P0
FR-RP-2
Overview cards: completion rate, total completed, total missed, total skipped
P0
FR-RP-3
Weekly average and monthly average
P0
FR-RP-4
Consistency rate, current streak and longest streak
P0
FR-RP-5
Most Productive Day of week (highest average completion; shown only with ≥ 14 eligible days of data)
P1
FR-RP-6
Category performance chart
P0
FR-RP-7
Missed task analysis: most-missed tasks, missed by weekday
P0
FR-RP-8
Every metric has an info icon opening its formula explanation
P0
FR-RP-9
Reports are computed from stored occurrences only. No composite or hidden "productivity score"
P0
8.9 Notifications (FR-NT)
ID
Requirement
Pri
FR-NT-1
Task reminder before start (per schedule setting)
P0
FR-NT-2
Optional at-start reminder
P1
FR-NT-3
Optional overdue notification after end time
P1
FR-NT-4
Daily summary at a user-selected time (default 8:00 AM)
P1
FR-NT-5
Schedule expiry reminder one day before end date
P1
FR-NT-6
Notification actions: Mark done and Skip directly from the notification
P1
FR-NT-7
Android 13+ POST_NOTIFICATIONS permission flow; denial handled gracefully with a settings deep link
P0
FR-NT-8
Separate notification channels: Task Reminders, Overdue Alerts, Daily Summary
P0
FR-NT-9
Reminders are rescheduled after device reboot, timezone change, system time change, app update and app restart
P0
FR-NT-10
Only a rolling window of the next 7 days (cap 400 pending alarms) is scheduled at once and topped up on app launch and a daily background task, to stay within Android limits [Decision]
P0
FR-NT-11
Exact alarms: use inexact scheduling by default; request exact-alarm permission only if the user enables "Precise reminders" in settings. The UI states that timing may vary on battery-restricted devices
P0
8.10 Profile and Settings (FR-PR)
ID
Requirement
Pri
FR-PR-1
Edit name and profile image (picked from gallery, stored locally)
P0
FR-PR-2
Notification settings: master switch, sound, vibration, default reminder time, daily summary time, precise reminders
P0
FR-PR-3
Appearance: Light, Dark, System Default
P0
FR-PR-4
Planning preferences: daily completion target (50 to 100%, default 80%), grace period (0, 5, 10, 15, 30 min), week start day (Monday or Sunday)
P0
FR-PR-5
Export data as JSON and CSV through the Android share sheet
P0
FR-PR-6
Backup to a user-chosen file and restore with validation and version check
P0
FR-PR-7
Clear all data: two-step confirmation, cancels all notifications, resets app
P0
FR-PR-8
About: version, Privacy Policy, Terms, Contact Support
P0
9. Key User Flows
Flow A: First schedule. Launch → onboarding → permission prompt → empty Home → Create Your First Schedule → fill form (title, time, repeat, duration) → preview shows end date and occurrence count → Save → Home shows today's tasks.
Flow B: Daily use. Notification arrives → tap Mark done (or open app) → Home progress updates → at end of day, Monitoring shows the day's result.
Flow C: Missed and late. A task passes its end time → status becomes Missed (red, labelled) → user opens it within 48 hours → Complete → status becomes Completed (late), still counted against its original date.
Flow D: Edit. Schedule Details → Edit → change time → choose scope → Save → future occurrences regenerated, reminders rescheduled, past records untouched.
Flow E: Pause and resume. Pause → future occurrences hidden, reminders cancelled → Resume → occurrences regenerated up to the original end date.
10. Business Rules and Calculations
10.1 Status State Machine
From
To
Trigger
Pending
Completed
User action (today or past)
Pending
Skipped
User action
Pending
Missed
Automatic after end time + grace
Missed
Completed (late)
User action within 48 h
Completed
Pending
Undo (5 s) or edit-past-record
Skipped
Pending
Undo (5 s) or edit-past-record
Skipped and Missed are never interchangeable: Skipped is a user decision, Missed is the absence of one.
10.2 Eligible Occurrences [Decision]
An occurrence is eligible if its date is on or before today, its schedule was active on that date, and it is not in the future. For counting:
Status
In denominator?
In numerator?
Completed (incl. late)
Yes
Yes
Missed
Yes
No
Pending (due, not yet ended)
No until it ends
No
Skipped
No (excluded, so intentional skips do not penalise the user)
No
Future
No
No
Paused-period days
No (no occurrences exist)
No
Skipped counts are always shown separately so skipping cannot be used to hide inactivity. Reports show "Skipped: N" next to the rate.
10.3 Formulas
• Daily completion % = Completed ÷ (Completed + Missed) × 100, for the date. If the denominator is 0, display "No eligible tasks" (not 0%).
• Weekly / Monthly completion % = total Completed ÷ total (Completed + Missed) across the range × 100. This is a pooled rate, not an average of daily percentages.
• Weekly / Monthly average = mean of the daily completion percentages over days with a non-zero denominator.
• Successful day = daily completion % ≥ completion target.
• Consistency rate = successful days ÷ eligible days × 100, where an eligible day has ≥ 1 eligible occurrence.
• Current streak = consecutive eligible days (ending today or yesterday) that were successful. Days with no eligible occurrences or only skipped tasks neither extend nor break the streak. Today does not break the streak until the day ends.
• Longest streak = maximum such run in all history.
• Most Productive Day = weekday with the highest mean daily completion % (minimum 14 eligible days overall).
Daily progress on Home uses a live view: Completed ÷ Total scheduled today (excluding Skipped), so the user sees remaining work rather than only closed-out tasks.
10.4 Schedule Lifecycle
Active → Paused → Active, Active → Ended, and Active/Paused/Ended → Deleted. An Ended schedule is read-only. A schedule auto-moves to Ended after its end date passes.
10.5 Date and Time Integrity
• Occurrence dates are stored as local calendar dates (ISO 8601 yyyy-MM-dd) and times as minutes from local midnight. Timestamps such as completedAt are stored as UTC epoch plus the UTC offset at write time.
• Status evaluation never mutates records for dates earlier than the last verified date. The app stores a lastEvaluatedAt marker. If the device clock moves backwards beyond it, the app ignores the earlier time, shows no status changes, and warns the user.
• Changing timezone shifts reminders (wall-clock times remain the same) but never changes occurrence dates.
• Daylight-saving transitions use wall-clock time; non-existent local times shift forward.
10.6 Edge Cases
Case
Required behaviour
App not opened for several days
On next launch (and in the background job), all due occurrences are evaluated and Missed statuses are applied in one batch
Duration crossing months or years
Occurrences generated by date arithmetic, not by month length
Selected weekday never occurs in a short duration
Validation error: "No tasks would be created"
Edit that shortens duration
Occurrences after the new end date are deleted if Pending; others are kept
Edit that extends duration
Additional occurrences are generated, with no duplicates
Schedule starts later today than the current time
Occurrence is Pending, not Missed
Notification fires for a deleted or completed task
Notification is cancelled when the occurrence changes; stale ones are ignored on tap
Backup from a newer app version
Restore refused with a clear message
11. Data Requirements
Local SQLite database via Drift, versioned with tested migrations.
11.1 Entities
Entity
Fields
UserProfile
id, name, email (optional, unused in v1.0), profileImagePath, createdAt
Category
id, name, icon, color, isCustom
Schedule
id, title, description, categoryId, startDate, endDate, startTime, endTime, recurrenceRule, durationDays, reminderEnabled, reminderMinutes, status (active/paused/ended), pausedAt, createdAt, updatedAt, deletedAt (soft delete)
TaskOccurrence
id, scheduleId, occurrenceDate, scheduledStartTime, scheduledEndTime, status, completedAt, isLate, skipReason, notes, scheduleTitleSnapshot, categorySnapshotId, createdAt, updatedAt
Reminder
id, occurrenceId, notificationId, scheduledAt, type, isEnabled
Settings
key, value (theme, target, grace period, week start, notification prefs, lastEvaluatedAt)
11.2 Integrity Rules
1.  Unique index on TaskOccurrence (scheduleId, occurrenceDate) to prevent duplicates.
2.  Title and category are snapshotted into each occurrence so history and reports survive schedule edits or deletion.
3.  Deleting a schedule soft-deletes the template; occurrences are retained unless the user chose to delete history.
4.  Foreign keys enforced; multi-row writes use transactions.
5.  Indexes on occurrenceDate, status and scheduleId for report queries.
6.  Every schema change ships with a migration and a migration test from every released version.
7.  Database integrity check on startup; on failure, offer restore from the latest auto-backup.
8.  An automatic local backup snapshot is kept weekly (last 3 retained).
12. Non-Functional Requirements
Area
Requirement
Performance
Cold start ≤ 2 s on a mid-range device; screen transitions at 60 fps; report queries < 500 ms for 2 years of data (about 20,000 occurrences)
Offline
100% of features work without internet; the app declares no INTERNET permission in v1.0 unless needed for Play services [Decision]
Reliability
No data loss on process kill; writes are atomic; crash-free sessions ≥ 99.5%
Compatibility
Android 8.0 (API 26) and above; phones and tablets; portrait primary, landscape tolerated
Accessibility
WCAG 2.1 AA contrast; 48 dp minimum touch targets; TalkBack labels on all controls; dynamic text scaling up to 200% without clipping; status never conveyed by colour alone
Security and privacy
Data stays on device; inputs validated and sanitised; backup exports are user-initiated; no sensitive permissions beyond notifications (and exact alarms only on opt-in); optional app-lock is a backlog item
Battery
No persistent foreground service; use WorkManager for the daily top-up and evaluation
Localization
English (India and US) in v1.0; all strings externalised for future locales
Maintainability
Business logic in the domain layer with ≥ 80% unit-test coverage
13. UX and Design Requirements
13.1 Design Principles
Simplicity, modern visual design, clear hierarchy, consistency, and performance. Completing a task requires one clear interaction. Every destructive action is confirmed. Every important action gives visible feedback.
13.2 Colour System
Role
Light
Dark
Background
#F5F6FA
#101426
Surface / cards
#FFFFFF
#1A2138
Elevated surface
#FFFFFF
#232C46
Brand primary
#172554
#A99BFF
Accent / interactive
#8B7CF6
#B5A9FF
Primary text
#172033
#F5F6FA
Secondary text
#667085
#AAB2C5
Border
#E5E7EB
#343D57
Completed
#16A085
adjusted to keep ≥ 4.5:1 contrast
Pending
#F4B860
adjusted to keep ≥ 4.5:1 contrast
Missed
#E76F7A
adjusted to keep ≥ 4.5:1 contrast
Rules: lavender is the interactive accent, not a card fill; green means completed only, amber pending only, red missed only; each status also uses a label and icon (✓ Completed, ◷ Pending, ⤼ Skipped, ✕ Missed).
13.3 Typography and Components
Inter throughout. Headings 26 to 28 px bold; section 20 px semibold; card heading 16 to 18 px semibold; body 14 to 16 px; labels 11 to 12 px medium. Cards use a 16 px radius (20 px for feature cards) and 16 px padding; inputs use a 12 px radius; primary buttons are 48 to 52 px tall in lavender with white text. Icons come from a single family (Material Symbols). Navigation is a five-tab bottom bar: Home, Schedule, Monitoring, Reports, Profile. Animations are subtle (progress fill, completion feedback, sheet and page transitions) and respect the system "reduce motion" setting.
13.4 Screen Inventory
Splash; Onboarding (3); Home; Schedule (calendar and list); Create/Edit Schedule; Schedule Details; Occurrence Detail sheet; Monitoring (daily, weekly, monthly); Completion Calendar; Reports; Metric Explanation sheet; Profile; Notification Settings; Appearance; Planning Preferences; Data Management (export, backup, restore, clear); About; Privacy Policy and Terms (in-app viewer). Each data screen has loading, empty, error and success states.
14. Technical Architecture
Layer
Choice
UI
Flutter, Material 3, Dart
Architecture
Clean Architecture with MVVM in presentation
State
Riverpod
Database
SQLite via Drift (with migrations and tests)
Navigation
GoRouter
Charts
fl_chart
Notifications
flutter_local_notifications with timezone support
Background work
WorkManager (daily top-up and status evaluation)
Preferences
SharedPreferences (simple UI flags only; settings that affect calculations live in the database)
Fonts
Inter via bundled assets (avoids runtime font download so the app stays fully offline)
Layers. Presentation (screens, widgets, notifiers), Domain (entities, repository contracts, use cases such as GenerateOccurrences, EvaluateMissedTasks, CalculateStats, CalculateStreak), Data (Drift tables, DAOs, repository implementations, mappers), Core (theme, shared widgets, constants, errors, date and time utilities).
Scheduling and statistics logic must be pure Dart, independent of Flutter and the UI, with an injected clock so every date rule can be unit tested.
15. Permissions and Privacy
Permission
When
Notes
POST_NOTIFICATIONS (Android 13+)
Onboarding or first reminder
Optional; app works without it
RECEIVE_BOOT_COMPLETED
Always
Reschedule reminders after restart
SCHEDULE_EXACT_ALARM / USE_EXACT_ALARM
Only if "Precise reminders" is enabled
Not requested by default
Photo picker
Profile image
Uses the system picker, no broad storage permission
Privacy policy (hosted publicly and linked in-app) must state that all data is stored locally on the device, explain notifications, state whether any analytics are used (none in v1.0), explain the export/backup behaviour, and describe how any future cloud sync would change this. The Play Data Safety form must match actual behaviour.
16. Quality Assurance and Acceptance
16.1 Test Strategy
• Unit tests: recurrence and occurrence generation, status transitions, all formulas, streaks, grace periods, late completion, date boundaries (month end, leap day, DST), pause and resume.
• Database tests: every migration path, uniqueness, transactions, soft delete, corrupted database recovery.
• Widget tests: all core screens, empty, loading and error states, light and dark, large text.
• Integration tests: Flows A to E from Section 9.
• Device tests: physical devices across Android 8 to current, small, normal and large screens, and at least four OEM skins with aggressive battery management.
• Notification matrix: permission denied, reboot, timezone change, manual clock change, battery saver, Doze, app force-stopped.
• Accessibility audit: TalkBack, font scaling, contrast, colour-blind simulation.
16.2 Release Acceptance Criteria
1.  All P0 requirements pass; no open Sev-1 or Sev-2 defects.
2.  Statistics match hand-calculated results on the prepared fixtures.
3.  Reminder reliability and performance targets in Sections 4.3 and 12 are met.
4.  App works in airplane mode end to end.
5.  Upgrade from the previous build preserves all data.
17. Release Plan
17.1 Roadmap
Phase
Scope
Exit criteria
1. Foundation
Project setup, architecture, theme, shared widgets, navigation, database skeleton
Navigable shell in both themes
2. Core UI
Splash, onboarding, Home, Schedule, Monitoring, Reports, Profile screens (static or mock data)
Design sign-off
3. Scheduling engine
Create, edit, duration, recurrence, occurrence generation, pause, resume, end, delete
Rules in Sections 8.4, 8.5 and 10 pass unit tests
4. Monitoring engine
Status management, auto-missed evaluation, late completion, daily, weekly and monthly views
Formulas verified
5. Notifications
Scheduling, channels, actions, recovery, preferences
Notification matrix passes
6. Analytics
Reports, charts, heatmap, streaks, metric explanations
Report accuracy verified
7. QA
Unit, widget, integration, database and device testing
Release criteria 1 to 5
8. Production
Polish, performance, accessibility, privacy documents, store assets, signed AAB
Play review submission
17.2 Google Play Checklist
Functional testing complete; multiple screen sizes tested; light and dark themes verified; offline behaviour verified; duration boundaries, date and timezone changes tested; missed and skipped calculations verified; notification behaviour verified; migration and recovery tested; app icon, screenshots and feature graphic prepared; privacy policy published; Data Safety form accurate; app signing configured; production Android App Bundle (.aab) built; internal, closed and (where required for new personal developer accounts) closed-testing requirements completed; target API level set per Google Play's current policy at release time.
17.3 Post-Launch
Monitor Android vitals and reviews weekly for the first month; ship a stabilisation patch within two weeks if needed; plan v1.1 from the backlog (custom categories, widget, templates).
18. Risks and Mitigations
Risk
Impact
Mitigation
OEM battery optimisation blocks reminders
Core promise broken
Rolling alarm window, reboot recovery, in-app "reminders not working?" help screen, test on major OEMs
Date and clock edge cases corrupt history
Loss of trust
Injected clock, lastEvaluatedAt guard, extensive date tests
Misleading statistics
Users distrust reports
Published formulas, no hidden score, skipped counts shown
Data loss on migration
Severe
Migration tests, pre-migration automatic backup, integrity check
Scope creep toward a generic to-do app
Weak differentiation
Duration-based schedules and monitoring remain the product centre
Low retention
Weak growth
Streaks, daily summary, completion calendar, onboarding to first schedule in one session
Play policy changes (target API, testing rules)
Release delay
Verify current policy at Phase 7, not at release day
19. Assumptions, Dependencies and Open Questions
Assumptions: single user per device; the device clock is trusted subject to the guard in 10.5; Android 8.0+ covers the target market; English-only at launch.
Dependencies: Flutter and package stability (Drift, Riverpod, flutter_local_notifications, WorkManager); Google Play account and review timelines.
Open questions for stakeholder confirmation:
1.  Confirm that Skipped tasks are excluded from completion percentages (10.2).
2.  Confirm the 48-hour late-completion window and the default 0-minute grace period.
3.  Confirm default completion target of 80%.
4.  Should overnight tasks (crossing midnight) be added in v1.1?
5.  Is an optional account/sign-in required for the first release, or strictly local only?
6.  Final decision on whether to include any analytics SDK (current position: none).
20. Final Product Statement
DayFlow is a reliable, offline-first scheduling and performance monitoring product, not a basic to-do list. Success is that a user can create a routine, follow it for a chosen number of days, be reminded at the right time, and later see an honest, explainable record of how consistently they followed it.