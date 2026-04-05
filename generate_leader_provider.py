import os

code = """library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../../../core/constants/ai_config.dart';
import '../../club/providers/club_providers.dart';
import '../../profile/providers/profile_provider.dart';
import '../models/chat_models.dart';
import '../repositories/leader_chat_repository.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class LeaderChatState {
  const LeaderChatState({
    this.session,
    this.isLoading = false,
    this.isStreaming = false,
    this.streamingContent,
    this.errorMessage,
    this.isInitialized = false,
  });

  final ChatSession? session;
  final bool isLoading;
  final bool isStreaming;
  final String? streamingContent;
  final String? errorMessage;
  final bool isInitialized;

  List<ChatMessage> get messages => session?.messages ?? const [];

  bool get canSend =>
      !isLoading &&
      !isStreaming &&
      (session?.messages.length ?? 0) < AiConfig.maxMessagesPerSession;

  LeaderChatState copyWith({
    ChatSession? session,
    bool? isLoading,
    bool? isStreaming,
    String? streamingContent,
    bool clearStreaming = false,
    String? errorMessage,
    bool clearError = false,
    bool? isInitialized,
  }) {
    return LeaderChatState(
      session: session ?? this.session,
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      streamingContent:
          clearStreaming ? null : (streamingContent ?? this.streamingContent),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final leaderChatProvider = NotifierProvider.family<LeaderChatNotifier, LeaderChatState, String>(
  LeaderChatNotifier.new,
);

class LeaderChatNotifier extends FamilyNotifier<LeaderChatState, String> {
  LeaderChatRepository get _repo => LeaderChatRepository.instance;

  String get clubId => arg;

  @override
  LeaderChatState build(String arg) {
    Future.microtask(_initSession);
    return const LeaderChatState();
  }

  Future<void> _initSession() async {
    final session = await _repo.loadSession(clubId);
    state = state.copyWith(session: session, isInitialized: true);
  }

  Future<void> send(String text) async {
    if (text.trim().isEmpty || !state.canSend) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );

    try {
      final updatedSession = await _repo.appendMessage(clubId, userMsg);
      state = state.copyWith(
        session: updatedSession,
        isLoading: true,
        errorMessage: null,
      );

      final systemPrompt = _buildSystemPrompt();

      // Ensure model format fits Gemini API expected format.
      final modelParts = [
        {"text": systemPrompt},
        ...updatedSession.messages.map((m) => {"text": m.content})
      ];

      final requestBody = jsonEncode({
        "contents": [
          {
            "parts": modelParts
          }
        ]
      });

      final response = await http.post(
        Uri.parse('${AiConfig.apiUrl}?key=${AiConfig.apiKey}'),
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      );

      if (response.statusCode != 200) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Sorry, the server rejected the request. Code: ${response.statusCode}',
        );
        return;
      }

      final jsonRes = jsonDecode(response.body);
      final rawAiText = jsonRes['candidates']?[0]['content']['parts']?[0]['text'] as String?;

      if (rawAiText == null || rawAiText.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Sorry, the AI returned an empty response.',
        );
        return;
      }

      final aiMessage = ChatMessage(
        id: const Uuid().v4(),
        role: ChatRole.assistant,
        content: rawAiText.trim(),
        timestamp: DateTime.now(),
      );

      final finalSession = await _repo.appendMessage(clubId, aiMessage);
      
      // Simulate streaming for the UI
      state = state.copyWith(
        session: finalSession,
        isLoading: false,
        isStreaming: true,
        streamingContent: '',
      );
      
      await _animateText(rawAiText.trim());

    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Connection failed: $e',
      );
    }
  }

  Future<void> _animateText(String fullText) async {
    for (int i = 1; i <= fullText.length; i++) {
      if (!state.isStreaming) break;
      await Future.delayed(const Duration(milliseconds: 15));
      state = state.copyWith(streamingContent: fullText.substring(0, i));
    }
    state = state.copyWith(isStreaming: false, clearStreaming: true);
  }

  String _buildSystemPrompt() {
    final clubAsync = ref.read(clubDetailProvider(clubId));
    final clubName = clubAsync.valueOrNull?.name ?? 'your club';

    return '''
You are an event planning AI assistant for the President/VP of $clubName.
Your ONLY job is to help them brainstorm, organize, and create new events for their club.

Help them brainstorm details like the title, description, start time, end time, venue, capacity, and agenda.
IMPORTANT RULE: The event room only operates from 10 AM to 6 PM. Any event ending after 6 PM or starting before 10 AM is strictly prohibited. If they suggest a time outside this window, gently remind them of the operating hours.

Once the details are finalized and they are happy, you MUST offer to autofill the event creation form for them.
Say something like: "Great, I'm glad that the listing is to your liking. Do you want me to help you autofill the information for you to publish?"
If they say yes, output EXACTLY this marker on a new line (replace the values with the drafted details, use ISO8601 for dates, keep everything strictly as JSON inside the marker):
[CREATE_EVENT:$clubId:{"title": "...", "description": "...", "capacity": 50, "startTime": "2026-05-15T18:00:00Z", "endTime": "2026-05-15T20:00:00Z", "venueName": "...", "agenda": "18:00 - Arrival\\n18:30 - Start"}]

Do not output raw JSON outside of this marker.
Keep your messages concise (1-3 sentences) and professional but friendly. No emojis.
''';
  }

  Future<void> clearSession() async {
    await _repo.clearSession(clubId);
    state = const LeaderChatState(isInitialized: true);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
"""

with open("lib/features/mobile/ai_assistant/providers/leader_chat_provider.dart", 'w') as f:
    f.write(code)

print("Created leader_chat_provider.dart")
