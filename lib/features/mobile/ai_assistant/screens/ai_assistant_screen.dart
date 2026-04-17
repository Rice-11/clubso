library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/theme.dart';
import '../providers/providers.dart';
import '../widgets/widgets.dart';

/// AI assistant chat screen.
///
/// Privacy-first: all messages are stored locally on device only,
/// never synced to the cloud.
class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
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
    await ref.read(chatProvider.notifier).sendMessage(text);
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
              Text('Clear this chat?', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                'All messages will be gone from your device. No take-backs.',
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
      await ref.read(chatProvider.notifier).clearSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatProvider);
    final messages = state.session?.messages ?? [];
    final theme = Theme.of(context);

    ref.listen<ChatState>(chatProvider, (prev, next) {
      if (next.isStreaming && next.streamingContent != prev?.streamingContent) {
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
            Text('CLUBSO Assistant', style: theme.textTheme.titleMedium),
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
                ? const _EmptyState()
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
                              ..._parseRecommendations(msg.content),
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
          ),
        ],
      ),
    );
  }

  List<Widget> _parseRecommendations(String content) {
    final cards = <Widget>[];
    final upcomingEvents = ref.read(chatProvider).upcomingEvents;

    final clubRegex = RegExp(r'\[CLUB:([^:\]]+):([^\]]+)\]');
    for (final m in clubRegex.allMatches(content)) {
      final clubId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      cards.add(RecommendationCard(clubId: clubId, clubName: m.group(2)!));
    }

    final eventRegex = RegExp(r'\[EVENT:([^:\]]+):([^\]]+)\]');
    for (final m in eventRegex.allMatches(content)) {
      final eventId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      final eventName = m.group(2)!;
      final event = upcomingEvents.where((e) => e.id == eventId).firstOrNull;
      cards.add(
        EventRecommendationCard(
          eventId: eventId,
          eventName: eventName,
          startTime: event?.startTime,
          clubName: event?.clubName,
        ),
      );
    }

    return cards;
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'How can I help you\nthis morning?';
    if (h < 17) return 'How can I help you\nthis afternoon?';
    return 'How can I help you\nthis evening?';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _greeting,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: AppColors.black,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 32),
            const Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                _SuggestionChip('recommend clubs for me'),
                _SuggestionChip("what's on this week"),
                _SuggestionChip('popular clubs'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends ConsumerWidget {
  const _SuggestionChip(this.text);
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
      onPressed: () => ref.read(chatProvider.notifier).sendMessage(text),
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
  });

  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSend;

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
          hintText: 'Ask anything...',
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
        .replaceAllMapped(
          RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true),
          (_) => '',
        )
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
              color: AppColors.brand,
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
                      strong: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                        fontWeight: FontWeight.bold,
                      ),
                      listBullet: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                      ),
                      blockSpacing: 0,
                      listIndent: 12,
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
              color: AppColors.brand,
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
