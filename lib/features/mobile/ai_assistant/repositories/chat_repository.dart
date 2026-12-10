/// Saves and loads the student AI chat on this device only (never sent to the cloud).
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_models.dart';

class ChatRepository {
  ChatRepository._();
  static final ChatRepository instance = ChatRepository._();

  static const String _storageKey = 'ai_chat_session_v1';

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

  Future<void> saveSession(ChatSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(session.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<ChatSession> appendMessage(ChatMessage message) async {
    final existing = await loadSession();
    final session = existing ?? ChatSession.create();
    final updated = session.addMessage(message);
    await saveSession(updated);
    return updated;
  }
}
