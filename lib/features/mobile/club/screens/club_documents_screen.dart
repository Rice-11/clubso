library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_toast.dart';
import '../providers/providers.dart';
import '../repositories/club_repository.dart';
import '../../profile/providers/profile_provider.dart';

class ClubDocumentsScreen extends ConsumerStatefulWidget {
  const ClubDocumentsScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<ClubDocumentsScreen> createState() =>
      _ClubDocumentsScreenState();
}

class _ClubDocumentsScreenState extends ConsumerState<ClubDocumentsScreen> {
  bool _isUploading = false;

  Future<void> _uploadDocument() async {
    final profile = ref.read(profileProvider).profile;
    if (profile == null) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.path == null) return;

    setState(() => _isUploading = true);
    try {
      await ClubRepository.instance.uploadDocument(
        clubId: widget.clubId,
        uploadedById: profile.profileId,
        file: File(file.path!),
        documentType: 'general',
        title: file.name,
      );
      if (mounted) {
        AppToast.showSuccess(context, 'Document uploaded successfully');
        ref.invalidate(clubDocumentsProvider(widget.clubId));
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Upload failed: $e');
      }
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _confirmDelete(String documentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('This cannot be undone. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ClubRepository.instance.deleteDocument(documentId);
      if (mounted) {
        AppToast.showSuccess(context, 'Document deleted');
        ref.invalidate(clubDocumentsProvider(widget.clubId));
      }
    } catch (e) {
      if (mounted) AppToast.showError(context, 'Delete failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final docsAsync = ref.watch(clubDocumentsProvider(widget.clubId));
    final myMembership = ref
        .watch(
          clubMembershipProvider((
            clubId: widget.clubId,
            profileId: ref.watch(profileProvider).profile?.profileId ?? '',
          )),
        )
        .asData
        ?.value;
    final canUpload = myMembership?.role.isExco == true;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          if (canUpload)
            _isUploading
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: AppColors.brand,
                        strokeWidth: 2,
                      ),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.upload_file_outlined),
                    onPressed: _uploadDocument,
                  ),
        ],
      ),
      body: docsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.brand),
        ),
        error: (e, _) => Center(
          child: Text(
            'Failed to load documents',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        data: (docs) => docs.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.folder_open_outlined,
                      size: 64,
                      color: AppColors.grey,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No documents yet',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.greyDark,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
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
                        doc['file_name'] as String? ?? 'Document',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        doc['created_at'] != null
                            ? DateFormat('d MMM yyyy').format(
                                DateTime.parse(doc['created_at'] as String),
                              )
                            : '',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.greyDark,
                        ),
                      ),
                      trailing: canUpload
                          ? IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: AppColors.danger,
                              ),
                              onPressed: () =>
                                  _confirmDelete(doc['id'] as String),
                            )
                          : null,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
