# UI Catalogue Rebuild — Design Spec

**Date:** 2026-03-21
**Status:** Approved

---

## Problem

The existing UI catalogue is inaccurate and loose. Screen previews do not faithfully represent the intended design language. The current `preview_design_components.dart` describes design through text and code snippets, which fails to communicate visual intent. AI agents and developers cannot build consistent screens from it.

---

## Goal

Replace the entire UI catalogue with a clean, visual design system library. The Flutter preview screens **are** the spec — the visual output is the source of truth, not prose descriptions. A companion rules document captures hard non-negotiables in machine-readable form.

---

## Design Language (unchanged)

These are not up for debate — all decisions below must conform to:

- **Aesthetic:** Vercel-adjacent — calm, flat, content-first, nothing decorative
- **Brand color:** `#8AB8A0` (sage green) — present but not dominant
- **Surfaces:** Flat, zero elevation — borders define edges, not shadows
- **Font:** Pretendard, 9 weights (100–900)
- **Buttons:** `StadiumBorder` (pill shape) only — no `BorderRadius.circular()` on any button, ever
- **Background:** `AppColors.white` (`#F8F9FA`) — never pure `#FFFFFF`
- **Text:** `AppColors.black` (`#2D3436`) — never pure `#000000`
- **Chips:** `RoundedRectangleBorder(radius: 8)` — chips are exempt from the pill rule; they are tags, not actions

---

## What Gets Deleted

Every file under `lib/features/ui_catalog/previews/` is deleted:

- `previews/auth/` — all 7 files
- `previews/feed/` — all 3 files
- `previews/club/` — all 15 files
- `previews/event/` — all 9 files
- `previews/profile/` — all 8 files
- `previews/badges/` — 1 file
- `previews/notifications/` — 1 file
- `previews/overlays/` — all 7 files
- `previews/ai_assistant/` — 1 file
- `previews/home/` — 1 file
- `previews/timetable/` — all 3 files
- `previews/experiments/` — all 3 files

`lib/features/ui_catalog/ui_catalog_screen.dart` is kept but rebuilt.

---

## New Structure

```
UI Catalogue (main index)
└── DESIGN SYSTEM (1 section, 14 entries)
    ├── Design Book          ← entry 1: scrollable overview of all tokens + components
    ├── Colour Palette       ← entry 2
    ├── Typography           ← entry 3
    ├── Spacing              ← entry 4
    ├── Buttons              ← entry 5
    ├── Text Fields          ← entry 6
    ├── Cards                ← entry 7
    ├── List Tiles           ← entry 8
    ├── Chips & Tags         ← entry 9
    ├── Avatars              ← entry 10
    ├── AppBar               ← entry 11
    ├── Bottom CTA Bar       ← entry 12
    ├── Overlays & Toasts    ← entry 13
    └── States               ← entry 14
```

14 entries → 14 new preview files. No other sections in the catalogue.

---

## Catalogue Index (`ui_catalog_screen.dart`)

Rebuilt to show a single `DESIGN SYSTEM` section. Same visual chrome as before (monochrome Geist-style index, section header with count badge `14`, items in a bordered card, chevron right per item). No other sections.

---

## Component Screen Layout (applied to every entry except Design Book)

Each component opens a dedicated full-screen `Scaffold`:

1. **AppBar** — component name, back button, no subtitle
2. **Scrollable body** — `ListView` with `padding: const EdgeInsets.all(16)`
3. **Sub-section headers** — uppercase label (`labelLarge`, `letterSpacing: 1.0`) followed by hard rules as bullets. Rules shown here are for the **spec document only** — the rendered preview screen shows ≤ 4 bullet rules per sub-section to keep the screen readable.
4. **Visual specimen rows** — components rendered at actual size in a `Wrap` with `spacing: 12` and `runSpacing: 12`, showing every state:
   - Default
   - Active / Pressed (shown with a visual indicator — a label underneath, e.g. "pressed")
   - Loading (spinner inline or replacing label)
   - Disabled (greyed, `onPressed: null`)
   - Destructive variant (where applicable)
5. **Dual-surface display** — for each sub-section, two stacked full-width rows:
   - Row 1: `AppColors.white` background strip — specimen(s) rendered on light
   - Row 2: `AppColors.black` background strip — same specimen(s) rendered on dark
   - Each strip has a small label (`bodySmall`, `greyDark`): "Light" / "Dark"
   - **Exception:** Full-width components (Bottom CTA Bar, AppBar) skip the dark strip — they are light-only by design

No screenshots. No code blocks. No prose explanations. The rendered widget IS the spec.

---

