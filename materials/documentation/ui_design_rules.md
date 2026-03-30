# CLUBSO UI Design Rules

> **For AI agents:** This file is the single source of truth for all UI decisions in the CLUBSO Flutter app.
> Read this before writing or reviewing any screen. Do not deviate without explicit user approval.

---

## 1. Philosophy

CLUBSO's UI is guided by **intentional simplicity** — a Vercel-adjacent design language adapted for mobile.

| Principle | Meaning |
|---|---|
| **Calm, not busy** | UI recedes. Content leads. No decorative noise. |
| **One purpose per page** | Every non-root screen exists to fulfil one action. |
| **Earn every element** | Nothing is on screen unless it has a job. |
| **Functional beauty** | Polish comes from spacing, weight, and restraint — not decoration. |
| **No native OS patterns** | Do not expose Android/iOS design language. CLUBSO looks like CLUBSO. |

---

## 2. Colours

> → Source: [`lib/core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart)
> → Preview: Design Components → Colour Palette

### Palette

| Token | Hex | Notes |
|---|---|---|
| `AppColors.brand` | `#8AB8A0` | Sage green. The identity colour. |
| `AppColors.brandDark` | `#6B9B7E` | Hover/active states, icon fills |
| `AppColors.brandLight` | `#D4E8DC` | Subtle tinted backgrounds, avatar bg |
| `AppColors.white` | `#F8F9FA` | **Background.** Never pure `#FFFFFF`. |
| `AppColors.black` | `#2D3436` | **Body text.** Never pure `#000000`. |
| `AppColors.grey` | `#E8EAED` | Borders, dividers, disabled backgrounds |
| `AppColors.greyDark` | `#636E72` | Secondary/hint text, icons at rest |
| `AppColors.danger` | `#E74C3C` | Destructive actions, errors |
| `AppColors.info` | `#658BD6` | Informational UI. Keep away from brand green. |
| `AppColors.success` | `#27AE60` | Confirmations, checkmarks |
| `AppColors.warning` | `#F39C12` | Caution states |
| `AppColors.award` | `#F4B942` | Badges, achievements, celebratory moments |

### Usage Rules

- **Brand is not dominant.** Use `brand` for active indicators, selected tabs, and primary CTAs — not large surfaces.
- **Tint backgrounds with `brandLight`**, not `brand`. `brandLight` at `alpha: 0.5` is the profile header style.
- **Semantic colours have single jobs.** `danger` = destructive/error only. `info` ≠ success. `award` ≠ brand.
- **No hardcoded `Colors.red`, `Colors.blue`, `Colors.green`** — always use the token.
- **No `Colors.deepPurple`** outside of the debug UI catalog shell. That is catalog chrome only.

---

## 3. Typography

> → Source: [`lib/core/theme/app_typography.dart`](../lib/core/theme/app_typography.dart)
> → Preview: Design Components → Typography

**Font family:** `Pretendard` (defined in `pubspec.yaml`).

### Scale Reference

| Token | Size | Weight | Use |
|---|---|---|---|
| `headlineLarge` | 32sp | w600 | Hero titles (login welcome) |
| `headlineMedium` | 28sp | w600 | Page titles |
| `headlineSmall` | 24sp | w600 | Section headers |
| `titleLarge` | 22sp | w500 | Card titles |
| `titleMedium` | 16sp | w600 | List tile titles, tab labels |
| `titleSmall` | 14sp | w600 | Small card headers |
| `bodyLarge` | 16sp | w400 | Primary body copy |
| `bodyMedium` | 14sp | w400 | Standard body, post content |
| `bodySmall` | 12sp | w400 | Supporting copy, timestamps |
| `labelLarge` | 14sp | w600 | Button labels |
| `labelMedium` | 12sp | w600 | Chip labels, tab text |
| `labelSmall` | 11sp | w600 | Badges, micro-labels |

### Rules

- **Always use `theme.textTheme.*`** inside widgets — never hardcode `fontSize`.
- **`copyWith()` for weight overrides only** — do not change size with copyWith.
- **Bold means `FontWeight.w700`**, semi-bold is `w600`, medium is `w500`. Do not use `FontWeight.bold`.
- **Secondary text** = `AppColors.greyDark`. Never set colour to `Colors.grey`.

---

## 4. Spacing & Layout Grid

> → Preview: Design Components → Spacing

CLUBSO uses a **4pt base grid**.

### Standard Spacing Values

| Use | Value |
|---|---|
| Page horizontal padding | `16` |
| Scroll view vertical padding | `16` (top) / `32` (bottom) |
| Card inner padding | `16` |
| Between stacked cards / sections | `12` |
| Within a card row (icon → text) | `10–12` |
| Inline gaps (text → icon in same row) | `4–8` |
| Section header top margin | `20` |
| Form field vertical gap | `16` |
| Bottom CTA bar inner vertical padding | `12` |
| Bottom CTA bar horizontal padding | `16` |

### Rules

- **SafeArea always wraps the root scaffold body.** Never rely on padding alone.
- **`ConstrainedBox(maxWidth: 420)`** on form screens to prevent over-stretching on large devices.
- **No hardcoded heights** on list items or cards. Let content drive height.
- Equivalent of Vercel's "deliberate alignment" — every element must align to something intentional.

### Layout Stability & Positioning

- **Predefined Positions:** Elements must have fixed, predefined baseline positions. For example, a login page must have its logo, welcome text, input fields, and submit button at exact, predictable locations that do not jump around.
- **No Layout Shifts on Error:** When a user triggers an error (e.g., wrong credentials), the system **MUST NOT** shift the position of the entire page to accommodate the error message. This causes confusion. Allocate reserved space for error messages in advance, or use overlays (like Toasts/BottomSheets) that do not reflow the document.
- **Exceptions:** User-prompted system behaviours, such as the OS on-screen keyboard sliding up and shifting the view to keep focused inputs visible, are expected and acceptable.

---

## 5. Components

> → Preview: Design Components → [each section below]

### 5.1 Cards

> → Source: [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart#L49)

```dart
// Standard card — use theme defaults
Card(
  margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  // theme provides: elevation: 0, borderRadius: 16, border: AppColors.grey
  child: Padding(padding: EdgeInsets.all(16), child: ...),
)

// Tinted container (profile header, banners)
Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: AppColors.brandLight.withValues(alpha: 0.5),
    borderRadius: BorderRadius.circular(20),
  ),
)
```

**Rules:**
- Zero elevation. Use a `border: Border.all(color: AppColors.grey)` for definition.
- Border radius: `16` for cards, `12` for inputs/buttons, `20` for hero containers.
- **Nested radius rule:** child radius must be ≤ parent radius. A `12`-radius button inside a `16`-radius card is correct.

### 5.2 Buttons

> → Source: [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart#L60)

| Variant | Widget | When to use |
|---|---|---|
| Primary CTA | `FilledButton` | The one main action on a non-root page |
| Secondary | `OutlinedButton` | Secondary choice alongside a primary |
| Ghost | `TextButton` | Tertiary action (e.g. "Forgot password?") |
| Bottom CTA | Custom pill — see §6 | Root action pinned at page bottom |
| Destructive | `OutlinedButton` with `danger` colour | Delete, leave, revoke |

```dart
// Primary filled
FilledButton(
  onPressed: () {},
  style: FilledButton.styleFrom(
    padding: EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ),
  child: Text('Action', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
)
```

**Rules:**
- **One primary button per screen.** If two actions exist, one is `OutlinedButton`.
- Minimum touch target: **48px tall**.
- Loading state: show `SizedBox(width:18, height:18, child: CircularProgressIndicator(strokeWidth:2))` next to text. Keep label visible.
- Never use `ElevatedButton` — it implies a raised surface which conflicts with our flat aesthetic.
- Never use a `FloatingActionButton`.

### 5.3 Inputs / Text Fields

> → Source: [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart#L91)

The global `inputDecorationTheme` handles all styling automatically.

```dart
TextFormField(
  decoration: InputDecoration(
    labelText: 'University Email',
    hintText: 'student@university.edu.my',
    prefixIcon: Icon(Icons.email_outlined),
  ),
)
```

**Rules:**
- Always use `labelText` (floating label), not just `hintText`.
- `prefixIcon` for form fields that need context (email, password, search).
- `suffixIcon` for password visibility toggle only.
- Focused border uses `AppColors.brand` at width `2` — do not override.
- Error state uses `AppColors.danger` — never show a red border without an `errorText`.
- Minimum font size effective: `bodyMedium` (14sp) is above the 13sp auto-zoom threshold.

### 5.4 List Tiles / Action Tiles

> → Preview: Design Components → List Tiles

```dart
ListTile(
  contentPadding: EdgeInsets.symmetric(horizontal: 4),
  leading: CircleAvatar(
    radius: 18,
    backgroundColor: AppColors.brandLight,
    child: Icon(icon, size: 18, color: AppColors.brandDark),
  ),
  title: Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
  subtitle: Text(subtitle, style: TextStyle(fontSize: 11, color: AppColors.greyDark)),
  trailing: Icon(Icons.chevron_right, color: AppColors.greyDark),
  onTap: () {},
)
```

**Rules:**
- Trailing **always** `chevron_right` for navigational tiles; nothing for action-only tiles.
- Leading **always** `CircleAvatar` with `brandLight` bg and `brandDark` icon — consistent across all list tile uses in the app.
- Destructive tiles: trailing icon `Icons.delete_outline`, icon/text colour `AppColors.danger`.

### 5.5 Chips

> → Source: [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart#L132)

```dart
// Filter chip (e.g., club category)
FilterChip(
  label: Text('Sports'),
  selected: isSelected,
  onSelected: (_) {},
)
```

**Rules:**
- Use `FilterChip` for toggleable filters. `ActionChip` for single-action tags.
- Never use `InputChip` (it implies text entry).
- Theme handles all shape/colour — do not override chip styling inline.

### 5.6 Avatars

```dart
// Letter avatar
CircleAvatar(
  radius: 18,        // icon context: 18 | profile header: 40
  backgroundColor: AppColors.brandLight,
  child: Text('AR', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.brandDark)),
)

// Icon avatar (in list tiles)
CircleAvatar(
  radius: 18,
  backgroundColor: AppColors.brandLight,
  child: Icon(icon, size: 18, color: AppColors.brandDark),
)
```

**Rules:**
- All avatars use `brandLight` background unless a real photo is loaded.
- Initials: take first letter of first name + first letter of last name (e.g., "Ahmad Razif" → "AR").
- Profile header avatar radius: `40`. List tile / feed avatar radius: `18`.

### 5.7 Dividers

```dart
const Divider() // uses theme: color: AppColors.grey, thickness: 1
```

**Rules:**
- Use sparingly. Prefer **space** as a separator over lines.
- Never use a divider within a card.

### 5.8 AppBar

> → Source: [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart#L38)

```dart
AppBar(
  title: Text('Page Title'),
  centerTitle: false, // left-aligned on most screens
  // elevation: 0 (from theme)
)
```

**Rules:**
- `elevation: 0`. Scrolled-under elevation: `1` (automatic from theme).
- Title: `titleLarge` style, left-aligned for content screens. Centered only on auth/modal screens.
- No custom `backgroundColor` on AppBar — it inherits from theme surface.
- `actions`: use `IconButton` only. No text actions in AppBar.

---

## 6. Navigation & Page Structure

> → Preview: Design Components → Bottom CTA Bar

### Root Structure (Three Main Tabs)

```
Bottom Nav
├── 🏠 Social (Feed / Home)
├── 🔍 Discovery
└── 👤 Profile
```

- These three tabs are the **only** pages with a bottom navigation bar.
- Tab icons are outlined at rest, filled when selected.
- Tab label text: `labelSmall`.

### Subpage Rules

Every screen reachable *from* the three root tabs:

1. **Has an AppBar** with a back button (system-provided via `Navigator.push`).
2. **Has one primary purpose** — make that purpose available at the bottom of the screen as the **Bottom CTA Bar** (§7).
3. **Scrolls freely** — content behind the pinned bottom CTA bar.
4. **Exceptions** (no bottom CTA bar needed):
   - View-only listing screens (e.g., "Club Members" — no action to take)
   - Read-only document/post views where no action is expected of the current user
   - Scanner screens (QR check-in)

### Navigation Do's & Don'ts

| ✅ Do | ❌ Don't |
|---|---|
| `Navigator.push` for subpages | Navigation drawers |
| Bottom nav for 3 root tabs | Top-level tabs beyond 3 root tabs |
| Modal bottom sheets for quick choices | Full-screen dialogs for non-destructive info |
| `showModalBottomSheet` for confirmations | `showDialog` for non-destructive confirmations |

---

## 7. Bottom CTA Bar

This is the **flagship pattern** of CLUBSO's UX. Every subpage that exists to complete an action has exactly one of these.

```dart
// Bottom CTA bar — paste this at the bottom of any Scaffold
bottomNavigationBar: SafeArea(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: () {},
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(), // fully rounded pill
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.black,
        ),
        child: const Text(
          'Apply to Join',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  ),
),
```

### Rules

- **`StadiumBorder()`** — fully rounded ends. This is non-negotiable.
- **Pinned via `Scaffold.bottomNavigationBar`**, not a `Stack` overlay. This ensures it sits above the system gesture bar automatically.
- **`SafeArea` wraps it** — never touches the device home indicator.
- **One button, one action.** Never two buttons side-by-side in the bar.
- **Label is a verb phrase:** "Apply to Join", "Register for Event", "Submit Application", "Save Changes".
- Background: no card/container behind the bar. The button is the bar.
- If the action is loading: show a `CircularProgressIndicator(strokeWidth: 2, color: AppColors.black)` replacing the label; or keep label + spinner side-by-side.
- If the action is destructive: use `AppColors.danger` as `backgroundColor` and `AppColors.white` as `foregroundColor`.

---

## 8. Motion & Animation

> → Preview: Experiments → Gradient Backgrounds (for login screen)

Motion in CLUBSO follows Vercel's **necessity check** — only animate when it:
- Clarifies cause and effect (e.g., a button transforming into a loader)
- Adds deliberate delight to a *key* moment (e.g., the login screen background)

### Approved Animations

| Context | What | Duration | Curve |
|---|---|---|---|
| Login background | Animated mesh gradient | Continuous | Organic (mesh package) |
| Page transitions | Default Flutter `MaterialPageRoute` | 300ms | System default |
| Button press loading state | Opacity fade of label → spinner | 150ms | `easeInOut` |
| `AnimationController` repeat | Aurora/blob backgrounds | 8–12s | Linear repeat |

### Rules (Flutter-specific)

- Prefer animating **opacity + transform** (GPU-accelerated). Never animate width/height/left/top of widgets — reflow is expensive.
- All `AnimationController`s must be `dispose()`d in `dispose()`.
- Never use `..repeat()` on a controller without also calling `dispose()`.
- No `AnimatedContainer` for complex shape changes — use explicit `AnimationController`.
- Do not add animations to list items — they will conflict with scroll physics.
- **No autoplay video, GIF, or Lottie** in content lists.

---

## 9. All States Must Be Designed

Every screen must handle:

| State | Requirement |
|---|---|
| **Loading** | Skeleton shimmer placeholder that mirrors final layout shape |
| **Empty** | Illustration (icon) + heading + subtext + optional CTA |
| **Error** | Icon + error message (human-readable, positive framing) + retry button |
| **Success** | Inline confirmation, not a new screen (unless it's a major action) |

```dart
// Empty state pattern
Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.inbox_outlined, size: 64, color: AppColors.grey),
      SizedBox(height: 16),
      Text('No clubs yet', style: theme.textTheme.titleMedium),
      SizedBox(height: 8),
      Text('Discover clubs to get started.', style: theme.textTheme.bodySmall?.copyWith(color: AppColors.greyDark)),
    ],
  ),
)
```

---

## 10. Copywriting

| Rule | Example |
|---|---|
| **Active voice** | "Upload your photo" not "Photo can be uploaded" |
| **Action-oriented CTAs** | "Apply to Join" not "Submit" |
| **No jargon** | "Club Dashboard" not "Club CMS" |
| **Positive error messages** | "Use your university email (e.g. name@tarumt.edu.my)" not "Invalid email" |
| **Loading states use ellipsis** | "Submitting…" not "Loading" |
| **No full stops on standalone labels** | Button/chip labels don't end with `.` |
| **Sentence case for all UI text** | "Edit profile" not "Edit Profile" in body copy; "Edit Profile" in AppBar titles is OK |

---

## 11. Do's ✅

These are adapted from Vercel's Web Interface Guidelines for mobile:

- **Every element aligns** to the 4pt grid — no accidental positioning.
- **Hit targets ≥ 48pt** on all interactive elements (Flutter default ListTile satisfies this).
- **Loading buttons keep their label** — show a spinner next to the text.
- **Confirm destructive actions** — use a `showModalBottomSheet` with red button.
- **All states designed** — never ship a screen without an empty or error state.
- **Inline help over tooltips** — show guidance in `helperText` or subtitle, not on long-press.
- **No dead ends** — every screen offers a path forward, even error screens.
- **Stable loading skeletons** — skeleton must match the shape of the content it replaces.
- **Border radius nesting is concentric** — child radii ≤ parent radii.
- **Use `AppColors` tokens** — never hardcode hex or `Colors.*` named colours in screen code.
- **Use `theme.textTheme.*`** — never hardcode `fontSize`.

---

## 12. Don'ts ❌

### No Native OS Design Patterns

| ❌ Don't use | ✅ Use instead |
|---|---|
| `CupertinoButton` | `FilledButton` / `OutlinedButton` / `TextButton` |
| `CupertinoNavigationBar` | `AppBar` styled per §5.8 |
| `CupertinoTabBar` | `BottomNavigationBar` or `NavigationBar` (Material 3) |
| `FloatingActionButton` | Bottom CTA bar (§7) |
| Navigation drawer (`Drawer`) | Bottom nav tabs or subpage navigation |
| `SnackBar` for critical feedback | `showModalBottomSheet` with context |
| Material ripple as the only feedback | Combine with opacity/scale feedback |
| Stock `AlertDialog` for confirmations | Bottom sheet with custom styled buttons |
| `ExpansionTile` (Material default look) | Custom collapsible with `AnimatedCrossFade` |

### Other Don'ts

- **Don't use `Colors.deepPurple`** anywhere in production screens — it exists only as catalog chrome.
- **Don't use `elevation > 0`** on cards or AppBar in normal screens.
- **Don't hardcode string colours or sizes** in widget code — all values come from `AppColors`, `AppTypography`, or the spacing constants above.
- **Don't put more than one `FilledButton` per screen** (outside the bottom CTA bar).
- **Don't put a `FloatingActionButton`** anywhere.
- **Don't use a `NavigationDrawer`** — CLUBSO has no drawer pattern.
- **Don't use pure `#FFFFFF` or `#000000`** — use `AppColors.white` and `AppColors.black`.
- **Don't cause layout shifts** when showing error text or validation messages. Reserve space for them so the rest of the page remains entirely static.

---

## Quick Reference Paths

| What | File |
|---|---|
| Colour tokens | [`lib/core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart) |
| Typography scale | [`lib/core/theme/app_typography.dart`](../lib/core/theme/app_typography.dart) |
| Theme (buttons, cards, inputs) | [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart) |
| All colours, typography, components **live preview** | `UI Catalog → Experiments → Design Components` |
| Gradient animation options | `UI Catalog → Experiments → Gradient Backgrounds` |
| Login screen preview | `UI Catalog → Authentication → Login` |
| Feed screen preview | `UI Catalog → Feed & Social → Feed (Home Tab)` |
