import os

path = "lib/features/mobile/ai_assistant/screens/leader_assistant_screen.dart"
with open(path, 'r') as f:
    content = f.read()

# Let's fix the specific broken part
old_part = """      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }

    class _LeaderEmptyState extends ConsumerWidget {
  const _LeaderEmptyState({required this.clubId});
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
        final theme = Theme.of(context);
        final clubAsync = ref.watch(clubDetailProvider(clubId));
        final clubName = clubAsync.valueOrNull?.name ?? 'your club';

        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.event_note_outlined, size: 64, color: AppColors.grey),
              const SizedBox(height: 12),
              Text(
                'Event Planner for $clubName',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Let\\'s plan a great event for your club',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
            ],
          ),
        );
      }
    }
          const SizedBox(height: 24),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,"""

new_part = """      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }
    return cards;
  }
}

class _LeaderEmptyState extends ConsumerWidget {
  const _LeaderEmptyState({required this.clubId});
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final clubName = clubAsync.valueOrNull?.name ?? 'your club';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.event_note_outlined, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            'Event Planner for $clubName',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Let\\'s plan a great event for your club',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,"""

if old_part in content:
    content = content.replace(old_part, new_part)
    with open(path, 'w') as f:
        f.write(content)
    print("Fixed empty state syntax")
else:
    print("Could not find old_part")

