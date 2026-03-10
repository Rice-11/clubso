library;

import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/profile_provider.dart';
import '../repositories/profile_repository.dart';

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
  late final TextEditingController _facultyController;
  late final TextEditingController _programController;
  late final TextEditingController _portfolioController;

  late List<String> _selectedInterests;
  late List<String> _selectedSkillTags;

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
    _facultyController = TextEditingController(text: profile?.faculty ?? '');
    _programController = TextEditingController(text: profile?.programme ?? '');
    _portfolioController = TextEditingController(
      text: profile?.portfolioUrl ?? '',
    );
    _selectedInterests = List.of(profile?.interests ?? []);
    _selectedSkillTags = List.of(profile?.skillTags ?? []);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    _facultyController.dispose();
    _programController.dispose();
    _portfolioController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadAvatar() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file == null) return;

    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

    setState(() => _isUploadingAvatar = true);
    try {
      await ProfileRepository.instance.uploadAvatar(
        profileId: profile.profileId,
        file: File(file.path),
      );
      await ref.read(profileProvider.notifier).loadMyProfile();
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Upload failed: $e');
    } finally {
      setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _save() async {
    if (!_isFormValid) return;
    final ok = await ref
        .read(profileProvider.notifier)
        .updateProfile(
          username: _usernameController.text.trim().isEmpty
              ? null
              : _usernameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
          bio: _bioController.text.trim(),
          faculty: _facultyController.text.trim().isEmpty
              ? null
              : _facultyController.text.trim(),
          program: _programController.text.trim().isEmpty
              ? null
              : _programController.text.trim(),
          portfolioUrl: _portfolioController.text.trim().isEmpty
              ? null
              : _portfolioController.text.trim(),
          interests: _selectedInterests,
          skillTags: _selectedSkillTags,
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
                      color: AppColors.brand,
                      fontWeight: FontWeight.bold,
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
            const SizedBox(height: 24),

            // ── Academic info (read-only) ────────────────────────────────────
            if (profile?.yearOfStudy != null) ...[
              _SectionLabel('Academic Status'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _ReadOnlyChip(
                      label: 'Year ${profile!.yearOfStudy}',
                      icon: Icons.school_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ReadOnlyChip(
                      label: 'Semester ${profile.semester ?? '—'}',
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Auto-calculated from your enrolment date.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ── Bio ──────────────────────────────────────────────────────────
            _SectionLabel('About'),
            const SizedBox(height: 8),
            TextField(
              controller: _bioController,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: 'Tell others about yourself',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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

            // ── Faculty & Program ────────────────────────────────────────────
            _SectionLabel('Academic Details'),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'We advise against changing faculty or program — '
                      'these are set during registration.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _facultyController,
              decoration: InputDecoration(
                labelText: 'Faculty',
                prefixIcon: const Icon(Icons.account_balance_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _programController,
              decoration: InputDecoration(
                labelText: 'Program',
                prefixIcon: const Icon(Icons.menu_book_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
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

class _ReadOnlyChip extends StatelessWidget {
  const _ReadOnlyChip({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.brandLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: AppColors.brand),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.brand,
              fontWeight: FontWeight.w600,
            ),
          ),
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
