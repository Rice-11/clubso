/// Static preview of [CreateEventScreen] — full event creation form.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewCreateEvent extends StatefulWidget {
  const PreviewCreateEvent({super.key});

  @override
  State<PreviewCreateEvent> createState() => _PreviewCreateEventState();
}

class _PreviewCreateEventState extends State<PreviewCreateEvent> {
  String _type = 'event';
  String _selectedCategory = 'Technology';

  static const _categories = [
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

  @override
  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.grey, width: 0.8),
    );

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Create Event'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.grey, height: 1),
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.grey)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.black,
                    side: BorderSide(color: AppColors.grey),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Save as Draft',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () {},
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Submit for Approval',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Section 1: Event Type
          _sectionLabel('EVENT TYPE'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TypeCard(
                  icon: Icons.event_outlined,
                  label: 'Event',
                  value: 'event',
                  selected: _type == 'event',
                  onTap: () => setState(() => _type = 'event'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TypeCard(
                  icon: Icons.volunteer_activism_outlined,
                  label: 'Volunteer',
                  value: 'volunteer',
                  selected: _type == 'volunteer',
                  onTap: () => setState(() => _type = 'volunteer'),
                ),
              ),
            ],
          ),

          // Section 2: Basic Info
          const SizedBox(height: 20),
          _sectionLabel('BASIC INFORMATION'),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: 'Annual Hackathon 2025',
            decoration: InputDecoration(
              hintText: 'Event Title',
              border: inputBorder,
              enabledBorder: inputBorder,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: 'Join us for our annual 24-hour hackathon…',
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Description',
              border: inputBorder,
              enabledBorder: inputBorder,
              alignLabelWithHint: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),

          // Section 3: Date & Time
          const SizedBox(height: 20),
          _sectionLabel('DATE & TIME'),
          const SizedBox(height: 8),
          _DateTimeField('Start Date & Time', '15 Mar 2025, 9:00 AM',
              Icons.calendar_today_outlined),
          const SizedBox(height: 12),
          _DateTimeField('End Date & Time', '16 Mar 2025, 12:00 PM',
              Icons.calendar_today_outlined),
          const SizedBox(height: 12),
          _DateTimeField('Registration Deadline', '12 Mar 2025, 11:59 PM',
              Icons.event_available_outlined),

          // Section 4: Venue & Capacity
          const SizedBox(height: 20),
          _sectionLabel('VENUE'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.grey, width: 0.8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 18, color: AppColors.greyDark),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Auditorium A',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                      Text('Main Campus · Capacity 300',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.greyDark)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: AppColors.grey, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: '50',
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: 'Expected Participants',
              prefixIcon: Icon(Icons.group_outlined,
                  size: 18, color: AppColors.greyDark),
              border: inputBorder,
              enabledBorder: inputBorder,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),

          // Section 5: Category
          const SizedBox(height: 20),
          _sectionLabel('CATEGORY'),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((cat) {
                final selected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.brand.withValues(alpha: 0.15)
                            : AppColors.white,
                        border: Border.all(
                          color: selected ? AppColors.brand : AppColors.grey,
                          width: selected ? 1.5 : 0.8,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(cat,
                          style: TextStyle(
                              fontSize: 13,
                              color: selected
                                  ? AppColors.brand
                                  : AppColors.greyDark,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w400)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Section 6: Agenda
          const SizedBox(height: 20),
          _sectionLabel('AGENDA (OPTIONAL)'),
          const SizedBox(height: 8),
          for (final (time, activity) in [
            ('9:00–9:30', 'Opening Ceremony'),
            ('9:30–11:00', 'Team Formation & Briefing'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      initialValue: time,
                      decoration: InputDecoration(
                        border: inputBorder,
                        enabledBorder: inputBorder,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: activity,
                      decoration: InputDecoration(
                        border: inputBorder,
                        enabledBorder: inputBorder,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.remove_circle_outline,
                      color: AppColors.greyDark, size: 20),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () {},
            icon: Icon(Icons.add_circle_outline, size: 18, color: AppColors.brand),
            label: Text('Add agenda item',
                style: TextStyle(color: AppColors.brand, fontSize: 14)),
          ),

          // Section 7: Cover Image
          const SizedBox(height: 20),
          _sectionLabel('COVER IMAGE (OPTIONAL)'),
          const SizedBox(height: 8),
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: AppColors.grey.withValues(alpha: 0.04),
              border: Border.all(
                color: AppColors.grey,
                width: 1.5,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_photo_alternate_outlined,
                      size: 32, color: AppColors.greyDark),
                  const SizedBox(height: 8),
                  Text('Tap to upload',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.greyDark)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
          color: AppColors.greyDark,
        ),
      );
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.brandLight.withValues(alpha: 0.2) : AppColors.white,
          border: Border.all(
            color: selected ? AppColors.brand : AppColors.grey,
            width: selected ? 1.5 : 0.8,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: selected ? AppColors.brand : AppColors.greyDark),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.brand : AppColors.black)),
          ],
        ),
      ),
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.grey, width: 0.8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.greyDark),
          const SizedBox(width: 10),
          Text(value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
