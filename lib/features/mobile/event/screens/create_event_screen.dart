library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/errors.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../club/models/club_model.dart';
import '../../club/providers/providers.dart';
import '../models/event_model.dart';
import '../models/venue_model.dart';
import '../providers/providers.dart';
import '../repositories/event_repository.dart';
import '../../profile/providers/profile_provider.dart';

// ── Hardcoded event categories (mirrors spec) ─────────────────────────────────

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

  final TextEditingController timeCtrl;
  final TextEditingController actCtrl;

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
  const CreateEventScreen({
    super.key,
    required this.clubId,
    this.templateEvent,
  });

  final String clubId;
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

  File? _pickedImage;
  String? _selectedCategory;
  bool _requiresCheckIn = true;
  bool _enableMomentBucket = false;
  final List<_AgendaItem> _agendaItems = [];
  bool _isSubmitting = false;

  bool _checkingConflicts = false;
  List<String> _conflictTitles = [];
  String? _conflictErrorMessage;
  bool _didAttemptTemplateVenueResolution = false;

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
      _startTime = t.startTime;
      _endTime = t.endTime;
      if (!t.isOnline &&
          t.venueName != null &&
          t.venueName!.trim().isNotEmpty) {
        _useCustomVenue = true;
        _customVenueController.text = t.venueName!;
      }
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
      _descController.text.trim().isNotEmpty &&
      _startTime != null &&
      _endTime != null &&
      _endTime!.isAfter(_startTime!) &&
      _dateWindowError == null &&
      _roomWindowError == null &&
      !_hasBlockingRoomConflict &&
      !_isConflictCheckPending &&
      !_hasConflictCheckError;

  bool get _isBusy {
    final state = ref.read(createEventProvider);
    return state.isLoading || _isSubmitting;
  }

  String? get _dateWindowError {
    if (_startTime == null) return null;
    final now = DateTime.now();
    final minAllowed = now.add(Duration(days: AppConstants.minEventLeadDays));
    final maxAllowed = now.add(
      Duration(days: AppConstants.maxEventAdvanceDays),
    );
    if (_startTime!.isBefore(minAllowed)) {
      return 'Start must be at least ${AppConstants.minEventLeadDays} days from today.';
    }
    if (_startTime!.isAfter(maxAllowed)) {
      return 'Start cannot be more than ${AppConstants.maxEventAdvanceDays} days from today.';
    }
    return null;
  }

  bool get _isPhysicalVenueBooking =>
      !_isOnline && !_useCustomVenue && _effectiveVenueId != null;

  bool get _hasBlockingRoomConflict =>
      _isPhysicalVenueBooking && _conflictTitles.isNotEmpty;

  bool get _hasConflictCheckError =>
      _isPhysicalVenueBooking && _conflictErrorMessage != null;

  bool get _isConflictCheckPending =>
      _isPhysicalVenueBooking && _checkingConflicts;

  String? get _roomWindowError {
    if (!_isPhysicalVenueBooking || _startTime == null || _endTime == null) {
      return null;
    }

    if (!_endTime!.isAfter(_startTime!)) {
      return 'Event end time must be after start time.';
    }

    final startLocal = _startTime!.toLocal();
    final endLocal = _endTime!.toLocal();
    final startsBeforeOpen =
        startLocal.hour < AppConstants.roomBookingStartHour;
    final endsAfterClose =
        endLocal.hour > AppConstants.roomBookingEndHour ||
        (endLocal.hour == AppConstants.roomBookingEndHour &&
            endLocal.minute > 0);

    if (startsBeforeOpen || endsAfterClose) {
      return 'Room bookings must be within '
          '${AppConstants.roomBookingStartHour.toString().padLeft(2, '0')}:00'
          '–${AppConstants.roomBookingEndHour.toString().padLeft(2, '0')}:00.';
    }

    return null;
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

  Future<void> _resolveTemplateVenueSelection(String universityId) async {
    final template = widget.templateEvent;
    if (template == null || template.isOnline) return;

    final templateVenueId = template.venueId?.trim();
    final templateVenueName = template.venueName?.trim();
    final hasTemplateVenueId =
        templateVenueId != null && templateVenueId.isNotEmpty;
    final hasTemplateVenueName =
        templateVenueName != null && templateVenueName.isNotEmpty;
    if (!hasTemplateVenueId && !hasTemplateVenueName) return;

    try {
      final venues = await EventRepository.instance.getVenues(universityId);

      VenueModel? matchedVenue;
      if (hasTemplateVenueId) {
        for (final venue in venues) {
          if (venue.id == templateVenueId) {
            matchedVenue = venue;
            break;
          }
        }
      }

      if (matchedVenue == null && hasTemplateVenueName) {
        matchedVenue = _matchTemplateVenueByName(venues, templateVenueName);
      }

      if (!mounted) return;
      setState(() {
        if (matchedVenue != null) {
          _isOnline = false;
          _useCustomVenue = false;
          _selectedVenue = matchedVenue;
          _customVenueController.clear();
          return;
        }

        _isOnline = false;
        _useCustomVenue = true;
        _selectedVenue = null;
        _customVenueController.text = templateVenueName ?? '';
      });

      if (matchedVenue != null &&
          _startTime != null &&
          _endTime != null &&
          _effectiveVenueId != null) {
        await _checkConflicts();
      }
    } catch (_) {
      // Keep existing template values if lookup fails.
    }
  }

  VenueModel? _matchTemplateVenueByName(
    List<VenueModel> venues,
    String templateVenueName,
  ) {
    final target = _normalizeVenueText(templateVenueName);
    if (target.isEmpty) return null;

    for (final venue in venues) {
      final keys = _buildVenueSearchKeys(venue);
      if (keys.contains(target)) return venue;
    }

    for (final venue in venues) {
      final keys = _buildVenueSearchKeys(venue);
      for (final key in keys) {
        if (key.contains(target) || target.contains(key)) {
          return venue;
        }
      }
    }

    return null;
  }

  Set<String> _buildVenueSearchKeys(VenueModel venue) {
    final keys = <String>{
      _normalizeVenueText(venue.name),
      _normalizeVenueText(venue.displayName),
      _normalizeVenueText(venue.locationInfo),
      _normalizeVenueText('${venue.name} ${venue.locationInfo}'),
    };

    final building = venue.building?.trim();
    final room = venue.room?.trim();
    if (building != null && building.isNotEmpty) {
      keys.add(_normalizeVenueText('${venue.name} $building'));
      keys.add(_normalizeVenueText(building));
    }
    if (room != null && room.isNotEmpty) {
      keys.add(_normalizeVenueText('${venue.name} $room'));
      keys.add(_normalizeVenueText(room));
    }
    if (building != null &&
        building.isNotEmpty &&
        room != null &&
        room.isNotEmpty) {
      keys.add(_normalizeVenueText('$building $room'));
    }

    keys.removeWhere((k) => k.isEmpty);
    return keys;
  }

  String _normalizeVenueText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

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
    final initialDate =
        _startTime?.toLocal() ?? now.add(const Duration(days: 1));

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

    final dt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    final clamped = (_startTime != null && dt.isAfter(_startTime!))
        ? _startTime!
        : dt;
    setState(() => _deadline = clamped);
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final now = DateTime.now();
    if (!isStart && _isPhysicalVenueBooking && _startTime == null) {
      AppToast.showInfo(context, 'Set the start date first.');
      return;
    }

    final minStartDate = now.add(Duration(days: AppConstants.minEventLeadDays));
    final maxStartDate = now.add(
      Duration(days: AppConstants.maxEventAdvanceDays),
    );
    final initialDate = isStart
        ? minStartDate
        : (_startTime?.toLocal() ?? minStartDate);
    final firstDate = isStart
        ? minStartDate
        : (_startTime?.toLocal() ?? minStartDate);
    final lastDate = maxStartDate;

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (date == null || !mounted) return;

    final defaultTime = isStart
        ? (_startTime != null
              ? TimeOfDay.fromDateTime(_startTime!)
              : const TimeOfDay(
                  hour: AppConstants.roomBookingStartHour,
                  minute: 0,
                ))
        : (_endTime != null
              ? TimeOfDay.fromDateTime(_endTime!)
              : (_startTime != null
                    ? TimeOfDay.fromDateTime(
                        _startTime!.add(const Duration(hours: 1)),
                      )
                    : const TimeOfDay(
                        hour: AppConstants.roomBookingStartHour + 1,
                        minute: 0,
                      )));

    final time = await showTimePicker(
      context: context,
      initialTime: defaultTime,
    );
    if (time == null || !mounted) return;

    final dt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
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
      _conflictErrorMessage = null;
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
      _conflictErrorMessage = null;
    });
    try {
      final titles = await EventRepository.instance.getVenueConflictTitles(
        venueId: venueId,
        startTime: _startTime!,
        endTime: _endTime!,
      );
      if (mounted) setState(() => _conflictTitles = titles);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _conflictErrorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _conflictErrorMessage =
              'Could not verify room availability. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _checkingConflicts = false);
    }
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    if (!_isValid || _isBusy) return;
    final club = ref.read(clubDetailProvider(widget.clubId)).asData?.value;
    if (club != null && club.status != ClubStatus.active) {
      AppToast.showError(context, _clubRestrictionMessage(club.status));
      return;
    }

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

    final notifier = ref.read(createEventProvider.notifier);
    final event = widget.templateEvent == null
        ? await notifier.create(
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
          )
        : await notifier.update(
            eventId: widget.templateEvent!.id,
            clubId: widget.clubId,
            title: _titleController.text.trim(),
            description: _descController.text.trim(),
            startTime: _startTime!,
            endTime: _endTime!,
            eventType: _type,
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
        widget.templateEvent == null
            ? 'Event submitted for approval.'
            : 'Updated event has been resubmitted for approval.',
      );
      context.pop();
    }
  }

  String _clubRestrictionMessage(ClubStatus status) => switch (status) {
    ClubStatus.inactive =>
      'This club has been deactivated. Event actions are suspended.',
    ClubStatus.suspended =>
      'This club is suspended. Event actions are currently unavailable.',
    ClubStatus.dissolved =>
      'This club has been dissolved. Event actions are permanently disabled.',
    ClubStatus.pending =>
      'This club is pending approval. Event actions are currently unavailable.',
    ClubStatus.active => '',
  };

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createEventProvider);
    final busy = state.isLoading || _isSubmitting;
    final clubAsync = ref.watch(clubDetailProvider(widget.clubId));
    final club = clubAsync.asData?.value;
    final isClubStatusLoading = clubAsync.isLoading && club == null;
    final isClubActive = club?.status == ClubStatus.active;
    final restrictionMessage = club != null && !isClubActive
        ? _clubRestrictionMessage(club.status)
        : null;

    final profile = ref.watch(profileProvider).profile;
    if (!_didAttemptTemplateVenueResolution &&
        widget.templateEvent != null &&
        profile != null &&
        profile.universityId.isNotEmpty) {
      _didAttemptTemplateVenueResolution = true;
      Future.microtask(() {
        _resolveTemplateVenueSelection(profile.universityId);
      });
    }
    final membershipAsync = profile != null
        ? ref.watch(
            clubMembershipProvider((
              clubId: widget.clubId,
              profileId: profile.profileId,
            )),
          )
        : null;
    final membership = membershipAsync?.asData?.value;
    final isLoading =
        membershipAsync == null ||
        (membershipAsync.isLoading && membership == null) ||
        isClubStatusLoading;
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
                const Icon(
                  Icons.lock_outline,
                  size: 56,
                  color: AppColors.greyDark,
                ),
                const SizedBox(height: 16),
                Text(
                  'Committee members and above can create events.',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (restrictionMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Create Event')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_outline,
                  size: 56,
                  color: AppColors.warning,
                ),
                const SizedBox(height: 16),
                Text(
                  restrictionMessage,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: AppColors.greyDark),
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

    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.templateEvent != null
              ? (widget.templateEvent!.status == EventStatus.rejected
                    ? 'Edit & Resubmit'
                    : 'Edit Event')
              : 'Create Event',
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner image ───────────────────────────────────────────
            _ImagePickerTile(
              pickedFile: _pickedImage,
              onPick: _pickImage,
              onRemove: _removeImage,
            ),
            const SizedBox(height: 14),

            // ── Basic info section ─────────────────────────────────────
            _SectionCard(
              label: 'Basic Info',
              children: [
                TextField(
                  controller: _titleController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Event title',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.fromLTRB(16, 14, 16, 14),
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                TextField(
                  controller: _descController,
                  maxLines: 4,
                  maxLength: 255,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Description',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    counterText: '',
                    contentPadding: EdgeInsets.fromLTRB(16, 12, 16, 12),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                // ── Volunteer toggle ─────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.volunteer_activism_rounded,
                        size: 18,
                        color: _type == EventType.volunteer
                            ? AppColors.brandDark
                            : AppColors.greyDark,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Volunteer Event',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              _type == EventType.volunteer
                                  ? 'Manual presence marking'
                                  : 'QR check-in at entrance',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.greyDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _type == EventType.volunteer,
                        onChanged: (v) => setState(
                          () =>
                              _type = v ? EventType.volunteer : EventType.event,
                        ),
                        activeColor: AppColors.brand,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ── Category chips (wrap) ───────────────────────────────────
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _kEventCategories.map((cat) {
                final selected = _selectedCategory == cat;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedCategory = selected ? null : cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.brand
                          : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.brand : AppColors.grey,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected ? Colors.white : AppColors.greyDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // ── Schedule section ───────────────────────────────────────
            _SectionCard(
              label: 'Schedule',
              children: [
                // Start & End side by side
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDateTime(isStart: true),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.play_circle_outline_rounded,
                                      size: 13,
                                      color: _startTime != null
                                          ? AppColors.brandDark
                                          : AppColors.greyDark,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Starts',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _startTime != null
                                            ? AppColors.brandDark
                                            : AppColors.greyDark,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (_startTime != null) ...[
                                  Text(
                                    DateFormat(
                                      'd MMM yyyy',
                                    ).format(_startTime!),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('HH:mm').format(_startTime!),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                                ] else
                                  const Text(
                                    'Tap to set',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      VerticalDivider(
                        width: 1,
                        thickness: 1,
                        color: AppColors.grey,
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDateTime(isStart: false),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 14, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.stop_circle_outlined,
                                      size: 13,
                                      color: _endTime != null
                                          ? AppColors.brandDark
                                          : AppColors.greyDark,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Ends',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _endTime != null
                                            ? AppColors.brandDark
                                            : AppColors.greyDark,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                if (_endTime != null) ...[
                                  Text(
                                    DateFormat('d MMM yyyy').format(_endTime!),
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    DateFormat('HH:mm').format(_endTime!),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                                ] else
                                  const Text(
                                    'Tap to set',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.greyDark,
                                    ),
                                  ),
                                if (_startTime != null &&
                                    _endTime != null &&
                                    !_endTime!.isAfter(_startTime!))
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: Text(
                                      'Must be after start',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  )
                                else if (_dateWindowError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      _dateWindowError!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  )
                                else if (_roomWindowError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      _roomWindowError!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                _DateRow(
                  icon: Icons.timer_outlined,
                  label: 'Deadline',
                  value: _deadline,
                  hint: 'Closes at event start',
                  onTap: _startTime != null ? _pickDeadline : null,
                  dimmed: true,
                  trailing: _deadline != null
                      ? GestureDetector(
                          onTap: () => setState(() => _deadline = null),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.greyDark,
                          ),
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Location section ───────────────────────────────────────
            _SectionCard(
              label: 'Location',
              children: [
                _InlineVenueTile(
                  selectedVenue: _selectedVenue,
                  isOnline: _isOnline,
                  isCustom: _useCustomVenue,
                  customController: _customVenueController,
                  onTap: _openVenuePicker,
                  onCustomChanged: (_) => setState(() {}),
                ),
                if (_isPhysicalVenueBooking)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Text(
                      'Room bookings must be within 10:00–18:00.',
                      style: TextStyle(fontSize: 11, color: AppColors.greyDark),
                    ),
                  ),
                if (_checkingConflicts)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Checking for conflicts…',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_checkingConflicts && _conflictTitles.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.12),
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
                              size: 14,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Venue conflict${_conflictTitles.length > 1 ? 's' : ''} detected',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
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
                        const SizedBox(height: 2),
                        Text(
                          _isPhysicalVenueBooking
                              ? 'Room is occupied for this time window. Choose a different room or day.'
                              : 'Conflict detected. Adjust the schedule if needed.',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.greyDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (!_checkingConflicts && _conflictErrorMessage != null)
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 14,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _conflictErrorMessage!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Settings section ───────────────────────────────────────
            _SectionCard(
              label: 'Settings',
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.people_outline,
                        size: 18,
                        color: AppColors.greyDark,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Capacity',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        width: 72,
                        child: TextField(
                          controller: _capacityController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(
                                color: AppColors.grey,
                              ),
                            ),
                          ),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  value: _requiresCheckIn,
                  onChanged: (v) => setState(() {
                    _requiresCheckIn = v;
                    if (!v) _enableMomentBucket = false;
                  }),
                  title: const Text(
                    'Require Check-in',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    _type == EventType.event
                        ? 'QR scan at entrance'
                        : 'Manual presence marking',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  ),
                  activeColor: AppColors.brand,
                  contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  value: _enableMomentBucket,
                  onChanged: _requiresCheckIn
                      ? (v) => setState(() => _enableMomentBucket = v)
                      : null,
                  title: const Text(
                    'MomentBucket',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    _requiresCheckIn
                        ? 'Shared photo album for attendees'
                        : 'Enable check-in first',
                    style: TextStyle(
                      fontSize: 12,
                      color: _requiresCheckIn
                          ? AppColors.greyDark
                          : AppColors.grey,
                    ),
                  ),
                  activeColor: AppColors.brand,
                  contentPadding: const EdgeInsets.fromLTRB(16, 2, 16, 2),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ── Agenda section ─────────────────────────────────────────
            _SectionCard(
              label: 'Agenda  (optional)',
              children: [
                if (_agendaItems.isEmpty)
                  InkWell(
                    onTap: () =>
                        setState(() => _agendaItems.add(_AgendaItem())),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_circle_outline,
                              size: 16,
                              color: AppColors.brandDark,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Add agenda items',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.brandDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  ..._agendaItems.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    return Column(
                      children: [
                        if (idx > 0)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 90,
                                child: TextField(
                                  controller: item.timeCtrl,
                                  decoration: const InputDecoration(
                                    hintText: '0:00–0:30',
                                    hintStyle: TextStyle(fontSize: 12),
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 8,
                                    ),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.greyDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: TextField(
                                  controller: item.actCtrl,
                                  decoration: const InputDecoration(
                                    hintText: 'Activity',
                                    hintStyle: TextStyle(fontSize: 13),
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 8,
                                    ),
                                  ),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 14),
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
                        ),
                      ],
                    );
                  }),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _agendaItems.add(_AgendaItem())),
                    icon: const Icon(Icons.add, size: 14),
                    label: const Text('Add item'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.brandDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 28),

            AppFilledButton(
              onPressed: _isValid && !busy && isClubActive ? _submit : null,
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      widget.templateEvent == null
                          ? 'Submit for Approval'
                          : 'Update & Resubmit',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Type card ─────────────────────────────────────────────────────────────────

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.selected,
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.brandLight
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.brand : AppColors.grey,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? AppColors.brandDark : AppColors.greyDark,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? AppColors.brandDark
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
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
            if (selected)
              Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                  color: AppColors.brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 10, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Section card ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.label, required this.children});

  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.greyDark,
              letterSpacing: 0.7,
            ),
          ),
        ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.grey),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Date row (inside section card) ────────────────────────────────────────────

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    this.onTap,
    this.dimmed = false,
    this.error,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final DateTime? value;
  final String hint;
  final VoidCallback? onTap;
  final bool dimmed;
  final String? error;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: hasValue ? AppColors.brandDark : AppColors.greyDark,
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 64,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    hasValue
                        ? DateFormat('EEE d MMM · HH:mm').format(value!)
                        : hint,
                    style: TextStyle(
                      fontSize: 13,
                      color: hasValue
                          ? Theme.of(context).colorScheme.onSurface
                          : (dimmed || !enabled
                                ? AppColors.grey
                                : AppColors.greyDark),
                    ),
                    textAlign: TextAlign.end,
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.danger,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            trailing ??
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: enabled ? AppColors.greyDark : AppColors.grey,
                ),
          ],
        ),
      ),
    );
  }
}

// ── Image picker tile ─────────────────────────────────────────────────────────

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
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Image.file(
              pickedFile!,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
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
        ),
      );
    }

    return GestureDetector(
      onTap: onPick,
      child: Container(
        height: 110,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey, style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_photo_alternate_outlined,
              size: 28,
              color: AppColors.greyDark,
            ),
            SizedBox(height: 6),
            Text(
              'Add banner image',
              style: TextStyle(fontSize: 12, color: AppColors.greyDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Inline venue tile (inside section card, no outer border) ──────────────────

class _InlineVenueTile extends StatelessWidget {
  const _InlineVenueTile({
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
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        child: Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 18,
              color: AppColors.brandDark,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: customController,
                onChanged: onCustomChanged,
                decoration: const InputDecoration(
                  hintText: 'Enter venue name',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.swap_horiz, size: 18),
              tooltip: 'Change venue type',
              color: AppColors.greyDark,
              onPressed: onTap,
            ),
          ],
        ),
      );
    }

    final label = isOnline
        ? 'Online / Remote'
        : selectedVenue?.displayName ?? 'Select a venue';
    final sublabel = isOnline ? 'Virtual meeting' : selectedVenue?.locationInfo;
    final icon = isOnline
        ? Icons.videocam_outlined
        : Icons.location_on_outlined;
    final hasValue = isOnline || selectedVenue != null;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: hasValue ? AppColors.brandDark : AppColors.greyDark,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      color: hasValue
                          ? Theme.of(context).colorScheme.onSurface
                          : AppColors.greyDark,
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
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.greyDark,
            ),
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
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search venues…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: theme.colorScheme.onSurface.withValues(
                    alpha: 0.06,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(50)),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(50)),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(50)),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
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
      title: Text(venue.name, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: venue.locationInfo.isNotEmpty
          ? Text(
              venue.locationInfo,
              style: const TextStyle(fontSize: 12, color: AppColors.greyDark),
            )
          : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      onTap: onTap,
    );
  }
}
