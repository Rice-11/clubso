/// Club Profile Screen for CLUBSO.
///
/// Detail view for a single club, showing description, Exco members,
/// and the conditional Join/Member Portal button.
/// FR 2.0: Club Registry & Directory.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:clubso/core/models/club_model.dart';
import 'package:clubso/core/models/membership_model.dart';
import 'package:clubso/core/services/supabase_service.dart';
import 'package:clubso/core/constants/supabase_constants.dart';
import '../providers/club_registry_providers.dart';

/// Club profile / detail page.
///
/// Shows club info, Exco members, and a context-aware action button:
/// - No membership → "Join Club"
/// - Active → "View Member Portal"
/// - Inactive/Banned → disabled state
class ClubProfileScreen extends ConsumerWidget {
  const ClubProfileScreen({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(clubRegistryDetailProvider(clubId));
    final theme = Theme.of(context);

    return Scaffold(
      body: detailAsync.when(
        data: (detail) {
          if (detail == null) {
            return _buildNotFound(theme, context);
          }

          final club = detail.club;

          return CustomScrollView(
            slivers: [
              // ── Hero Header ──────────────────────────
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    club.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                    ),
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _categoryColor(club.category),
                          _categoryColor(club.category).withValues(alpha: 0.6),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        _categoryIcon(club.category),
                        size: 80,
                        color: Colors.white.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Category & Faculty badges ──────────
                      Wrap(
                        spacing: 8,
                        children: [
                          _Badge(
                            label: club.category,
                            color: _categoryColor(club.category),
                          ),
                          if (club.facultyId != null)
                            _Badge(
                              label: club.facultyId!,
                              color: theme.colorScheme.tertiary,
                            ),
                          _Badge(
                            label: '${detail.memberCount} members',
                            color: theme.colorScheme.secondary,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // ── Description ──────────────────────
                      if (club.description != null) ...[
                        Text(
                          'About',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          club.description!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.75,
                            ),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],

                      // ── Exco Members ──────────────────────
                      Text(
                        'Executive Committee',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (detail.excoMembers.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'No executive members assigned yet',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.5,
                              ),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ...detail.excoMembers.map(
                          (m) => _ExcoMemberTile(member: m),
                        ),

                      const SizedBox(height: 32),

                      // ── Join / Member Portal Button ────────
                      _JoinButton(clubId: clubId, club: detail.club),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => _buildError(theme, context, err.toString()),
      ),
    );
  }

  Widget _buildNotFound(ThemeData theme, BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.group_off_rounded,
            size: 64,
            color: theme.colorScheme.error.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text('Club not found', style: theme.textTheme.titleMedium),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ThemeData theme, BuildContext context, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: theme.colorScheme.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text('Something went wrong', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  static Color _categoryColor(String category) {
    switch (category) {
      case 'Academic':
        return const Color(0xFF3B82F6);
      case 'Sports':
        return const Color(0xFF10B981);
      case 'Arts':
        return const Color(0xFFF59E0B);
      case 'Cultural':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF8B5CF6);
    }
  }

  static IconData _categoryIcon(String category) {
    switch (category) {
      case 'Academic':
        return Icons.school_rounded;
      case 'Sports':
        return Icons.sports_soccer_rounded;
      case 'Arts':
        return Icons.palette_rounded;
      case 'Cultural':
        return Icons.diversity_3_rounded;
      default:
        return Icons.groups_rounded;
    }
  }
}

// ============================================================
// Sub-widgets
// ============================================================

/// Category / faculty badge chip.
class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// Exco member list tile.
class _ExcoMemberTile extends StatelessWidget {
  const _ExcoMemberTile({required this.member});

  final MembershipModel member;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        tileColor: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.3,
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          backgroundImage: member.studentAvatarUrl != null
              ? NetworkImage(member.studentAvatarUrl!)
              : null,
          child: member.studentAvatarUrl == null
              ? Icon(
                  Icons.person_rounded,
                  color: theme.colorScheme.primary,
                  size: 22,
                )
              : null,
        ),
        title: Text(
          member.studentName ?? 'Unknown Member',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            member.roleLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

/// Conditional Join / Member Portal button with Academic Integrity check.
class _JoinButton extends ConsumerStatefulWidget {
  const _JoinButton({required this.clubId, required this.club});

  final String clubId;
  final ClubModel club;

  @override
  ConsumerState<_JoinButton> createState() => _JoinButtonState();
}

class _JoinButtonState extends ConsumerState<_JoinButton> {
  bool _isJoining = false;

  @override
  Widget build(BuildContext context) {
    final membershipAsync = ref.watch(membershipStatusProvider(widget.clubId));
    final theme = Theme.of(context);

    return membershipAsync.when(
      data: (membership) {
        // Already an active member
        if (membership != null && membership.isActive) {
          return SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                // TODO: Navigate to Member Portal
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Member Portal coming soon!')),
                );
              },
              icon: const Icon(Icons.badge_rounded),
              label: const Text('View Member Portal'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          );
        }

        // Inactive or banned
        if (membership != null) {
          final statusLabel = membership.isBanned
              ? 'Membership Banned'
              : 'Membership Inactive';
          return SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.block_rounded),
              label: Text(statusLabel),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                disabledBackgroundColor:
                    theme.colorScheme.surfaceContainerHighest,
              ),
            ),
          );
        }

        // Not a member — show Join button
        return SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: _isJoining ? null : () => _handleJoin(context),
            icon: _isJoining
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.group_add_rounded),
            label: Text(_isJoining ? 'Joining...' : 'Join Club'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox(
        height: 52,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Future<void> _handleJoin(BuildContext context) async {
    final club = widget.club;

    // ── Academic Integrity Check ──────────────────
    // If club is Academic, verify the student's faculty matches
    if (club.isAcademic && club.facultyId != null) {
      final studentFaculty = await ref.read(
        currentStudentFacultyProvider.future,
      );

      if (studentFaculty == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Unable to verify your faculty. Please complete your student profile first.',
              ),
            ),
          );
        }
        return;
      }

      if (studentFaculty != club.facultyId) {
        if (mounted) {
          _showFacultyMismatchDialog(context, club.facultyId!, studentFaculty);
        }
        return;
      }
    }

    // ── Proceed with Join ───────────────────────
    setState(() => _isJoining = true);

    try {
      final service = ref.read(clubRegistryServiceProvider);

      // Get current user's profile ID
      final profileData = await _getCurrentProfileId();
      if (profileData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please sign in to join a club.')),
          );
        }
        return;
      }

      await service.joinClub(clubId: widget.clubId, studentId: profileData);

      // Refresh the membership status
      ref.invalidate(membershipStatusProvider(widget.clubId));
      ref.invalidate(clubRegistryDetailProvider(widget.clubId));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('You have joined the club!'),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to join: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  /// Retrieves the current user's profile ID from Supabase.
  Future<String?> _getCurrentProfileId() async {
    final user = SupabaseService.currentUser;
    if (user == null) return null;

    try {
      final response = await SupabaseService.from(
        Tables.profile,
      ).select('id').eq('user_id', user.id).maybeSingle();

      if (response == null) return null;
      return response['id'] as String;
    } catch (_) {
      return null;
    }
  }

  void _showFacultyMismatchDialog(
    BuildContext context,
    String clubFaculty,
    String studentFaculty,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: Icon(
          Icons.school_rounded,
          color: Theme.of(context).colorScheme.error,
          size: 40,
        ),
        title: const Text('Faculty Mismatch'),
        content: Text(
          'This is an Academic club for $clubFaculty students. '
          'Your faculty is $studentFaculty.\n\n'
          'As per TARUMT guidelines, you can only join Academic clubs '
          'that match your faculty.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Understood'),
          ),
        ],
      ),
    );
  }
}
