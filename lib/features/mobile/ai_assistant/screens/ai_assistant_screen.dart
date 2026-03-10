library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
        title: const Text('Clear Chat'),
        content: const Text(
          'All messages will be permanently deleted from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => ctx.pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('Clear'),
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

    return Scaffold(
      appBar: AppBar(
        title: Row(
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
            const Text('CLUBSO Assistant'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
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
                    'Chats are stored locally on this device only',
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
                        (state.isLoading ? 1 : 0) +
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
                      if (state.isLoading && i == messages.length) {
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
                    decoration: InputDecoration(
                      hintText: 'Ask me anything about clubs and events…',
                      hintStyle: const TextStyle(fontSize: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: state.isLoading ? null : _send,
                  icon: const Icon(Icons.send),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.brand,
                    foregroundColor: AppColors.black,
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
    final clubRegex = RegExp(r'\[CLUB:([^:\]]+):([^\]]+)\]');
    for (final m in clubRegex.allMatches(content)) {
      // Strip any stray brackets/spaces the model may have added around the ID
      final clubId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      cards.add(RecommendationCard(clubId: clubId, clubName: m.group(2)!));
    }
    final eventRegex = RegExp(r'\[EVENT:([^:\]]+):([^\]]+)\]');
    for (final m in eventRegex.allMatches(content)) {
      final eventId = m.group(1)!.replaceAll(RegExp(r'[\[\]\s]'), '');
      cards.add(
        EventRecommendationCard(eventId: eventId, eventName: m.group(2)!),
      );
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
            'Hi! I\'m your CLUBSO assistant',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ask me about clubs, events, or get personalized recommendations.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.greyDark,
            ),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _SuggestionChip('Recommend clubs for me'),
              _SuggestionChip('Events this week'),
              _SuggestionChip('Popular clubs'),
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
