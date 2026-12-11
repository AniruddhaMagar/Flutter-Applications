# DayFlow Assumptions & Environment Log

## 1. PRD Location
- The single source of truth PRD is located at `daysflow/PRD.md`.

## 2. Offline Package Resolution (Environment Constraint)
- `flutter doctor` reported a TLS handshake error against `https://pub.dev/` (`HTTP_PROXY=http://127.0.0.1:63384`, `NO_PROXY` unset).
- `flutter_riverpod`, `go_router`, `shared_preferences`, `flutter_local_notifications`, `timezone`, `intl`, `path`, `path_provider`, `package_info_plus`, and `flutter_lints` were resolved offline from the local Pub cache.
- `drift`, `drift_dev`, `sqlite3_flutter_libs`, `fl_chart`, and `workmanager` are not in the local Pub cache and cannot be downloaded until `pub.dev` TLS access is restored.
- **Phase 1 & 2 Mitigation:**
  - `lib/data/database/app_database.dart` defines the full Drift-ready schema, table descriptors, migration version contract (`schemaVersion = 1`), and DAO/store interfaces backed by an in-memory store for Phase 1 & 2.
  - `lib/presentation/widgets/charts/` implements the weekly bar chart, monthly trend line, and category performance chart using `CustomPainter` behind clean widget interfaces, ready to swap to `fl_chart` once `pub.dev` is reachable.

## 3. Bundled Inter Font Assets
- No `.ttf` Inter font files are present in the offline environment yet.
- `AppTypography` centralizes `fontFamily: 'Inter'` with `fontFamilyFallback: const ['Roboto', 'sans-serif']` so adding `assets/fonts/Inter-*.ttf` and declaring them in `pubspec.yaml` requires no screen or theme refactoring.

## 4. Safe PRD Defaults Applied in UI
- Week start defaults to Monday (`WeekStartDay.monday`), configurable to Sunday (FR-PR-4).
- Daily completion target defaults to 80% (FR-PR-4).
- Grace period defaults to 0 minutes (FR-PR-4, PRD Section 7).
- Default reminder offset is 10 minutes before start; daily summary default is 08:00 (FR-CR, FR-NT-4).
