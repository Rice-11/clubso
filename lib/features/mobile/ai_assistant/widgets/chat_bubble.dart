library;

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../models/chat_models.dart';

class ChatBubble extends StatelessWidget {
  const ChatBubble({super.key, required this.message});

  final ChatMessage message;

  /// Replaces [CLUB:id:name] and [EVENT:id:name] markers with just the name
  /// so the sentence reads naturally. The actual cards are rendered separately
  /// below the bubble by the parent widget.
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
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final theme = Theme.of(context);
    final displayText = _displayText(message.content);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.brandLight,
              child: const Icon(
                Icons.smart_toy_outlined,
                size: 16,
                color: AppColors.brandDark,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              decoration: BoxDecoration(
                color: isUser ? AppColors.brand : AppColors.brandLight,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (isUser)
                    Text(
                      displayText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.black,
                      ),
                    )
                  else
                    MarkdownBody(
                      data: displayText,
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
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('HH:mm').format(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: (isUser ? AppColors.black : AppColors.greyDark)
                          .withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}
