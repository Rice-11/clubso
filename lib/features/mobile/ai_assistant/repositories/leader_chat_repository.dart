library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_models.dart';

/// Local-only repository for leader event-planning chat sessions.
///
/// Stores chat history in [SharedPreferences] per club.
class LeaderChatRepository {
  LeaderChatRepository._();
  static final LeaderChatRepository instance = LeaderChatRepository._();

  String _storageKey(String clubId) => 'leader_chat_session_v1_$clubId';

  Future<ChatSession?> loadSession(String clubId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(_storageKey(clubId));
      if (encoded == null) return null;

      final map = jsonDecode(encoded) as Map<String, dynamic>;
      return ChatSession.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(String clubId, ChatSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey(clubId), jsonEncode(session.toJson()));
  }

  Future<void> clearSession(String clubId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey(clubId));
  }

  Future<ChatSession> appendMessage(String clubId, ChatMessage message) async {
    final existing = await loadSession(clubId);
    final session = existing ?? ChatSession.create();
    final updated = session.addMessage(message);
    await saveSession(clubId, updated);
    return updated;
  }
}
