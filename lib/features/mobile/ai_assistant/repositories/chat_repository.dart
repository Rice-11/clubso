/// Chat repository for the AI assistant feature.
///
/// Privacy-first: all chat data is stored locally on device only.
/// Never synced to Supabase or any remote server.
/// Per spec: session-based deletion on clear.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_models.dart';

/// Local-only repository for AI chat sessions.
///
/// Stores chat history in [SharedPreferences] under [_storageKey].
/// Data never leaves the device.
class ChatRepository {
  ChatRepository._();
  static final ChatRepository instance = ChatRepository._();

  static const String _storageKey = 'ai_chat_session_v1';

  // ─────────────────────────────────────────
  // Load / Save
  // ─────────────────────────────────────────

  /// Loads the current chat session from local storage.
  ///
  /// Returns null if no session exists.
  Future<ChatSession?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_storageKey);
      if (json == null) return null;

      final map = jsonDecode(json) as Map<String, dynamic>;
      return ChatSession.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Saves [session] to local storage.
  Future<void> saveSession(ChatSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(session.toJson()));
  }

  /// Clears the chat session from local storage.
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  // ─────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────

  /// Appends [message] to the current session and persists it.
  ///
  /// Creates a new session if none exists.
  Future<ChatSession> appendMessage(ChatMessage message) async {
    final existing = await loadSession();
    final session = existing ?? ChatSession.create();
    final updated = session.addMessage(message);
    await saveSession(updated);
    return updated;
  }
}