## Component Coverage

### 1. Design Book
A single long-scroll screen showing every design token and every component in its **default state only**. This is the at-a-glance quick reference. It does not replace the focused individual screens — it is an overview.

Sections (scrolled, not tabbed):
- All colour swatches (compact row)
- Typography scale (all tokens, one line each)
- Spacing scale (compact blocks)
- One default-state example of each: Button (primary), Text Field, Card, List Tile, Chip, Avatar, Toast

No dark strip on this screen — it is a light-only overview. All examples appear on `AppColors.white` background only.

---

### 2. Colour Palette

Sub-sections:
- **Brand** — `brand`, `brandDark`, `brandLight`
- **Semantic** — `danger`, `info`, `success`, `warning`, `award`
- **Neutral** — `white`, `black`, `grey`, `greyDark`

Each swatch: a `Container` 60px tall, full width, with the hex value and token name overlaid at the bottom in contrasting text.

Hard rules on screen (≤ 4):
- Never use raw `#FFFFFF` or `#000000`
- Never use `Colors.*` named colors
- Brand is used sparingly — active indicators, primary CTAs, accents only
- Blue (`info`) and green (`brand`) must never appear directly adjacent

---

### 3. Typography

Each row: a small monospace label of the token name left-aligned, then the sample text rendered at that exact style.

Sample text: "The quick brown fox" for body/label tokens. "Heading Title" for headline/title tokens.

All 12 tokens shown: `headlineLarge`, `headlineMedium`, `headlineSmall`, `titleLarge`, `titleMedium`, `titleSmall`, `bodyLarge`, `bodyMedium`, `bodySmall`, `labelLarge`, `labelMedium`, `labelSmall`.

Hard rules on screen (≤ 4):
- Always use `theme.textTheme.*` — never hardcode `fontSize`
- Bold = `w700`, semi-bold = `w600`, medium = `w500` — never use `FontWeight.bold`
- Secondary text color = `AppColors.greyDark` — never `Colors.grey`
- `copyWith()` for weight overrides only — do not change size with copyWith

---

### 4. Spacing

Visual blocks showing all 9 standard spacing values. Each block: a filled `Container` of that height (horizontal) or width (vertical) in `brandLight` color, with the value and usage label beside it.

All 9 values:

| Value | Usage |
|---|---|
| 4 | Inline gaps (text → icon in same row) |
| 8 | Inline gaps, small padding |
| 10–12 | Within a card row (icon → text) |
| 12 | Between stacked cards / sections |
| 16 | Page horizontal padding · Card inner padding · Form field vertical gap · Scroll top padding |
| 20 | Section header top margin |
| 24 | Sub-section spacing |
| 32 | Scroll view bottom padding |
| 52 | Bottom CTA Bar height |

Hard rules on screen (≤ 4):
- 4pt base grid — all values are multiples of 4
- Page horizontal padding = 16 always
- Card inner padding = 16 always
- Bottom CTA Bar height = 52 always

---

### 5. Buttons

**Intentional change from previous rules doc:** Destructive buttons are now `FilledButton` (danger bg, white text), not `OutlinedButton`. This is a deliberate update for visual weight consistency. `FilledButton` is used for all primary and destructive CTAs.

> **Theme note:** `FilledButton` in Material 3 does not inherit `StadiumBorder` from the global `buttonTheme`. Every `FilledButton` must include `shape: const StadiumBorder()` explicitly in its `style`, or `FilledButtonThemeData` with `StadiumBorder` must be added to `app_theme.dart`. The preview screens include this explicit override. The rules doc rewrite includes adding `FilledButtonThemeData` to the theme.

Variants shown (each in Default / Loading / Disabled states):
- **Primary** — `FilledButton`, `StadiumBorder`, brand bg (`#8AB8A0`), black text
- **Secondary** — `OutlinedButton`, `StadiumBorder`, brand border, brand text
- **Ghost** — `TextButton`, no border, brand text, no background
- **Destructive** — `FilledButton`, `StadiumBorder`, danger bg (`#E74C3C`), white text

Hard rules on screen (≤ 4):
- `StadiumBorder` only — no `BorderRadius.circular()` on any button ever
- One primary button per screen maximum
- Minimum touch target: 48px tall
- Loading state: `CircularProgressIndicator(strokeWidth: 2)` inline + label remains visible

Additional rules (in companion doc, not on screen):
- Never use `ElevatedButton` — conflicts with flat aesthetic
- Never use `FloatingActionButton`

---

### 6. Text Fields

