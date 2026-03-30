import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────
const _kName = 'Ahmad Faiz bin Abdullah';
const _kBio =
    'Passionate about technology and innovation. Active in CS Society and Drama Club.';
const _kProgram = 'Bachelor of Computer Science';
const _kFaculty = 'Faculty of Computing & Information Technology';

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

class PreviewEditProfile extends StatefulWidget {
  const PreviewEditProfile({super.key});

  @override
  State<PreviewEditProfile> createState() => _PreviewEditProfileState();
}

class _PreviewEditProfileState extends State<PreviewEditProfile> {
  late final TextEditingController _usernameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;
  late final TextEditingController _portfolioController;
  late final TextEditingController _studentIdController;

  final List<String> _selectedInterests = ['Technology', 'Programming'];
  final List<String> _selectedSkillTags = ['Programming', 'Leadership'];
  String? _selectedYear = 'Year 3';
  String? _selectedSemester = 'Semester 1';

  static final _usernameRegex = RegExp(r'^[a-z0-9_]{3,20}$');

  String? get _usernameError {
    final v = _usernameController.text;
    if (v.isEmpty) return null;
    if (!_usernameRegex.hasMatch(v)) {
      return '3–20 chars: lowercase letters, numbers, underscores only';
    }
    return null;
  }

  bool get _isFormValid => _usernameError == null;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: 'ahmad_faiz');
    _phoneController = TextEditingController(text: '012-3456789');
    _bioController = TextEditingController(text: _kBio);
    _portfolioController = TextEditingController(
      text: 'https://linkedin.com/in/ahmadfahiz',
    );
    _studentIdController = TextEditingController(text: '22WMR08765');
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          TextButton(
            onPressed: _isFormValid
                ? () => Navigator.of(context).pop()
                : null,
            child: Text(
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
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: AppColors.brandLight,
                    child: Text(
                      _kName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.white,
                      ),
                    ),
                  ),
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
            const SizedBox(height: 8),

            // ── Name (read-only) ─────────────────────────────────────────────
            Center(
              child: Text(
                _kName,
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
              value: _selectedYear,
              icon: Icons.school_outlined,
              onTap: () => _showPicker(
                'Academic Year',
                _kYears,
                _selectedYear ?? '',
                (v) => setState(() => _selectedYear = v),
              ),
            ),
            const SizedBox(height: 12),

            // Semester (editable dropdown)
            _DropdownTile(
              label: 'Semester',
              value: _selectedSemester,
              icon: Icons.calendar_today_outlined,
              onTap: () => _showPicker(
                'Semester',
                _kSemesters,
                _selectedSemester ?? '',
                (v) => setState(() => _selectedSemester = v),
              ),
            ),
            const SizedBox(height: 12),

            // Faculty (read-only)
            _ReadOnlyField(
              label: 'Faculty',
              value: _kFaculty,
              icon: Icons.account_balance_outlined,
            ),
            const SizedBox(height: 12),

            // Programme (read-only)
            _ReadOnlyField(
              label: 'Programme',
              value: _kProgram,
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 4),
            Text(
              'Faculty and programme cannot be changed after registration.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.greyDark,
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
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
