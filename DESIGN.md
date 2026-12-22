# LIFT Design Direction (`DESIGN.md`)

- **Product:** LIFT (`weightlifting_tracker`) — bilingual (Thai default / English) weightlifting & strength progression tracker built for serious gym lifters logging one-handed between heavy sets.
- **Visual World:** **Iron & Chalk Ledger** — inspired by IPF/Eleiko calibrated competition scoreboards and physical strength training logbooks. High-contrast daylight-legible warm chalk paper, cast-iron ink, crisp `1px` ledger rules, and competition plate accents.
- **Mode:** `Operate` (fast scanability, 1-tap gym ergonomics, zero decorative clutter).
- **Dial:** `ENERGY 2 / RHYTHM 2 / MOTION 1`
  - **ENERGY 2:** Decisive Competition Plate Red (`#C81E1E`) primary actions and Calibrated Blue (`#1D4ED8`) PR markers against Magnesium Chalk (`#F2F3F5`) and Crisp Ledger White (`#FFFFFF`).
  - **RHYTHM 2:** Deliberate hierarchy with `1px` ledger dividers (hero live workout / today's session -> structured sets & numbers), never nested card boxes or uniform filler grids.
  - **MOTION 1:** Crisp, purposeful state transitions (active tab indicator, set logged confirmation, timer progress) with zero decorative loops and full respect for `MediaQuery.disableAnimationsOf(context)`.

---

## Color System (`lib/core/theme/app_colors.dart`)

- **Core Surfaces (Magnesium Chalk & Ledger Paper):**
  - `bg`: `#F2F3F5` (Cool Magnesium Chalk canvas — gym chalk & concrete, zero harsh glare or beige tint)
  - `surface`: `#FFFFFF` (Crisp Ledger card & table surface)
  - `surfaceElevated`: `#E8EAEE` (Tonal Steel Chalk for dialogs, bottom sheets, chips)
  - `inputBg`: `#F7F8FA` (Recessed input field)
  - `border`: `#CFD4DC` (`1.0px` structural ledger hairline)
  - `borderSubtle`: `#E2E5EB` (Row divider inside set tables)
- **Accents & Status (Competition Plate Palette, all >= 4.5:1 WCAG AA):**
  - `primary`: `#C81E1E` (Competition Plate Red — primary CTAs, active nav, live timer; `onPrimary`: `#FFFFFF`, 5.9:1)
  - `secondary`: `#1D4ED8` (Calibrated Plate Blue — PR highlights, progression badges, secondary telemetry; `onSecondary`: `#FFFFFF`, 6.7:1)
  - `tertiary`: `#0F766E` (Competition Teal — completion / streak accents; `onTertiary`: `#FFFFFF`, 5.4:1)
  - `warning`: `#B45309` (Chalk Ochre — warm-up sets & countdown alerts, 5.0:1 on white)
  - `error`: `#B91C1C` (Destructive actions & inline validation; `onError`: `#FFFFFF`, `errorSurface`: `#FEE2E2`)
- **Text Hierarchy (Cast Iron Ink, all >= 5.5:1 WCAG AA across `bg`, `surface`, and `surfaceElevated`):**
  - `textPrimary`: `#111315` (Cast Iron Ink)
  - `textSecondary`: `#3F444C` (Graphite Pencil)
  - `textMuted`: `#5C6370` (Chalk Slate)

---

## Typography (3 Intentional Families)

1. **`Barlow Condensed`** — Display headlines, screen titles, brand mark (`LIFT`), and oversized numeric callouts.
2. **`Sarabun`** — Primary Thai/English UI body copy, form labels, buttons, and descriptions.
3. **`JetBrains Mono`** — Tabular telemetry numbers, rest timers, weights, reps, and set counters.

---

## Navigation & Core Gym Loop Architecture (Target)

- **4-Tab Shell + Top-Right Profile Avatar:**
  1. `Today` — Single focal CTA (Start / Resume Workout) + Streak & quick routine launch.
  2. `Routines` — 1-tap start templates + QR share/import.
  3. `Progress` — Unified History logbook + PR/1RM/Volume charts.
  4. `Coach` — LIFT AI Coach with compact PR & routine context.
  - `Profile / Body Metrics / Settings` opens from the top-right avatar on `Today`.
- **Persistent Live Workout & Rest Timer Mini-Bar:** Anchored above bottom navigation whenever a session or rest timer is active.
- **Sticky Thumb-Zone Set Logger:** Weight/reps steppers (`48x48px`) + full-width `LOG SET` (`56px`) anchored in the bottom thumb zone with inline rest timer.

---

## Elevation, Motion & Accessibility

- **Elevation:** Tonal stepping (`bg` `#F2F3F5` -> `surface` `#FFFFFF` / `surfaceElevated` `#E8EAEE`) + `1.0px` `AppColors.border`. No heavy drop shadows and no decorative blur.
- **Tap Targets:** Minimum `44x44px` on all interactive buttons, chips, and icon controls (`48–56px` on primary gym logging actions).
- **Semantics & Keyboard:** Every icon-only control carries a `tooltip` or `Semantics(label: ..., button: true)`, and interactive containers use `Material` + `InkWell`.
- **UI States:** Every data-driven screen provides explicit loading, empty (with next-step CTA), and error (with bilingual plain-language message + retry) states.
