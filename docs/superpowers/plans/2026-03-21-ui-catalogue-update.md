# UI Catalogue Update Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the UI Catalogue fully up to date — remove deleted screens, rewrite outdated static previews to match current screen designs, add previews for new screens and popups/sheets that have been built since the catalogue was last maintained.

**Architecture:** Each preview is a self-contained `StatelessWidget` (or `StatefulWidget` where interaction helps) in `lib/features/ui_catalog/previews/`. Previews import only `AppColors`, `AppTypography`, and Flutter core — no Riverpod, no Supabase. All data is hardcoded mock values. The central `UiCatalogScreen` (`lib/features/ui_catalog/ui_catalog_screen.dart`) registers every preview via a simple import + `_CatalogItem` builder.

**Tech Stack:** Flutter 3.x, Dart, `package:flutter/material.dart`, `AppColors`/`AppTypography` from `lib/core/theme/theme.dart`.

---

## Consistency Rules (apply to every preview file)

- **AppBar style:** `AppBar(title: Text('Exact Screen Title'), backgroundColor: AppColors.white, foregroundColor: AppColors.black, elevation: 0, scrolledUnderElevation: 0, bottom: 1px grey divider)` — never "Preview: X".
- **Sheet wrapper pattern:** For bottom-sheet previews, the preview class returns a `Scaffold` whose `body` shows a `Stack`: a greyed-out background placeholder at the top + the sheet widget pinned to the bottom. This lets the reviewer see the sheet in context.
- **No raw colours:** Only `AppColors.*` constants. Never `Color(0xFF…)` or `Colors.x` except `Colors.transparent`/`Colors.black87`.
- **Fonts:** Always `fontFamily: AppTypography.fontFamily`.
- **Card radius:** 16px. Button/input radius: 12px. Bottom-sheet top radius: 20px.
- **Commit after every task** with `flutter analyze` passing.

## Standard Mock Data (reuse across all files)

```
Student A: Ahmad Razif · 23001234 · Bachelor of CS · Year 3 · TAR UMT
Student B: Sarah Lim    · 23001890 · Bachelor of IT · Year 2
Student C: Raj Kumar    · 23002567 · Diploma in Software Eng · Year 1
Club A:    Tech Society        (Technology)   — logo initial 'T'
Club B:    Photography Club    (Arts & Culture) — logo initial 'P'
Club C:    Debate Society      (Leadership)   — logo initial 'D'
Event A:   Annual Hackathon 2025 · 15 Mar 2025 · 9:00 AM · Auditorium A
Event B:   Photography Workshop  · 17 Mar 2025 · 2:00 PM · Lab 3
Event C:   Debate Training       · 20 Mar 2025 · 10:00 AM · Seminar Room 2
```

---

## File Map

| Action | Path |
|--------|------|
| Modify | `lib/features/ui_catalog/ui_catalog_screen.dart` |
| Rewrite | `lib/features/ui_catalog/previews/club/preview_club_apply.dart` |
| Rewrite | `lib/features/ui_catalog/previews/club/preview_leader_applications.dart` |
| Rewrite | `lib/features/ui_catalog/previews/club/preview_club_members.dart` |
| Rewrite | `lib/features/ui_catalog/previews/event/preview_my_events.dart` |
| Rewrite | `lib/features/ui_catalog/previews/profile/preview_digital_id.dart` |
| Rewrite | `lib/features/ui_catalog/previews/profile/preview_public_profile.dart` |
| Rewrite | `lib/features/ui_catalog/previews/feed/preview_feed.dart` |
| Rewrite | `lib/features/ui_catalog/previews/event/preview_create_event.dart` |
| Create | `lib/features/ui_catalog/previews/experiments/preview_pulse_loading_button.dart` |
| Create | `lib/features/ui_catalog/previews/timetable/preview_timetable_webview.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_app_toast.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_application_detail_sheet.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_manage_member_sheet.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_comment_sheet.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_report_sheet.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_suspension_appeal_sheet.dart` |
| Create | `lib/features/ui_catalog/previews/overlays/preview_checkin_overlay.dart` |

---

## Task 1 — Remove Post Detail from catalogue

`PostDetailScreen` no longer exists in the codebase. Posts are viewed inline in the feed; comments open via `CommentSheet`. The `preview_post_detail.dart` file can remain (it compiles), but the catalogue entry must be removed.

**Files:**
- Modify: `lib/features/ui_catalog/ui_catalog_screen.dart`

- [ ] **Step 1: Remove the import and entry**

  In `ui_catalog_screen.dart`:
  - Delete line: `import 'previews/feed/preview_post_detail.dart';`
  - Delete the `_CatalogItem` block for `'Post Detail'`
  - Change Feed & Social section `count:` from `4` to `3`

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/
  ```
  Expected: 0 errors, 0 warnings.

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/ui_catalog_screen.dart
  git commit -m "chore(catalog): remove Post Detail entry — screen no longer exists"
  ```

---

## Task 2 — Rewrite preview_club_apply.dart

