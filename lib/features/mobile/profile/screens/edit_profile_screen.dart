library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/profile_provider.dart';

// ── Predefined options ────────────────────────────────────────────────────────

const _kInterests = [
  'Sports & Fitness',
  'Arts & Culture',
  'Technology',
  'Music',
  'Photography',
  'Gaming',
  'Volunteering',
  'Debate & Public Speaking',
  'Entrepreneurship',
  'Reading',
  'Environmental',
  'Film & Media',
  'Dance',
  'Fashion',
  'Food & Cooking',
  'Travel',
];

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

  // Username: lowercase letters, numbers, underscores, 3–20 chars.
  static final _usernameRegex = RegExp(r'^[a-z0-9_]{3,20}$');

  String? get _usernameError {
    final v = _usernameController.text;
    if (v.isEmpty) return null; // Optional
    if (!_usernameRegex.hasMatch(v)) {
      return '3–20 chars: lowercase letters, numbers, underscores only';
    }
    return null;
  }

  bool get _isFormValid => _usernameError == null;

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
    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ...options.map(
            (opt) => ListTile(
              title: Text(opt),
              trailing: opt == current
                  ? const Icon(Icons.check, color: AppColors.brand, size: 18)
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
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final profile = state.profile;
    final theme = Theme.of(context);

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
          TextButton(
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _isFormValid
                          ? AppColors.brand
                          : AppColors.grey,
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Avatar ──────────────────────────────────────────────────────
            Center(
              child: GestureDetector(
                onTap: _isUploadingAvatar ? null : _pickAndUploadAvatar,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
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
                                fontSize: 32,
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
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── Name (read-only) ─────────────────────────────────────────────
            Center(
              child: Text(
                profile?.fullName ?? '',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Center(
              child: Text(
                'Name cannot be changed',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Username ─────────────────────────────────────────────────────
            TextField(
              controller: _usernameController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Username',
                hintText: 'e.g. john_doe',
                prefixIcon: const Icon(Icons.alternate_email),
                errorText: _usernameError,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                helperText:
                    'Lowercase letters, numbers, underscores · 3–20 chars',
              ),
            ),
            const SizedBox(height: 16),

            // ── Phone ────────────────────────────────────────────────────────
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Bio ──────────────────────────────────────────────────────────
            TextField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'About',
                hintText: 'Tell others about yourself',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Portfolio URL ────────────────────────────────────────────────
            TextField(
              controller: _portfolioController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Portfolio / LinkedIn URL',
                prefixIcon: const Icon(Icons.link_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Academic Info ────────────────────────────────────────────────
            _SectionLabel('Academic Info'),
            const SizedBox(height: 12),

            // Student ID (editable)
            TextField(
              controller: _studentIdController,
              decoration: InputDecoration(
                labelText: 'Student ID Number',
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Year (editable dropdown)
            _DropdownTile(
              label: 'Academic Year',
              value: _selectedYear != null ? 'Year $_selectedYear' : null,
              icon: Icons.school_outlined,
              onTap: () => _showPicker(
                'Academic Year',
                _kYears,
                _selectedYear != null ? 'Year $_selectedYear' : '',
                (v) {
                  final n = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), ''));
                  setState(() => _selectedYear = n);
                },
              ),
            ),
            const SizedBox(height: 12),

            // Semester (editable dropdown)
            _DropdownTile(
              label: 'Semester',
              value: _selectedSemester != null
                  ? 'Semester $_selectedSemester'
                  : null,
              icon: Icons.calendar_today_outlined,
              onTap: () => _showPicker(
                'Semester',
                _kSemesters,
                _selectedSemester != null ? 'Semester $_selectedSemester' : '',
                (v) {
                  final n = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), ''));
                  setState(() => _selectedSemester = n);
                },
              ),
            ),
            const SizedBox(height: 12),

            // Faculty & Programme (read-only — immutable per C8)
            if (profile?.faculty != null && profile!.faculty!.isNotEmpty) ...[
              _ReadOnlyField(
                label: 'Faculty',
                value: profile.faculty!,
                icon: Icons.account_balance_outlined,
              ),
              const SizedBox(height: 12),
            ],
            if (profile?.programme != null &&
                profile!.programme!.isNotEmpty) ...[
              _ReadOnlyField(
                label: 'Programme',
                value: profile.programme!,
                icon: Icons.menu_book_outlined,
              ),
              const SizedBox(height: 4),
              Text(
                'Faculty and programme cannot be changed after registration.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // ── Interests ────────────────────────────────────────────────────
            _SectionLabel('Interests'),
            const SizedBox(height: 4),
            Text(
              'Select all that apply.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 10),
            _ChipSelector(
              options: _kInterests,
              selected: _selectedInterests,
              onToggle: (tag) => setState(() {
                _selectedInterests.contains(tag)
                    ? _selectedInterests.remove(tag)
                    : _selectedInterests.add(tag);
              }),
            ),
            const SizedBox(height: 24),

            // ── Skill Tags ───────────────────────────────────────────────────
            _SectionLabel('Skills'),
            const SizedBox(height: 4),
            Text(
              'Pick skills you can contribute to clubs.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 10),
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

// ── Supporting widgets ────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: AppColors.greyDark,
      ),
    );
  }
}

/// Tap-to-open dropdown tile for year/semester selection.
class _DropdownTile extends StatelessWidget {
  const _DropdownTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasValue = value != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.grey),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: hasValue ? AppColors.greyDark : AppColors.grey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasValue ? value! : label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: hasValue ? null : AppColors.greyDark,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 20,
              color: AppColors.greyDark,
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only display for locked fields (faculty, programme).
class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.grey.withValues(alpha: 0.4),
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.greyDark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(Icons.lock_outline, size: 16, color: AppColors.greyDark),
        ],
      ),
    );
  }
}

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
      children: options.map((tag) {
        final isSelected = selected.contains(tag);
        return GestureDetector(
          onTap: () => onToggle(tag),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.brand : AppColors.grey,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? AppColors.brandDark : Colors.transparent,
              ),
            ),
            child: Text(
              tag,
              style: TextStyle(
                color: isSelected ? AppColors.black : AppColors.greyDark,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
