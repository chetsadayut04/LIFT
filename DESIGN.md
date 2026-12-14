# LIFT Design Direction (`DESIGN.md`)

- **Product:** LIFT (`weightlifting_tracker`) — bilingual (Thai default / English) weightlifting & strength progression tracker.
- **Visual Language:** Pro Athletic Precision & Matte Obsidian (high-contrast gym-ergonomic OLED dark telemetry).
- **Dial:** `ENERGY 2 / RHYTHM 2 / MOTION 1`
  - **ENERGY 2:** Crisp Athletic Volt (`#CCFF00`) focal points against true OLED black (`#000000`) and matte graphite surfaces.
  - **RHYTHM 2:** Structured telemetry cards and lists with deliberate hierarchy (hero metric / live session card -> supporting breakdowns), never uniform filler grids.
  - **MOTION 1:** Calm, purposeful state transitions (tab indicator, real progress bar updates) with zero endless decorative loops and full respect for `MediaQuery.disableAnimationsOf(context)`.

---

## Color System (`lib/core/theme/app_colors.dart`)

- **Core Surfaces (Matte Obsidian):**
  - `bg`: `#000000` (True OLED Black canvas)
  - `surface`: `#111318` (Graphite Telemetry card surface)
  - `surfaceElevated`: `#181B22` (Elevated sheets, dialogs, pickers)
  - `inputBg`: `#090B0F` (Text inputs)
  - `border`: `#1F242D` (Consistent `1.0px` structural border)
- **Accents & Status (max 3 core/status + 1 primary accent):**
  - `primary`: `#CCFF00` (Athletic Volt — primary CTAs, active nav, PR highlights; `onPrimary`: `#000000`)
  - `secondary`: `#38BDF8` (Athletic Steel Blue — secondary telemetry indicators; `onSecondary`: `#000000`)
  - `tertiary`: `#FF6B78` (Apex Coral — PR badges; `onTertiary`: `#000000`, WCAG AA 7.63:1)
  - `error`: `#FF5C5C` (Precision Red — destructive actions & error banners; `onError`: `#000000`, WCAG AA 6.94:1; `errorSurface`: `#2C1010`)
  - `warning`: `#F59E0B` (Industrial Amber — streaks & warm-up markers)
- **Text Hierarchy (all >= 4.5:1 WCAG AA on `bg`, `surface`, and `surfaceElevated`):**
  - `textPrimary`: `#F8FAFC`
  - `textSecondary`: `#CBD5E1`
  - `textMuted`: `#94A3B8` (7.25:1 on `surface`, 6.72:1 on `surfaceElevated`)

---

## Typography (3 Intentional Families)

1. **`Barlow Condensed`** — Display headlines, screen titles, brand mark (`LIFT`), and large numeric callouts.
2. **`Sarabun`** — Primary Thai/English UI body copy, form labels, buttons, and descriptions.
3. **`JetBrains Mono`** — Tabular telemetry numbers, timers, weights, reps, and set counters.

---

## Elevation, Motion & Accessibility

- **Elevation:** Tonal stepping (`bg` -> `surface` -> `surfaceElevated`) + `1.0px` `AppColors.border`. No dark drop shadows on `#000000` and no decorative `BackdropFilter` blur on opaque surfaces.
- **Tap Targets:** Minimum `44x44px` on all interactive buttons, chips, and icon controls.
- **Semantics & Keyboard:** Every icon-only control carries a `tooltip` or `Semantics(label: ..., button: true)`, and interactive containers use `InkWell` over `Material`.
- **UI States:** Every data-driven screen provides explicit loading (with context label), empty (with next-step CTA), and error (with retry action) states.
