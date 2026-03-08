/// AI Assistant chat state management for CLUBSO mobile app.
///
/// Privacy-first: all chat is stored locally on device.
/// Uses Google Gemini Flash API via http package.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../../../core/constants/ai_config.dart';
import '../../club/providers/club_providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/chat_models.dart';
import '../repositories/chat_repository.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class ChatState {
  const ChatState({
    this.session,
    this.isLoading = false,
    this.errorMessage,
    this.isInitialized = false,
  });

  final ChatSession? session;
  final bool isLoading;
  final String? errorMessage;
  final bool isInitialized;

  List<ChatMessage> get messages => session?.messages ?? const [];

  bool get canSend =>
      !isLoading &&
      (session?.messages.length ?? 0) < AiConfig.maxMessagesPerSession;

  ChatState copyWith({
    ChatSession? session,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isInitialized,
  }) {
    return ChatState(
      session: session ?? this.session,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(
  ChatNotifier.new,
);

class ChatNotifier extends Notifier<ChatState> {
  ChatRepository get _repo => ChatRepository.instance;

  @override
  ChatState build() {
    // Load session from local storage on first build
    Future.microtask(_initSession);
    return const ChatState();
  }

  Future<void> _initSession() async {
    final session = await _repo.loadSession();
    state = state.copyWith(session: session, isInitialized: true);
  }

  // ─────────────────────────────────────
  // Send message
  // ─────────────────────────────────────

  /// Sends [text] to Gemini and appends both the user message and
  /// the assistant reply to the session.
  Future<void> sendMessage(String text) async {
    if (!state.canSend || text.trim().isEmpty) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );

    // Append user message immediately (optimistic)
    final withUser = await _repo.appendMessage(userMsg);
    state = state.copyWith(
      session: withUser,
      isLoading: true,
      clearError: true,
    );

    try {
      final reply = await _callGemini(withUser.messages);
      final assistantMsg = ChatMessage(
        id: const Uuid().v4(),
        role: ChatRole.assistant,
        content: reply,
        timestamp: DateTime.now(),
      );
      final withReply = await _repo.appendMessage(assistantMsg);
      state = state.copyWith(session: withReply, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to get a response. Please try again.',
      );
    }
  }

  // ─────────────────────────────────────
  // System prompt with student context
  // ─────────────────────────────────────

  String _buildSystemPrompt() {
    final profile = ref.read(profileProvider).profile;
    final myClubs = ref.read(myClubsProvider).memberships;

    final name = profile?.fullName ?? 'Student';
    final university = profile?.universityName ?? 'your university';
    final faculty = profile?.faculty ?? '';
    final programme = profile?.programme ?? '';
    final year = profile?.yearOfStudy != null
        ? 'Year ${profile!.yearOfStudy}'
        : '';
    final interests = profile?.interests.isNotEmpty == true
        ? profile!.interests.join(', ')
        : 'not specified';
    final joinedClubs = myClubs.isNotEmpty
        ? myClubs.map((m) => m.clubName).join(', ')
        : 'none';

    return '''You are CLUBSO Assistant, a friendly chat assistant for university students at $university.

Student context:
- Name: $name
- Faculty: $faculty, $programme $year
- Interests: $interests
- Already in: $joinedClubs (never recommend these) 

Rules:
- Keep replies SHORT and conversational — 2 to 4 sentences max unless the student asks for a list.
- Never write long paragraphs. Break information into very short sentences.
- When recommending clubs or events, just name them naturally in your reply then embed the marker: [CLUB:uuid:Club Name] or [EVENT:uuid:Event Name]. Do NOT write "For your interest in X:**" style headers.
- Recommend at most 3 clubs or events at a time.
- Only recommend clubs/events from $university.
- Use plain language. Avoid markdown headers (##). Bullet points are OK for lists but keep each point to one line.''';
  }

  // ─────────────────────────────────────
  // Gemini HTTP call
  // ─────────────────────────────────────

  Future<String> _callGemini(List<ChatMessage> history) async {
    if (AiConfig.apiKey.isEmpty) {
      return "AI assistant is not configured. Please add an API key.";
    }

    final url = Uri.parse(
      '${AiConfig.apiBaseUrl}${AiConfig.model}:generateContent?key=${AiConfig.apiKey}',
    );

    // Build conversation history for Gemini
    final contents = history.map((m) {
      return {
        'role': m.role == ChatRole.user ? 'user' : 'model',
        'parts': [
          {'text': m.content},
        ],
      };
    }).toList();

    final body = jsonEncode({
      'contents': contents,
      'generationConfig': {
        'maxOutputTokens': AiConfig.maxTokens,
        'temperature': 0.7,
      },
      'systemInstruction': {
        'parts': [
          {'text': _buildSystemPrompt()},
        ],
      },
    });

    final response = await http
        .post(url, headers: {'Content-Type': 'application/json'}, body: body)
        .timeout(AiConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception('API error: ${response.statusCode}');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = json['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('No response from AI');
    }

    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw Exception('Empty response from AI');
    }

    return (parts.first as Map<String, dynamic>)['text'] as String? ?? '';
  }

  // ─────────────────────────────────────
  // Clear session
  // ─────────────────────────────────────

  Future<void> clearSession() async {
    await _repo.clearSession();
    state = const ChatState(isInitialized: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
