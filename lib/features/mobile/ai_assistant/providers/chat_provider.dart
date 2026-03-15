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

  /// Active clubs at the current user's university.
  /// Populated on init and refreshed when the user's university changes
  /// (e.g. after switching accounts). All AI recommendations are constrained
  /// to this list — any club marker not in here is stripped before storage.
  List<ClubModel> _cachedUniversityClubs = [];

  @override
  ChatState build() {
    // When the signed-in user's university changes (login / account switch),
    // reload the club catalog so recommendations stay scoped to their uni.
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.profile != null &&
          next.profile?.universityId != prev?.profile?.universityId) {
        _loadUniversityClubs();
      }
    });

    Future.microtask(_initSession);
    return const ChatState();
  }

  Future<void> _initSession() async {
    final session = await _repo.loadSession();
    state = state.copyWith(session: session, isInitialized: true);
    // Profile may already be loaded at this point — try to fetch clubs now.
    await _loadUniversityClubs();
  }

  /// Fetches all active clubs for the current user's university and caches
  /// them. Fails silently — the AI keeps working, it just cannot show
  /// recommendation cards.
  Future<void> _loadUniversityClubs() async {
    final universityId = ref.read(profileProvider).profile?.universityId;
    if (universityId == null || universityId.isEmpty) return;

    try {
      _cachedUniversityClubs = await ClubRepository.instance.getClubs(
        universityId: universityId,
      );
    } catch (_) {
      // Fail silently.
    }
  }

  // ─────────────────────────────────────
  // Send message
  // ─────────────────────────────────────

  /// Sends [text] to Gemini and appends both the user message and
  /// the assistant reply to the session.
  Future<void> sendMessage(String text) async {
    if (!state.canSend || text.trim().isEmpty) return;

    // If the club catalog hasn't loaded yet, try once before sending.
    // This covers the edge case where the user opens chat very quickly
    // before the async init has completed.
    if (_cachedUniversityClubs.isEmpty) {
      await _loadUniversityClubs();
    }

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
      final rawReply = await _callGemini(withUser.messages);
      // Strip any hallucinated or cross-university club/event IDs before
      // storing. This is the hard enforcement layer — Gemini's instructions
      // are the soft layer.
      final reply = _validateRecommendations(rawReply);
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
  // Recommendation validation
  // ─────────────────────────────────────

  /// Strips recommendation markers that would show the student content they
  /// cannot access:
  /// - [EVENT:...] markers are always removed (events are not supported in AI
  ///   recommendations — too risky without a real event catalog).
  /// - [CLUB:id:name] markers are kept only if the ID exists in the cached
  ///   university club catalog. Any ID that was hallucinated or belongs to a
  ///   different university is removed.
  String _validateRecommendations(String response) {
    var result = response;

    // Event markers are not supported — direct the student to the Events tab.
    result = result.replaceAll(RegExp(r'\[EVENT:[^\]]*\]'), '');

    if (_cachedUniversityClubs.isEmpty) {
      // No catalog available — strip all club markers to prevent hallucinated
      // recommendation cards from rendering.
      return result.replaceAll(RegExp(r'\[CLUB:[^\]]*\]'), '');
    }

    final validIds = _cachedUniversityClubs.map((c) => c.id).toSet();
    result = result.replaceAllMapped(
      RegExp(r'\[CLUB:([^:\]]+):([^\]]+)\]'),
      (match) {
        final id = match.group(1)!.trim();
        // Only keep markers whose ID is in the verified university catalog.
        return validIds.contains(id) ? match.group(0)! : '';
      },
    );

    return result;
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

    final joinedClubIds = myClubs.map((m) => m.clubId).toSet();
    final joinedClubNames = myClubs.isNotEmpty
        ? myClubs.map((m) => m.clubName).join(', ')
        : 'none';

    // Build the available-clubs catalog, excluding clubs the student already
    // belongs to. These are the ONLY clubs the AI is allowed to recommend.
    final availableClubs = _cachedUniversityClubs
        .where((c) => !joinedClubIds.contains(c.id))
        .toList();

    final clubCatalog = availableClubs.isNotEmpty
        ? availableClubs
            .map((c) => '• [CLUB:${c.id}:${c.name}] (${c.category})')
            .join('\n')
        : '(no clubs are currently available at $university)';

    return '''You are CLUBSO Assistant, a helpful assistant for students at $university.

Student:
- Name: $name
- Faculty: $faculty, $programme $year
- Interests: $interests
- Already a member of: $joinedClubNames

Clubs available at $university that this student can join:
$clubCatalog

RULES — follow these exactly every time:
1. Keep replies SHORT and conversational — 2 to 4 sentences max unless a list is explicitly requested.
2. When recommending clubs, copy the EXACT marker from the list above (e.g. [CLUB:uuid:Club Name]). Never invent club names or IDs that are not in the list.
3. Recommend at most 3 clubs at a time.
4. If no clubs in the list match the student's interests, say so honestly. Never make up alternatives.
5. You only know about clubs at $university. Never mention or suggest clubs from any other university.
6. Do not embed event markers. For events, tell the student to check the Events tab in the app.
7. Use plain language. No markdown headers (##). Bullet points are fine but keep each item to one line.''';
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
        // Lowered from 0.7 — more deterministic output means more consistent
        // rule-following (crucial for university scoping and marker format).
        'temperature': 0.35,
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
