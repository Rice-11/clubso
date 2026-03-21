/// Static preview of [ClubMembersScreen].
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubMembers extends StatefulWidget {
  const PreviewClubMembers({super.key});

  @override
  State<PreviewClubMembers> createState() => _PreviewClubMembersState();
}

class _PreviewClubMembersState extends State<PreviewClubMembers> {
  static const _members = [
    (name: 'Ahmad Razif', programme: 'Bachelor of CS · Year 3', role: 'President', isLeader: true),
    (name: 'Sarah Lim', programme: 'Bachelor of IT · Year 2', role: 'Vice President', isLeader: true),
    (name: 'Raj Kumar', programme: 'Diploma SE · Year 1', role: 'Secretary', isLeader: true),
    (name: 'Wei Ling', programme: 'Bachelor of Accounting · Year 2', role: 'Treasurer', isLeader: true),
    (name: 'Nurul Aina', programme: 'Bachelor of Business · Year 3', role: 'Committee', isLeader: true),
    (name: 'John Tan', programme: 'Bachelor of CS · Year 1', role: 'Member', isLeader: false),
    (name: 'Priya Das', programme: 'Bachelor of IT · Year 3', role: 'Member', isLeader: false),
    (name: 'Faizal Hassan', programme: 'Diploma IT · Year 2', role: 'Member', isLeader: false),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Members (8)'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.grey, height: 1),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon:
                    Icon(Icons.search_outlined, color: AppColors.greyDark, size: 20),
                hintText: 'Search members…',
                hintStyle: TextStyle(
                    color: AppColors.greyDark.withValues(alpha: 0.7), fontSize: 14),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.grey, width: 0.8),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppColors.grey, width: 0.8),
                ),
                filled: true,
                fillColor: AppColors.white,
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: _members.length,
              separatorBuilder: (_, i) => Divider(
                height: 1,
                indent: 64,
                endIndent: 16,
                color: AppColors.grey.withValues(alpha: 0.5),
              ),
              itemBuilder: (context, index) {
                final m = _members[index];
                return _MemberRow(member: m);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final ({
    String name,
    String programme,
    String role,
    bool isLeader,
  }) member;

  Color get _chipColor {
    switch (member.role) {
      case 'President':
        return AppColors.brand;
      case 'Vice President':
        return AppColors.info;
      case 'Secretary':
      case 'Treasurer':
      case 'Committee':
        return AppColors.warning;
      default:
        return AppColors.greyDark;
    }
  }

  String get _initial => member.name[0];

  @override
  Widget build(BuildContext context) {
    final chipColor = _chipColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: member.isLeader
                ? AppColors.brandLight
                : AppColors.grey.withValues(alpha: 0.3),
            child: Text(
              _initial,
              style: TextStyle(
                color: member.isLeader ? AppColors.brand : AppColors.greyDark,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                Text(member.programme,
                    style: TextStyle(color: AppColors.greyDark, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: chipColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              member.role,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: chipColor,
              ),
            ),
          ),
          if (member.isLeader) ...[
            const SizedBox(width: 8),
            Icon(Icons.more_vert, color: AppColors.greyDark, size: 20),
          ],
        ],
      ),
    );
  }
}
