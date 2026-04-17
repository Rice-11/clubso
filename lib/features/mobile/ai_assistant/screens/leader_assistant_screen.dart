library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
import '../../club/providers/club_providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/providers.dart';
import '../widgets/widgets.dart';

class LeaderAssistantScreen extends ConsumerStatefulWidget {
  const LeaderAssistantScreen({super.key, required this.clubId});

  final String clubId;

  @override
  ConsumerState<LeaderAssistantScreen> createState() =>
      _LeaderAssistantScreenState();
}

class _LeaderAssistantScreenState
    extends ConsumerState<LeaderAssistantScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _scrollToBottomInstant() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  Future<void> _send() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    await ref
        .read(leaderChatProvider(widget.clubId).notifier)
        .sendMessage(text);
    _scrollToBottom();
  }

  Future<void> _clearSession() async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Clear planner chat?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'This removes the local planning history for this club from your device.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.black,
                        side: const BorderSide(color: AppColors.grey),
                        minimumSize: const Size(0, 52),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.danger,
                        foregroundColor: AppColors.white,
                        minimumSize: const Size(0, 52),
                      ),
                      child: const Text('Clear chat'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      await ref
          .read(leaderChatProvider(widget.clubId).notifier)
          .clearSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).profile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      );
    }

    final membershipAsync = ref.watch(
      clubMembershipProvider((
        clubId: widget.clubId,
        profileId: profile.profileId,
      )),
    );

    return membershipAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.brand)),
      ),
      error: (_, _) => const _LeaderAccessDenied(),
      data: (membership) {
        if (membership == null || !membership.role.isLeadership) {
          return const _LeaderAccessDenied();
        }

        final state = ref.watch(leaderChatProvider(widget.clubId));
        final messages = state.session?.messages ?? [];
        final theme = Theme.of(context);

        ref.listen<LeaderChatState>(leaderChatProvider(widget.clubId), (
          prev,
          next,
        ) {
          if (next.isStreaming &&
              next.streamingContent != prev?.streamingContent) {
            _scrollToBottomInstant();
          }
        });

        return Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            title: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Event Planner', style: theme.textTheme.titleMedium),
                Text(
                  'Gemini Flash Lite',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.greyDark,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                onPressed: messages.isEmpty ? null : _clearSession,
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: messages.isEmpty
                    ? _LeaderEmptyState(clubId: widget.clubId)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount:
                            messages.length +
                            (state.isLoading || state.isStreaming ? 1 : 0) +
                            (state.errorMessage != null ? 1 : 0),
                        itemBuilder: (_, i) {
                          if (i < messages.length) {
                            final msg = messages[i];
                            return Column(
                              crossAxisAlignment: msg.isUser
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                ChatBubble(message: msg),
                                if (msg.isAssistant)
                                  ..._parseCreateEventCards(msg.content),
                              ],
                            );
                          }
                          if ((state.isLoading || state.isStreaming) &&
                              i == messages.length) {
                            if (state.isStreaming) {
                              return _StreamingBubble(
                                content: state.streamingContent ?? '',
                              );
                            }
                            return const _TypingIndicator();
                          }
                          if (state.errorMessage != null) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Center(
                                child: Text(
                                  state.errorMessage!,
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
              ),
              _InputBar(
                controller: _inputController,
                isLoading: state.isLoading || state.isStreaming,
                onSend: _send,
                hintText: 'Describe the event you want to plan...',
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _parseCreateEventCards(String content) {
    final cards = <Widget>[];
    final createEventRegex = RegExp(
      r'\[CREATE_EVENT:([^:]+):(.+?)\]',
      dotAll: true,
    );
    for (final m in createEventRegex.allMatches(content)) {
      cards.add(
        CreateEventCard(clubId: m.group(1)!, eventJson: m.group(2)!),
      );
    }
    return cards;
  }
}

// ── Access denied ─────────────────────────────────────────────────────────────

class _LeaderAccessDenied extends StatelessWidget {
  const _LeaderAccessDenied();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Event Planner')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.lock_outline,
                size: 56,
                color: AppColors.greyDark,
              ),
              const SizedBox(height: 12),
              Text(
                'This planner is available to President and Vice President roles only.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.greyDark,
                ),
              ),
              const SizedBox(height: 16),
              AppFilledButton(
                onPressed: () => context.goNamed(RouteNames.aiAssistant),
                inline: true,
                child: const Text('Open Student Assistant'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _LeaderEmptyState extends ConsumerWidget {
  const _LeaderEmptyState({required this.clubId});
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final clubAsync = ref.watch(clubDetailProvider(clubId));
    final clubName = clubAsync.value?.name ?? 'your club';

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Plan events for\n$clubName',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Describe an event and I\'ll draft the details.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.greyDark,
              ),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _SuggestionChip(clubId: clubId, text: 'Plan a workshop'),
                _SuggestionChip(
                  clubId: clubId,
                  text: 'Draft a volunteer event',
                ),
                _SuggestionChip(
                  clubId: clubId,
                  text: 'Create a networking night',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip({required this.clubId, required this.text});
  final String clubId;
  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ActionChip(
      label: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          color: AppColors.black,
          fontWeight: FontWeight.w400,
        ),
      ),
      onPressed: () =>
          ref.read(leaderChatProvider(clubId).notifier).sendMessage(text),
      backgroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.grey, width: 1.5),
      shape: const StadiumBorder(),
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.isLoading,
    required this.onSend,
    this.hintText = 'Ask anything...',
  });

  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSend;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        bottomInset > 0 ? 8 : bottomPadding + 8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.grey)),
      ),
      child: TextField(
        controller: controller,
        minLines: 1,
        maxLines: 4,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => onSend(),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(fontSize: 15, color: AppColors.greyDark),
          filled: true,
          fillColor: AppColors.grey,
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(50)),
            borderSide: BorderSide.none,
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(50)),
            borderSide: BorderSide.none,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(50)),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 11,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              Icons.arrow_upward_rounded,
              color: isLoading ? AppColors.grey : AppColors.brand,
              size: 20,
            ),
            onPressed: isLoading ? null : onSend,
          ),
        ),
      ),
    );
  }
}

