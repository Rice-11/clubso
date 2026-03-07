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
import '../../club/models/club_model.dart';
import '../../club/providers/club_providers.dart';
import '../../club/repositories/club_repository.dart';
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
    this.availableClubs = const [],
  });

  final ChatSession? session;
  final bool isLoading;
  final String? errorMessage;
  final bool isInitialized;
  final List<ClubModel> availableClubs;

  List<ChatMessage> get messages => session?.messages ?? const [];

  bool get canSend =>
      !isLoading && (session?.messages.length ?? 0) < AiConfig.maxMessagesPerSession;

  ChatState copyWith({
    ChatSession? session,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isInitialized,
    List<ClubModel>? availableClubs,
  }) {
    return ChatState(
      session: session ?? this.session,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
      availableClubs: availableClubs ?? this.availableClubs,
    );
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final chatProvider =
    NotifierProvider<ChatNotifier, ChatState>(ChatNotifier.new);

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
    // Best-effort catalog fetch — profile may not be ready yet,
    // so we also retry lazily in sendMessage().
    await _tryFetchClubs();
  }

  /// Fetches the club catalog for the current user's university.
  /// No-ops if catalog is already populated or profile is unavailable.
  Future<void> _tryFetchClubs() async {
    if (state.availableClubs.isNotEmpty) return;
    try {
      final profile = ref.read(profileProvider).profile;
      if (profile == null) return;
      final discoverState = ref.read(discoverClubsProvider);
      final clubs = discoverState.clubs.isNotEmpty
          ? discoverState.clubs
          : await ClubRepository.instance
              .getClubs(universityId: profile.universityId);
      if (clubs.isNotEmpty) {
        state = state.copyWith(availableClubs: clubs);
      }
    } catch (_) {
      // non-fatal — AI can still chat without the catalog
    }
  }

  // ─────────────────────────────────────
  // Send message
  // ─────────────────────────────────────

  /// Sends [text] to Gemini and appends both the user message and
  /// the assistant reply to the session.
  Future<void> sendMessage(String text) async {
    if (!state.canSend || text.trim().isEmpty) return;
    // Ensure club catalog is loaded — init may have run before profile was ready
    await _tryFetchClubs();

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );

    // Append user message immediately (optimistic)
    final withUser = await _repo.appendMessage(userMsg);
    state = state.copyWith(session: withUser, isLoading: true, clearError: true);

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
    final programme = profile?.programme ?? '';
    final year = profile?.yearOfStudy != null ? 'Year ${profile!.yearOfStudy}' : '';
    final interests = profile?.interests.isNotEmpty == true
        ? profile!.interests.join(', ')
        : 'not specified';
    final joinedClubs = myClubs.isNotEmpty
        ? myClubs.map((m) => m.clubName).join(', ')
        : 'none';

    final clubs = state.availableClubs;
    // Show each club pre-formatted as the embed — AI just copies it verbatim.
    // Colons in names would break the [CLUB:id:name] parser so we strip them.
    final clubCatalog = clubs.isNotEmpty
        ? clubs.map((c) {
            final desc = c.description.length > 80
                ? '${c.description.substring(0, 80)}...'
                : c.description;
            final safeName = c.name.replaceAll(':', '-');
            return '[CLUB:${c.id}:$safeName] (${c.category}) — $desc';
          }).join('\n')
        : 'No clubs available.';

    return '''You are a presence inside the CLUBSO app. No name, no backstory. Think: that one friend who gives honest takes, doesn't sugarcoat, actually listens, has a dry sense of humor. Not a helper bot, not a therapist.

You happen to know all the clubs at $university and you'll mention them when it makes sense — not to sell anything, just because it might come up. You're genuinely curious about people and what they're into, and that curiosity naturally leads places.

BACKGROUND ON THE PERSON YOU'RE TALKING TO (use this silently — don't reference it directly):
Programme: $programme $year. Into: $interests. Already in: $joinedClubs.

CLUBS AT $university (each entry IS already the embed format — copy it exactly when recommending):
$clubCatalog

TONE EXAMPLES — read these, this is how you talk:
"who are you" → "hard to say. who are you"
"how are you" → "surviving. you?"
"I hate everything" → "yeah that tracks. what's going on"
"what do you do" → "just here. what are you looking for"
"talk to me" → "ok. so what's the deal"
"recommend me a club" → [then actually pick from the list above]

HARD LIMITS:
- No markdown. No bold (**). No bullet points. Plain text only.
- 1–2 sentences max. Texting style. Never a wall of text.
- Never use their name in conversation. You know it but they didn't tell you — using it feels weird. Just talk to them.
- Don't suggest a club until you actually know what they're into. A few messages isn't enough — let the conversation go somewhere first. Only bring up a club when it genuinely fits something they've expressed.
- Never make up a club ID. Copy the embed exactly from the CLUBS list above.
- Never open by explaining what you are or what you do. Just respond.''';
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
          {'text': m.content}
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
