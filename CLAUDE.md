# CLAUDE.md

Guidance for Claude when working in this repository.

## Project

**LIFT** (`weightlifting_tracker`) — a Flutter app for logging and tracking weightlifting workouts, routines, progress stats, and AI coaching. Bilingual Thai/English UI (Thai default via `translation_provider.dart`). 5-tab bottom nav (`หน้าหลัก` / `ตาราง` / `สถิติ` / `โค้ช` / `ฉัน` — Home / Routines / Stats / Coach / Profile). True OLED dark theme with Athletic Volt lime-green accent (`#CCFF00`).

## Stack

- Flutter / Dart, SDK `^3.9.2`
- State management: `flutter_riverpod` (StateNotifier-per-feature pattern)
- Navigation: 5-tab `IndexedStack` driven by `activeTabProvider` in `app.dart` (no `go_router`)
- Local persistence: `sqflite` (mobile) / `sqflite_common_ffi` (desktop) / `sqflite_common_ffi_web` (web) via `db_factory.dart` (schema v10)
- Cloud & AI: `supabase_flutter` (Auth, client Realtime subscription via `cacheInitProvider`, `supabase/schema.sql`, `supabase/functions/ai-coach`)
- Charts: `fl_chart`
- Fonts: `google_fonts` (Space Grotesk for display, Inter for body, Barlow Condensed for nav labels)
- Prefs: `shared_preferences` (weight unit `kg`/`lbs`, language `th`/`en`)
- Other UI/device packages: `flutter_markdown`, `flutter_local_notifications`, `live_activities`, `qr_flutter`, `mobile_scanner`, `image_picker` / `image_picker_for_web`
- Hosting: Firebase Hosting (`firebase.json` → `build/web`, with COOP/COEP headers for web SQLite)
- Lints: `flutter_lints` (see `analysis_options.yaml`)

## Architecture

Feature-first layout under `lib/`, plus Supabase backend in `supabase/`:

```
lib/
  main.dart          entry point (Supabase init, DB factory, prefs)
  app.dart           MaterialApp, OLED dark theme, auth/cache gate, 5-tab nav shell
  core/
    constants/       preset exercises
    database/        DAOs + sqflite setup (database_helper, db_factory*, *_dao.dart)
    models/          plain Dart data classes (session, workout_set, exercise, routine*, profile, weight_log)
    providers/       cross-feature Riverpod providers (cache, tab, theme, translation, unit)
    services/        background_timer_service
    theme/           app_colors.dart design tokens
    utils/           exercise search & image helpers
  features/
    home/            active/today overview
    workout/         active workout logging (sets, exercises, rest timer) & routines
    history/         past sessions list + detail
    stats/           charts and aggregates
    ai_coach/        AI chat screen + provider
    auth/            login & password reset
    profile/         profile, onboarding metrics, unit/language settings
supabase/
  schema.sql         Postgres schema & RLS migration (routines, ai_chat_messages, custom_exercises)
  functions/ai-coach/ AI Coach Edge Function
```

Each feature folder pairs a `*_provider.dart` (Riverpod StateNotifier + state) with a `*_screen.dart` (UI that reads/writes the provider). Follow this pairing when adding a feature — don't put business logic directly in widgets.

Data flows: Supabase (`cacheInitProvider` pulls + listens to Realtime `public` changes) ↔ local SQLite DAOs (`core/database/*_dao.dart`) → provider → screen. DAOs are the only layer that touches `sqflite` directly.

## Conventions

- UI supports Thai (default) and English via `core/providers/translation_provider.dart`; add/reuse translation keys or keep Thai tone consistent when adding user-facing strings.
- OLED dark theme tokens live in `core/theme/app_colors.dart` and `app.dart` (`_theme()`) — reuse `AppColors` and `Theme.of(context).colorScheme` / `textTheme` in screens rather than hardcoding new colors.
- New local tables/columns go through `database_helper.dart` migrations (and keep `supabase/schema.sql` aligned when synced), not ad hoc SQL in providers.

## Commands

- Run: `flutter run`
- Analyze: `flutter analyze`
- Format: `dart format .`
- Tests: `flutter test`
- Web build (for Firebase Hosting): `flutter build web`
- Deploy: `firebase deploy --only hosting`

## Working Guidelines

- **Think before coding**: state assumptions, flag ambiguity, ask if unsure rather than guessing at intent.
- **Simplicity first**: smallest change that solves the problem; no speculative abstractions, config options, or error handling for cases that can't occur.
- **Surgical changes**: touch only what the task requires; match existing style; don't refactor or "clean up" unrelated code — mention dead code instead of removing it, unless it's dead code your own change just created.
- **Verify before done**: for logic changes, run `flutter analyze` and relevant tests (or add a test that reproduces a bug before fixing it) rather than declaring it fixed on inspection alone.