The actual `ClubApplyScreen` now has: club header (avatar + name), commitment level selector (3 cards), desired role selector (6 radio-style cards), skills chips input (type + Enter to add, tap chip to remove), portfolio URL field, motivation textarea, and a bottom CTA bar.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/club/preview_club_apply.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewClubApply extends StatefulWidget` (stateful for the interactive selectors).

  Structure:
  ```
  Scaffold
  ├── AppBar: 'Apply to Tech Society'
  ├── Body: ListView(padding: all 20)
  │   ├── Club header row
  │   │   ├── CircleAvatar(radius:24, bg:brandLight, child:'T' in brand)
  │   │   └── Column: 'Tech Society' titleMedium w700 / 'Technology' bodySmall greyDark
  │   ├── SizedBox(24)
  │   ├── Section label 'Commitment Level' (11px, w600, letterSpacing 1.0, greyDark)
  │   ├── SizedBox(8)
  │   ├── Column: 3 commitment cards
  │   │   Each card: border(grey), radius:12, InkWell → setState _commitment
  │   │   Selected: border(brand, width:1.5), bg:brandLight.withOpacity(0.3)
  │   │   Row: leading Radio dot · Column('Casual'/'Moderate'/'Dedicated' w600, '1–2 hrs/week' bodySmall greyDark)
  │   │   Default selected: 'moderate'
  │   ├── SizedBox(20)
  │   ├── Section label 'Desired Role'
  │   ├── SizedBox(8)
  │   ├── Column: 6 role cards (same pattern — default: 'member')
  │   │   Roles: General Member, Committee Member, Secretary, Treasurer, Vice President, President
  │   │   Each has a one-line description below the title in bodySmall greyDark
  │   ├── SizedBox(20)
  │   ├── Section label 'Skills'
  │   ├── SizedBox(8)
  │   ├── Wrap of chips: ['Flutter', 'UI Design', 'Public Speaking']
  │   │   Each chip: bg:brandLight.0.3, radius:20, text brandDark, '×' suffix
  │   ├── SizedBox(8)
  │   ├── TextFormField: 'Add a skill…' (disabled/static in preview)
  │   ├── SizedBox(16)
  │   ├── TextFormField: 'Portfolio / LinkedIn URL (optional)'
  │   ├── SizedBox(16)
  │   ├── TextFormField: 'Why do you want to join?' maxLines:4 (initialValue pre-filled)
  │   └── SizedBox(100)  ← space for bottom bar
  └── BottomAppBar / bottomNavigationBar:
      Container(padding:16 horiz / 12 vert, border-top grey)
      FilledButton full-width: 'Submit Application'
        bg: AppColors.brand, fg: AppColors.black, radius:12
  ```

  Pre-fill motivation field with: `"I'm passionate about technology and want to contribute to the club's development initiatives. I have experience in Flutter and would love to help organise hackathons."`

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/club/preview_club_apply.dart
  ```
  Expected: 0 errors.

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/club/preview_club_apply.dart
  git commit -m "refactor(catalog): rewrite preview_club_apply to match current screen"
  ```

---

## Task 3 — Rewrite preview_leader_applications.dart

The actual `LeaderApplicationsScreen` shows `_ApplicationSummaryCard` tiles (tap → opens `_ApplicationDetailSheet`). The summary card has: avatar, name + programme/year, expiry badge, reason preview (2 lines), mini-chips (commitment/role/skills count/portfolio). The detail sheet has: drag handle, scrollable content (applicant header, academic card, commitment + role fact chips, motivation block, skills & interests chips, portfolio link), sticky footer with Approve/Reject buttons.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/club/preview_leader_applications.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewLeaderApplications extends StatelessWidget`.

  The preview should show the list screen AND demonstrate the detail sheet — make each card tappable so the sheet is pushed via `showModalBottomSheet`.

  **List structure:**
  ```
  Scaffold
  ├── AppBar: 'Applications (3)'
  └── Body: ListView.builder (3 mock apps)
      Each _MockAppCard:
        Card(margin:bottom 12, radius:16, clipBehavior:antiAlias)
        InkWell → showModalBottomSheet(_MockDetailSheet)
        Padding(16)
        ├── Row:
        │   ├── CircleAvatar(radius:22, bg:brandLight, initial letter in brand w700 16px)
        │   ├── SizedBox(12)
        │   ├── Expanded Column:
        │   │   ├── Text name titleSmall w700
        │   │   └── Text 'Bachelor of CS · Year 3' bodySmall greyDark
        │   ├── ExpiryBadge: Container(px:8 py:3, radius:20)
        │   │   Text '8 days left' 10px w600 — color greyDark (>3 days)
        │   │   Text '2 days left' 10px w600 — color warning (≤2 days)
        │   └── Icon(chevron_right_rounded, grey, 20)
        ├── SizedBox(10)
        ├── Text reason (2 lines, bodySmall, black.0.6, overflow:ellipsis)
        └── SizedBox(10)
            Wrap(spacing:6):
              _MiniChip(coffee_rounded, 'Casual', brand)
              _MiniChip(flag_outlined, 'Committee', info)
              _MiniChip(label_outline, '3 skills', greyDark)
              _MiniChip(link_rounded, 'Portfolio', greyDark)
  ```

  **Mock apps:**
  ```
  App 1: Ahmad Razif · CS Y3 · 'I want to help organise technical workshops and bring value to the club through my development skills.' · Moderate · Committee · skills: [Flutter, React, NodeJS] · portfolio: yes · expires: 8 days
  App 2: Sarah Lim · IT Y2 · 'Photography has always been my passion and I believe I can contribute to the club's visual content.' · Casual · Member · skills: [Lightroom, Photoshop] · no portfolio · expires: 2 days
  App 3: Raj Kumar · Diploma Y1 · 'Looking to develop my public speaking and debate skills under mentorship.' · Dedicated · Vice President · skills: [Public Speaking, Research, Writing] · portfolio: yes · expires: 5 days
  ```

  **Detail sheet (`_MockDetailSheet extends StatelessWidget`):**
  Shown when any card is tapped. Use `App 1` data.
  ```
  Column(mainAxisSize:min)
  ├── SizedBox(20)
  ├── Drag handle (36×4, radius:2, grey.0.5)
  ├── SizedBox(16)
  ├── ConstrainedBox(maxHeight: screen*0.80)
  │   SingleChildScrollView(padding: 20 + 152 bottom)
  │   ├── Applicant header row (avatar 44, name titleMedium w700, programme bodySmall greyDark)
  │   ├── SizedBox(14)
  │   ├── Academic card (Container border grey radius:12 padding:14)
  │   │   Row: 'TAR UMT' · 'Bachelor of CS' · 'Year 3' as labelled items
  │   ├── SizedBox(14), Divider, SizedBox(14)
  │   ├── Wrap: FactChip(coffee, 'Moderate · 3–5 hrs/wk', brand) + FactChip(flag, 'Committee Member', info)
  │   ├── SizedBox(14), Divider, SizedBox(14)
  │   ├── Section header (format_quote_rounded 'Motivation')
  │   ├── Motivation container (bg:brand.0.05, border brand.0.15, radius:12, padding:14)
  │   │   Text: full reason text, bodyMedium, height:1.55
  │   ├── SizedBox(16)
  │   ├── Section header (interests_rounded 'Skills & Interests')
  │   ├── Label 'Skills' (brand), Wrap chips: [Flutter, React, NodeJS]
  │   └── Label 'Interests' (success), Wrap chips: [Tech, Gaming, Open Source]
  └── Footer (sticky, 152px):
      gradient fade (transparent → white)
      Row padding 20: Reject button (outlined, danger) + Approve button (filled, brand/black)
      Both full-width, height:52, radius:12
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/club/preview_leader_applications.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/club/preview_leader_applications.dart
  git commit -m "refactor(catalog): rewrite preview_leader_applications with card + detail sheet"
  ```

---

## Task 4 — Rewrite preview_club_members.dart

The actual `ClubMembersScreen` has a search bar, member cards with role chips, and a manage button for leadership that opens `ManageMemberSheet`.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/club/preview_club_members.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewClubMembers extends StatefulWidget` (stateful for search field state).

  ```
  Scaffold
  ├── AppBar: 'Members (8)'
  └── Body: Column
      ├── Search bar (Padding horiz:16 vert:12)
      │   TextField: prefixIcon search_outlined, hintText 'Search members…'
      │   decoration: OutlineInputBorder(radius:12, borderSide grey 0.8)
      ├── Expanded ListView:
          8 _MemberRow widgets (see below)
  ```

  **_MemberRow:**
  ```
  Padding(horiz:16, vert:10)
  Row:
  ├── CircleAvatar(radius:22, bg:brandLight for leaders OR grey.0.15 for members)
  │   Text initial (brand for leaders, greyDark for members), w700 16px
  ├── SizedBox(12)
  ├── Expanded Column:
  │   ├── Text name bodyMedium w600
  │   └── Text programme bodySmall greyDark
  ├── RoleChip:
  │   Container(px:8 py:3, radius:20)
  │   President: bg brand.0.15 · text brand w600 11px
  │   Vice President: bg info.0.15 · text info w600 11px
  │   Secretary/Treasurer/Committee: bg warning.0.15 · text warning w600 11px
  │   Member: bg grey.0.1 · text greyDark w600 11px
  └── (if is leadership) SizedBox(8) + Icon(more_vert, greyDark, 20)  ← "manage" affordance
  ```

  8 mock members:
  ```
  Ahmad Razif   · President    · Bachelor of CS Y3       (leader)
  Sarah Lim     · Vice President · Bachelor of IT Y2     (leader)
  Raj Kumar     · Secretary    · Diploma SE Y1           (leader)
  Wei Ling      · Treasurer    · Bachelor of Accounting Y2 (leader)
  Nurul Aina    · Committee    · Bachelor of Business Y3  (leader)
  John Tan      · Member       · Bachelor of CS Y1
  Priya Das     · Member       · Bachelor of IT Y3
  Faizal Hassan · Member       · Diploma IT Y2
  ```

  Add a divider between each row (`Divider(height:1, indent:64, endIndent:16, color:grey.0.5)`).

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/club/preview_club_members.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/club/preview_club_members.dart
  git commit -m "refactor(catalog): rewrite preview_club_members with search bar and role chips"
  ```

---

## Task 5 — Rewrite preview_my_events.dart

