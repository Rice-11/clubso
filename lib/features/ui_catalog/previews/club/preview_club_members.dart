/// Static preview of [ClubMembersScreen].
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _MemberData = ({
  String name,
  String email,
  String role,
  bool isLeadership,
});

const _kMembers = <_MemberData>[
  (
    name: 'Ahmad Faiz',
    email: 'ahmad.faiz@tarumt.edu.my',
    role: 'President',
    isLeadership: true,
  ),
  (
    name: 'Sarah Lim',
    email: 'sarah.lim@tarumt.edu.my',
    role: 'Vice President',
    isLeadership: true,
  ),
  (
    name: 'Raj Kumar',
    email: 'raj.kumar@tarumt.edu.my',
    role: 'Secretary',
    isLeadership: true,
  ),
  (
    name: 'Nurul Ain',
    email: 'nurul.ain@tarumt.edu.my',
    role: 'Treasurer',
    isLeadership: true,
  ),
  (
    name: 'Lee Wei Xiang',
    email: 'lee.wx@tarumt.edu.my',
    role: 'Committee Member',
    isLeadership: false,
  ),
  (
    name: 'Priya Nair',
    email: 'priya.nair@tarumt.edu.my',
    role: 'Member',
    isLeadership: false,
  ),
  (
    name: 'Chan Wai Kit',
    email: 'chan.wk@tarumt.edu.my',
    role: 'Member',
    isLeadership: false,
  ),
  (
    name: 'Siti Noraini',
    email: 'siti.noraini@tarumt.edu.my',
    role: 'Member',
    isLeadership: false,
  ),
];

class PreviewClubMembers extends StatefulWidget {
  const PreviewClubMembers({super.key});

  @override
  State<PreviewClubMembers> createState() => _PreviewClubMembersState();
}

class _PreviewClubMembersState extends State<PreviewClubMembers> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_MemberData> get _filtered {
    if (_query.isEmpty) return _kMembers;
    final q = _query.toLowerCase();
    return _kMembers
        .where(
          (m) =>
              m.name.toLowerCase().contains(q) ||
              m.email.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Members'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search members…',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.5),
              ),
            ),
          ),

          // Count label
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                Text(
                  _query.isEmpty
                      ? '${_kMembers.length} members'
                      : '${filtered.length} of ${_kMembers.length}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No members match "$_query"',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final m = filtered[i];
                      return ListTile(
                        onTap: () {},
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
                        title: Text(
                          m.name,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          m.email,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.greyDark,
                          ),
                        ),
                        trailing: _RoleChip(
                          role: m.role,
                          isLeadership: m.isLeadership,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role, required this.isLeadership});

  final String role;
  final bool isLeadership;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color:
            (isLeadership ? AppColors.brand : AppColors.grey).withValues(
          alpha: 0.15,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        role,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isLeadership ? AppColors.brandDark : AppColors.greyDark,
        ),
      ),
    );
  }
}
