library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/pulse_loading_button.dart';
import '../providers/providers.dart';
import '../../profile/providers/profile_provider.dart';

// ─── Commitment level options ──────────────────────────────────────────────

typedef _CommitmentOption = ({String value, String label, String subtitle});

const List<_CommitmentOption> _commitmentOptions = [
  (value: 'casual', label: 'Casual', subtitle: '1–2 hrs/week'),
  (value: 'moderate', label: 'Moderate', subtitle: '3–5 hrs/week'),
  (value: 'dedicated', label: 'Dedicated', subtitle: '5+ hrs/week'),
];

// ─── Desired role options ──────────────────────────────────────────────────

typedef _RoleOption = ({String value, String label, String description});

const List<_RoleOption> _roleOptions = [
  (
    value: 'member',
    label: 'General Member',
    description: 'Participate in events and activities',
  ),
  (
    value: 'committee',
    label: 'Committee Member',
    description: 'Help plan and organise events',
  ),
  (
    value: 'secretary',
    label: 'Secretary',
    description: 'Handle correspondence and records',
  ),
  (
    value: 'treasurer',
    label: 'Treasurer',
    description: 'Manage club finances and budgets',
  ),
  (
    value: 'vice_president',
    label: 'Vice President',
    description: 'Support the president in leadership',
  ),
  (
    value: 'president',
    label: 'President',
    description: 'Lead the club and represent it',
  ),
];

// ─── Screen ────────────────────────────────────────────────────────────────

class ClubApplyScreen extends ConsumerStatefulWidget {
  const ClubApplyScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubApplyScreen> createState() => _ClubApplyScreenState();
}

class _ClubApplyScreenState extends ConsumerState<ClubApplyScreen> {
  final _reasonController = TextEditingController();
  final _portfolioController = TextEditingController();
  final _skillController = TextEditingController();

  List<String> _skills = [];
  String? _commitmentLevel;
  String? _desiredRole;

  bool _skillsPrefilled = false;
  bool _portfolioPrefilled = false;
  bool _prefillDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefillFromProfile());
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _portfolioController.dispose();
    _skillController.dispose();
    super.dispose();
  }

  void _prefillFromProfile() {
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;
    setState(() {
      if (_skills.isEmpty && profile.skillTags.isNotEmpty) {
        _skills = List.from(profile.skillTags);
        _skillsPrefilled = true;
      }
      if (_portfolioController.text.isEmpty &&
          profile.portfolioUrl != null &&
          profile.portfolioUrl!.isNotEmpty) {
        _portfolioController.text = profile.portfolioUrl!;
        _portfolioPrefilled = true;
      }
      _prefillDone = true;
    });
  }

  void _addSkill() {
    final skill = _skillController.text.trim();
    if (skill.isNotEmpty && !_skills.contains(skill)) {
      setState(() {
        _skills.add(skill);
        _skillController.clear();
      });
    }
  }

  Future<void> _showRolePicker() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 32,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Desired Role',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ListTile(
            dense: true,
            title: Text(
              'No preference',
              style: TextStyle(fontSize: 15, color: AppColors.greyDark),
            ),
            trailing: _desiredRole == null
                ? const Icon(Icons.check, color: AppColors.brand, size: 16)
                : null,
            onTap: () {
              setState(() => _desiredRole = null);
              Navigator.pop(ctx);
            },
          ),
          ..._roleOptions.map(
            (opt) => ListTile(
              dense: true,
              title: Text(opt.label, style: const TextStyle(fontSize: 15)),
              subtitle: Text(
                opt.description,
                style: const TextStyle(fontSize: 12, color: AppColors.greyDark),
              ),
              trailing: _desiredRole == opt.value
                  ? const Icon(Icons.check, color: AppColors.brand, size: 16)
                  : null,
              onTap: () {
                setState(() => _desiredRole = opt.value);
                Navigator.pop(ctx);
              },
            ),
          ),
          SizedBox(height: MediaQuery.of(ctx).viewInsets.bottom + 16),
        ],
      ),
    );
  }

  Future<bool> _submit() async {
    if (_reasonController.text.trim().isEmpty) {
      AppToast.showError(context, 'Please tell us why you want to join.');
      return false;
    }
    if (_commitmentLevel == null) {
      AppToast.showError(context, 'Please select your commitment level.');
      return false;
    }
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return false;

    final ok = await ref.read(clubApplyProvider.notifier).apply(
      clubId: widget.clubId,
      profileId: profile.profileId,
      reason: _reasonController.text.trim(),
      skillTags: _skills,
      portfolioUrl: _portfolioController.text.trim().isEmpty
          ? null
          : _portfolioController.text.trim(),
      commitmentLevel: _commitmentLevel,
      desiredRole: _desiredRole,
    );

    if (ok && mounted) {
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) {
        AppToast.showSuccess(context, 'Application submitted!');
        context.pop();
      }
    }
    return ok;
  }

  static InputDecoration _inlineDecoration({String? hintText}) =>
      InputDecoration(
        hintText: hintText,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        filled: false,
        counterText: '',
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final anyPrefilled = _skillsPrefilled || _portfolioPrefilled;

    final selectedRole = _desiredRole == null
        ? null
        : _roleOptions.firstWhere((r) => r.value == _desiredRole).label;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apply to Join'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Prefill notice ───────────────────────────────────────────
            if (anyPrefilled && _prefillDone) ...[
              _PrefillBanner(isDark: isDark),
              const SizedBox(height: 20),
            ],

            // ── Motivation ───────────────────────────────────────────────
            _SectionLabel('Motivation', required: true),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                _CardFieldRow(
                  label: 'Why do you want to join?',
                  child: TextField(
                    controller: _reasonController,
                    maxLines: null,
                    minLines: 4,
                    decoration: _inlineDecoration(
                      hintText:
                          'Share what excites you about this club, your goals, and what you hope to contribute\u2026',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Commitment ───────────────────────────────────────────────
            _SectionLabel('Commitment Level', required: true),
            const SizedBox(height: 4),
            Text(
              'How much time can you realistically dedicate per week?',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 12),
            _CommitmentPicker(
              selected: _commitmentLevel,
              onSelect: (v) => setState(() => _commitmentLevel = v),
              isDark: isDark,
            ),
            const SizedBox(height: 24),

            // ── Desired role ─────────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Desired Role', required: false),
                const SizedBox(width: 6),
                Text(
                  'optional',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'You\'ll always start as a member \u2014 this tells us your long-term aspiration.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                _CardPickerRow(
                  value: selectedRole,
                  placeholder: 'No preference',
                  onTap: _showRolePicker,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Skills ───────────────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Skills & Tags', required: false),
                const SizedBox(width: 6),
                Text(
                  'optional',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                if (_skillsPrefilled) ...[
                  const SizedBox(width: 8),
                  const _FromProfileBadge(),
                ],
              ],
            ),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _skillController,
                          decoration: _inlineDecoration(
                            hintText: 'e.g. Graphic Design, Photography\u2026',
                          ),
                          onSubmitted: (_) => _addSkill(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AppFilledButton(
                        onPressed: _addSkill,
                        inline: true,
                        child: const Text('Add'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_skills.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _skills.map((s) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.brand.withValues(alpha: 0.12)
                          : AppColors.brandLight.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.brandDark,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.brandDark,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => setState(() => _skills.remove(s)),
                          child: const Icon(
                            Icons.close,
                            size: 13,
                            color: AppColors.brandDark,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),

            // ── Portfolio ────────────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Portfolio / LinkedIn', required: false),
                const SizedBox(width: 6),
                Text(
                  'optional',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                if (_portfolioPrefilled) ...[
                  const SizedBox(width: 8),
                  const _FromProfileBadge(),
                ],
              ],
            ),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                _CardFieldRow(
                  label: 'URL',
                  child: TextField(
                    controller: _portfolioController,
                    keyboardType: TextInputType.url,
                    decoration: _inlineDecoration(hintText: 'https://'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 36),

            // ── Submit ───────────────────────────────────────────────────
            PulseLoadingButton(
              text: 'Submit Application',
              successText: 'Application sent!',
              failureText: 'Failed \u2014 try again',
              onPressed: _submit,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Section card (same pattern as edit profile) ──────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children, required this.isDark});
  final List<Widget> children;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final borderColor = isDark ? AppColors.dividerDark : AppColors.grey;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1)
                Divider(height: 1, thickness: 0.5, color: borderColor),
            ],
          ],
        ),
      ),
    );
  }
}