The actual `MyEventsScreen` uses a `DefaultTabController` with 5 scrollable tabs and event cards that show registration status.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/event/preview_my_events.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewMyEvents extends StatelessWidget`.

  ```
  DefaultTabController(length: 5)
  Scaffold
  ├── AppBar: 'My Events'
  │   bottom: TabBar(isScrollable:true, tabAlignment:start,
  │     indicatorColor:brand, labelColor:brand, unselectedLabelColor:greyDark)
  │     Tabs: [Upcoming, Waitlisted, Ongoing, Past, Cancelled]
  └── Body: TabBarView
      Tab 0 (Upcoming): ListView of 2 event cards (registered state)
      Tab 1 (Waitlisted): ListView of 1 event card (waitlisted state)
      Tab 2 (Ongoing): ListView of 1 event card (ongoing state)
      Tab 3 (Past): ListView of 2 event cards (attended state)
      Tab 4 (Cancelled): Center empty state
  ```

  **_EventCard structure:**
  ```
  Card(margin: horiz:16 bottom:12, radius:16, clipBehavior:antiAlias)
  Padding(16)
  Row:
  ├── Date block (Container 52×52 radius:12):
  │   Upcoming/Ongoing: bg brand.0.12
  │   Past: bg grey.0.08
  │   Cancelled: bg danger.0.08
  │   Column: day ('15') titleMedium w700 / month ('MAR') 10px w600 greyDark
  ├── SizedBox(12)
  ├── Expanded Column:
  │   ├── Text title titleSmall w700 (max 1 line ellipsis)
  │   ├── SizedBox(3)
  │   ├── Row: Icon(group_outlined 14 greyDark) SizedBox(4) Text club bodySmall greyDark
  │   └── SizedBox(6)
  │       StatusChip: based on tab
  └── Icon(chevron_right, grey.0.5, 18)
  ```

  **StatusChip values:**
  - Upcoming: `bg: brand.0.1, text: brand, label: 'Registered'`
  - Waitlisted: `bg: warning.0.1, text: warning, label: 'Waitlisted · #2'`
  - Ongoing: `bg: info.0.1, text: info, label: 'Ongoing · Check In'`
  - Past/Attended: `bg: success.0.1, text: success, label: 'Attended ✓'`
  - Cancelled: `bg: danger.0.1, text: danger, label: 'Cancelled'`

  **Empty state (for Cancelled tab):**
  ```
  Center: Icon(inbox_outlined, 64, grey) + SizedBox(12) +
  Text('No cancelled events', bodyLarge greyDark)
  ```

  Mock events per tab:
  - Upcoming: Event A (15 Mar, Tech Society) + Event B (17 Mar, Photography Club)
  - Waitlisted: Event C (20 Mar, Debate Society) — position #2
  - Ongoing: 'Welcome Week Social' · 21 Mar · Student Council
  - Past: 'UI/UX Workshop' · 10 Mar · Tech Society (attended) + 'Photo Walk' · 8 Mar · Photography Club (attended)
  - Cancelled: empty

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/event/preview_my_events.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/event/preview_my_events.dart
  git commit -m "refactor(catalog): rewrite preview_my_events with 5-tab structure and status chips"
  ```

---

## Task 6 — Rewrite preview_digital_id.dart

The actual `DigitalIdScreen` has a black background, a coin-flip ID card (front: QR code + student info; back: academic details), and an animated full-screen check-in overlay.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/profile/preview_digital_id.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewDigitalId extends StatefulWidget`. State tracks `_showFront` (bool, default true) and `_showOverlay` (bool, default false).

  ```
  Scaffold(backgroundColor: AppColors.black)
  AppBar: 'Digital Student ID' (bg: black, fg: white)
    actions: [
      IconButton(icon: check_circle_outline amber, tooltip: 'Demo Check-In',
        onPressed: () => setState(() => _showOverlay = true)
        // auto-hides after 3 seconds via Future.delayed
      )
    ]
  Body: Stack
  ├── Center(_IdCard)
  └── if _showOverlay: _CheckedInOverlay
  ```

  **_IdCard (StatelessWidget, receives `showFront` + `onFlip` callback):**
  ```
  GestureDetector(onTap: onFlip)
  Container(width: 320, decoration: BoxDecoration(
    color: white.0.08 (dark glass effect),
    borderRadius: 20,
    border: Border.all(color: white.0.12)
  ))
  AnimatedSwitcher(duration: 300ms)
    if showFront: _CardFront else _CardBack
  ```

  **_CardFront:**
  ```
  Padding(28)
  Column(mainAxisSize:min, crossAxisAlignment:center)
  ├── Row: university logo area (Icon school_rounded white 24) + SizedBox(8) +
  │   Text 'TAR UMT' 12px w600 white.0.8
  ├── SizedBox(24)
  ├── CircleAvatar(radius:36, bg:brand, child:'AR' 20px w700 white)
  ├── SizedBox(12)
  ├── Text 'Ahmad Razif' titleMedium w700 white
  ├── Text '23001234' bodySmall white.0.6
  ├── SizedBox(24)
  ├── QR placeholder:
  │   Container(160×160, color:white, radius:12, child:
  │     Center(Icon(qr_code_scanner_rounded, size:120, color:black)))
  ├── SizedBox(16)
  └── Text 'Tap to flip' 11px white.0.4 (hint text)
  ```

  **_CardBack:**
  ```
  Padding(28)
  Column(mainAxisSize:min, crossAxisAlignment:start)
  ├── Text 'STUDENT INFORMATION' 10px w700 white.0.5 letterSpacing:1.5
  ├── SizedBox(20)
  ├── _InfoRow('Programme', 'Bachelor of Computer Science')
  ├── _InfoRow('Year of Study', 'Year 3')
  ├── _InfoRow('Faculty', 'Faculty of Computing & IT')
  ├── _InfoRow('Intake', 'March 2023')
  ├── SizedBox(24)
  ├── Divider(color:white.0.1)
  ├── SizedBox(12)
  └── Text 'Tap to flip back' 11px white.0.4
  ```

  `_InfoRow`: Row with Text(label, 12px white.0.5, w: 110) + Text(value, 13px white.0.85 w500).

  **_CheckedInOverlay (static, no animation needed in preview):**
  ```
  Container(color:Colors.black87)
  Center Column(mainAxisSize:min):
  ├── Container(padding:24, shape:circle, color:brand)
  │   Icon(check, black, 56)
  ├── SizedBox(24)
  ├── Text 'Checked In!' headlineSmall w700 white
  ├── SizedBox(8)
  └── Text 'Annual Hackathon 2025' bodyLarge grey
  ```

  Also add a TextButton 'Dismiss' below to set `_showOverlay = false`.

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/profile/preview_digital_id.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/profile/preview_digital_id.dart
  git commit -m "refactor(catalog): rewrite preview_digital_id — black bg, flip card, check-in overlay"
  ```

---

## Task 7 — Rewrite preview_public_profile.dart

