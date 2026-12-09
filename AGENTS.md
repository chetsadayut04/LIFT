# AGENTS.md

Project rules and quick reference for AI coding agents working in **LIFT** (`weightlifting_tracker`).

## Project Overview
- **App:** Flutter weightlifting tracker (workouts, routines, progress stats, AI coach).
- **Target Platforms:** Mobile first (Android/iOS); Firebase Hosting (`build/web`, site `lift-9ecb1`) is configured for web builds.
- **UI & Theme:** True OLED dark theme with Athletic Volt accent (`#CCFF00`). Bilingual Thai (default) / English via `lib/core/providers/translation_provider.dart`.
- **Navigation:** 5-tab `IndexedStack` driven by `activeTabProvider` in `lib/app.dart` (no `go_router`).

## Tech Stack
- **Framework:** Flutter / Dart (`^3.9.2`), `flutter_riverpod` (`StateNotifier`-per-feature)
- **Local DB:** `sqflite` (mobile), `sqflite_common_ffi` (desktop), `sqflite_common_ffi_web` (web) via `lib/core/database/db_factory.dart` (schema v10)
- **Cloud & AI:** `supabase_flutter` (Auth, Realtime sync via `cacheInitProvider`, `supabase/schema.sql`, `supabase/functions/ai-coach`)
- **UI / Device:** `fl_chart`, `google_fonts` (Space Grotesk / Inter / Barlow Condensed), `shared_preferences`, `flutter_markdown`, `flutter_local_notifications`, `live_activities`, `qr_flutter`, `mobile_scanner`, `image_picker`

## Architecture & Folder Map
- `lib/main.dart`, `lib/app.dart` — app bootstrap, OLED dark theme, auth/cache gate, 5-tab shell
- `lib/core/database/` — `database_helper.dart`, `db_factory*.dart`, and `*_dao.dart`
- `lib/core/models/` — plain Dart data classes
- `lib/core/providers/` — shared Riverpod providers (`cache`, `tab`, `theme`, `translation`, `unit`)
- `lib/core/` (`constants`, `services`, `theme`, `utils`, `widgets`) — presets, background timer, `app_colors.dart`, shared helpers/widgets
- `lib/features/` — `home`, `workout`, `history`, `stats`, `ai_coach`, `auth`, `profile`
- `supabase/` — `schema.sql` and `functions/ai-coach/`
- `test/` — unit and cache-sync test suite

## Key Conventions (Do Not Violate)
1. **Feature pairing:** Keep business logic in `*_provider.dart` (`StateNotifier`) and UI in `*_screen.dart`; do not put business logic or SQL directly in widgets.
2. **Database boundary:** Only `lib/core/database/*_dao.dart` may call `sqflite` directly. Schema changes must go through `database_helper.dart` migrations (and stay aligned with `supabase/schema.sql` if synced).
3. **Theme tokens:** Reuse `AppColors` (`lib/core/theme/app_colors.dart`) and `Theme.of(context)` instead of hardcoding new colors.
4. **Localization:** Add or reuse keys in `translation_provider.dart` and keep Thai copy natural and consistent.
5. **Simplicity & surgical diffs:** Make the smallest change needed; do not refactor unrelated code or add speculative abstractions.

## Verification Commands
- Analyze: `flutter analyze`
- Test: `flutter test`
- Format: `dart format .`
- Run: `flutter run`
- Web build / deploy: `flutter build web` → `firebase deploy --only hosting`

Always run `flutter analyze` and relevant `flutter test` targets after code changes before declaring a task done.