States shown (all using the global `inputDecorationTheme`):
- **Empty** (label floating, no value)
- **Focused** (brand border, width 2)
- **Filled** (value entered, label floated)
- **Error** (danger border, `errorText` shown below)
- **Disabled** (grey bg, no interaction)

Two variants per state:
- With `prefixIcon` (e.g., `Icons.email_outlined`)
- Without prefix icon

Hard rules on screen (≤ 4):
- Always `labelText` — never `hintText` alone
- Focused border: `AppColors.brand`, width 2 — never override
- Error border: `AppColors.danger` — only when `errorText` is set
- Min effective font size: `bodyMedium` (14sp) — never go below

Additional rules (companion doc):
- `prefixIcon` for context fields (email, password, search)
- `suffixIcon` for password visibility toggle only

---

### 7. Cards

Variants shown:
- **Standard** — `Card` with zero elevation, `AppColors.grey` border, radius 16, `padding: 16`
- **Tinted** — `Container` with `AppColors.brandLight` at 50% alpha, radius 20, `padding: 16`
- **Inner container** — `Container` nested inside a standard card, radius 12 (demonstrates nested radius rule)

Each variant shown with representative content inside (title + subtitle + icon row).

Hard rules on screen (≤ 4):
- Zero elevation — borders only, never shadows
- Radius: standard = 16, hero/tinted = 20, inner = 12
- Nested radius: child radius must always be ≤ parent radius
- No dividers inside cards — use spacing to separate content

---

### 8. List Tiles

Variants shown:
- **Standard navigational** — `CircleAvatar` icon leading, title + subtitle, `chevron_right` trailing
- **Letter avatar leading** — initials in `CircleAvatar`, same trailing
- **Action-only** — leading icon, no trailing (no navigation implied)
- **Destructive** — `danger` color text + `delete_outline` trailing icon

Hard rules on screen (≤ 4):
- Leading: always `CircleAvatar(backgroundColor: brandLight, child: Icon(color: brandDark))`
- Trailing: `chevron_right` for navigation, nothing for action-only
- Destructive: `delete_outline` trailing, text + icon both `AppColors.danger`
- `contentPadding: EdgeInsets.symmetric(horizontal: 4)` — not default ListTile padding

---

### 9. Chips & Tags

Variants shown:
- **Filter chip** — unselected state
- **Filter chip** — selected state (brand fill)
- **Action chip** — single-tap action
- **Status tag** — `approved` (success), `pending` (warning), `rejected` (danger)

Hard rules on screen (≤ 4):
- `FilterChip` for toggleable filters — `ActionChip` for single actions
- Never `InputChip`
- Chip shape: `RoundedRectangleBorder(radius: 8)` — chips are exempt from the pill rule
- Theme handles all chip styling — no inline overrides

---

### 10. Avatars

Variants shown:
- **Letter avatar** — initials, `brandLight` bg, `brandDark` text
- **Icon avatar** — icon, `brandLight` bg, `brandDark` icon
- **Photo avatar** — `CircleAvatar(backgroundImage: NetworkImage(...))`

Sizes: `radius: 18` (list tiles), `radius: 40` (profile header). Only these two sizes are defined.

Hard rules on screen (≤ 4):
- Background: `brandLight` unless a photo is loaded
- Initials: first letter of first name + first letter of last name only
- Two defined sizes: `radius: 18` (list context), `radius: 40` (profile header)
- Never use a square avatar — always circular

---

### 11. AppBar

Variants shown:
- **Standard** — title left-aligned, elevation 0, back button, `AppColors.white` bg
- **Centered title** — title centered, used for auth/modal screens only
- **With actions** — `IconButton` trailing actions (max 2)
- **Scrolled-under** — elevation 1 visible (implemented as a miniature `SizedBox` containing a `NestedScrollView` with a `SliverAppBar` that the user can scroll to trigger the state)

Hard rules on screen (≤ 4):
- Elevation 0 at rest — elevation 1 auto on scroll
- Title left-aligned for content screens, centered for auth/modal only
- `actions`: `IconButton` only — never text actions in AppBar
- No custom `backgroundColor` — always inherits from theme surface

---

### 12. Bottom CTA Bar

Variants shown (each as a `Scaffold.bottomNavigationBar` in a miniature preview container):
- **Standard** — pill `FilledButton`, brand bg, black text, label = verb phrase
- **Loading** — spinner + label side by side
- **Destructive** — danger bg, white text
- **Disabled** — `onPressed: null`, greyed

Hard rules on screen (≤ 4):
- `StadiumBorder` — pill shape, non-negotiable
- Pinned via `Scaffold.bottomNavigationBar` — never `Stack`
- One button, one action — never two buttons side-by-side
- Label is always a verb phrase: "Apply to Join", "Save Changes", "Submit"

