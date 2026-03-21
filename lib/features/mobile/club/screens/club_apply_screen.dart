library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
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

  Future<void> _submit() async {
    if (_reasonController.text.trim().isEmpty) {
      AppToast.showError(context, 'Please tell us why you want to join.');
      return;
    }
    if (_commitmentLevel == null) {
      AppToast.showError(context, 'Please select your commitment level.');
      return;
    }
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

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
      AppToast.showSuccess(context, 'Application submitted successfully!');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(clubApplyProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    ref.listen(clubApplyProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    final anyPrefilled = _skillsPrefilled || _portfolioPrefilled;

    return Scaffold(
      appBar: AppBar(title: const Text('Apply to Join')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Prefill notice ─────────────────────────────────────────
            if (anyPrefilled && _prefillDone) ...[
              _PrefillBanner(isDark: isDark),
              const SizedBox(height: 20),
            ],

            // ── Motivation ─────────────────────────────────────────────
            _SectionLabel('Why do you want to join?', required: true),
            const SizedBox(height: 8),
            TextField(
              controller: _reasonController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText:
                    'Share what excites you about this club, your goals, and what you hope to contribute…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Commitment level ───────────────────────────────────────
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

            // ── Desired role ───────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Desired Role', required: false),
                const SizedBox(width: 6),
                Text(
                  '(optional)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'You\'ll always start as a member — this tells us your long-term aspiration.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 8),
            _RoleDropdown(
              selected: _desiredRole,
              onSelect: (v) => setState(() => _desiredRole = v),
              isDark: isDark,
            ),
            const SizedBox(height: 24),

            // ── Skills & Tags ──────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Skills & Tags', required: false),
                if (_skillsPrefilled) ...[
                  const SizedBox(width: 8),
                  _FromProfileChip(),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _skillController,
                    decoration: InputDecoration(
                      hintText: 'e.g. Graphic Design, Photography…',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    onSubmitted: (_) => _addSkill(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _addSkill,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.black,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Add'),
                ),
              ],
            ),
            if (_skills.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _skills.map((s) {
                  return Chip(
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    onDeleted: () => setState(() => _skills.remove(s)),
                    deleteIconColor: AppColors.greyDark,
                    backgroundColor: isDark
                        ? AppColors.brand.withValues(alpha: 0.15)
                        : AppColors.brand.withValues(alpha: 0.1),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),

            // ── Portfolio URL ──────────────────────────────────────────
            Row(
              children: [
                _SectionLabel('Portfolio URL', required: false),
                const SizedBox(width: 6),
                Text(
                  '(optional)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                if (_portfolioPrefilled) ...[
                  const SizedBox(width: 8),
                  _FromProfileChip(),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _portfolioController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://…',
                prefixIcon: const Icon(Icons.link_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 36),

            // ── Submit ─────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: state.isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: state.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Submit Application',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ─── Sub-widgets ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (required)
          Text(
            ' *',
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.danger,
              fontWeight: FontWeight.w600,
            ),
          ),
      ],
    );
  }
}

class _FromProfileChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.person_outline_rounded, size: 11, color: AppColors.brand),
          const SizedBox(width: 3),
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

class _PrefillBanner extends StatelessWidget {
  const _PrefillBanner({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.brand.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.brand.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: AppColors.brand,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Some fields have been pre-filled from your profile. Feel free to update them before submitting.',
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
      children: _commitmentOptions.map((opt) {
        final isSelected = selected == opt.value;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 4,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.brand
                      : (isDark
                            ? AppColors.brand.withValues(alpha: 0.08)
                            : AppColors.brand.withValues(alpha: 0.05)),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppColors.brand
                        : AppColors.brand.withValues(alpha: 0.25),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      opt.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isSelected ? AppColors.black : null,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      opt.subtitle,
                      style: TextStyle(
                        fontSize: 10,
                        color: isSelected
                            ? AppColors.black.withValues(alpha: 0.7)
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

// ─── Desired role dropdown ─────────────────────────────────────────────────

class _RoleDropdown extends StatelessWidget {
  const _RoleDropdown({
    required this.selected,
    required this.onSelect,
    required this.isDark,
  });

  final String? selected;
  final ValueChanged<String?> onSelect;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DropdownButtonFormField<String>(
      value: selected,
      hint: const Text('Select a role (optional)'),
      isExpanded: true,
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      items: [
        DropdownMenuItem<String>(
          value: null,
          child: Text(
            'No preference',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
        ),
        ..._roleOptions.map(
          (opt) => DropdownMenuItem<String>(
            value: opt.value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  opt.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  opt.description,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      onChanged: onSelect,
      selectedItemBuilder: (context) => [
        Text(
          'No preference',
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.greyDark),
        ),
        ..._roleOptions.map(
          (opt) => Text(opt.label, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}