The actual `PublicProfileScreen` has a structured layout: identity block (centred avatar + name + handle), interests strip (scrollable chips), academic info table (full-width rows), active clubs section, and events attended section.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/profile/preview_public_profile.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewPublicProfile extends StatelessWidget`.

  ```
  Scaffold
  ├── AppBar: 'Sarah Lim' (transparent bg, no elevation, centred title)
  └── Body: SingleChildScrollView
      Column(crossAxisAlignment:stretch)
      ├── _IdentityBlock
      ├── _InterestsStrip
      ├── _InfoTable
      ├── _ClubsSection
      └── _EventsSection
  ```

  **_IdentityBlock:**
  ```
  Padding(horiz:20, top:24, bottom:16)
  Column(crossAxisAlignment:center)
  ├── CircleAvatar(radius:44, bg:brand, child:'SL' 22px w700 white)
  ├── SizedBox(14)
  ├── Text 'Sarah Lim' headlineSmall w700 letterSpacing:-0.3
  ├── SizedBox(4)
  ├── Text '@sarahlim' bodySmall greyDark (the handle)
  ├── SizedBox(8)
  └── Text 'UI/UX enthusiast · Photography lover · Tech curious' bodySmall greyDark textAlign:center
  ```

  **_InterestsStrip:**
  ```
  Padding(vert:12) + SizedBox(height:32)
  SingleChildScrollView(scrollDirection:horizontal, padding:horiz:20)
  Row spacing:8: Chips ['UI/UX', 'Photography', 'Technology', 'Reading', 'Travel']
  Each chip: Container(px:12 py:5, bg:brandLight.0.4, radius:20)
    Text 11px w600 brandDark
  ```

  **_InfoTable:**
  ```
  Container(border-top grey, border-bottom grey)
  Column: 4 _InfoRow widgets
  Each _InfoRow: Container(padding:horiz:20 vert:14, border-bottom grey (except last))
    Row:
    ├── Text label (bodySmall greyDark, width:110 fixed)
    └── Text value (bodyMedium w500)
  Rows:
    'University'   → 'TAR UMT'
    'Faculty'      → 'Faculty of Computing & IT'
    'Programme'    → 'Bachelor of Information Technology'
    'Year'         → 'Year 2'
  ```

  **_ClubsSection:**
  ```
  Padding(horiz:20, top:24, bottom:8) Text 'Active Clubs' titleSmall w700
  Column: 2 _ClubRow widgets
  _ClubRow: Padding(horiz:20 vert:10)
    Row:
    ├── CircleAvatar(radius:18, bg:brandLight, child:initial brand w700)
    ├── SizedBox(12)
    ├── Expanded Column: club name bodyMedium w600 / role bodySmall greyDark
    └── RoleChip (same style as Task 4)
  Rows: Tech Society (Member) · Photography Club (Committee)
  ```

  **_EventsSection:**
  ```
  Padding(horiz:20, top:20, bottom:8) Text 'Events Attended' titleSmall w700
  Padding(bottom:8) Text '12 events' bodySmall greyDark
  Column: 3 _EventRow widgets
  _EventRow: Padding(horiz:20 vert:10)
    Row:
    ├── Container(40×40 radius:10 bg:brand.0.1): Column day/month (small text)
    ├── SizedBox(12)
    └── Expanded Column: event title bodyMedium w600 / club bodySmall greyDark
  Events: Annual Hackathon · UI/UX Workshop · Photography Walk
  SizedBox(32) at the bottom
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/profile/preview_public_profile.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/profile/preview_public_profile.dart
  git commit -m "refactor(catalog): rewrite preview_public_profile with identity, interests, info table, clubs, events"
  ```

---

## Task 8 — Rewrite preview_feed.dart

The actual `FeedScreen` is a `PageView` with exactly 2 pages: page 0 = main social feed (posts from joined clubs), page 1 = leader quick actions (only visible for club leaders). The user swipes horizontally between them. Page 1 is gated — the preview should show both pages accessible via a tab indicator or show a "swipe to see quick actions" hint.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/feed/preview_feed.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewFeed extends StatefulWidget`. State: `PageController _ctrl`, `int _page = 0`.

  ```
  Scaffold
  ├── AppBar: 'Feed'  (title left-aligned, centerTitle:false)
  │   actions: [
  │     Badge(label:'3', child:Icon(notifications_outlined))
  │     (non-functional in preview)
  │   ]
  └── Body: Stack
      ├── PageView(controller:_ctrl, onPageChanged: setState _page)
      │   Page 0: _FeedPage (social feed)
      │   Page 1: _QuickActionsPage (leader quick actions)
      └── Positioned(bottom:16, left:0, right:0)
          Row(mainAxisAlignment:center): 2 page indicator dots
            Dot: AnimatedContainer(width: _page==i ? 20 : 8, height:8, radius:4)
            Active: bg brand  Inactive: bg grey
  ```

  **_FeedPage:**
  ```
  ListView(padding: vert:8):
    3× _MockPostCard widgets
  ```

  **_MockPostCard:**
  ```
  Container(margin:horiz:16 bottom:12, padding:16, border:grey, radius:16, bg:white)
  ├── Row: avatar(32 bg:brandLight initial brand w700) + SizedBox(10) +
  │         Expanded Column(club name bodyMedium w600 / '2h ago' bodySmall greyDark) +
  │         Icon(more_horiz greyDark 20)
  ├── SizedBox(10)
  ├── Text post content bodyMedium height:1.5 (2 lines)
  └── SizedBox(12)
      Row(spacing:16):
        _ActionBtn(favorite_border, '24', greyDark)
        _ActionBtn(chat_bubble_outline, '8', greyDark)
        _ActionBtn(share_outlined, null, greyDark)
  ```

  Posts:
  ```
  Tech Society     · '🎉 Annual Hackathon 2025 registration opens Monday. Teams of 3–5 welcome. Sign up now!' · 24 likes, 8 comments
  Photography Club · '📸 Golden Hour shoot highlights are up in the Moment Bucket! Check out the amazing shots from our members.' · 42 likes, 12 comments
  Debate Society   · '🏆 Congratulations to our team for winning the Inter-University Debate Championship last weekend!' · 31 likes, 5 comments
  ```

  **_QuickActionsPage:**
  ```
  Scaffold(bg:white) — no nested scaffold, just Container
  Column:
  ├── Padding(horiz:20 top:24 bottom:16): Text 'Quick Actions' titleMedium w700
  ├── Padding(horiz:16): Grid 2×2 of action cards
  │   Each card: Container(padding:20, border:grey, radius:16, bg:white)
  │     Column: Icon(iconData, 28, brand) + SizedBox(10) + Text label bodyMedium w600
  │   Cards: [Create Event (add_circle_outline), View Applications (inbox_outlined),
  │            Club Members (group_outlined), Club Analytics (bar_chart_outlined)]
  └── Padding(horiz:20 top:8): Text '← Swipe to return to feed' 12px greyDark
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/feed/preview_feed.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/feed/preview_feed.dart
  git commit -m "refactor(catalog): rewrite preview_feed — PageView with feed + leader quick actions"
  ```

---

## Task 9 — Rewrite preview_create_event.dart

The actual `CreateEventScreen` is a long form: event type toggle, title/description, start/end datetime, registration deadline, venue picker (select from venue list OR custom), capacity, 9-category chip bar, agenda rows, and cover image.

**Files:**
- Rewrite: `lib/features/ui_catalog/previews/event/preview_create_event.dart`

