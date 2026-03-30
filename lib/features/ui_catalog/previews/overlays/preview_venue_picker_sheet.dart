/// Preview of the Venue Picker bottom sheet used in Create Event.
///
/// DraggableScrollableSheet with search, special options (Online / Custom),
/// and campus venues grouped by building.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _kVenues = [
  (building: 'Block A', room: 'A1-01', name: 'Lecture Hall A1-01', capacity: 120),
  (building: 'Block A', room: 'A1-02', name: 'Tutorial Room A1-02', capacity: 35),
  (building: 'Block A', room: 'A2-01', name: 'Computer Lab A2-01', capacity: 40),
  (building: 'Block B', room: 'B1-01', name: 'Seminar Room B1-01', capacity: 60),
  (building: 'Block B', room: 'B1-02', name: 'Tutorial Room B1-02', capacity: 30),
  (building: 'Main Hall', room: '', name: 'Auditorium', capacity: 500),
  (building: 'Main Hall', room: '', name: 'MPH — Multipurpose Hall', capacity: 200),
];

class PreviewVenuePickerSheet extends StatefulWidget {
  const PreviewVenuePickerSheet({super.key});

  @override
  State<PreviewVenuePickerSheet> createState() =>
      _PreviewVenuePickerSheetState();
}

class _PreviewVenuePickerSheetState extends State<PreviewVenuePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Venue Picker Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded create-event form background
          Opacity(
            opacity: 0.15,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Sheet — rendered as non-draggable static mock
          Positioned(
            bottom: 0,
            top: 80,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    blurRadius: 24,
                    color: Color(0x1F000000),
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Handle
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.grey,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Title
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Text(
                      'Select Venue',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  // Search field
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      onChanged: (v) =>
                          setState(() => _query = v.toLowerCase()),
                      decoration: InputDecoration(
                        hintText: 'Search venues…',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: AppColors.grey),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: AppColors.grey),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // List
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        // Special options
                        _SpecialTile(
                          icon: Icons.videocam_outlined,
                          label: 'Online / Remote',
                          subtitle: 'Virtual meeting link',
                        ),
                        _SpecialTile(
                          icon: Icons.edit_location_alt_outlined,
                          label: 'Custom / Outdoor',
                          subtitle: 'Enter venue name manually',
                        ),
                        const Divider(height: 16),
                        // Grouped venues
                        ..._buildGrouped(context),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGrouped(BuildContext context) {
    final filtered = _query.isEmpty
        ? _kVenues
        : _kVenues
            .where(
              (v) =>
                  v.name.toLowerCase().contains(_query) ||
                  v.building.toLowerCase().contains(_query) ||
                  v.room.toLowerCase().contains(_query),
            )
            .toList();

    if (filtered.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'No venues found',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.greyDark),
            ),
          ),
        ),
      ];
    }

    final groups = <String, List<({String building, String room, String name, int capacity})>>{};
    for (final v in filtered) {
      groups.putIfAbsent(v.building, () => []).add(v);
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
          ListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.meeting_room_outlined, size: 18),
            ),
            title: Text(venue.name),
            subtitle: venue.room.isNotEmpty
                ? Text(
                    'Room ${venue.room}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  )
                : null,
            trailing: Text(
              '${venue.capacity} cap.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.greyDark,
              ),
            ),
            onTap: () {},
          ),
        );
      }
    }
    return widgets;
  }
}

class _SpecialTile extends StatelessWidget {
  const _SpecialTile({
    required this.icon,
    required this.label,
    required this.subtitle,
  });
  final IconData icon;
  final String label;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: AppColors.brand),
      ),
      title: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: AppColors.greyDark),
      ),
      onTap: () {},
    );
  }
}
