// Content Moderator Test Screen.
//
// Chat-style UI to manually test text AND image moderation
// before delivering to teammates.

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:clubso/core/theme/app_colors.dart';
import 'package:clubso/edge/tflite_moderator/tflite_moderator.dart';
import 'package:clubso/edge/tflite_moderator/text_moderator.dart';
import 'package:clubso/edge/tflite_moderator/image_moderator.dart';

// Only import dart:io on native platforms
import 'dart:io' if (dart.library.html) 'dart:io';

/// A chat message bubble in the test UI.
class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.isUser,
    required this.isRestricted,
    this.timestamp,
    this.imageBytes,
    this.imageName,
  });

  final String text;
  final bool isUser;
  final bool isRestricted;
  final DateTime? timestamp;
  final Uint8List? imageBytes;
  final String? imageName;

  bool get hasImage => imageBytes != null;
}

/// Interactive chatbox for testing the content moderator.
class ModeratorTestScreen extends StatefulWidget {
  const ModeratorTestScreen({super.key});

  @override
  State<ModeratorTestScreen> createState() => _ModeratorTestScreenState();
}

class _ModeratorTestScreenState extends State<ModeratorTestScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      _ChatMessage(
        text:
            '👋 Welcome to the Content Moderator Testbench!\n\n'
            'Test both text AND image moderation:\n\n'
            '💬 **Text** — Type any message and hit send\n'
            '🖼️ **Image** — Click the image button to upload\n\n'
            'Try:\n'
            '• Normal text → should pass ✅\n'
            '• Profanity → should be flagged 🚫\n'
            '• Evasion tricks (f.u.c.k, sh1t) → caught 🔍\n'
            '• Upload any image → see scan result',
        isUser: false,
        isRestricted: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ────────────────────────────────────────────────────────────
  // Text Moderation
  // ────────────────────────────────────────────────────────────

  Future<void> _sendTextMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();

    setState(() {
      _messages.add(
        _ChatMessage(
          text: text,
          isUser: true,
          isRestricted: false,
          timestamp: DateTime.now(),
        ),
      );
      _isProcessing = true;
    });

    _scrollToBottom();

    final isRestricted = await Moderator.containsRestrictedText(text);
    final result = TextModerator.checkText(text);

    await Future.delayed(const Duration(milliseconds: 300));

    setState(() {
      if (isRestricted) {
        _messages.add(
          _ChatMessage(
            text:
                '🚫 BLOCKED — Restricted content detected.\n\n'
                '• Status: ${result.isApproved ? "Approved" : "Flagged"}\n'
                '• Confidence: ${result.confidenceScore.toStringAsFixed(2)}\n'
                '• Reason: ${result.reason ?? "N/A"}',
            isUser: false,
            isRestricted: true,
            timestamp: DateTime.now(),
          ),
        );
      } else {
        _messages.add(
          _ChatMessage(
            text:
                '✅ PASSED — Content is clean.\n\n'
                '• Status: Approved\n'
                '• Confidence: ${result.confidenceScore.toStringAsFixed(2)}',
            isUser: false,
            isRestricted: false,
            timestamp: DateTime.now(),
          ),
        );
      }
      _isProcessing = false;
    });

    _scrollToBottom();
  }

  // ────────────────────────────────────────────────────────────
  // Image Moderation
  // ────────────────────────────────────────────────────────────

  Future<void> _pickAndScanImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // Need bytes for web display + native scan
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;
      final fileName = file.name;

      // Show the user's image in chat
      setState(() {
        _messages.add(
          _ChatMessage(
            text: '📎 $fileName',
            isUser: true,
            isRestricted: false,
            timestamp: DateTime.now(),
            imageBytes: bytes,
            imageName: fileName,
          ),
        );
        _isProcessing = true;
      });

      _scrollToBottom();

      await Future.delayed(const Duration(milliseconds: 400));

      // Run image moderation
      ModerationResult scanResult;

      if (kIsWeb) {
        // On web, TFLite is not available
        scanResult = ModerationResult.flagged(
          'Image moderation uses TFLite (dart:ffi) which is not '
          'available on web.\n\n'
          'Deploy to Android/iOS/Desktop to test image scanning.\n'
          'Text moderation works fully on all platforms.',
          confidenceScore: 0.0,
        );
      } else {
        // On native, use the real scanner with the file path
        final filePath = file.path;
        if (filePath != null) {
          scanResult = await Moderator.scanImage(File(filePath));
        } else {
          scanResult = ModerationResult.flagged(
            'Could not access file path for scanning.',
            confidenceScore: 0.0,
          );
        }
      }

      setState(() {
        if (scanResult.isApproved) {
          _messages.add(
            _ChatMessage(
              text:
                  '✅ IMAGE PASSED — Content appears safe.\n\n'
                  '• Status: Approved\n'
                  '• Confidence: ${scanResult.confidenceScore.toStringAsFixed(2)}\n'
                  '• Engine: TFLite (${ImageModerator.isReady ? "loaded" : "stub"})',
              isUser: false,
              isRestricted: false,
              timestamp: DateTime.now(),
            ),
          );
        } else {
          _messages.add(
            _ChatMessage(
              text:
                  '🚫 IMAGE — ${scanResult.reason ?? "Flagged"}\n\n'
                  '• Status: ${scanResult.isApproved ? "Approved" : "Flagged"}\n'
                  '• Confidence: ${scanResult.confidenceScore.toStringAsFixed(2)}\n'
                  '• Engine: TFLite (${ImageModerator.isReady ? "loaded" : "not available"})',
              isUser: false,
              isRestricted: !scanResult.isApproved,
              timestamp: DateTime.now(),
            ),
          );
        }
        _isProcessing = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() {
        _messages.add(
          _ChatMessage(
            text: '❌ Error picking file: $e',
            isUser: false,
            isRestricted: true,
            timestamp: DateTime.now(),
          ),
        );
        _isProcessing = false;
      });
      _scrollToBottom();
    }
  }

  // ────────────────────────────────────────────────────────────
  // Helpers
  // ────────────────────────────────────────────────────────────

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

  void _clearChat() {
    setState(() {
      _messages.removeRange(1, _messages.length);
    });
  }

  // ────────────────────────────────────────────────────────────
  // Build
  // ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleBar(colorScheme),
          const SizedBox(height: 16),
          _buildStatsBar(colorScheme),
          const SizedBox(height: 16),
          Expanded(child: _buildChatArea(colorScheme)),
          const SizedBox(height: 12),
          _buildInputBar(colorScheme),
        ],
      ),
    );
  }

  Widget _buildTitleBar(ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(Icons.smart_toy, color: colorScheme.primary, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Content Moderator Testbench',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                'Test text & image moderation before delivery',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        // Platform badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: kIsWeb
                ? AppColors.warning.withValues(alpha: 0.15)
                : AppColors.success.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: kIsWeb
                  ? AppColors.warning.withValues(alpha: 0.4)
                  : AppColors.success.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                kIsWeb ? Icons.language : Icons.phone_android,
                size: 14,
                color: kIsWeb ? AppColors.warning : AppColors.success,
              ),
              const SizedBox(width: 4),
              Text(
                kIsWeb ? 'Web (text only)' : 'Native (full)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: kIsWeb ? AppColors.warning : AppColors.success,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        FilledButton.tonalIcon(
          onPressed: _clearChat,
          icon: const Icon(Icons.delete_sweep, size: 18),
          label: const Text('Clear'),
        ),
      ],
    );
  }

  Widget _buildStatsBar(ColorScheme colorScheme) {
    final totalText = _messages.where((m) => m.isUser && !m.hasImage).length;
    final totalImage = _messages.where((m) => m.isUser && m.hasImage).length;
    final flagged = _messages.where((m) => !m.isUser && m.isRestricted).length;
    final passed = (totalText + totalImage) - flagged;

    return Row(
      children: [
        _buildStatChip(
          'Text Tests',
          '$totalText',
          Icons.chat_bubble_outline,
          colorScheme.primary,
          colorScheme,
        ),
        const SizedBox(width: 12),
        _buildStatChip(
          'Image Tests',
          '$totalImage',
          Icons.image_outlined,
          AppColors.info,
          colorScheme,
        ),
        const SizedBox(width: 12),
        _buildStatChip(
          'Passed',
          '$passed',
          Icons.check_circle_outline,
          AppColors.success,
          colorScheme,
        ),
        const SizedBox(width: 12),
        _buildStatChip(
          'Flagged',
          '$flagged',
          Icons.block,
          AppColors.danger,
          colorScheme,
        ),
      ],
    );
  }

  Widget _buildStatChip(
    String label,
    String value,
    IconData icon,
    Color color,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatArea(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(16),
          itemCount: _messages.length + (_isProcessing ? 1 : 0),
          itemBuilder: (context, index) {
            if (index == _messages.length && _isProcessing) {
              return _buildTypingIndicator(colorScheme);
            }
            return _buildMessageBubble(_messages[index], colorScheme);
          },
        ),
      ),
    );
  }

  Widget _buildMessageBubble(_ChatMessage message, ColorScheme colorScheme) {
    final isUser = message.isUser;
    final time = message.timestamp != null
        ? '${message.timestamp!.hour.toString().padLeft(2, '0')}:'
              '${message.timestamp!.minute.toString().padLeft(2, '0')}'
        : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: message.isRestricted
                  ? AppColors.danger.withValues(alpha: 0.12)
                  : colorScheme.primaryContainer,
              child: Icon(
                message.isRestricted ? Icons.shield : Icons.smart_toy,
                size: 16,
                color: message.isRestricted
                    ? AppColors.danger
                    : colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? colorScheme.primaryContainer
                    : message.isRestricted
                    ? AppColors.danger.withValues(alpha: 0.06)
                    : colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                border: message.isRestricted
                    ? Border.all(color: AppColors.danger.withValues(alpha: 0.3))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Show image thumbnail if present
                  if (message.hasImage) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        message.imageBytes!,
                        width: 200,
                        height: 150,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 200,
                          height: 100,
                          color: colorScheme.surfaceContainerHighest,
                          child: Icon(
                            Icons.broken_image,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    message.text,
                    style: TextStyle(
                      color: isUser
                          ? colorScheme.onPrimaryContainer
                          : message.isRestricted
                          ? AppColors.danger
                          : colorScheme.onSurface,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.6,
                      ),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: colorScheme.primary,
              child: Icon(Icons.person, size: 16, color: colorScheme.onPrimary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: colorScheme.primaryContainer,
            child: Icon(
              Icons.smart_toy,
              size: 16,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Scanning...',
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          // Image upload button
          IconButton(
            onPressed: _isProcessing ? null : _pickAndScanImage,
            icon: const Icon(Icons.image_outlined, size: 22),
            tooltip: 'Upload image for scanning',
            style: IconButton.styleFrom(
              foregroundColor: colorScheme.primary,
              disabledForegroundColor: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 4),
          // Text input
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Type a message to test moderation...',
                hintStyle: TextStyle(color: colorScheme.onSurfaceVariant),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
              style: TextStyle(color: colorScheme.onSurface),
              onSubmitted: (_) => _sendTextMessage(),
              textInputAction: TextInputAction.send,
            ),
          ),
          const SizedBox(width: 8),
          // Send button
          IconButton.filled(
            onPressed: _isProcessing ? null : _sendTextMessage,
            icon: const Icon(Icons.send, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              disabledBackgroundColor: colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}
