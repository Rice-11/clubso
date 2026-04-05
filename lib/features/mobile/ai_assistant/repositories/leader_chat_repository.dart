library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_models.dart';

/// Local-only repository for Leader Event Planning AI chat sessions.
///
/// Stores chat history in [SharedPreferences] per club.
class LeaderChatRepository {
  LeaderChatRepository._();
  static final LeaderChatRepository instance = LeaderChatRepository._();

  String _getStorageKey(String clubId) => 'leader_chat_session_v1_$clubId';

  // ─────────────────────────────────────────
  // Load / Save
  // ─────────────────────────────────────────

  Future<ChatSession?> loadSession(String clubId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_getStorageKey(clubId));
      if (json == null) return null;

      final map = jsonDecode(json) as Map<String, dynamic>;
      return ChatSession.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(String clubId, ChatSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_getStorageKey(clubId), jsonEncode(session.toJson()));
  }

  Future<void> clearSession(String clubId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_getStorageKey(clubId));
  }

  // ─────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────

  Future<ChatSession> appendMessage(String clubId, ChatMessage message) async {
    final existing = await loadSession(clubId);
    final session = existing ?? ChatSession.create();
    final updated = session.addMessage(message);
    await saveSession(clubId, updated);
    return updated;
  }
}