Additional rules (companion doc):
- `SafeArea` wraps it — never touches home indicator
- No card/container behind the bar — the button IS the bar
- Destructive: `AppColors.danger` bg, `AppColors.white` fg

---

### 13. Overlays & Toasts

Variants shown:
- **AppToast — Error** (danger pill, slides from top)
- **AppToast — Success** (success pill, slides from top)
- **AppToast — Info** (info pill, slides from top)
- **Modal bottom sheet — Confirmation** (title + body text + cancel + confirm, `StadiumBorder` buttons)
- **Modal bottom sheet — Destructive confirmation** (red confirm button)

Toasts are shown as static positioned widgets (not animated in the preview) at the top of the screen area, with a label "Appears at top, auto-dismiss 2600ms". The static specimen must replicate `AppToast`'s exact visual — including its `BoxShadow(color: Colors.black, alpha: 0.18, blurRadius: 12, offset: Offset(0, 4))`. Do not omit the shadow to match the flat surface rule — toasts float above the surface and their shadow is intentional.

Hard rules on screen (≤ 4):
- Never `SnackBar` — always `AppToast`
- Never `AlertDialog` — always `showModalBottomSheet`
- Toast auto-dismisses after 2600ms
- Modal sheets use `StadiumBorder` buttons — consistent with global button rule

---

### 14. States

Patterns shown (each as a full-width specimen):
- **Loading / Skeleton** — shimmer container block at list-item height, showing a ghost of title + subtitle + leading avatar
- **Empty state** — `Icons.inbox_outlined` at 64px `AppColors.grey` + heading (`titleMedium`) + subtext (`bodySmall`, `greyDark`) + optional CTA button
- **Error state** — warning icon + human-readable message + "Try again" `OutlinedButton` (inherits `StadiumBorder` from `outlinedButtonTheme` — no explicit shape override needed)
- **Success inline** — `Icons.check_circle_outline` `success` color + confirmation text

Hard rules on screen (≤ 4):
- Every screen must handle all 4 states — never ship without empty + error states
- Skeleton shape must match the layout it replaces
- Error messages: positive framing — "Use your university email" not "Invalid input"
- Success: inline confirmation only — not a new screen for minor actions

---

## Companion Rules Document

`docs/ui_design_rules.md` is rewritten alongside this work. Format:
- One assertive rule per bullet
- Grouped by component
- No prose, no rationale
- References the preview screen as the visual truth: "See Design System → [Component] for the visual spec"
- Adds `FilledButtonThemeData(style: ButtonStyle(shape: MaterialStatePropertyAll(StadiumBorder())))` to `app_theme.dart` so all `FilledButton`s are pill-shaped by default

---

## File Output

| File | Action |
|---|---|
| `lib/features/ui_catalog/previews/` (all subdirs) | Delete entirely |
| `lib/features/ui_catalog/ui_catalog_screen.dart` | Rebuild |
| `lib/features/ui_catalog/previews/design_system/preview_design_book.dart` | New (entry 1) |
| `lib/features/ui_catalog/previews/design_system/preview_colours.dart` | New (entry 2) |
| `lib/features/ui_catalog/previews/design_system/preview_typography.dart` | New (entry 3) |
| `lib/features/ui_catalog/previews/design_system/preview_spacing.dart` | New (entry 4) |
| `lib/features/ui_catalog/previews/design_system/preview_buttons.dart` | New (entry 5) |
| `lib/features/ui_catalog/previews/design_system/preview_text_fields.dart` | New (entry 6) |
| `lib/features/ui_catalog/previews/design_system/preview_cards.dart` | New (entry 7) |
| `lib/features/ui_catalog/previews/design_system/preview_list_tiles.dart` | New (entry 8) |
| `lib/features/ui_catalog/previews/design_system/preview_chips.dart` | New (entry 9) |
| `lib/features/ui_catalog/previews/design_system/preview_avatars.dart` | New (entry 10) |
| `lib/features/ui_catalog/previews/design_system/preview_app_bar.dart` | New (entry 11) |
| `lib/features/ui_catalog/previews/design_system/preview_bottom_cta.dart` | New (entry 12) |
| `lib/features/ui_catalog/previews/design_system/preview_overlays.dart` | New (entry 13) |
| `lib/features/ui_catalog/previews/design_system/preview_states.dart` | New (entry 14) |
| `docs/ui_design_rules.md` | Rewrite |
| `lib/core/theme/app_theme.dart` | Update — add `FilledButtonThemeData` with `StadiumBorder` |
