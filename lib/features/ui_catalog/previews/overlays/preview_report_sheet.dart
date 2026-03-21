/// "Sheet in context" preview of the Report Sheet.
library;

import 'package:flutter/material.dart';
import '../../../../core/theme/theme.dart';

const _reasons = [
  'Spam or misleading',
  'Harassment or bullying',
  'Inappropriate content',
  'Hate speech',
  'Misinformation',
  'Other',
];

class PreviewReportSheet extends StatefulWidget {
  const PreviewReportSheet({super.key});

  @override
  State<PreviewReportSheet> createState() => _PreviewReportSheetState();
}

class _PreviewReportSheetState extends State<PreviewReportSheet> {
  String _selected = _reasons[0];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        title: const Text('Report Sheet'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Stack(
        children: [
          // Faded post card background
          Opacity(
            opacity: 0.2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.grey,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          // Sheet
          Positioned(
            bottom: 0,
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
                      offset: Offset(0, -4)),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Report Content',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('Help keep CLUBSO safe. We review all reports.',
                      style: TextStyle(fontSize: 13, color: AppColors.greyDark)),
                  const SizedBox(height: 16),
                  for (int i = 0; i < _reasons.length; i++) ...[
                    InkWell(
                      onTap: () => setState(() => _selected = _reasons[i]),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _selected == _reasons[i]
                                      ? AppColors.brand
                                      : AppColors.greyDark,
                                  width: 1.5,
                                ),
                              ),
                              child: _selected == _reasons[i]
                                  ? Center(
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.brand,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Text(_reasons[i],
                                style: const TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                    if (i < _reasons.length - 1)
                      Divider(color: AppColors.grey, height: 1),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Additional details (optional)',
                      labelText: 'Details',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.grey),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.grey),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () {},
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Submit Report',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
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
}
