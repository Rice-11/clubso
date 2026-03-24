/// Preview: Leadership Transfer — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _MemberData = ({String profileId, String name, String role});

const _kEligibleMembers = <_MemberData>[
  (profileId: 'p-002', name: 'Sarah Lim', role: 'Vice President'),
  (profileId: 'p-003', name: 'Raj Kumar', role: 'Secretary'),
  (profileId: 'p-004', name: 'Nurul Ain', role: 'Treasurer'),
  (profileId: 'p-005', name: 'Lee Wei Xiang', role: 'Committee Member'),
  (profileId: 'p-006', name: 'Priya Nair', role: 'Member'),
];

class PreviewLeadershipTransfer extends StatefulWidget {
  const PreviewLeadershipTransfer({super.key});

  @override
  State<PreviewLeadershipTransfer> createState() =>
      _PreviewLeadershipTransferState();
}

class _PreviewLeadershipTransferState
    extends State<PreviewLeadershipTransfer> {
  String? _selectedMemberId;
  bool _isLoading = false;

  void _transfer() {
    if (_selectedMemberId == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Transfer'),
        content: const Text(
          'This will transfer your president role. This action requires 2FA verification in the live app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() => _isLoading = true);
              Future.delayed(const Duration(milliseconds: 800), () {
                if (mounted) {
                  setState(() => _isLoading = false);
                  Navigator.of(context).pop();
                }
              });
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
            ),
            child: const Text('Confirm Transfer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfer Leadership'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Warning banner
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_outlined,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This will transfer your president role to the selected member. This action requires 2FA verification.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Member list
          Expanded(
            child: ListView.builder(
              itemCount: _kEligibleMembers.length,
              itemBuilder: (_, i) {
                final m = _kEligibleMembers[i];
                final selected = m.profileId == _selectedMemberId;
                return ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.brandLight,
                    child: Text(
                      m.name[0].toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.brand,
                      ),
                    ),
                  ),
                  title: Text(m.name),
                  subtitle: Text(
                    m.role,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.greyDark,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_circle, color: AppColors.brand)
                      : null,
                  selected: selected,
                  selectedTileColor: AppColors.brandLight.withValues(alpha: 0.3),
                  onTap: () =>
                      setState(() => _selectedMemberId = m.profileId),
                );
              },
            ),
          ),

          // Transfer button
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed:
                    _selectedMemberId == null || _isLoading ? null : _transfer,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: AppColors.black,
                  disabledBackgroundColor: AppColors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Transfer Leadership',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
