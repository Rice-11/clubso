/// Preview: Club Members — static replica.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubMembers extends StatelessWidget {
  const PreviewClubMembers({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview: Club Members')),
      body: ListView(
        children: const [
          _MemberTile(name: 'Ahmad Razif', role: 'President', initial: 'A'),
          _MemberTile(name: 'Sarah Lim', role: 'Vice President', initial: 'S'),
          _MemberTile(name: 'Raj Kumar', role: 'Secretary', initial: 'R'),
          _MemberTile(name: 'Wei Ling', role: 'Treasurer', initial: 'W'),
          _MemberTile(name: 'Nurul Aina', role: 'Committee', initial: 'N'),
          _MemberTile(name: 'John Tan', role: 'Member', initial: 'J'),
          _MemberTile(name: 'Priya Das', role: 'Member', initial: 'P'),
          _MemberTile(name: 'Faizal Hassan', role: 'Member', initial: 'F'),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.name,
    required this.role,
    required this.initial,
  });
  final String name, role, initial;

  @override
  Widget build(BuildContext context) {
    final isLeader = role != 'Member';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isLeader
            ? AppColors.brandLight
            : AppColors.grey.withValues(alpha: 0.3),
        child: Text(
          initial,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isLeader ? AppColors.brand : AppColors.greyDark,
          ),
        ),
      ),
      title: Text(
        name,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        role,
        style: TextStyle(
          fontSize: 12,
          color: isLeader ? AppColors.brand : AppColors.greyDark,
        ),
      ),
      trailing: const Icon(
        Icons.more_vert,
        size: 18,
        color: AppColors.greyDark,
      ),
      onTap: () {},
    );
  }
}
