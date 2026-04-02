/// Club Detail Modal — Admin view for individual club information.
///
/// Shows club metadata, member list, event history, and documents.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/models/club_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/club_detail_providers.dart';

// ── Design tokens ────────────────────────────────────────────────────────────

const _kBorder = Color(0xFFE2E8F0); // slate-200
const _kText = Color(0xFF0F172A); // slate-900
const _kSubtext = Color(0xFF64748B); // slate-500
const _kBg = Color(0xFFF8FAFC); // slate-50

/// Shows a modal dialog with club details.
class ClubDetailModal extends ConsumerWidget {
  const ClubDetailModal({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubDetailProvider(clubId));

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: clubAsync.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (err, st) => Scaffold(
          appBar: AppBar(
            title: const Text('Club Details'),
          ),
          body: Center(
            child: Text('Error: $err'),
          ),
        ),
        data: (club) => club == null
            ? Scaffold(
                appBar: AppBar(title: const Text('Club Details')),
                body: const Center(child: Text('Club not found')),
              )
            : Scaffold(
                appBar: AppBar(
                  title: const Text('Club Details'),
                  centerTitle: false,
                ),
                body: _ClubDetailContent(club: club, clubId: clubId),
              ),
      ),
    );
  }
}

// ── Content ────────────────────────────────────────────────────────────────

class _ClubDetailContent extends ConsumerWidget {
  const _ClubDetailContent({
    required this.club,
    required this.clubId,
  });

  final ClubModel club;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 500,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: Logo + Name ─────────────────────────────
            _buildHeader(context),
            const SizedBox(height: 20),

            // ── Metadata ─────────────────────────────────────────
            _buildMetadata(context),
            const SizedBox(height: 24),

            // ── Members section ─────────────────────────────────
            _buildMembersSection(context, ref),
            const SizedBox(height: 24),

            // ── Events section ──────────────────────────────────
            _buildEventsSection(context, ref),
            const SizedBox(height: 24),

            // ── Documents section ───────────────────────────────
            _buildDocumentsSection(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: _kBg,
          backgroundImage:
              club.logoUrl != null ? NetworkImage(club.logoUrl!) : null,
          child: club.logoUrl == null
              ? Text(
                  club.name.isNotEmpty ? club.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: _kSubtext,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                club.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(club.status)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      club.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _getStatusColor(club.status),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0E7FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      club.category,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4F46E5),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetadata(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (club.description != null && club.description!.isNotEmpty) ...[
            Text(
              'About',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              club.description!,
              style: const TextStyle(
                fontSize: 13,
                color: _kSubtext,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: _kBorder),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _MetaField(
                  label: 'Members',
                  value: '${club.memberCount ?? 0}',
                ),
              ),
              Expanded(
                child: _MetaField(
                  label: 'Created',
                  value: club.createdAt != null
                      ? DateFormat('MMM d, yyyy').format(club.createdAt!)
                      : '—',
                ),
              ),
            ],
          ),
          if (club.facultyId != null) ...[
            const SizedBox(height: 10),
            _MetaField(
              label: 'Faculty',
              value: club.facultyId!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMembersSection(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(clubMembersProvider(clubId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Members',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        membersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Text('Error: $err',
              style: const TextStyle(color: AppColors.danger)),
          data: (members) {
            if (members.isEmpty) {
              return const Text(
                'No members found',
                style: TextStyle(color: _kSubtext, fontSize: 13),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final member = members[index];
                return Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: _kBg,
                      backgroundImage: member.avatarUrl != null
                          ? NetworkImage(member.avatarUrl!)
                          : null,
                      child: member.avatarUrl == null
                          ? Text(
                              member.name[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _kSubtext,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _kText,
                            ),
                          ),
                          if (member.role != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              member.role!,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _kSubtext,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildEventsSection(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(clubEventsProvider(clubId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Events',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        eventsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Text('Error: $err',
              style: const TextStyle(color: AppColors.danger)),
          data: (events) {
            if (events.isEmpty) {
              return const Text(
                'No events found',
                style: TextStyle(color: _kSubtext, fontSize: 13),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: events.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final event = events[index];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _kBorder),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _kText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('MMM d, yyyy • hh:mm a')
                                  .format(event.startTime),
                              style: const TextStyle(
                                fontSize: 11,
                                color: _kSubtext,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getEventStatusColor(event.status)
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          event.status,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _getEventStatusColor(event.status),
                            letterSpacing: 0.2,
                          ),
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
    );
  }

  Widget _buildDocumentsSection(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(clubDocumentsProvider(clubId));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Documents',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        docsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Text('Error: $err',
              style: const TextStyle(color: AppColors.danger)),
          data: (docs) {
            if (docs.isEmpty) {
              return const Text(
                'No documents uploaded',
                style: TextStyle(color: _kSubtext, fontSize: 13),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final name = doc['name'] as String? ?? 'Unnamed';
                final type = doc['document_type'] as String? ?? 'Document';
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.description_outlined, size: 20),
                  title: Text(
                    name,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    type,
                    style: const TextStyle(fontSize: 11, color: _kSubtext),
                  ),
                  trailing: const Icon(Icons.download_outlined, size: 18),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    return switch (status.toLowerCase()) {
      'active' => AppColors.success,
      'pending' => AppColors.warning,
      'suspended' || 'inactive' => const Color(0xFFEA580C),
      'dissolved' || 'ghost' => AppColors.danger,
      _ => _kSubtext,
    };
  }

  Color _getEventStatusColor(String status) {
    return switch (status.toLowerCase()) {
      'approved' || 'published' => AppColors.success,
      'pending_approval' => AppColors.warning,
      'rejected' || 'cancelled' => AppColors.danger,
      _ => _kSubtext,
    };
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────

class _MetaField extends StatelessWidget {
  const _MetaField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: _kSubtext,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
      ],
    );
  }
}
