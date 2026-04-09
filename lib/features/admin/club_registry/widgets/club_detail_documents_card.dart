/// Club Detail Modal — Documents card.
///
/// Extracted from `club_detail_modal.dart` to reduce file size.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/club_detail_providers.dart';
import 'club_detail_tokens.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Documents card
// ─────────────────────────────────────────────────────────────────────────────

class ClubDetailDocumentsCard extends ConsumerWidget {
  const ClubDetailDocumentsCard({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(clubDocumentsProvider(clubId));

    return ClubDetailCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Text(
              'Documents',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: kDetailText,
              ),
            ),
          ),

          const Divider(height: 1, color: kDetailDivider),

          docsAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(
                  color: kDetailBrand,
                  strokeWidth: 2,
                ),
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Error: $e',
                style: const TextStyle(color: AppColors.danger, fontSize: 12),
              ),
            ),
            data: (docs) {
              if (docs.isEmpty) {
                // Empty state with illustration + upload button
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Folder illustration
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: kDetailBrand.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: const Icon(
                          Icons.folder_open_outlined,
                          size: 42,
                          color: kDetailBrand,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No documents uploaded.',
                        style: TextStyle(
                          fontSize: 13,
                          color: kDetailSubtext,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.upload_outlined, size: 14),
                        label: const Text(
                          'Upload File',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: kDetailBrand,
                          side: BorderSide(
                            color: kDetailBrand.withValues(alpha: 0.5),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, color: kDetailDivider),
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  final name = doc['file_name'] as String? ?? 'Unnamed';
                  final type = doc['document_type'] as String? ?? 'Document';
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: kDetailBrand.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.description_outlined,
                            size: 16,
                            color: kDetailBrand,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: kDetailText,
                                ),
                              ),
                              Text(
                                type,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: kDetailSubtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(
                            Icons.download_outlined,
                            size: 16,
                            color: kDetailSubtext,
                          ),
                          style: IconButton.styleFrom(
                            padding: const EdgeInsets.all(6),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
