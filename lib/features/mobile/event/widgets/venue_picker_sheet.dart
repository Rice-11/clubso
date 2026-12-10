import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../models/venue_model.dart';
import '../providers/providers.dart';

/// Outcome of picking a venue when online/custom options are enabled.
class VenuePickResult {
  const VenuePickResult.venue(this.venue) : isOnline = false, isCustom = false;
  const VenuePickResult.online()
    : venue = null,
      isOnline = true,
      isCustom = false;
  const VenuePickResult.custom()
    : venue = null,
      isOnline = false,
      isCustom = true;

  final VenueModel? venue;
  final bool isOnline;
  final bool isCustom;
}

/// Bottom sheet for choosing a physical venue; returns the selected VenueModel or null.
class VenuePickerSheet extends ConsumerStatefulWidget {
  const VenuePickerSheet({
    super.key,
    required this.universityId,
    this.includeSpecialOptions = false,
  });

  final String universityId;
  final bool includeSpecialOptions;

  static Future<VenueModel?> show(
    BuildContext context, {
    required String universityId,
  }) {
    return showModalBottomSheet<VenueModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VenuePickerSheet(universityId: universityId),
    );
  }

  static Future<VenuePickResult?> showWithOptions(
    BuildContext context, {
    required String universityId,
  }) {
    return showModalBottomSheet<VenuePickResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VenuePickerSheet(
        universityId: universityId,
        includeSpecialOptions: true,
      ),
    );
  }

  @override
  ConsumerState<VenuePickerSheet> createState() => _VenuePickerSheetState();
}

class _VenuePickerSheetState extends ConsumerState<VenuePickerSheet> {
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
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                onChanged: (v) =>
                    setState(() => _query = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search venues…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: theme.colorScheme.onSurface.withValues(alpha: 0.06),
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
                      if (widget.includeSpecialOptions) ...[
                        _SpecialVenueTile(
                          icon: Icons.videocam_outlined,
                          label: 'Online / Remote',
                          subtitle: 'Virtual meeting link',
                          onTap: () => Navigator.pop(
                            context,
                            const VenuePickResult.online(),
                          ),
                        ),
                        _SpecialVenueTile(
                          icon: Icons.edit_location_alt_outlined,
                          label: 'Custom / Outdoor',
                          subtitle: 'Enter venue name manually',
                          onTap: () => Navigator.pop(
                            context,
                            const VenuePickResult.custom(),
                          ),
                        ),
                      ],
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
                        if (widget.includeSpecialOptions)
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
          ListTile(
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
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            subtitle: venue.locationInfo.isNotEmpty
                ? Text(
                    venue.locationInfo,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  )
                : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            onTap: () => Navigator.of(context).pop(
              widget.includeSpecialOptions
                  ? VenuePickResult.venue(venue)
                  : venue,
            ),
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