// ── Streaming bubble ──────────────────────────────────────────────────────────

class _StreamingBubble extends StatefulWidget {
  const _StreamingBubble({required this.content});
  final String content;

  @override
  State<_StreamingBubble> createState() => _StreamingBubbleState();
}

class _StreamingBubbleState extends State<_StreamingBubble> {
  bool _cursorVisible = true;
  Timer? _cursorTimer;

  @override
  void initState() {
    super.initState();
    _cursorTimer = Timer.periodic(const Duration(milliseconds: 530), (_) {
      if (mounted) setState(() => _cursorVisible = !_cursorVisible);
    });
  }

  @override
  void dispose() {
    _cursorTimer?.cancel();
    super.dispose();
  }

  String _displayText(String content) {
    return content
        .replaceAllMapped(
          RegExp(r'\[CLUB:[^:\]]+:([^\]]+)\]'),
          (m) => m.group(1)!,
        )
        .replaceAllMapped(
          RegExp(r'\[EVENT:[^:\]]+:([^\]]+)\]'),
          (m) => m.group(1)!,
        )
        .replaceAll(RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true), '')
        // Strip any unclosed marker at the tail (safety net for partial streaming)
        .replaceAll(RegExp(r'\[[A-Z][A-Z_]*:[^\]]*$'), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayText = _displayText(widget.content);

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2, right: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: AppColors.brandDark,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: widget.content.isEmpty
                ? const _TypingDots()
                : MarkdownBody(
                    data: '$displayText${_cursorVisible ? ' ▌' : ''}',
                    styleSheet: MarkdownStyleSheet(
                      p: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                        height: 1.5,
                      ),
                      h1: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                      ),
                      h2: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                      ),
                      h3: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                      ),
                      em: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                        fontStyle: FontStyle.italic,
                      ),
                      strong: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.bold,
                      ),
                      blockquote: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.greyDark,
                      ),
                      listBullet: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                      ),
                      blockSpacing: 6,
                      listIndent: 16,
                      pPadding: EdgeInsets.zero,
                    ),
                    shrinkWrap: true,
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Typing indicator ──────────────────────────────────────────────────────────

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            margin: const EdgeInsets.only(top: 2),
            decoration: const BoxDecoration(
              color: AppColors.brandDark,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: _TypingDots(),
          ),
        ],
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final t = (_controller.value - delay).clamp(0.0, 1.0);
            final opacity =
                (0.3 + 0.7 * (t < 0.5 ? t * 2 : (1 - t) * 2)).clamp(
                  0.3,
                  1.0,
                );
            return Padding(
              padding: EdgeInsets.only(right: i < 2 ? 4 : 0),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.greyDark,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