class _CardFieldRow extends StatelessWidget {
  const _CardFieldRow({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 5),
          child,
        ],
      ),
    );
  }
}

class _CardPickerRow extends StatelessWidget {
  const _CardPickerRow({
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final String? value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasValue ? value! : placeholder,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: hasValue ? null : AppColors.greyDark,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.greyDark,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Section label ─────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.required = false});
  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            letterSpacing: 1.1,
            fontWeight: FontWeight.w600,
            color: AppColors.greyDark,
          ),
        ),
        if (required)
          const Text(
            ' *',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

// ─── Prefill banner ────────────────────────────────────────────────────────

class _PrefillBanner extends StatelessWidget {
  const _PrefillBanner({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: isDark ? 0.15 : 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppColors.brand.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.brand),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Some fields were pre-filled from your profile. Feel free to update them.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.brand,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── From profile badge ─────────────────────────────────────────────────────

class _FromProfileBadge extends StatelessWidget {
  const _FromProfileBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_outline_rounded, size: 10, color: AppColors.brand),
          SizedBox(width: 3),
          Text(
            'From profile',
            style: TextStyle(
              fontSize: 10,
              color: AppColors.brand,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Commitment picker ─────────────────────────────────────────────────────

class _CommitmentPicker extends StatelessWidget {
  const _CommitmentPicker({
    required this.selected,
    required this.onSelect,
    required this.isDark,
  });

  final String? selected;
  final ValueChanged<String> onSelect;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: _commitmentOptions.asMap().entries.map((entry) {
        final opt = entry.value;
        final isLast = entry.key == _commitmentOptions.length - 1;
        final isSelected = selected == opt.value;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 8),
            child: GestureDetector(
              onTap: () => onSelect(opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brandLight.withValues(alpha: 0.35)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected ? AppColors.brandDark : AppColors.grey,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      opt.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isSelected ? AppColors.brandDark : null,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      opt.subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: isSelected
                            ? AppColors.brandDark.withValues(alpha: 0.7)
                            : AppColors.greyDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
