/// "Sheet in context" preview of the Manage Member Sheet.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewManageMemberSheet extends StatelessWidget {
  const PreviewManageMemberSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Manage Member Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded background: members list
          Opacity(
            opacity: 0.2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (var i = 0; i < 5; i++)
                    Container(
                      height: 56,
                      margin: const EdgeInsets.only(bottom: 1),
                      color: AppColors.grey.withValues(alpha: 0.4),
                    ),
                ],
              ),
            ),
          ),
          // Sheet pinned to bottom
          const Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _MockManageSheet(),
          ),
        ],
      ),
    );
  }
}

class _MockManageSheet extends StatelessWidget {
  const _MockManageSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
              blurRadius: 24,
              color: Color(0x1F000000),
              offset: Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle — 40px wide on this sheet
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.grey,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Member header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Raj Kumar',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('Current role: Secretary',
                        style: TextStyle(
                            fontSize: 13, color: AppColors.greyDark)),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {},
                icon: Icon(Icons.person_outline,
                    size: 16, color: AppColors.brand),
                label: Text('View Profile',
                    style: TextStyle(color: AppColors.brand, fontSize: 13)),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Change Role section
          Text('CHANGE ROLE',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.greyDark)),
          const SizedBox(height: 8),
          for (final role in ['Member', 'Committee', 'Treasurer', 'Vice President'])
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.grey),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Text(role,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w500)),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: AppColors.grey, size: 16),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          Divider(color: AppColors.grey),
          const SizedBox(height: 12),
          Text('ACTIONS',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppColors.greyDark)),
          const SizedBox(height: 8),
          _DangerAction(
            Icons.pause_circle_outlined,
            'Suspend Member',
            AppColors.danger.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 8),
          _DangerAction(Icons.block, 'Ban Member', AppColors.danger),
          const SizedBox(height: 8),
          _DangerAction(
            Icons.person_off_outlined,
            'Remove from Club',
            AppColors.warning,
          ),
        ],
      ),
    );
  }
}

class _DangerAction extends StatelessWidget {
  const _DangerAction(this.icon, this.label, this.color);

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500, color: color)),
        ],
      ),
    );
  }
}
