/// Design Components Showcase — CLUBSO UI rulebook live preview.
///
/// A scrollable catalogue of every design token and component pattern used
/// across the app. Use this page to review and tweak the design language.
/// Hot-reload the app to see changes live.
///
/// Companion rulebook: docs/ui_design_rules.md
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewDesignComponents extends StatelessWidget {
  const PreviewDesignComponents({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Design Components'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ShowcaseColours(),
          _ShowcaseTypography(),
          _ShowcaseSpacing(),
          _ShowcaseButtons(),
          _ShowcaseInputs(),
          _ShowcaseCards(),
          _ShowcaseListTiles(),
          _ShowcaseChips(),
          _ShowcaseAvatars(),
          _ShowcaseBottomCtaBar(),
          _ShowcaseStates(),
          SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Shared helpers
// ═══════════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: Colors.deepPurple,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.greyDark),
            ),
          ],
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelSmall?.copyWith(color: AppColors.greyDark),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 1. Colour Palette
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseColours extends StatelessWidget {
  const _ShowcaseColours();

  static const _swatches = <({String label, Color color, bool darkText})>[
    (label: 'brand\n#8AB8A0', color: AppColors.brand, darkText: true),
    (label: 'brandDark\n#6B9B7E', color: AppColors.brandDark, darkText: false),
    (label: 'brandLight\n#D4E8DC', color: AppColors.brandLight, darkText: true),
    (label: 'white\n#F8F9FA', color: AppColors.white, darkText: true),
    (label: 'black\n#2D3436', color: AppColors.black, darkText: false),
    (label: 'grey\n#E8EAED', color: AppColors.grey, darkText: true),
    (label: 'greyDark\n#636E72', color: AppColors.greyDark, darkText: false),
    (label: 'danger\n#E74C3C', color: AppColors.danger, darkText: false),
    (label: 'info\n#658BD6', color: AppColors.info, darkText: false),
    (label: 'success\n#27AE60', color: AppColors.success, darkText: false),
    (label: 'warning\n#F39C12', color: AppColors.warning, darkText: true),
    (label: 'award\n#F4B942', color: AppColors.award, darkText: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Colour Palette',
          subtitle: 'All AppColors tokens — use these, never hardcode hex',
        ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 1.1,
          children: [
            for (final s in _swatches)
              Container(
                decoration: BoxDecoration(
                  color: s.color,
                  borderRadius: BorderRadius.circular(12),
                  border: s.color == AppColors.white
                      ? Border.all(color: AppColors.grey)
                      : null,
                ),
                padding: const EdgeInsets.all(8),
                alignment: Alignment.bottomLeft,
                child: Text(
                  s.label,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: s.darkText ? AppColors.black : AppColors.white,
                    height: 1.5,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 2. Typography
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseTypography extends StatelessWidget {
  const _ShowcaseTypography();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Typography',
          subtitle: 'Pretendard — use theme.textTheme.* always',
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TypeRow('headlineLarge', tt.headlineLarge, 'Hero title (login)'),
              _TypeRow('headlineMedium', tt.headlineMedium, 'Page titles'),
              _TypeRow('headlineSmall', tt.headlineSmall, 'Section headers'),
              const Divider(height: 24),
              _TypeRow('titleLarge', tt.titleLarge, 'Card titles'),
              _TypeRow('titleMedium', tt.titleMedium, 'List tile titles'),
              _TypeRow('titleSmall', tt.titleSmall, 'Small card headers'),
              const Divider(height: 24),
              _TypeRow('bodyLarge', tt.bodyLarge, 'Primary body copy'),
              _TypeRow('bodyMedium', tt.bodyMedium, 'Standard body'),
              _TypeRow('bodySmall', tt.bodySmall, 'Supporting / timestamps'),
              const Divider(height: 24),
              _TypeRow('labelLarge', tt.labelLarge, 'Button labels'),
              _TypeRow('labelMedium', tt.labelMedium, 'Chip / tab labels'),
              _TypeRow('labelSmall', tt.labelSmall, 'Badges, micro-labels'),
            ],
          ),
        ),
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow(this.token, this.style, this.use);
  final String token;
  final TextStyle? style;
  final String use;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(flex: 2, child: Text('Aa', style: style)),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  token,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greyDark,
                  ),
                ),
                Text(
                  use,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 9,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 3. Spacing
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseSpacing extends StatelessWidget {
  const _ShowcaseSpacing();

  static const _steps = <({int value, String label})>[
    (value: 4, label: 'Inline gap'),
    (value: 8, label: 'Icon → text'),
    (value: 12, label: 'Between cards'),
    (value: 16, label: 'Page padding / card inner'),
    (value: 20, label: 'Section gap / hero container inner'),
    (value: 24, label: 'Form block gap'),
    (value: 32, label: 'Page bottom clearance'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Spacing',
          subtitle: '4pt grid — all spacing values are multiples of 4',
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              for (final s in _steps)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${s.value}',
                          style: const TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.greyDark,
                          ),
                        ),
                      ),
                      Container(
                        width: s.value.toDouble() * 3.5,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.brand.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.label,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize: 11,
                          color: AppColors.greyDark,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 4. Buttons
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseButtons extends StatelessWidget {
  const _ShowcaseButtons();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Buttons',
          subtitle:
              'One FilledButton per screen. Never use FAB or ElevatedButton.',
        ),

        // Filled
        const _Label('FilledButton — primary CTA (one per screen)'),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text(
              'Primary Action',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Outlined
        const _Label('OutlinedButton — secondary choice'),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Secondary Action',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // TextButton
        const _Label('TextButton — tertiary / ghost'),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: () {},
            child: const Text('Forgot password?'),
          ),
        ),

        const SizedBox(height: 16),

        // Destructive
        const _Label('OutlinedButton — destructive (red)'),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            child: const Text(
              'Leave Club',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Loading
        const _Label('Loading state — keep label, add spinner'),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
              backgroundColor: AppColors.brand,
              disabledBackgroundColor: AppColors.brand,
              disabledForegroundColor: AppColors.black,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.black,
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Submitting…',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Bottom CTA pill
        const _Label(
          '★ Bottom CTA Pill — the flagship pattern. StadiumBorder, pinned via Scaffold.bottomNavigationBar.',
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      backgroundColor: AppColors.brand,
                      foregroundColor: AppColors.black,
                    ),
                    child: const Text(
                      'Apply to Join',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'SafeArea wraps this in production.\nAlways a verb phrase: "Apply to Join", "Register for Event", "Save Changes"',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 10,
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 5. Inputs
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseInputs extends StatefulWidget {
  const _ShowcaseInputs();

  @override
  State<_ShowcaseInputs> createState() => _ShowcaseInputsState();
}

class _ShowcaseInputsState extends State<_ShowcaseInputs> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Inputs',
          subtitle:
              'Always labelText + optional prefixIcon. Theme handles all styling.',
        ),

        const _Label('Default state'),
        const SizedBox(height: 6),
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'University Email',
            hintText: 'student@university.edu.my',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),

        const SizedBox(height: 16),
        const _Label('Password with visibility toggle'),
        const SizedBox(height: 6),
        TextFormField(
          obscureText: _obscure,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_outlined),
            suffixIcon: IconButton(
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),

        const SizedBox(height: 16),
        const _Label('Error state'),
        const SizedBox(height: 6),
        TextFormField(
          initialValue: 'ahmad.razif@gmail.com',
          decoration: const InputDecoration(
            labelText: 'University Email',
            prefixIcon: Icon(Icons.email_outlined),
            errorText: 'Use your university email (e.g. name@tarumt.edu.my)',
          ),
        ),

        const SizedBox(height: 16),
        const _Label('Helper text state'),
        const SizedBox(height: 6),
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'Club Name',
            prefixIcon: Icon(Icons.groups_outlined),
            helperText: 'This will be visible to all students',
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 6. Cards
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseCards extends StatelessWidget {
  const _ShowcaseCards();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Cards',
          subtitle: 'elevation: 0, border: AppColors.grey, radius: 16',
        ),

        const _Label('Standard card (uses Card widget — theme defaults)'),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tech Society',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Technology & Programming',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '42 members · Est. 2019',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),
        const _Label('Tinted hero container (profile header style)'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.brandLight.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.brand,
                child: Text(
                  'AR',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Ahmad Razif',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'ahmad.razif@student.tarumt.edu.my',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        const _Label(
          'Info banner (deep purple = catalog chrome only — use brand tint in app)',
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.brandLight.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.brandDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Applications close on 31 March 2025.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 7. List Tiles
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseListTiles extends StatelessWidget {
  const _ShowcaseListTiles();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'List Tiles',
          subtitle:
              'brandLight bg + brandDark icon in CircleAvatar. Always chevron_right for navigation.',
        ),

        const _Label('Navigation tile (goes to another screen)'),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                leading: const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Icon(
                    Icons.badge_outlined,
                    size: 18,
                    color: AppColors.brandDark,
                  ),
                ),
                title: Text(
                  'My Badges',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '5 badges earned',
                  style: TextStyle(fontSize: 11, color: AppColors.greyDark),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.greyDark,
                ),
                onTap: () {},
              ),
              Divider(height: 1, color: AppColors.grey),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                leading: const CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.brandLight,
                  child: Icon(
                    Icons.qr_code,
                    size: 18,
                    color: AppColors.brandDark,
                  ),
                ),
                title: Text(
                  'Digital ID',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Show your student QR',
                  style: TextStyle(fontSize: 11, color: AppColors.greyDark),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.greyDark,
                ),
                onTap: () {},
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        const _Label('Destructive tile'),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.danger.withValues(alpha: 0.1),
              child: const Icon(
                Icons.logout,
                size: 18,
                color: AppColors.danger,
              ),
            ),
            title: Text(
              'Log Out',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 8. Chips
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseChips extends StatefulWidget {
  const _ShowcaseChips();

  @override
  State<_ShowcaseChips> createState() => _ShowcaseChipsState();
}

class _ShowcaseChipsState extends State<_ShowcaseChips> {
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Chips',
          subtitle: 'FilterChip for toggleable filters. ActionChip for tags.',
        ),

        const _Label('FilterChip — tap to toggle'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final label in [
              'Sports',
              'Technology',
              'Arts',
              'Finance',
              'Environment',
            ])
              FilterChip(
                label: Text(label),
                selected: _selected.contains(label),
                onSelected: (v) => setState(() {
                  if (v) {
                    _selected.add(label);
                  } else {
                    _selected.remove(label);
                  }
                }),
              ),
          ],
        ),

        const SizedBox(height: 12),
        const _Label('ActionChip — single action / label tags'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final entry in [
              ('Leader', Icons.star_outlined),
              ('Member', Icons.person_outlined),
              ('Pending', Icons.hourglass_empty),
            ])
              ActionChip(
                label: Text(entry.$1),
                avatar: Icon(entry.$2, size: 14),
                onPressed: () {},
              ),
          ],
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 9. Avatars
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseAvatars extends StatelessWidget {
  const _ShowcaseAvatars();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Avatars',
          subtitle:
              'brandLight bg always. Initials = first letter of first + last name.',
        ),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            _AvatarItem(
              label: 'List tile\nradius: 18',
              avatar: const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.brandLight,
                child: Text(
                  'AR',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.brandDark,
                  ),
                ),
              ),
            ),
            _AvatarItem(
              label: 'Feed\nradius: 18',
              avatar: const CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.brandLight,
                child: Icon(
                  Icons.groups_outlined,
                  size: 18,
                  color: AppColors.brandDark,
                ),
              ),
            ),
            _AvatarItem(
              label: 'Profile\nradius: 40',
              avatar: const CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.brand,
                child: Text(
                  'AR',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
            _AvatarItem(
              label: 'Image source\n(network)',
              avatar: const CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.brandLight,
                backgroundImage: NetworkImage(
                  'https://i.pravatar.cc/150?img=3',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AvatarItem extends StatelessWidget {
  const _AvatarItem({required this.label, required this.avatar});
  final String label;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        avatar,
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 9,
            color: AppColors.greyDark,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 10. Bottom CTA Bar
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseBottomCtaBar extends StatelessWidget {
  const _ShowcaseBottomCtaBar();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'Bottom CTA Bar',
          subtitle:
              'StadiumBorder (fully rounded). Pinned via Scaffold.bottomNavigationBar + SafeArea.',
        ),

        const _Label('Primary (brand) — default'),
        const SizedBox(height: 6),
        _CtaBarPreview(
          button: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text(
              'Apply to Join',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),

        const SizedBox(height: 12),
        const _Label('Destructive (danger)'),
        const SizedBox(height: 6),
        _CtaBarPreview(
          button: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text(
              'Leave Club',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),

        const SizedBox(height: 12),
        const _Label('Loading state'),
        const SizedBox(height: 6),
        _CtaBarPreview(
          button: FilledButton(
            onPressed: null,
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              backgroundColor: AppColors.brand,
              disabledBackgroundColor: AppColors.brand,
              disabledForegroundColor: AppColors.black,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.black,
                  ),
                ),
                SizedBox(width: 10),
                Text(
                  'Submitting…',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CtaBarPreview extends StatelessWidget {
  const _CtaBarPreview({required this.button});
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(height: 52, child: button),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// 11. States
// ═══════════════════════════════════════════════════════════════════════════

class _ShowcaseStates extends StatelessWidget {
  const _ShowcaseStates();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle(
          'States',
          subtitle: 'All four must be designed for every screen.',
        ),

        // Empty
        const _Label('Empty state'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              const Icon(Icons.inbox_outlined, size: 56, color: AppColors.grey),
              const SizedBox(height: 16),
              Text('No clubs yet', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'Discover clubs to get started.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Loading skeleton
        const _Label('Loading skeleton — mirrors final content shape'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _SkeletonBox(width: 36, height: 36, radius: 18),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBox(width: 120, height: 12, radius: 6),
                      SizedBox(height: 6),
                      _SkeletonBox(width: 80, height: 10, radius: 5),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 14),
              _SkeletonBox(width: double.infinity, height: 12, radius: 6),
              SizedBox(height: 6),
              _SkeletonBox(width: 200, height: 12, radius: 6),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Error
        const _Label('Error state — positive framing, retry action'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 24),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.greyDark),
              const SizedBox(height: 12),
              Text('Couldn\'t load clubs', style: theme.textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                'Check your connection and try again.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Success
        const _Label('Success state — inline, not a new screen'),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.08),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Application submitted! We\'ll notify you when the leader reviews it.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.black,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    this.radius = 4,
  });
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width == double.infinity ? null : width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.grey,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
