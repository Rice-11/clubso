/// Preview: Club Documents — static replica.
library;

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// ── Mock data ─────────────────────────────────────────────────────────────────

typedef _DocData = ({String id, String name, String date, String type});

const _kDocs = <_DocData>[
  (
    id: 'doc-001',
    name: 'CS Society Constitution 2024.pdf',
    date: '1 Jan 2024',
    type: 'constitution',
  ),
  (
    id: 'doc-002',
    name: 'Annual Report 2023.pdf',
    date: '15 Dec 2023',
    type: 'report',
  ),
  (
    id: 'doc-003',
    name: 'Event Proposal — Hackathon 2024.docx',
    date: '10 Feb 2024',
    type: 'general',
  ),
  (
    id: 'doc-004',
    name: 'Budget Plan Q1 2024.pdf',
    date: '5 Jan 2024',
    type: 'general',
  ),
];

class PreviewClubDocuments extends StatefulWidget {
  const PreviewClubDocuments({super.key});

  @override
  State<PreviewClubDocuments> createState() => _PreviewClubDocumentsState();
}

class _PreviewClubDocumentsState extends State<PreviewClubDocuments> {
  void _showDeleteDialog(String docName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('This cannot be undone. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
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
        title: const Text('Documents'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _kDocs.length,
        itemBuilder: (_, i) {
          final doc = _kDocs[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              onTap: () {},
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.brandLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: AppColors.brandDark,
                  size: 20,
                ),
              ),
              title: Text(
                doc.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                doc.date,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.open_in_new,
                      size: 20,
                      color: AppColors.brand,
                    ),
                    tooltip: 'Open document',
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.danger,
                    ),
                    tooltip: 'Delete',
                    onPressed: () => _showDeleteDialog(doc.name),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
