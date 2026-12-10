part of '../screens/create_event_screen.dart';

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

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.hint,
    this.onTap,
    this.dimmed = false,
    this.trailing,
  }) : error = null;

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
