/// Static preview of [CreateEventScreen] — full event creation form.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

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

class PreviewCreateEvent extends StatefulWidget {
  const PreviewCreateEvent({super.key});

  @override
  State<PreviewCreateEvent> createState() => _PreviewCreateEventState();
}

class _PreviewCreateEventState extends State<PreviewCreateEvent> {
  final _titleController = TextEditingController(text: 'Annual Hackathon 2025');
  final _descController = TextEditingController(
    text: 'Compete in teams of 2–4 and build innovative solutions.',
  );
  final _capacityController = TextEditingController(text: '80');

  String _eventType = 'event'; // 'event' | 'volunteer'
  String? _selectedCategory = 'Technology';
  bool _requiresCheckIn = true;
  bool _enableMomentBucket = false;
  bool _hasImage = true;

  // Simulated date/time values
  final String _startTime = 'Sat, 15 Mar 2025 · 9:00 AM';
  final String _endTime = 'Sat, 15 Mar 2025 · 6:00 PM';
  String? _deadline;

  // Agenda items
  final List<_AgendaItem> _agenda = [
    _AgendaItem(time: '9:00-9:30', activity: 'Registration & Breakfast'),
    _AgendaItem(time: '9:30-10:00', activity: 'Opening Ceremony'),
    _AgendaItem(time: '10:00-17:00', activity: 'Hackathon Build Time'),
    _AgendaItem(time: '17:00-18:00', activity: 'Judging & Prize Giving'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Event'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Event type ──────────────────────────────────────────
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'event',
                  label: Text('Event'),
                  icon: Icon(Icons.event),
                ),
                ButtonSegment(
                  value: 'volunteer',
                  label: Text('Volunteer'),
                  icon: Icon(Icons.volunteer_activism),
                ),
              ],
              selected: {_eventType},
              onSelectionChanged: (s) => setState(() => _eventType = s.first),
            ),
            const SizedBox(height: 20),

            // ── Banner image ─────────────────────────────────────────
            _Label('Banner Image'),
            const SizedBox(height: 6),
            _hasImage
                ? Stack(
                    children: [
                      Container(
                        height: 160,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.brandDark,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 48,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () => setState(() => _hasImage = false),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  )
                : GestureDetector(
                    onTap: () => setState(() => _hasImage = true),
                    child: Container(
                      height: 100,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.5),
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
                              size: 28, color: AppColors.greyDark),
                          SizedBox(height: 4),
                          Text(
                            'Add banner image',
                            style: TextStyle(color: AppColors.greyDark, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
            const SizedBox(height: 16),

            // ── Title ────────────────────────────────────────────────
            const _Label('Title *'),
            const SizedBox(height: 6),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: 'Event title',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Description ──────────────────────────────────────────
            const _Label('Description'),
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
            const _Label('Category'),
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
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.normal,
                        color: selected ? AppColors.black : AppColors.greyDark,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── Start time ───────────────────────────────────────────
            const _Label('Start Date & Time *'),
            const SizedBox(height: 6),
            _DateTimeTile(value: _startTime, hint: 'Select start date & time'),
            const SizedBox(height: 16),

            // ── End time ─────────────────────────────────────────────
            const _Label('End Date & Time *'),
            const SizedBox(height: 6),
            _DateTimeTile(value: _endTime, hint: 'Select end date & time'),
            const SizedBox(height: 16),

            // ── Registration deadline ─────────────────────────────────
            const _Label('Registration Deadline (optional)'),
            const SizedBox(height: 4),
            const Text(
              'Must be on or before event start. Leave blank to close at start time.',
              style: TextStyle(fontSize: 11, color: AppColors.greyDark),
            ),
            const SizedBox(height: 6),
            _DateTimeTile(
              value: _deadline,
              hint: 'Closes at event start (default)',
            ),
            const SizedBox(height: 16),

            // ── Venue ─────────────────────────────────────────────────
            const _Label('Venue'),
            const SizedBox(height: 6),
            _VenueTile(
              venueName: 'MPH Block A, Level 2',
              onTap: () {},
            ),
            const SizedBox(height: 16),

            // ── Capacity ─────────────────────────────────────────────
            const _Label('Capacity *'),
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
                    setState(() => _agenda.add(_AgendaItem(time: '', activity: '')));
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Item'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandDark,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                ),
              ],
            ),
            ..._agenda.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 100,
                      child: TextFormField(
                        initialValue: item.time,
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
                    Expanded(
                      child: TextFormField(
                        initialValue: item.activity,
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
                    IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      color: AppColors.greyDark,
                      padding: const EdgeInsets.all(8),
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        setState(() => _agenda.removeAt(idx));
                      },
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),

            // ── Options ──────────────────────────────────────────────
            const _Label('Options'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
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
                    subtitle: const Text(
                      'Students scan QR code to check in',
                      style: TextStyle(fontSize: 12),
                    ),
                    activeThumbColor: AppColors.brand,
                  ),
                  if (_requiresCheckIn) ...[
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    SwitchListTile(
                      value: _enableMomentBucket,
                      onChanged: (v) => setState(() => _enableMomentBucket = v),
                      title: const Text(
                        'Enable Moments Album',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                      subtitle: const Text(
                        'Attendees can upload photos during the event',
                        style: TextStyle(fontSize: 12),
                      ),
                      activeThumbColor: AppColors.brand,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Submit button ─────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Create Event',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Local mock model
// ─────────────────────────────────────────

class _AgendaItem {
  _AgendaItem({required this.time, required this.activity});
  final String time;
  final String activity;
}

// ─────────────────────────────────────────
// Helper widgets
// ─────────────────────────────────────────

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context)
          .textTheme
          .bodyMedium
          ?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

class _DateTimeTile extends StatelessWidget {
  const _DateTimeTile({required this.hint, this.value});

  final String hint;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: value != null ? AppColors.brandDark : AppColors.greyDark,
          ),
          const SizedBox(width: 10),
          Text(
            value ?? hint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: value != null ? null : AppColors.greyDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _VenueTile extends StatelessWidget {
  const _VenueTile({required this.venueName, required this.onTap});

  final String venueName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.grey),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined,
                size: 18, color: AppColors.brandDark),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                venueName,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.greyDark),
          ],
        ),
      ),
    );
  }
}
