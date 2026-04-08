library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_chips.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/profile_provider.dart';

// ── Predefined options ────────────────────────────────────────────────────────

const _kSkillTags = [
  'Leadership',
  'Public Speaking',
  'Graphic Design',
  'Programming',
  'Video Editing',
  'Photography',
  'Event Planning',
  'Writing',
  'Research',
  'Marketing',
  'Teaching',
  'Project Management',
  'Social Media',
  'Music Production',
  'Data Analysis',
  'UI/UX Design',
];

const _kYears = ['Year 1', 'Year 2', 'Year 3', 'Year 4'];
const _kSemesters = ['Semester 1', 'Semester 2', 'Semester 3'];

// ─────────────────────────────────────────────────────────────────────────────

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _usernameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _portfolioController;
  late final TextEditingController _studentIdController;

  late List<String> _selectedInterests;
  late List<String> _selectedSkillTags;

  int? _selectedYear;
  int? _selectedSemester;

  bool _isUploadingAvatar = false;

  static final _usernameRegex = RegExp(r'^[a-z0-9_]{3,20}$');

  String? get _usernameError {
    final v = _usernameController.text;
    if (v.isEmpty) return null;
    if (!_usernameRegex.hasMatch(v)) {
      return '3\u201320 chars: lowercase letters, numbers, underscores only';
    }
    return null;
  }

  bool get _isFormValid => _usernameError == null;
  bool get _isInterestCountValid =>
      InterestCatalog.isValidSelectionCount(_selectedInterests.length);

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider).profile;
    _usernameController = TextEditingController(text: profile?.username ?? '');
    _phoneController = TextEditingController(text: profile?.phoneNumber ?? '');
    _bioController = TextEditingController(text: profile?.bio ?? '');
    _portfolioController = TextEditingController(
      text: profile?.portfolioUrl ?? '',
    );
    _studentIdController = TextEditingController(
      text: profile?.studentId ?? '',
    );
    _selectedInterests = List.of(profile?.interests ?? []);
    _selectedSkillTags = List.of(profile?.skillTags ?? []);
    _selectedYear = profile?.yearOfStudy;
    _selectedSemester = profile?.semester;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _portfolioController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file == null) return;

    setState(() => _isUploadingAvatar = true);
    try {
      final ok = await ref
          .read(profileProvider.notifier)
          .uploadAvatar(file: File(file.path));
      if (!ok && mounted) {
        AppToast.showError(context, 'Upload failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _showPicker(
    String title,
    List<String> options,
    String current,
    ValueChanged<String> onPick,
  ) async {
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
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...options.map(
            (opt) => ListTile(
              dense: true,
              title: Text(opt, style: const TextStyle(fontSize: 15)),
              trailing: opt == current
                  ? const Icon(Icons.check, color: AppColors.brand, size: 16)
                  : null,
              onTap: () {
                onPick(opt);
                Navigator.pop(ctx);
              },
            ),
          ),
          SizedBox(height: MediaQuery.of(ctx).viewInsets.bottom + 16),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_isFormValid) return;
    if (!_isInterestCountValid) {
      AppToast.showError(
        context,
        'Please choose ${InterestCatalog.minSelection}\u2013${InterestCatalog.maxSelection} interests.',
      );
      return;
    }

    final studentId = _studentIdController.text.trim();
    final ok = await ref
        .read(profileProvider.notifier)
        .updateProfile(
          username: _usernameController.text.trim().isEmpty
              ? null
              : _usernameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          bio: _bioController.text.trim(),
          studentIdNumber: studentId.isEmpty ? null : studentId,
          portfolioUrl: _portfolioController.text.trim().isEmpty
              ? null
              : _portfolioController.text.trim(),
          interests: _selectedInterests,
          skillTags: _selectedSkillTags,
          yearOfStudy: _selectedYear,
          semester: _selectedSemester,
        );
    if (ok && mounted) {
      AppToast.showSuccess(context, 'Profile updated');
      context.pop();
    }
  }

  void _toggleInterest(String tag) {
    if (_selectedInterests.contains(tag)) {
      setState(() => _selectedInterests.remove(tag));
      return;
    }
    if (_selectedInterests.length >= InterestCatalog.maxSelection) {
      AppToast.showError(
        context,
        'You can choose up to ${InterestCatalog.maxSelection} interests.',
      );
      return;
    }
    setState(() => _selectedInterests.add(tag));
  }

  // Borderless InputDecoration for use inside section cards.
  static InputDecoration _inlineDecoration({
    String? hintText,
    String? errorText,
  }) =>
      InputDecoration(
        hintText: hintText,
        errorText: errorText,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        filled: false,
        counterText: '',
      );

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final profile = state.profile;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    ref.listen(profileProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: state.isLoading || !_isFormValid ? null : _save,
              child: state.isLoading
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _isFormValid
                            ? AppColors.brand
                            : AppColors.greyDark,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Avatar ──────────────────────────────────────────────────────
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _isUploadingAvatar ? null : _pickAndUploadAvatar,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: AppColors.brandLight,
                          backgroundImage: profile?.avatarUrl != null
                              ? CachedNetworkImageProvider(profile!.avatarUrl!)
                              : null,
                          child: profile?.avatarUrl == null
                              ? Text(
                                  (profile?.fullName.isNotEmpty == true)
                                      ? profile!.fullName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.white,
                                  ),
                                )
                              : null,
                        ),
                        if (_isUploadingAvatar)
                          const Positioned.fill(
                            child: CircleAvatar(
                              backgroundColor: Colors.black38,
                              child: CircularProgressIndicator(
                                color: AppColors.white,
                                strokeWidth: 2,
                              ),
                            ),
                          )
                        else
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.surfaceDark
                                    : AppColors.black,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.dividerDark
                                      : AppColors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_outlined,
                                size: 13,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile?.fullName ?? '',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Name cannot be changed',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Personal ────────────────────────────────────────────────────
            const _SectionLabel('Personal'),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                _CardFieldRow(
                  label: 'Username',
                  child: TextField(
                    controller: _usernameController,
                    onChanged: (_) => setState(() {}),
                    decoration: _inlineDecoration(
                      hintText: 'e.g. john_doe',
                      errorText: _usernameError,
                    ),
                  ),
                ),
                _CardFieldRow(
                  label: 'Phone',
                  child: TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: _inlineDecoration(
                      hintText: 'Your phone number',
                    ),
                  ),
                ),
                _CardFieldRow(
                  label: 'About',
                  child: TextField(
                    controller: _bioController,
                    maxLines: null,
                    maxLength: 200,
                    decoration: _inlineDecoration(
                      hintText: 'Tell others about yourself',
                    ),
                  ),
                ),
                _CardFieldRow(
                  label: 'Portfolio / LinkedIn',
                  child: TextField(
                    controller: _portfolioController,
                    keyboardType: TextInputType.url,
                    decoration: _inlineDecoration(hintText: 'https://'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Academic ────────────────────────────────────────────────────
            const _SectionLabel('Academic'),
            const SizedBox(height: 8),
            _SectionCard(
              isDark: isDark,
              children: [
                _CardFieldRow(
                  label: 'Student ID',
                  child: TextField(
                    controller: _studentIdController,
                    decoration: _inlineDecoration(
                      hintText: 'e.g. 21WMR10001',
                    ),
                  ),
                ),
                _CardPickerRow(
                  label: 'Academic Year',
                  value: _selectedYear != null ? 'Year $_selectedYear' : null,
                  placeholder: 'Select year',
                  onTap: () => _showPicker(
                    'Academic Year',
                    _kYears,
                    _selectedYear != null ? 'Year $_selectedYear' : '',
                    (v) {
                      final n = int.tryParse(
                        v.replaceAll(RegExp(r'[^0-9]'), ''),
                      );
                      setState(() => _selectedYear = n);
                    },
                  ),
                ),
                _CardPickerRow(
                  label: 'Semester',
                  value: _selectedSemester != null
                      ? 'Semester $_selectedSemester'
                      : null,
                  placeholder: 'Select semester',
                  onTap: () => _showPicker(
                    'Semester',
                    _kSemesters,
                    _selectedSemester != null
                        ? 'Semester $_selectedSemester'
                        : '',
                    (v) {
                      final n = int.tryParse(
                        v.replaceAll(RegExp(r'[^0-9]'), ''),
                      );
                      setState(() => _selectedSemester = n);
                    },
                  ),
                ),
                if (profile?.faculty != null && profile!.faculty!.isNotEmpty)
                  _CardReadOnlyRow(
                    label: 'Faculty',
                    value: profile.faculty!,
                    isDark: isDark,
                  ),
                if (profile?.programme != null &&
                    profile!.programme!.isNotEmpty)
                  _CardReadOnlyRow(
                    label: 'Programme',
                    value: profile.programme!,
                    isDark: isDark,
                  ),
              ],
            ),
            if (profile?.faculty != null || profile?.programme != null) ...[
              const SizedBox(height: 6),
              Text(
                'Faculty and programme cannot be changed after registration.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // ── Interests ───────────────────────────────────────────────────
            const _SectionLabel('Interests'),
            const SizedBox(height: 4),
            Text(
              'Select ${InterestCatalog.minSelection}\u2013${InterestCatalog.maxSelection} interests.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 12),
            _ChipSelector(
              options: InterestCatalog.options,
              selected: _selectedInterests,
              onToggle: _toggleInterest,
            ),
            const SizedBox(height: 24),

            // ── Skills ──────────────────────────────────────────────────────
            const _SectionLabel('Skills'),
            const SizedBox(height: 4),
            Text(
              'Pick skills you can contribute to clubs.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 12),
            _ChipSelector(
              options: _kSkillTags,
              selected: _selectedSkillTags,
              onToggle: (tag) => setState(() {
                _selectedSkillTags.contains(tag)
                    ? _selectedSkillTags.remove(tag)
                    : _selectedSkillTags.add(tag);
              }),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ── Layout Widgets ────────────────────────────────────────────────────────────

/// Uppercase, letter-spaced section header.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        letterSpacing: 1.1,
        fontWeight: FontWeight.w600,
        color: AppColors.greyDark,
      ),
    );
  }
}

/// Bordered section container with thin dividers between rows.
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

/// Editable field row: small label above, borderless TextField below.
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

/// Tappable picker row: label above, selected value + chevron.
class _CardPickerRow extends StatelessWidget {
  const _CardPickerRow({
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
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
                  Text(
                    hasValue ? value! : placeholder,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: hasValue ? null : AppColors.greyDark,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.greyDark),
          ],
        ),
      ),
    );
  }
}

/// Read-only row for locked fields — muted background, lock icon.
class _CardReadOnlyRow extends StatelessWidget {
  const _CardReadOnlyRow({
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isDark
          ? AppColors.dividerDark.withValues(alpha: 0.4)
          : AppColors.grey.withValues(alpha: 0.6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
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
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, size: 14, color: AppColors.greyDark),
        ],
      ),
    );
  }
}

// ── Chip Selector ─────────────────────────────────────────────────────────────

class _ChipSelector extends StatelessWidget {
  const _ChipSelector({
    required this.options,
    required this.selected,
    required this.onToggle,
  });

  final List<String> options;
  final List<String> selected;
  final void Function(String tag) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((tag) => SelectionChip(
        label: tag,
        selected: selected.contains(tag),
        onTap: () => onToggle(tag),
      )).toList(),
    );
  }
}
