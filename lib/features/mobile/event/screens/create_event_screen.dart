library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../club/providers/providers.dart';
import '../models/event_model.dart';
import '../models/venue_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';
import '../../profile/providers/profile_provider.dart';

// ── Hardcoded event categories (mirrors spec: Academic, Sports, Social…) ──────

const _kEventCategories = [
  'Academic',
  'Arts & Culture',
  'Community Service',
  'Leadership',
  'Recreation & Sports',
  'Social',
  'Technology',
  'Volunteer',
  'Other',
];

// ── Agenda item holds two controllers ─────────────────────────────────────────

class _AgendaItem {
  _AgendaItem()
    : timeCtrl = TextEditingController(),
      actCtrl = TextEditingController();

  final TextEditingController timeCtrl; // e.g. "0:00-0:10"
  final TextEditingController actCtrl; // e.g. "Ice Breaking"

  void dispose() {
    timeCtrl.dispose();
    actCtrl.dispose();
  }

  bool get isEmpty =>
      timeCtrl.text.trim().isEmpty && actCtrl.text.trim().isEmpty;

  String serialize() => '${timeCtrl.text.trim()} - ${actCtrl.text.trim()}';
}

// ── Screen ────────────────────────────────────────────────────────────────────

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key, required this.clubId, this.templateEvent});

  final String clubId;

  /// When non-null, pre-fills the form from this event (used by "Re-run").
  final EventModel? templateEvent;

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _capacityController = TextEditingController(text: '50');
  final _customVenueController = TextEditingController();

  EventType _type = EventType.event;
  DateTime? _startTime;
  DateTime? _endTime;
  DateTime? _deadline;
  VenueModel? _selectedVenue;
  bool _useCustomVenue = false;
  bool _isOnline = false;

  // New fields
  File? _pickedImage;
  String? _selectedCategory;
  bool _requiresCheckIn = true;
  bool _enableMomentBucket = false;
  final List<_AgendaItem> _agendaItems = [];
  bool _isSubmitting = false;

  // Conflict check
  bool _checkingConflicts = false;
  List<String> _conflictTitles = [];

  @override
  void initState() {
    super.initState();
    final t = widget.templateEvent;
    if (t != null) {
      _titleController.text = t.title;
      _descController.text = t.description;
      _capacityController.text = '${t.capacity}';
      _type = t.eventType;
      _isOnline = t.isOnline;
      _requiresCheckIn = t.requiresCheckIn;
      _selectedCategory = t.categoryName;
      if (!t.isOnline && t.venueName != null && t.venueId == null) {
        _useCustomVenue = true;
        _customVenueController.text = t.venueName!;
      }
      // Pre-fill agenda from template
      if (t.agenda != null && t.agenda!.isNotEmpty) {
        for (final line in t.agenda!.split('\n')) {
          final item = _AgendaItem();
          final dashIdx = line.indexOf(' - ');
          if (dashIdx != -1) {
            item.timeCtrl.text = line.substring(0, dashIdx).trim();
            item.actCtrl.text = line.substring(dashIdx + 3).trim();
          } else {
            item.actCtrl.text = line.trim();
          }
          _agendaItems.add(item);
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _capacityController.dispose();
    _customVenueController.dispose();
    for (final item in _agendaItems) {
      item.dispose();
    }
    super.dispose();
  }

  bool get _isValid =>
      _titleController.text.trim().isNotEmpty &&
      _startTime != null &&
      _endTime != null &&
      _endTime!.isAfter(_startTime!);

  bool get _isBusy {
    final state = ref.read(createEventProvider);
    return state.isLoading || _isSubmitting;
  }

  String? get _effectiveVenueName {
    if (_isOnline) return null;
    if (_useCustomVenue) {
      final t = _customVenueController.text.trim();
      return t.isEmpty ? null : t;
    }
    return _selectedVenue?.name;
  }

  String? get _effectiveVenueId =>
      (!_isOnline && !_useCustomVenue) ? _selectedVenue?.id : null;

  String? _buildAgendaString() {
    final lines = _agendaItems
        .where((i) => !i.isEmpty)
        .map((i) => i.serialize())
        .toList();
    return lines.isEmpty ? null : lines.join('\n');
  }

  // ── Date / time pickers ────────────────────────────────────────────────────

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initialDate = _startTime?.toLocal() ?? now.add(const Duration(days: 1));

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: _startTime?.toLocal() ?? now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _startTime != null
          ? TimeOfDay.fromDateTime(_startTime!)
          : TimeOfDay.now(),
    );
    if (time == null || !mounted) return;

    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    final clamped = (_startTime != null && dt.isAfter(_startTime!))
        ? _startTime!
        : dt;
    setState(() => _deadline = clamped);
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final now = DateTime.now();
    final initialDate = isStart
        ? now.add(const Duration(days: 1))
        : (_startTime?.toLocal() ?? now.add(const Duration(days: 1)));

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final defaultTime = isStart
        ? TimeOfDay.now()
        : (_startTime != null
              ? TimeOfDay.fromDateTime(_startTime!.add(const Duration(hours: 1)))
              : TimeOfDay.now());

    final time = await showTimePicker(
      context: context,
      initialTime: defaultTime,
    );
    if (time == null || !mounted) return;

    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _startTime = dt;
        if (_endTime != null && !_endTime!.isAfter(dt)) _endTime = null;
        if (_deadline != null && _deadline!.isAfter(dt)) _deadline = null;
      } else {
        _endTime = dt;
      }
    });

    if (_effectiveVenueId != null) _checkConflicts();
  }

  // ── Image picker ───────────────────────────────────────────────────────────

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
    );
    if (picked == null || !mounted) return;
    setState(() => _pickedImage = File(picked.path));
  }

  void _removeImage() => setState(() => _pickedImage = null);

  // ── Venue picker ───────────────────────────────────────────────────────────

  Future<void> _openVenuePicker() async {
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

    final result = await showModalBottomSheet<_VenuePickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _VenuePickerSheet(universityId: profile.universityId),
    );
    if (result == null || !mounted) return;

    setState(() {
      if (result.isOnline) {
        _isOnline = true;
        _useCustomVenue = false;
        _selectedVenue = null;
      } else if (result.isCustom) {
        _isOnline = false;
        _useCustomVenue = true;
        _selectedVenue = null;
      } else {
        _isOnline = false;
        _useCustomVenue = false;
        _selectedVenue = result.venue;
      }
      _conflictTitles = [];
    });

    if (_effectiveVenueId != null) _checkConflicts();
  }

  // ── Venue conflict check ───────────────────────────────────────────────────

  Future<void> _checkConflicts() async {
    final venueId = _effectiveVenueId;
    if (venueId == null || _startTime == null || _endTime == null) return;

    setState(() {
      _checkingConflicts = true;
      _conflictTitles = [];
    });
    try {
      final titles = await EventRepository.instance.getVenueConflictTitles(
        venueId: venueId,
        startTime: _startTime!,
        endTime: _endTime!,
      );
      if (mounted) setState(() => _conflictTitles = titles);
    } catch (_) {
      // Non-fatal
    } finally {
      if (mounted) setState(() => _checkingConflicts = false);
    }
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!_isValid || _isBusy) return;
    final profile = ref.read(profileProvider).profile;
    if (profile == null) {
      AppToast.showError(context, 'Profile not loaded. Please try again.');
      return;
    }
    if (profile.universityId.isEmpty) {
      AppToast.showError(
        context,
        'University not detected. Please log out and back in.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final capacity = int.tryParse(_capacityController.text.trim()) ?? 50;

    final event = await ref.read(createEventProvider.notifier).create(
      clubId: widget.clubId,
      createdById: profile.profileId,
      universityId: profile.universityId,
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
      eventType: _type,
      startTime: _startTime!,
      endTime: _endTime!,
      venueId: _effectiveVenueId,
      venueName: _effectiveVenueName,
      isOnline: _isOnline,
      capacity: capacity,
      requiresCheckIn: _requiresCheckIn,
      registrationDeadline: _deadline,
      categoryName: _selectedCategory,
      agenda: _buildAgendaString(),
    );

    if (event == null) {
      setState(() => _isSubmitting = false);
      return;
    }

    // Upload banner image (best-effort — failure doesn't block)
    if (_pickedImage != null) {
      try {
        await EventRepository.instance.uploadEventImage(
          eventId: event.id,
          file: _pickedImage!,
        );
      } catch (_) {
        if (mounted) {
          AppToast.showInfo(
            context,
            'Event created, but image upload failed. You can add it later.',
          );
        }
      }
    }

    // Create MomentBucket if enabled
    if (_enableMomentBucket && _requiresCheckIn) {
      try {
        await EventRepository.instance.createMomentBucket(
          eventId: event.id,
          createdById: profile.profileId,
        );
      } catch (_) {
        // Non-fatal
      }
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
      AppToast.showSuccess(
        context,
        'Event created! Submit for approval when ready.',
      );
      context.pop();
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createEventProvider);
    final theme = Theme.of(context);
    final busy = state.isLoading || _isSubmitting;

    // ── Role guard: committee and above only ─────────────────────────────
    final profile = ref.watch(profileProvider).profile;
    final membershipAsync = profile != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: widget.clubId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final membership = membershipAsync?.asData?.value;
    final isLoading = membershipAsync == null ||
        (membershipAsync.isLoading && membership == null);
    final canCreate = membership?.role.canManageClub ?? false;

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }
    if (!canCreate) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Event')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 56, color: AppColors.greyDark),
                const SizedBox(height: 16),
                Text(
                  'Committee members and above can create events.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    ref.listen(createEventProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.templateEvent != null ? 'Re-run Event' : 'Create Event',
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Event type ──────────────────────────────────────────
            SegmentedButton<EventType>(
              segments: const [
                ButtonSegment(
                  value: EventType.event,
                  label: Text('Event'),
                  icon: Icon(Icons.event),
                ),
                ButtonSegment(
                  value: EventType.volunteer,
                  label: Text('Volunteer'),
                  icon: Icon(Icons.volunteer_activism),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 20),

            // ── Banner image ─────────────────────────────────────────
            _Label('Banner Image'),
            const SizedBox(height: 6),
            _ImagePickerTile(
              pickedFile: _pickedImage,
              onPick: _pickImage,
              onRemove: _removeImage,
            ),
            const SizedBox(height: 16),

            // ── Title ────────────────────────────────────────────────
            _Label('Title *'),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Event title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Description ──────────────────────────────────────────
            _Label('Description'),
            const SizedBox(height: 6),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'What is this event about?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Category ─────────────────────────────────────────────
            _Label('Category'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kEventCategories.map((cat) {
                final selected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(
                    () => _selectedCategory = selected ? null : cat,
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.brand : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.brand : AppColors.grey,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: selected ? AppColors.black : AppColors.greyDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── Start time ───────────────────────────────────────────
            _Label('Start Date & Time *'),
            const SizedBox(height: 6),
            _DateTimeTile(
              value: _startTime,
              hint: 'Select start date & time',
              onTap: () => _pickDateTime(isStart: true),
            ),
            const SizedBox(height: 16),

            // ── End time ─────────────────────────────────────────────
            _Label('End Date & Time *'),
            const SizedBox(height: 6),
            _DateTimeTile(
              value: _endTime,
              hint: 'Select end date & time',
              onTap: () => _pickDateTime(isStart: false),
              note: _startTime != null ? 'Defaults to same date as start' : null,
            ),
            if (_startTime != null &&
                _endTime != null &&
                !_endTime!.isAfter(_startTime!))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'End time must be after start time',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // ── Registration deadline ─────────────────────────────────
            _Label('Registration Deadline (optional)'),
            const SizedBox(height: 4),
            Text(
              _startTime != null
                  ? 'Must be on or before event start. Leave blank to close at start time.'
                  : 'Set start time first. Leave blank to close at event start.',
              style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _DateTimeTile(
                    value: _deadline,
                    hint: 'Closes at event start (default)',
                    onTap: _startTime != null ? () => _pickDeadline() : null,
                  ),
                ),
                if (_deadline != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    tooltip: 'Clear deadline',
                    color: AppColors.greyDark,
                    onPressed: () => setState(() => _deadline = null),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // ── Venue picker ─────────────────────────────────────────
            _Label('Venue'),
            const SizedBox(height: 6),
            _VenueTile(
              selectedVenue: _selectedVenue,
              isOnline: _isOnline,
              isCustom: _useCustomVenue,
              customController: _customVenueController,
              onTap: _openVenuePicker,
              onCustomChanged: (_) => setState(() {}),
            ),

            // ── Conflict warning ─────────────────────────────────────
            if (_checkingConflicts)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Checking for conflicts…',
                      style: TextStyle(fontSize: 12, color: AppColors.greyDark),
                    ),
                  ],
                ),
              ),
            if (!_checkingConflicts && _conflictTitles.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Venue conflict${_conflictTitles.length > 1 ? 's' : ''} detected',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ..._conflictTitles.map(
                      (t) => Text(
                        '• $t',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'The admin will be notified. You can still create this event.',
                      style: TextStyle(fontSize: 11, color: AppColors.greyDark),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // ── Capacity ─────────────────────────────────────────────
            _Label('Capacity *'),
            const SizedBox(height: 6),
            TextField(
              controller: _capacityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.people_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Agenda ───────────────────────────────────────────────
            Row(
              children: [
                const Expanded(child: _Label('Agenda')),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _agendaItems.add(_AgendaItem()));
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Item'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                ),
              ],
            ),
            if (_agendaItems.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 8),
                child: Text(
                  'Optional — add a time-based breakdown of your event.',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.greyDark,
                  ),
                ),
              ),
            ..._agendaItems.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Time slot
                    SizedBox(
                      width: 100,
                      child: TextField(
                        controller: item.timeCtrl,
                        decoration: InputDecoration(
                          hintText: '0:00-0:30',
                          hintStyle: const TextStyle(fontSize: 12),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Activity description
                    Expanded(
                      child: TextField(
                        controller: item.actCtrl,
                        decoration: InputDecoration(
                          hintText: 'Activity description',
                          hintStyle: const TextStyle(fontSize: 12),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Remove button
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      color: AppColors.greyDark,
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        final removed = _agendaItems.removeAt(idx);
                        removed.dispose();
                        setState(() {});
                      },
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),

            // ── Options ──────────────────────────────────────────────
            _Label('Options'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  // Check-in toggle
                  SwitchListTile(
                    value: _requiresCheckIn,
                    onChanged: (v) => setState(() {
                      _requiresCheckIn = v;
                      if (!v) _enableMomentBucket = false;
                    }),
                    title: const Text(
                      'Require Check-in',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      _type == EventType.event
                          ? 'Students check in via QR scan'
                          : 'Manual presence marking by leaders',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.greyDark,
                      ),
                    ),
                    activeColor: AppColors.brand,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  // MomentBucket toggle
                  SwitchListTile(
                    value: _enableMomentBucket,
                    onChanged: _requiresCheckIn
                        ? (v) => setState(() => _enableMomentBucket = v)
                        : null,
                    title: const Text(
                      'Enable MomentBucket',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      _requiresCheckIn
                          ? 'Shared photo album for attendees'
                          : 'Requires check-in to be enabled',
                      style: TextStyle(
                        fontSize: 12,
                        color: _requiresCheckIn
                            ? AppColors.greyDark
                            : AppColors.grey,
                      ),
                    ),
                    activeColor: AppColors.brand,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isValid && !busy ? _submit : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Create Event',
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

// ── Image picker tile ──────────────────────────────────────────────────────────

class _ImagePickerTile extends StatelessWidget {
  const _ImagePickerTile({
    required this.pickedFile,
    required this.onPick,
    required this.onRemove,
  });

  final File? pickedFile;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (pickedFile != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              pickedFile!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: onPick,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit, size: 12, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'Change',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: onPick,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.grey.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.grey,
            style: BorderStyle.solid,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 32, color: AppColors.greyDark),
            SizedBox(height: 6),
            Text(
              'Tap to add a banner image',
              style: TextStyle(fontSize: 12, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Internal widgets ──────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({
    required this.value,
    required this.hint,
    this.onTap,
    this.note,
  });

  final DateTime? value;
  final String hint;
  final VoidCallback? onTap;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.grey),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.greyDark,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: value != null
                  ? Text(
                      DateFormat('EEE, d MMM yyyy · HH:mm').format(value!),
                      style: const TextStyle(color: AppColors.black),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hint,
                          style: const TextStyle(color: AppColors.greyDark),
                        ),
                        if (note != null)
                          Text(
                            note!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.greyDark,
                            ),
                          ),
                      ],
                    ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: AppColors.grey),
          ],
        ),
      ),
    );
  }
}

class _VenueTile extends StatelessWidget {
  const _VenueTile({
    required this.selectedVenue,
    required this.isOnline,
    required this.isCustom,
    required this.customController,
    required this.onTap,
    required this.onCustomChanged,
  });

  final VenueModel? selectedVenue;
  final bool isOnline;
  final bool isCustom;
  final TextEditingController customController;
  final VoidCallback onTap;
  final ValueChanged<String> onCustomChanged;

  @override
  Widget build(BuildContext context) {
    if (isCustom) {
      return TextField(
        controller: customController,
        onChanged: onCustomChanged,
        decoration: InputDecoration(
          hintText: 'Enter custom venue name',
          prefixIcon: const Icon(Icons.location_on_outlined),
          suffixIcon: IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: onTap, // re-opens picker to switch
            tooltip: 'Change venue',
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    final label = isOnline
        ? 'Online / Remote'
        : selectedVenue?.displayName ?? 'Select a venue';
    final sublabel = isOnline ? null : selectedVenue?.locationInfo;
    final icon = isOnline ? Icons.videocam_outlined : Icons.location_on_outlined;
    final hasValue = isOnline || selectedVenue != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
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
              size: 18,
              color: hasValue ? AppColors.brandDark : AppColors.greyDark,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: hasValue ? AppColors.black : AppColors.greyDark,
                    ),
                  ),
                  if (sublabel != null && sublabel.isNotEmpty)
                    Text(
                      sublabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.greyDark,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 16, color: AppColors.grey),
          ],
        ),
      ),
    );
  }
}

// ── Venue picker result ───────────────────────────────────────────────────────

class _VenuePickResult {
  const _VenuePickResult.venue(this.venue) : isOnline = false, isCustom = false;
  const _VenuePickResult.online()
    : venue = null,
      isOnline = true,
      isCustom = false;
  const _VenuePickResult.custom()
    : venue = null,
      isOnline = false,
      isCustom = true;

  final VenueModel? venue;
  final bool isOnline;
  final bool isCustom;
}

// ── Venue picker bottom sheet ─────────────────────────────────────────────────

class _VenuePickerSheet extends ConsumerStatefulWidget {
  const _VenuePickerSheet({required this.universityId});
  final String universityId;

  @override
  ConsumerState<_VenuePickerSheet> createState() => _VenuePickerSheetState();
}

class _VenuePickerSheetState extends ConsumerState<_VenuePickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final venuesAsync = ref.watch(venuesProvider(widget.universityId));
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.93,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                'Select Venue',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search venues…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: venuesAsync.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.brand),
                ),
                error: (e, _) => Center(
                  child: Text(
                    'Could not load venues',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                data: (venues) {
                  final filtered = _query.isEmpty
                      ? venues
                      : venues
                            .where(
                              (v) =>
                                  v.name.toLowerCase().contains(_query) ||
                                  (v.building?.toLowerCase().contains(_query) ??
                                      false) ||
                                  (v.room?.toLowerCase().contains(_query) ??
                                      false),
                            )
                            .toList();

                  return ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      // Special options
                      _SpecialVenueTile(
                        icon: Icons.videocam_outlined,
                        label: 'Online / Remote',
                        subtitle: 'Virtual meeting link',
                        onTap: () => Navigator.pop(
                          context,
                          const _VenuePickResult.online(),
                        ),
                      ),
                      _SpecialVenueTile(
                        icon: Icons.edit_location_alt_outlined,
                        label: 'Custom / Outdoor',
                        subtitle: 'Enter venue name manually',
                        onTap: () => Navigator.pop(
                          context,
                          const _VenuePickResult.custom(),
                        ),
                      ),
                      if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(
                            child: Text(
                              'No venues found',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.greyDark,
                              ),
                            ),
                          ),
                        )
                      else ...[
                        const Divider(height: 16),
                        // Group by building
                        ..._buildGroupedVenues(context, filtered),
                      ],
                      const SizedBox(height: 16),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildGroupedVenues(
    BuildContext context,
    List<VenueModel> venues,
  ) {
    final groups = <String, List<VenueModel>>{};
    for (final v in venues) {
      final key = v.building ?? 'Other';
      groups.putIfAbsent(key, () => []).add(v);
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Text(
            entry.key,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.greyDark,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      );
      for (final venue in entry.value) {
        widgets.add(
          _VenueListTile(
            venue: venue,
            onTap: () => Navigator.pop(context, _VenuePickResult.venue(venue)),
          ),
        );
      }
    }
    return widgets;
  }
}

class _SpecialVenueTile extends StatelessWidget {
  const _SpecialVenueTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.brandLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: AppColors.brandDark, size: 20),
      ),
      title: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: AppColors.greyDark),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: onTap,
    );
  }
}

class _VenueListTile extends StatelessWidget {
  const _VenueListTile({required this.venue, required this.onTap});
  final VenueModel venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.grey.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.meeting_room_outlined,
          color: AppColors.greyDark,
          size: 20,
        ),
      ),
      title: Text(
        venue.name,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        [
          if (venue.room != null) venue.room!,
          if (venue.capacity != null) 'Cap. ${venue.capacity}',
          if (venue.facility != null) venue.facility!,
        ].join(' · '),
        style: const TextStyle(fontSize: 11, color: AppColors.greyDark),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: onTap,
    );
  }
}
