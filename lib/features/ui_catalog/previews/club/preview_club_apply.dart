/// Static preview of [ClubApplyScreen].
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

class PreviewClubApply extends StatefulWidget {
  const PreviewClubApply({super.key});

  @override
  State<PreviewClubApply> createState() => _PreviewClubApplyState();
}

class _PreviewClubApplyState extends State<PreviewClubApply> {
  String _commitment = 'moderate';
  String _desiredRole = 'member';

  @override
  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.grey, width: 0.8),
    );

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Apply to Tech Society'),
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
        child: SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () {},
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brand,
              foregroundColor: AppColors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Submit Application',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Club header
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.brandLight,
                child: Text('T',
                    style: TextStyle(
                        color: AppColors.brand,
                        fontWeight: FontWeight.w700,
                        fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tech Society',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text('Technology',
                      style: TextStyle(color: AppColors.greyDark, fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          _sectionLabel('COMMITMENT LEVEL'),
          const SizedBox(height: 8),
          for (final (value, label, sub) in [
            ('casual', 'Casual', '1–2 hrs/week'),
            ('moderate', 'Moderate', '3–5 hrs/week'),
            ('dedicated', 'Dedicated', '6+ hrs/week'),
          ])
            _SelectableCard(
              value: value,
              label: label,
              subtitle: sub,
              selected: _commitment == value,
              onTap: () => setState(() => _commitment = value),
            ),

          const SizedBox(height: 20),
          _sectionLabel('DESIRED ROLE'),
          const SizedBox(height: 8),
          for (final (value, label, desc) in [
            ('member', 'General Member', 'Participate in events and activities'),
            ('committee', 'Committee Member', 'Help organise events and club activities'),
            ('secretary', 'Secretary', 'Manage records, minutes and communications'),
            ('treasurer', 'Treasurer', 'Handle club finances and budgeting'),
            ('vp', 'Vice President', 'Assist the president in club leadership'),
            ('president', 'President', 'Lead the club and represent members'),
          ])
            _SelectableCard(
              value: value,
              label: label,
              subtitle: desc,
              selected: _desiredRole == value,
              onTap: () => setState(() => _desiredRole = value),
            ),

          const SizedBox(height: 20),
          _sectionLabel('SKILLS'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Flutter', 'UI Design', 'Public Speaking'].map((skill) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.brandLight.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(skill,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandDark)),
                    const SizedBox(width: 4),
                    Text('×',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brandDark)),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          TextFormField(
            enabled: false,
            decoration: InputDecoration(
              hintText: 'Add a skill…',
              hintStyle: TextStyle(color: AppColors.greyDark.withValues(alpha: 0.7)),
              border: inputBorder,
              enabledBorder: inputBorder,
              disabledBorder: inputBorder,
              filled: true,
              fillColor: AppColors.grey.withValues(alpha: 0.3),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: InputDecoration(
              hintText: 'Portfolio / LinkedIn URL (optional)',
              hintStyle: TextStyle(color: AppColors.greyDark.withValues(alpha: 0.7)),
              border: inputBorder,
              enabledBorder: inputBorder,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            maxLines: 4,
            initialValue:
                "I'm passionate about technology and want to contribute to the club's development initiatives. I have experience in Flutter and would love to help organise hackathons.",
            decoration: InputDecoration(
              hintText: 'Why do you want to join?',
              hintStyle: TextStyle(color: AppColors.greyDark.withValues(alpha: 0.7)),
              border: inputBorder,
              enabledBorder: inputBorder,
              alignLabelWithHint: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String value;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? AppColors.brandLight.withValues(alpha: 0.3) : AppColors.white,
            border: Border.all(
              color: selected ? AppColors.brand : AppColors.grey,
              width: selected ? 1.5 : 0.8,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.brand, width: 1.5),
                  color: selected ? AppColors.brand : Colors.transparent,
                ),
                child: selected
                    ? const Icon(Icons.check, size: 12, color: AppColors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  Text(subtitle,
                      style: TextStyle(color: AppColors.greyDark, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
