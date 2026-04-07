library;

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../models/chat_models.dart';

/// Chat message bubble.
///
/// User messages: dark rounded pill (black bg, white text), right-aligned.
/// AI messages: no bubble — plain markdown text with a small brand dot avatar.
class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final ChatMessage message;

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
    final isUser = message.isUser;
    final theme = Theme.of(context);
    final displayText = _displayText(message.content);
    final timestamp = DateFormat('HH:mm').format(message.timestamp);

    if (isUser) {
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2, left: 56),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: const BoxDecoration(
                color: AppColors.black,
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              child: Text(
                displayText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.white,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              timestamp,
              style: const TextStyle(fontSize: 10, color: AppColors.greyDark),
            ),
          ],
        ),
      );
    }

    // AI message — no bubble, small brand dot avatar on left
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MarkdownBody(
                  data: displayText,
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
                const SizedBox(height: 4),
                Text(
                  timestamp,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.greyDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