- [ ] **Step 1: Rewrite the file**

  Class: `PreviewCreateEvent extends StatefulWidget`. State: `_type` (Event/Volunteer), `_selectedCategory`.

  ```
  Scaffold
  ├── AppBar: 'Create Event'
  └── Body: ListView(padding: all 20)
      Sections in order:
  ```

  **Section 1 — Event Type Toggle:**
  ```
  Text 'Event Type' sectionLabel
  SizedBox(8)
  Row(2 toggle cards equally wide):
    Each: InkWell Container(padding:14, border:grey, radius:12)
    Selected: border brand 1.5, bg brandLight.0.2
    Contents: Icon + Text ('Event' / 'Volunteer')
    Selected by default: 'Event'
  ```

  **Section 2 — Basic Info:**
  ```
  SizedBox(20) + sectionLabel 'Basic Information'
  SizedBox(8)
  TextFormField: 'Event Title' (initialValue: 'Annual Hackathon 2025')
  SizedBox(12)
  TextFormField: 'Description' maxLines:3 (initialValue: 'Join us for our annual 24-hour hackathon…')
  ```

  **Section 3 — Date & Time:**
  ```
  SizedBox(20) + sectionLabel 'Date & Time'
  SizedBox(8)
  _DateTimeField('Start Date & Time', '15 Mar 2025, 9:00 AM', Icons.calendar_today)
  SizedBox(12)
  _DateTimeField('End Date & Time',   '16 Mar 2025, 12:00 PM', Icons.calendar_today)
  SizedBox(12)
  _DateTimeField('Registration Deadline', '12 Mar 2025, 11:59 PM', Icons.event_available)
  ```

  **_DateTimeField:** `InkWell Container(padding:14, border:grey, radius:12)` with `Row: Icon(iconData, 18, greyDark) SizedBox(10) Text value bodyMedium w500`.

  **Section 4 — Venue & Capacity:**
  ```
  SizedBox(20) + sectionLabel 'Venue'
  SizedBox(8)
  _VenueField: Container(padding:14, border:grey, radius:12)
    Row: Icon(location_on_outlined, 18, greyDark) SizedBox(10)
    Expanded Column: 'Auditorium A' bodyMedium w500 / 'Main Campus · Capacity 300' bodySmall greyDark
    Icon(chevron_right, grey, 18)
  SizedBox(12)
  TextFormField: 'Expected Participants' initialValue:'50' keyboardType:number
    prefixIcon: Icon(group_outlined 18)
  ```

  **Section 5 — Category:**
  ```
  SizedBox(20) + sectionLabel 'Category'
  SizedBox(8)
  SingleChildScrollView(scrollDirection:horizontal)
    Row spacing:8: 9 category chips
    Chips: ['Academic', 'Arts & Culture', 'Community Service', 'Leadership',
            'Recreation & Sports', 'Social', 'Technology', 'Volunteer', 'Other']
    Each chip: Container(px:14 py:8, radius:20, border:grey)
    Selected ('Technology'): bg:brand.0.15, border:brand, text:brand w600
    Unselected: bg:white, text:greyDark
  ```

  **Section 6 — Agenda:**
  ```
  SizedBox(20) + sectionLabel 'Agenda (optional)'
  SizedBox(8)
  2× _AgendaRow:
    Row: TextFormField(width:100 for time '9:00-9:30') SizedBox(8) Expanded TextFormField(activity 'Opening Ceremony') Icon(remove_circle_outline greyDark 20)
  SizedBox(8)
  TextButton.icon(add_circle_outline, '+ Add agenda item', brand)
  ```

  **Section 7 — Cover Image:**
  ```
  SizedBox(20) + sectionLabel 'Cover Image (optional)'
  SizedBox(8)
  Container(height:140, border dashed grey 1.5, radius:12, bg:grey.0.04):
    Center Column: Icon(add_photo_alternate_outlined, 32, greyDark) SizedBox(8) Text 'Tap to upload' bodySmall greyDark
  ```

  **Bottom bar:**
  ```
  SizedBox(100) ← scroll clearance
  ```
  `bottomNavigationBar`: `Container(padding:16 horiz / 12 vert, border-top grey)` with 2 buttons:
  - OutlinedButton 'Save as Draft' (left, 40% width)
  - FilledButton 'Submit for Approval' (right, 60% width, bg:brand fg:black)

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/event/preview_create_event.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/event/preview_create_event.dart
  git commit -m "refactor(catalog): rewrite preview_create_event — full form with all sections"
  ```

---

## Task 10 — Add Pulse Loading Button showcase + update Experiments in catalogue

`pulse_loading_button.dart` already exists as a widget component. Create a simple showcase screen that demonstrates the button in its 3 states: idle, loading (pulse animation), and success (hollow ring). Then add both this and `PreviewGradientBackgrounds` to the catalogue.

**Files:**
- Create: `lib/features/ui_catalog/previews/experiments/preview_pulse_loading_button.dart`
- Modify: `lib/features/ui_catalog/ui_catalog_screen.dart`

- [ ] **Step 1: Create the showcase file**

  Class: `PreviewPulseLoadingButton extends StatelessWidget`.

  ```dart
  // Same-directory relative import is valid in Dart for files in the same package folder:
  import 'pulse_loading_button.dart'; // relative — both files live in previews/experiments/

  class PreviewPulseLoadingButton extends StatelessWidget {
    const PreviewPulseLoadingButton({super.key});

    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(/* standard style */ title: Text('Pulse Loading Button')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          // Description
          Text('Interactive loading button with pulse animation.',
              style: ..., color: AppColors.greyDark),
          SizedBox(32),
          // Demo buttons (3 variants)
          Text('Default (brand)', sectionLabel),
          SizedBox(12),
          PulseLoadingButton(
            text: 'Submit Application',
            onPressed: () async {
              await Future.delayed(const Duration(seconds: 2));
              return true; // success
            },
          ),
          SizedBox(24),
          Text('Danger variant', sectionLabel),
          SizedBox(12),
          PulseLoadingButton(
            text: 'Delete Account',
            backgroundColor: AppColors.danger,
            foregroundColor: AppColors.white,
            onPressed: () async {
              await Future.delayed(const Duration(seconds: 2));
              return false; // failure — button resets
            },
          ),
          SizedBox(24),
          Text('NOTE: Tap to trigger animation. Returns true = success (hollow ring stays). Returns false = resets.', ...)
        ]),
      );
    }
  }
  ```

- [ ] **Step 2: Update ui_catalog_screen.dart**

  - Add import: `import 'previews/experiments/preview_gradient_backgrounds.dart';`
  - Add import: `import 'previews/experiments/preview_pulse_loading_button.dart';`
  - Update Experiments `count:` from `1` to `3`
  - Add two new `_CatalogItem` entries to the Experiments section:
    ```dart
    _CatalogItem(
      title: 'Gradient Backgrounds',
      route: 'animated mesh / blob / aurora options',
      builder: () => const PreviewGradientBackgrounds(),
    ),
    _CatalogItem(
      title: 'Pulse Loading Button',
      route: 'interactive loading button widget',
      builder: () => const PreviewPulseLoadingButton(),
    ),
    ```

- [ ] **Step 3: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/
  ```

