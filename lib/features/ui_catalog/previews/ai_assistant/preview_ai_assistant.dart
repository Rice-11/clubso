import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';

// Mock messages for the preview
const _kMessages = [
  {
    'role': 'user',
    'content': 'recommend clubs for me',
  },
  {
    'role': 'assistant',
    'content':
        'Based on your interest in technology and creativity, here are some clubs you might enjoy:\n\n'
            '**CS Society** — Weekly workshops on programming, hackathons, and industry talks.\n\n'
            '**Photography Club** — Learn photography skills and join photo walks around campus.\n\n'
            '**Drama Club** — Annual musicals, improv sessions, and public speaking practice.',
  },
  {
    'role': 'user',
    'content': 'what\'s on this week',
  },
  {
    'role': 'assistant',
    'content':
        "Here's what's happening this week:\n\n"
            '• **Annual Hackathon 2025** — CS Society · Sat 22 Mar, 9:00 AM\n'
            '• **Drama Auditions** — Drama Club · Thu 20 Mar, 4:00 PM\n'
            '• **Campus Nature Walk** — Photography Club · Sun 23 Mar, 7:30 AM\n\n'
            'Tap any event for details and to register!',
  },
];

class PreviewAiAssistant extends StatefulWidget {
  const PreviewAiAssistant({super.key});

  @override
  State<PreviewAiAssistant> createState() => _PreviewAiAssistantState();
}

class _PreviewAiAssistantState extends State<PreviewAiAssistant> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, String>> _messages =
      _kMessages.map((m) => Map<String, String>.from(m)).toList();
  bool _isTyping = false;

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
    setState(() {
      _messages.add({'role': 'user', 'content': text});
      _isTyping = true;
    });
    _scrollToBottom();

    // Simulate a short typing delay
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!mounted) return;

    setState(() {
      _isTyping = false;
      _messages.add({
        'role': 'assistant',
        'content':
            'Thanks for your message! In the real app this would be answered by the CLUBSO AI using your university context.',
      });
    });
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
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('nah'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            child: const Text('yeah, clear it'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() => _messages.clear());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _messages.isEmpty ? null : _clearSession,
          ),
        ],
      ),
      body: Column(
        children: [
          // Privacy notice
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: AppColors.brandLight.withValues(alpha: 0.4),
            child: const Row(
              children: [
                Icon(Icons.lock_outlined,
                    size: 12, color: AppColors.greyDark),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'btw, this chat stays on your phone only',
                    style: TextStyle(
                        fontSize: 10, color: AppColors.greyDark),
                  ),
                ),
              ],
            ),
          ),

          // Message list
          Expanded(
            child: _messages.isEmpty
                ? _EmptyState(
                    onChipTap: (text) {
                      _inputController.text = text;
                      _send();
                    },
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount:
                        _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == _messages.length && _isTyping) {
                        return const _TypingIndicator();
                      }
                      final msg = _messages[i];
                      final isUser = msg['role'] == 'user';
                      return _ChatBubble(
                        content: msg['content'] ?? '',
                        isUser: isUser,
                      );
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
                      hintText: 'type anything...',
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
                  onPressed: _isTyping ? null : _send,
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
}

// ── Chat bubble ─────────────────────────────────────────────────────────────

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.content, required this.isUser});

  final String content;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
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
          ],
          Flexible(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              decoration: BoxDecoration(
                color: isUser
                    ? AppColors.brand
                    : AppColors.brandLight,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
              ),
              child: Text(
                content,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isUser
                      ? AppColors.black
                      : (isDark ? AppColors.black : AppColors.black),
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ── Typing indicator ─────────────────────────────────────────────────────────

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
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: AppColors.brandLight,
              borderRadius: BorderRadius.only(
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

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onChipTap});

  final void Function(String) onChipTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.smart_toy_outlined,
            size: 64,
            color: AppColors.grey,
          ),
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              'recommend clubs for me',
              "what's on this week",
              'popular clubs',
            ]
                .map(
                  (text) => ActionChip(
                    label: Text(text,
                        style: const TextStyle(fontSize: 12)),
                    onPressed: () => onChipTap(text),
                    backgroundColor: AppColors.brandLight,
                    side: const BorderSide(
                        color: AppColors.brand, width: 0.5),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
