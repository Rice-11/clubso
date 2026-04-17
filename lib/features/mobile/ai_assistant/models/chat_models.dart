import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

enum ChatRole {
  user,
  assistant;

  String get value => switch (this) {
    user => 'user',
    assistant => 'assistant',
  };

  static ChatRole fromString(String value) => switch (value) {
    'user' => user,
    'assistant' => assistant,
    _ => user,
  };
}

@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.thinkingContent,
    required this.timestamp,
  });

  final String id;
  final ChatRole role;
  final String content;
  final String? thinkingContent;
  final DateTime timestamp;

  bool get isUser => role == ChatRole.user;
  bool get isAssistant => role == ChatRole.assistant;

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role.value,
    'content': content,
    'thinking_content': thinkingContent,
    'timestamp': timestamp.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      role: ChatRole.fromString(json['role'] as String),
      content: json['content'] as String,
      thinkingContent: json['thinking_content'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// A session is the in-memory + locally-persisted conversation.
/// Sessions are NEVER synced to the cloud (privacy-first per spec).
@immutable
class ChatSession {
  const ChatSession({
    required this.id,
    this.messages = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isEmpty => messages.isEmpty;
  int get messageCount => messages.length;

  ChatSession copyWith({
    String? id,
    List<ChatMessage>? messages,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ChatSession(
      id: id ?? this.id,
      messages: messages ?? this.messages,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'messages': messages.map((m) => m.toJson()).toList(),
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String,
      messages:
          (json['messages'] as List<dynamic>?)
              ?.map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Creates a new empty session with a generated ID.
  factory ChatSession.create() {
    final now = DateTime.now();
    return ChatSession(
      id: const Uuid().v4(),
      messages: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Returns a new session with [message] appended and updatedAt refreshed.
  ChatSession addMessage(ChatMessage message) {
    return copyWith(
      messages: [...messages, message],
      updatedAt: DateTime.now(),
    );
  }
}