- [ ] **Step 4: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/experiments/preview_pulse_loading_button.dart \
          lib/features/ui_catalog/ui_catalog_screen.dart
  git commit -m "feat(catalog): add Gradient Backgrounds and Pulse Loading Button to Experiments"
  ```

---

## Task 11 — Add Timetable WebView preview + update catalogue

The `TimetableWebViewScreen` has 3 phases: `instructions` (explains how to import from the university portal, shows the intranet URL, step-by-step guide), `webview` (a browser loading the portal — use a static mockup), and `extracting` (circular progress + percentage).

**Files:**
- Create: `lib/features/ui_catalog/previews/timetable/preview_timetable_webview.dart`
- Modify: `lib/features/ui_catalog/ui_catalog_screen.dart`

- [ ] **Step 1: Create the preview**

  Class: `PreviewTimetableWebView extends StatefulWidget`. State: `_ImportPhase _phase = _ImportPhase.instructions`.

  Define `enum _ImportPhase { instructions, webview, extracting }` at the top of the file.

  ```
  Scaffold
  ├── AppBar: 'Import Timetable'
  └── Body: switch(_phase) {
        instructions: _InstructionsView(onNext: () => setState(webview))
        webview:      _WebViewMock(onDetected: () => setState(extracting))
        extracting:   _ExtractingView
      }
  ```

  **_InstructionsView:**
  ```
  Padding(24) ListView:
  ├── Icon(school_rounded, 48, brand)
  ├── SizedBox(16)
  ├── Text 'Import from TAR UMT Portal' titleMedium w700
  ├── SizedBox(8)
  ├── Text 'We'll open the student portal in a browser below. Once you navigate to your timetable page, we'll extract it automatically.' bodyMedium greyDark height:1.5
  ├── SizedBox(24)
  ├── Column: 3 _StepRow widgets
  │   Step 1: login_outlined · 'Log in with your student ID and password'
  │   Step 2: menu_book_outlined · 'Navigate to Academic → My Timetable'
  │   Step 3: auto_awesome · 'We detect the page and extract your schedule'
  ├── SizedBox(8)
  ├── Container(padding:12, bg:info.0.08, border info.0.2, radius:12):
  │   Row: Icon(info_outline info 16) SizedBox(8) Text 'URL: web.tarc.edu.my/portal/login.jsp' 12px greyDark
  ├── SizedBox(32)
  └── FilledButton full-width 'Open Portal' → setState webview
  ```

  **_StepRow:** `Row: Container(24×24 circle bg brand.0.12 child:Text step# 12px brand w700) SizedBox(12) Expanded Text(step description bodyMedium)`.

  **_WebViewMock:**
  ```
  Column:
  ├── Container(height:48, bg:grey.0.05, border-bottom grey):
  │   Row: Icon(lock_outline greyDark 16) SizedBox(8)
  │   Text 'web.tarc.edu.my/portal/login.jsp' bodySmall greyDark
  ├── Expanded Container(bg:grey.0.03):
  │   Center Column:
  │   ├── Icon(web_asset_off_outlined, 48, grey)
  │   ├── SizedBox(12)
  │   ├── Text 'WebView loads here on device' bodyMedium greyDark
  │   ├── SizedBox(8)
  │   └── Text '(Static preview)' 12px grey
  ├── Container(height:48, bg:brand.0.08, border-top brand.0.2, padding:12):
  │   Row: Icon(auto_awesome brand 18) SizedBox(8)
  │   Text 'Watching for timetable page…' bodySmall brand w600
  └── Padding(16): TextButton 'Simulate Timetable Detected →' → onDetected callback
  ```

  **_ExtractingView:**
  ```
  Center Column(mainAxisSize:min):
  ├── CircularProgressIndicator(color:brand, strokeWidth:3)
  ├── SizedBox(24)
  ├── Text 'Extracting your timetable…' titleSmall w600
  ├── SizedBox(8)
  └── Text '14 of 18 entries processed' bodySmall greyDark
  ```

- [ ] **Step 2: Update ui_catalog_screen.dart**

  - Add import: `import 'previews/timetable/preview_timetable_webview.dart';`
  - Find the Timetable `_CatalogSection` block. Update `count:` from `2` to `3`.
  - Add a **third `_CatalogItem`** to the Timetable section's `items:` list — after the existing `PreviewTimetableSync` entry (not after the section, inside the `items:` list):
    ```dart
    _CatalogItem(
      title: 'Timetable Import (WebView)',
      route: '/timetable/import',
      builder: () => const PreviewTimetableWebView(),
    ),
    ```

- [ ] **Step 3: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/
  ```

- [ ] **Step 4: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/timetable/preview_timetable_webview.dart \
          lib/features/ui_catalog/ui_catalog_screen.dart
  git commit -m "feat(catalog): add Timetable Import WebView preview"
  ```

---

## Task 12 — Create preview_app_toast.dart

Demonstrates all 3 AppToast variants (error, success, info) and the stacking behaviour.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_app_toast.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewAppToast extends StatelessWidget`.

  The preview shows static renderings of each toast pill (not the actual Overlay system — those require a Navigator root). Show them as mocked static widgets, stacked as they would appear.

  ```
  Scaffold
  ├── AppBar: 'App Toast System'
  └── Body: ListView(padding: all 20)
      ├── sectionLabel 'Toast Variants'
      ├── SizedBox(12)
      ├── _ToastMock(icon:error_outline, color:danger, msg:'Incorrect email or password')
      ├── SizedBox(8)
      ├── _ToastMock(icon:check_circle_outline, color:success, msg:'Profile saved successfully')
      ├── SizedBox(8)
      ├── _ToastMock(icon:info_outline, color:info, msg:'Application submitted — awaiting review')
      ├── SizedBox(28)
      ├── sectionLabel 'Stacking (3 simultaneous)'
      ├── SizedBox(12)
      ├── SizedBox(height:200): Stack showing 3 toasts offset vertically
      │   Each subsequent toast: Positioned(top: index * 56, left:0, right:0)
      │   Toast 0 (top): error  'Failed to load events'
      │   Toast 1:        info   'Profile updated'
      │   Toast 2:        success 'Badge earned!'
      ├── SizedBox(28)
      ├── sectionLabel 'Behaviour Notes'
      └── Column(spacing:8) _BulletPoint widgets:
          '• Slides in from top with spring curve (easeOutCubic)'
          '• Auto-dismisses after 2.6 s (max 10 s if re-triggered)'
          '• Tapping a toast dismisses it immediately'
          '• Same message resets hold timer instead of stacking'
          '• Uses Overlay.of(context, rootOverlay:true)'
  ```

  **_ToastMock:**
  ```dart
  Container(
    padding: EdgeInsets.symmetric(horizontal:20, vertical:13),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(100),
      boxShadow: [BoxShadow(color:Colors.black.withValues(alpha:0.18), blurRadius:12, offset:Offset(0,4))],
    ),
    child: Row(mainAxisSize:min, mainAxisAlignment:center):
      Icon(icon, white, 17) SizedBox(8) Text(msg, white, 13px, w600, height:1.3)
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_app_toast.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_app_toast.dart
  git commit -m "feat(catalog): add AppToast overlay preview"
  ```

---

## Task 13 — Create preview_application_detail_sheet.dart

Shows the full `_ApplicationDetailSheet` UI — the bottom sheet a leader sees when they tap an application.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_application_detail_sheet.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewApplicationDetailSheet extends StatelessWidget`.

  Use the "sheet in context" pattern: `Scaffold` body is a `Stack` with a grey background placeholder (showing the applications list behind the sheet) and the sheet widget at the bottom.

  ```
  Scaffold(bg: AppColors.white)
  AppBar: 'Application Detail Sheet'
  Body: Stack
  ├── // Background: faded list (opacity 0.25)
  │   Column: Text 'Applications (3)' + 3 faded card stubs
  └── _MockDetailSheet (full implementation as StatelessWidget)
  ```

  **_MockDetailSheet — replicate the actual _ApplicationDetailSheet layout:**
  ```
  Container(
    decoration: BoxDecoration(
      color: white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      boxShadow: [BoxShadow(blurRadius:24, color:black.0.12, offset:Offset(0,-4))]
    )
  )
  Column(mainAxisSize:min):
  ├── SizedBox(20)
  ├── Drag handle (36×4 radius:2 grey.0.5 centered)
  ├── SizedBox(16)
  ├── ConstrainedBox(maxHeight: 520)
  │   SingleChildScrollView(padding: horiz:20, top:0, bottom:152)
  │   ├── _ApplicantHeader:
  │   │   Row: CircleAvatar(44 bg:brandLight 'A' brand w700 20px) SizedBox(12)
  │   │   Column: 'Ahmad Razif' titleMedium w700 / 'Bachelor of CS · Year 3' bodySmall greyDark
  │   ├── SizedBox(14)
  │   ├── Academic card: Container(border:grey radius:12 padding:14)
  │   │   Row spaceBetween: _Stat('University','TAR UMT') _Stat('Intake','March 2023')
  │   ├── SizedBox(14), Divider, SizedBox(14)
  │   ├── Wrap: FactChip(coffee_rounded 'Moderate · 3–5 hrs/wk' brand) FactChip(flag 'Committee Member' info)
  │   ├── SizedBox(14), Divider, SizedBox(14)
  │   ├── SectionHeader(format_quote_rounded, 'Motivation')
  │   ├── SizedBox(8)
  │   ├── Motivation block: Container(bg brand.0.05, border brand.0.15, radius:12, padding:14)
  │   │   Text motivation string (bodyMedium height:1.55)
  │   ├── SizedBox(16)
  │   ├── SectionHeader(interests_rounded, 'Skills & Interests')
  │   ├── SizedBox(8)
  │   ├── ChipGroup 'Skills' (brand): [Flutter, React, Node.js]
  │   ├── SizedBox(10)
  │   ├── ChipGroup 'Interests' (success): [Technology, Gaming, Open Source]
  │   ├── SizedBox(16)
  │   ├── SectionHeader(link_rounded, 'Portfolio')
  │   └── SizedBox(8)
  │       Container(border:grey radius:12 padding:14):
  │       Row: Icon(open_in_new brand 16) SizedBox(8) Text 'github.com/ahmadrazif' brand bodyMedium
  └── Footer (height:152):
      // Gradient fade top
      Padding(horiz:20 vert:16)
      Row:
        OutlinedButton(Expanded): 'Reject' (fg:danger, border:danger, radius:12, height:52)
        SizedBox(12)
        FilledButton(Expanded): 'Approve' (bg:brand, fg:black, radius:12, height:52)
  ```

  Mock motivation: `"I'm passionate about technology and believe I can contribute significantly to the club's development initiatives. I have experience in Flutter and React, and I'd love to help organise hackathons and technical workshops."`

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_application_detail_sheet.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_application_detail_sheet.dart
  git commit -m "feat(catalog): add Application Detail Sheet overlay preview"
  ```

---

## Task 14 — Create preview_manage_member_sheet.dart

Shows the `ManageMemberSheet` — bottom sheet for promoting/demoting/kicking/suspending/banning a member.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_manage_member_sheet.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewManageMemberSheet extends StatelessWidget`.

  Same "sheet in context" pattern.

  ```
  Scaffold
  AppBar: 'Manage Member Sheet'
  Body: Stack
  ├── Faded members list (grey bg placeholder rows, opacity 0.2)
  └── _MockManageSheet
  ```

  **_MockManageSheet — simplified design for preview clarity (not a pixel-copy of the real widget):**
  ```
  Container(bg white, topRadius:20, shadow)
  Padding(horiz:20, top:12, bottom:32)
  Column(mainAxisSize:min):
  ├── Drag handle (40×4, centered, grey)   ← NOTE: this sheet uses 40px, not 36px
  ├── SizedBox(16)
  ├── Row:
  │   Expanded Column:
  │     'Raj Kumar' titleMedium w700
  │     'Current role: Secretary' bodySmall greyDark
  │   TextButton.icon(person_outline 'View Profile', fg:brand)
  ├── SizedBox(20)
  ├── Text 'Change Role' 11px w700 greyDark letterSpacing:1 (section label)
  ├── SizedBox(8)
  ├── Column: 4 role options (exclude current 'Secretary' + exclude 'President')
  │   [Member, Committee, Treasurer, Vice President]
  │   Each: Container(border:grey radius:12 margin:bottom:8)
  │   Row padding:14: Text role name bodyMedium w500 + Spacer + Icon(chevron_right grey 16)
  ├── SizedBox(20)
  ├── Divider(color:grey)
  ├── SizedBox(12)
  ├── Text 'Actions' 11px w700 greyDark letterSpacing:1
  ├── SizedBox(8)
  ├── _DangerAction(Icons.pause_circle_outlined, 'Suspend Member', danger.0.7)  ← order matches actual screen
  ├── SizedBox(8)
  ├── _DangerAction(Icons.block, 'Ban Member', danger)
  ├── SizedBox(8)
  └── _DangerAction(Icons.person_off_outlined, 'Remove from Club', warning)
  ```

  **_DangerAction:** `Container(border color.0.3, radius:12, padding:14) Row: Icon(icon, 20, color) SizedBox(10) Text(label, bodyMedium w500, color)`.

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_manage_member_sheet.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_manage_member_sheet.dart
  git commit -m "feat(catalog): add Manage Member Sheet overlay preview"
  ```

---

## Task 15 — Create preview_comment_sheet.dart

Shows the `CommentSheet` — bottom sheet with a scrollable comment list and pinned text input at the bottom.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_comment_sheet.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewCommentSheet extends StatelessWidget`.

  ```
  Scaffold
  AppBar: 'Comment Sheet'
  Body: Stack
  ├── Faded post card (opacity 0.2)
  └── _MockCommentSheet
  ```

  **_MockCommentSheet:**
  ```
  Container(bg white, topRadius:20, shadow, height:500)
  Column:
  ├── Padding(horiz:16 vert:12): Row:
  │   Text 'Comments (4)' titleSmall w700
  │   Spacer + Icon(close greyDark 20)
  ├── Divider(grey)
  ├── Expanded ListView: 4 comment rows
  └── Container(border-top grey, padding: horiz:12 vert:8 + bottom safe area):
      Row:
      ├── CircleAvatar(radius:16, bg:brand, child:'A' 12px w700 white)
      ├── SizedBox(8)
      ├── Expanded TextField(hintText:'Write a comment…', maxLines:1,
      │   border:OutlineInputBorder(radius:20, borderSide grey.0.5))
      └── SizedBox(4) + IconButton(send_rounded brand 22)
  ```

  **Comment row:**
  ```
  Padding(horiz:16 vert:10)
  Row(crossAxisAlignment:start):
  ├── CircleAvatar(radius:16, bg:brandLight, child:initial brand w700 12px)
  ├── SizedBox(10)
  └── Expanded Column:
      ├── Row: Text name bodySmall w700 + SizedBox(6) + Text '2h ago' 11px greyDark
      ├── SizedBox(4)
      └── Text comment bodyMedium height:1.4
  ```

  4 mock comments:
  ```
  Sarah Lim     2h  'This sounds amazing! Looking forward to it 🎉'
  Raj Kumar     3h  'Will there be food? Asking for a friend 😂'
  Wei Ling      4h  'Count me in! Already submitted my registration.'
  John Tan      1d  'Great initiative by the club. Highly recommend everyone join!'
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_comment_sheet.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_comment_sheet.dart
  git commit -m "feat(catalog): add Comment Sheet overlay preview"
  ```

---

## Task 16 — Create preview_report_sheet.dart

Shows the `ReportSheet` — reason radio list + optional details textarea.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_report_sheet.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewReportSheet extends StatefulWidget`. State: `String? _selected`.

  ```
  Scaffold
  AppBar: 'Report Sheet'
  Body: Stack
  ├── Faded post card (opacity 0.2)
  └── _MockReportSheet
  ```

  **_MockReportSheet:**
  ```
  Container(bg white, topRadius:20, shadow, padding: horiz:20 top:16 bottom:32)
  Column(mainAxisSize:min):
  ├── Drag handle
  ├── SizedBox(12)
  ├── Text 'Report Content' titleMedium w700
  ├── SizedBox(4)
  ├── Text 'Help keep CLUBSO safe. We review all reports.' bodySmall greyDark
  ├── SizedBox(16)
  ├── Column: 6 reason options (radio-style tappable rows)
  │   Reasons: ['Spam or misleading', 'Harassment or bullying',
  │             'Inappropriate content', 'Hate speech', 'Misinformation', 'Other']
  │   Each row: InkWell(setState _selected) padding:vert:12
  │   Row: Radio(active:_selected==reason, color:brand) SizedBox(10) Text reason bodyMedium
  │   Divider below each (except last)
  │   Default selected: 'Spam or misleading'
  ├── SizedBox(16)
  ├── TextField(hintText:'Additional details (optional)', maxLines:3,
  │   decoration: OutlineInputBorder(radius:12) labelText:'Details')
  ├── SizedBox(20)
  └── FilledButton full-width 'Submit Report' (bg:danger fg:white radius:12 height:52)
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_report_sheet.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_report_sheet.dart
  git commit -m "feat(catalog): add Report Sheet overlay preview"
  ```

---

## Task 17 — Create preview_suspension_appeal_sheet.dart

Shows `SuspensionAppealSheet` — suspension notice + appeal text input.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_suspension_appeal_sheet.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewSuspensionAppealSheet extends StatelessWidget`.

  ```
  Scaffold
  AppBar: 'Suspension Appeal Sheet'
  Body: Stack
  ├── Faded club screen background (opacity 0.2)
  └── _MockAppealSheet
  ```

  **_MockAppealSheet:**
  ```
  Container(bg white, topRadius:20, shadow, padding: horiz:20 top:16 bottom:32)
  Column(mainAxisSize:min):
  ├── Drag handle
  ├── SizedBox(16)
  ├── Container(padding:14, bg:warning.0.08, border warning.0.2, radius:12):
  │   Row(crossAxisAlignment:start):
  │   Icon(warning_amber_rounded warning 20) SizedBox(10)
  │   Expanded Column:
  │     Text 'Membership Suspended' bodyMedium w700
  │     SizedBox(4)
  │     Text 'You are suspended from Tech Society until 1 Apr 2025. Reason: Violation of club code of conduct.' bodySmall greyDark height:1.4
  ├── SizedBox(20)
  ├── Text 'Submit an Appeal' titleSmall w700
  ├── SizedBox(4)
  ├── Text 'Explain why you believe this decision should be reconsidered. The club leader will review your appeal.' bodySmall greyDark
  ├── SizedBox(12)
  ├── TextField(hintText:'Write your appeal here…', maxLines:5,
  │   decoration: OutlineInputBorder(radius:12) minLines:4)
  ├── SizedBox(20)
  └── FilledButton full-width 'Submit Appeal' (bg:brand fg:black radius:12 height:52)
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_suspension_appeal_sheet.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_suspension_appeal_sheet.dart
  git commit -m "feat(catalog): add Suspension Appeal Sheet overlay preview"
  ```

---

## Task 18 — Create preview_checkin_overlay.dart

Shows the full-screen check-in celebration overlay from `DigitalIdScreen`.

**Files:**
- Create: `lib/features/ui_catalog/previews/overlays/preview_checkin_overlay.dart`

- [ ] **Step 1: Create the file**

  Class: `PreviewCheckinOverlay extends StatefulWidget`. State: `_showOverlay = true`.

  ```
  Scaffold
  AppBar: 'Check-In Overlay'
  Body: Stack
  ├── // Mock Digital ID screen background (dimmed, opacity 0.4)
  │   Container(bg black, Center child: _MockIdCardStub)
  └── if _showOverlay: _CheckedInOverlay + TextButton to dismiss
  ```

  **_CheckedInOverlay (exact copy of real widget — no animations in static preview, just shown at rest):**
  ```
  Container(color: Colors.black87, expand)
  Center Column(mainAxisSize:min):
  ├── Container(padding:24, shape:circle, color:brand):
  │   Icon(check, black, 56)
  ├── SizedBox(24)
  ├── Text 'Checked In!' headlineSmall w700 white
  ├── SizedBox(8)
  ├── Text 'Annual Hackathon 2025' bodyLarge grey textAlign:center
  ├── SizedBox(32)
  └── TextButton 'Dismiss (preview)' (fg: white.0.6, onPressed: setState _showOverlay=false)
  ```

  **_MockIdCardStub (the background that's visible before overlay):**
  ```
  Container(320×200 radius:20, border white.0.12, bg white.0.08):
  Center Text 'Digital ID Card' bodySmall white.0.4
  ```

  When overlay is dismissed (`_showOverlay = false`), show a prompt:
  ```
  Center Column:
  ├── Icon(check_circle_outline, 48, success)
  ├── SizedBox(12)
  ├── Text 'Overlay dismissed' bodyLarge
  └── TextButton 'Show again' → setState _showOverlay=true
  ```

- [ ] **Step 2: Analyze**

  ```bash
  flutter analyze lib/features/ui_catalog/previews/overlays/preview_checkin_overlay.dart
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add lib/features/ui_catalog/previews/overlays/preview_checkin_overlay.dart
  git commit -m "feat(catalog): add Check-In Overlay preview"
  ```

---

## Task 19 — Add Overlays & Sheets section to catalogue

Final catalogue wiring: add all 7 overlay imports and a new `_CatalogSection`.

**Files:**
- Modify: `lib/features/ui_catalog/ui_catalog_screen.dart`

- [ ] **Step 1: Add imports**

  Add after the AI Assistant import block:
  ```dart
  // Previews — Overlays & Sheets
  import 'previews/overlays/preview_app_toast.dart';
  import 'previews/overlays/preview_application_detail_sheet.dart';
  import 'previews/overlays/preview_manage_member_sheet.dart';
  import 'previews/overlays/preview_comment_sheet.dart';
  import 'previews/overlays/preview_report_sheet.dart';
  import 'previews/overlays/preview_suspension_appeal_sheet.dart';
  import 'previews/overlays/preview_checkin_overlay.dart';
  ```

- [ ] **Step 2: Add new section to the ListView**

  Find the closing `),` of the Notifications `_CatalogSection` block (the section with `title: 'Notifications'`). Insert the new section immediately after it, before the AI Assistant section:
  ```dart
  // ── Overlays & Sheets ──────────────────────────────────
  _CatalogSection(
    title: 'Overlays & Sheets',
    count: 7,
    items: [
      _CatalogItem(
        title: 'App Toast System',
        route: 'error · success · info pills',
        builder: () => const PreviewAppToast(),
      ),
      _CatalogItem(
        title: 'Application Detail Sheet',
        route: 'leader reviews application',
        builder: () => const PreviewApplicationDetailSheet(),
      ),
      _CatalogItem(
        title: 'Manage Member Sheet',
        route: 'role change · kick · suspend · ban',
        builder: () => const PreviewManageMemberSheet(),
      ),
      _CatalogItem(
        title: 'Comment Sheet',
        route: 'post comments bottom sheet',
        builder: () => const PreviewCommentSheet(),
      ),
      _CatalogItem(
        title: 'Report Sheet',
        route: 'report post or comment',
        builder: () => const PreviewReportSheet(),
      ),
      _CatalogItem(
        title: 'Suspension Appeal Sheet',
        route: 'appeal club suspension',
        builder: () => const PreviewSuspensionAppealSheet(),
      ),
      _CatalogItem(
        title: 'Check-In Overlay',
        route: 'digital ID scan success',
        builder: () => const PreviewCheckinOverlay(),
      ),
    ],
  ),
  ```

- [ ] **Step 3: Final analyze of full UI catalog**

  ```bash
  flutter analyze lib/features/ui_catalog/
  ```
  Expected: 0 errors, 0 warnings.

- [ ] **Step 4: Commit**

  ```bash
  git add lib/features/ui_catalog/ui_catalog_screen.dart
  git commit -m "feat(catalog): add Overlays & Sheets section with 7 entries"
  ```

---

## Final Summary

| # | Task | Files |
|---|------|-------|
| 1 | Remove Post Detail | ui_catalog_screen.dart |
| 2 | Rewrite club apply | preview_club_apply.dart |
| 3 | Rewrite leader applications | preview_leader_applications.dart |
| 4 | Rewrite club members | preview_club_members.dart |
| 5 | Rewrite my events | preview_my_events.dart |
| 6 | Rewrite digital ID | preview_digital_id.dart |
| 7 | Rewrite public profile | preview_public_profile.dart |
| 8 | Rewrite feed | preview_feed.dart |
| 9 | Rewrite create event | preview_create_event.dart |
| 10 | Add pulse button + update experiments | preview_pulse_loading_button.dart + catalog |
| 11 | Add timetable webview | preview_timetable_webview.dart + catalog |
| 12 | AppToast preview | preview_app_toast.dart |
| 13 | Application Detail Sheet | preview_application_detail_sheet.dart |
| 14 | Manage Member Sheet | preview_manage_member_sheet.dart |
| 15 | Comment Sheet | preview_comment_sheet.dart |
| 16 | Report Sheet | preview_report_sheet.dart |
| 17 | Suspension Appeal Sheet | preview_suspension_appeal_sheet.dart |
| 18 | Check-In Overlay | preview_checkin_overlay.dart |
| 19 | Wire Overlays & Sheets to catalogue | ui_catalog_screen.dart |
