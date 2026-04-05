library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/app_filled_button.dart';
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('clear this chat?'),
        content: const Text(
          'all messages will be gone from your device. no take-backs.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('nah'),
          ),
          AppFilledButton(
            onPressed: () => ctx.pop(true),
            backgroundColor: AppColors.danger,
            inline: true,
            child: const Text('yeah, clear it'),
          ),
        ],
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

    // Auto-scroll as streaming text comes in.
    ref.listen<ChatState>(chatProvider, (prev, next) {
      if (next.isStreaming &&
          next.streamingContent != prev?.streamingContent) {
        _scrollToBottomInstant();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.brandLight,
              child: Icon(
                Icons.smart_toy_outlined,
                size: 16,
                color: AppColors.brandDark,
              ),
            ),
            SizedBox(width: 8),
            Text('CLUBSO Assistant'),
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
          // Privacy notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: AppColors.brandLight.withValues(alpha: 0.4),
            child: const Row(
              children: [
                Icon(Icons.lock_outlined, size: 12, color: AppColors.greyDark),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'btw, this chat stays on your phone only',
                    style: TextStyle(fontSize: 10, color: AppColors.greyDark),
                  ),
                ),
              ],
            ),
          ),

          // Message list
          Expanded(
            child: messages.isEmpty
                ? _EmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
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
                            // Parse recommendation cards from assistant messages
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

          // Input bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    maxLines: 4,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'type anything...',
                      hintStyle: TextStyle(
                        fontSize: 15,
                        color: Color(0xFFADB5BD),
                      ),
                      filled: true,
                      fillColor: Color(0xFFF2F3F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(50)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: (state.isLoading || state.isStreaming) ? null : _send,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.grey,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  /// Parses [CLUB:id:name] and [EVENT:id:name] markers from AI response.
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
      // Look up the event in the cached catalog to enrich the card.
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

    final createEventRegex = RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]');
    for (final m in createEventRegex.allMatches(content)) {
      final clubId = m.group(1)!;
      final jsonString = m.group(2)!;
      cards.add(CreateEventCard(clubId: clubId, eventJson: jsonString));
    }

    return cards;
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.smart_toy_outlined, size: 64, color: AppColors.grey),
          const SizedBox(height: 12),
          Text(
            'hey',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ask me about clubs, events, whatever',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _SuggestionChip('recommend clubs for me'),
              _SuggestionChip('what\'s on this week'),
              _SuggestionChip('popular clubs'),
            ],
          ),
        ],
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
      label: Text(text, style: const TextStyle(fontSize: 12)),
      onPressed: () => ref.read(chatProvider.notifier).sendMessage(text),
      backgroundColor: AppColors.brandLight,
      side: const BorderSide(color: AppColors.brand, width: 0.5),
    );
  }
}

/// Streaming bubble — shows partial AI text with a blinking cursor as chunks
/// arrive from Gemini. When [content] is empty it falls back to the 3-dot
/// indicator while waiting for the first chunk.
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
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayText = _displayText(widget.content);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.brandLight,
            child: Icon(
              Icons.smart_toy_outlined,
              size: 16,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              decoration: const BoxDecoration(
                color: AppColors.brandLight,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: widget.content.isEmpty
                  // Still waiting for first chunk — show the 3 dots.
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Dot(),
                        SizedBox(width: 4),
                        _Dot(),
                        SizedBox(width: 4),
                        _Dot(),
                      ],
                    )
                  // Text is flowing — render with blinking cursor.
                  : MarkdownBody(
                      data: '$displayText${_cursorVisible ? ' ▌' : ''}',
                      styleSheet: MarkdownStyleSheet(
                        p: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.black,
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
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.brandLight,
            child: Icon(
              Icons.smart_toy_outlined,
              size: 16,
              color: AppColors.brandDark,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(),
                SizedBox(width: 4),
                _Dot(),
                SizedBox(width: 4),
                _Dot(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: AppColors.greyDark,
        shape: BoxShape.circle,
      ),
    );
  }
}
