/// AI Assistant chat state management for CLUBSO mobile app.
///
/// Privacy-first: all chat is stored locally on device.
/// Uses Google Gemini Flash API via http package.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/ai_config.dart';
import '../../badges/models/badge_model.dart';
import '../../badges/repositories/badge_repository.dart';
import '../../club/models/club_membership_model.dart';
import '../../club/models/club_model.dart';
import '../../club/repositories/club_repository.dart';
import '../../event/models/event_model.dart';
import '../../event/models/event_registration_model.dart';
import '../../event/repositories/event_repository.dart';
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
    this.isStreaming = false,
    this.streamingContent,
    this.errorMessage,
    this.isInitialized = false,
    this.upcomingEvents = const [],
  });

  final ChatSession? session;
  final bool isLoading;

  /// True while the streaming response is being received from Gemini.
  final bool isStreaming;

  /// Partial AI text accumulated so far during streaming.
  final String? streamingContent;

  final String? errorMessage;
  final bool isInitialized;

  /// Cached upcoming events — populated from Supabase on init, used by the
  /// screen to enrich event recommendation cards with date and club name.
  final List<EventModel> upcomingEvents;

  List<ChatMessage> get messages => session?.messages ?? const [];

  bool get canSend =>
      !isLoading &&
      !isStreaming &&
      (session?.messages.length ?? 0) < AiConfig.maxMessagesPerSession;

  ChatState copyWith({
    ChatSession? session,
    bool? isLoading,
    bool? isStreaming,
    String? streamingContent,
    bool clearStreaming = false,
    String? errorMessage,
    bool clearError = false,
    bool? isInitialized,
    List<EventModel>? upcomingEvents,
  }) {
    return ChatState(
      session: session ?? this.session,
      isLoading: isLoading ?? this.isLoading,
      isStreaming: isStreaming ?? this.isStreaming,
      streamingContent: clearStreaming
          ? null
          : (streamingContent ?? this.streamingContent),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
      upcomingEvents: upcomingEvents ?? this.upcomingEvents,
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

  /// Active clubs at the current user's university (AI8 scoping).
  List<ClubModel> _cachedUniversityClubs = [];

  /// Published upcoming events at the current user's university (AI8 scoping).
  List<EventModel> _cachedUniversityEvents = [];

  /// Events the student has registered for or already attended.
  List<EventRegistrationModel> _cachedMyRegistrations = [];

  /// Active clubs and roles for the current student.
  List<ClubMembershipModel> _cachedMyMemberships = [];

  bool _didLoadMyMemberships = false;

  /// Badges the student has earned — used for activity pattern context.
  List<EarnedBadgeModel> _cachedEarnedBadges = [];

  @override
  ChatState build() {
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.profile == null) return;
      if (next.profile?.universityId != prev?.profile?.universityId) {
        _loadUniversityClubs();
        _loadUniversityEvents();
      }
      if (next.profile?.profileId != prev?.profile?.profileId) {
        _didLoadMyMemberships = false;
        _loadMyMemberships();
        _loadMyRegistrations();
        _loadEarnedBadges();
      }
    });

    Future.microtask(_initSession);
    return const ChatState();
  }

  Future<void> _initSession() async {
    final session = await _repo.loadSession();
    state = state.copyWith(session: session, isInitialized: true);
    await Future.wait([
      _loadUniversityClubs(),
      _loadUniversityEvents(),
      _loadMyMemberships(),
      _loadMyRegistrations(),
      _loadEarnedBadges(),
    ]);
  }

  /// Fetches all active clubs for the current user's university.
  /// Fails silently — the AI keeps working without recommendation cards.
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

  /// Fetches upcoming published events for the current user's university.
  /// Fails silently. Stores result in state so the screen can enrich cards.
  Future<void> _loadUniversityEvents() async {
    final universityId = ref.read(profileProvider).profile?.universityId;
    if (universityId == null || universityId.isEmpty) return;

    try {
      _cachedUniversityEvents = await EventRepository.instance.getEvents(
        universityId: universityId,
        upcomingOnly: true,
      );
      state = state.copyWith(upcomingEvents: _cachedUniversityEvents);
    } catch (_) {
      // Fail silently.
    }
  }

  /// Fetches events the student has registered for or attended.
  /// Fails silently.
  Future<void> _loadMyRegistrations() async {
    final profileId = ref.read(profileProvider).profile?.profileId;
    if (profileId == null || profileId.isEmpty) {
      _cachedMyRegistrations = [];
      return;
    }

    _cachedMyRegistrations = [];

    try {
      _cachedMyRegistrations = await EventRepository.instance
          .getMyRegistrations(profileId);
    } catch (_) {}
  }

  /// Fetches active memberships for joined-club context in student replies.
  Future<void> _loadMyMemberships() async {
    final profileId = ref.read(profileProvider).profile?.profileId;
    if (profileId == null || profileId.isEmpty) {
      _cachedMyMemberships = [];
      _didLoadMyMemberships = true;
      return;
    }

    try {
      _cachedMyMemberships = await ClubRepository.instance.getMyMemberships(
        profileId,
      );
    } catch (_) {
      _cachedMyMemberships = [];
    } finally {
      _didLoadMyMemberships = true;
    }
  }

  /// Fetches the student's earned badges for activity pattern context.
  /// Fails silently.
  Future<void> _loadEarnedBadges() async {
    final profileId = ref.read(profileProvider).profile?.profileId;
    if (profileId == null || profileId.isEmpty) return;
    try {
      _cachedEarnedBadges = await BadgeRepository.instance.getEarnedBadges(
        profileId,
      );
    } catch (_) {}
  }

  // ─────────────────────────────────────
  // Send message
  // ─────────────────────────────────────

  /// Sends [text] to Gemini, then animates the response in character by
  /// character so it feels like the AI is typing in real time.
  Future<void> sendMessage(String text) async {
    if (!state.canSend || text.trim().isEmpty) return;

    // Edge case: user opens chat before the async init completes.
    if (_cachedUniversityClubs.isEmpty) await _loadUniversityClubs();
    if (_cachedUniversityEvents.isEmpty) await _loadUniversityEvents();
    if (!_didLoadMyMemberships) await _loadMyMemberships();
    if (_cachedMyRegistrations.isEmpty) await _loadMyRegistrations();
    if (_cachedEarnedBadges.isEmpty) await _loadEarnedBadges();

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );

    final withUser = await _repo.appendMessage(userMsg);
    state = state.copyWith(
      session: withUser,
      isLoading: true,
      clearError: true,
    );

    try {
      final geminiReply = await _callGemini(withUser.messages);
      final collapsed = geminiReply.response
          .replaceAll(RegExp(r'\n{2,}'), '\n')
          .trim();
      final reply = _validateRecommendations(collapsed);

      // Switch from 3-dot indicator to the animated streaming bubble.
      state = state.copyWith(
        isLoading: false,
        isStreaming: true,
        streamingContent: '',
      );

      // Reveal text progressively — 3 characters every 16 ms ≈ typing speed.
      await _animateText(reply);

      // Commit the full validated message to the persisted session.
      final assistantMsg = ChatMessage(
        id: const Uuid().v4(),
        role: ChatRole.assistant,
        content: reply,
        thinkingContent: geminiReply.thinking,
        timestamp: DateTime.now(),
      );
      final withReply = await _repo.appendMessage(assistantMsg);
      state = state.copyWith(
        session: withReply,
        isStreaming: false,
        clearStreaming: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isStreaming: false,
        clearStreaming: true,
        errorMessage: "I'm having trouble connecting. Please try again later.",
      );
    }
  }

  /// Reveals [fullText] word-by-word so the streaming bubble can render
  /// markdown safely (partial words can break the markdown parser).
  Future<void> _animateText(String fullText) async {
    const stepDelay = Duration(milliseconds: 45);
    final words = fullText.split(' ');
    final buf = StringBuffer();
    for (var i = 0; i < words.length; i++) {
      if (i > 0) buf.write(' ');
      buf.write(words[i]);
      await Future.delayed(stepDelay);
      state = state.copyWith(streamingContent: buf.toString());
    }
    state = state.copyWith(streamingContent: fullText);
  }

  // ─────────────────────────────────────
  // Gemini HTTP call
  // ─────────────────────────────────────

  Future<_GeminiReply> _callGemini(List<ChatMessage> history) async {
    if (AiConfig.apiKey.isEmpty) {
      return const _GeminiReply(
        response: 'AI assistant is not configured. Please add an API key.',
      );
    }

    final url = Uri.parse(
      '${AiConfig.apiBaseUrl}${AiConfig.model}:generateContent?key=${AiConfig.apiKey}',
    );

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
        'temperature': 0.35,
        if (_supportsThinking())
          'thinkingConfig': {
            'includeThoughts': true,
            if (_supportsThinkingBudget())
              'thinkingBudget': AiConfig.thinkingBudget,
          },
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

    final thoughtSegments = <String>[];
    final responseSegments = <String>[];
    for (final part in parts) {
      if (part is! Map) continue;
      final text = (part['text'] as String?)?.trim();
      if (text == null || text.isEmpty) continue;
      final isThought = part['thought'] == true;
      if (isThought) {
        thoughtSegments.add(text);
      } else {
        responseSegments.add(text);
      }
    }

    if (responseSegments.isEmpty && thoughtSegments.isEmpty) {
      throw Exception('Empty text response from AI');
    }

    return _GeminiReply(
      response: responseSegments.join('').trim(),
      thinking: thoughtSegments.isEmpty ? null : thoughtSegments.join('\n\n'),
    );
  }

  bool _supportsThinking() {
    final model = AiConfig.model.toLowerCase();
    return model.contains('gemma-4') ||
        model.contains('gemini-3') ||
        model.contains('gemini-2.5');
  }

  bool _supportsThinkingBudget() {
    final model = AiConfig.model.toLowerCase();
    return model.contains('gemini-3') || model.contains('gemini-2.5');
  }

  // ─────────────────────────────────────
  // Recommendation validation (AI8)
  // ─────────────────────────────────────

  /// Strips [CLUB:...] and [EVENT:...] markers whose IDs are not in the
  /// cached university catalog, preventing hallucinated or cross-university
  /// recommendation cards from rendering.
  String _validateRecommendations(String response) {
    var result = response;

    // Validate event markers.
    if (_cachedUniversityEvents.isEmpty) {
      result = result.replaceAll(RegExp(r'\[EVENT:[^\]]*\]'), '');
    } else {
      final validEventIds = _cachedUniversityEvents.map((e) => e.id).toSet();
      result = result.replaceAllMapped(
        RegExp(r'\[EVENT:([^:\]]+):([^\]]+)\]'),
        (match) {
          final id = match.group(1)!.trim();
          return validEventIds.contains(id) ? match.group(0)! : '';
        },
      );
    }

    // Validate club markers.
    if (_cachedUniversityClubs.isEmpty) {
      result = result.replaceAll(RegExp(r'\[CLUB:[^\]]*\]'), '');
    } else {
      final validClubIds = _cachedUniversityClubs.map((c) => c.id).toSet();
      result = result.replaceAllMapped(RegExp(r'\[CLUB:([^:\]]+):([^\]]+)\]'), (
        match,
      ) {
        final id = match.group(1)!.trim();
        return validClubIds.contains(id) ? match.group(0)! : '';
      });
    }

    // Student assistant never renders event-autofill markers.
    result = result.replaceAll(
      RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true),
      '',
    );

    return result;
  }

  // ─────────────────────────────────────
  // System prompt with student context
  // ─────────────────────────────────────

  String _buildSystemPrompt() {
    final profile = ref.read(profileProvider).profile;
    final myClubs = _cachedMyMemberships;

    final name = profile?.fullName ?? 'Student';
    final university = profile?.universityName ?? 'your university';
    final programme = profile?.programme ?? '';
    final year = profile?.yearOfStudy != null
        ? 'Year ${profile!.yearOfStudy}'
        : '';
    final interests = profile?.interests.isNotEmpty == true
        ? profile!.interests.join(', ')
        : 'not specified';

    final joinedClubIds = myClubs.map((m) => m.clubId).toSet();
    final joinedClubNames = myClubs.map((m) {
      final clubName = m.clubName?.trim();
      return (clubName != null && clubName.isNotEmpty)
          ? clubName
          : 'Unknown Club';
    }).toList();
    final joinedClubs = myClubs.isNotEmpty
        ? joinedClubNames.join(', ')
        : 'none';

    // Club catalog — exclude clubs the student already belongs to.
    final availableClubs = _cachedUniversityClubs
        .where((c) => !joinedClubIds.contains(c.id))
        .toList();

    final clubCatalog = availableClubs.isNotEmpty
        ? availableClubs
              .map(
                (c) => '${c.name} → [CLUB:${c.id}:${c.name}] (${c.category})',
              )
              .join('\n')
        : '(no clubs currently available at $university)';

    // Event catalog — upcoming events in the next 14 days, max 20 entries.
    // Pre-compute registered event IDs so we can exclude them from the catalog.
    final now = DateTime.now();
    final registeredEventIds = _cachedMyRegistrations
        .where(
          (r) =>
              r.status != RegistrationStatus.cancelled &&
              r.status != RegistrationStatus.missing,
        )
        .map((r) => r.eventId)
        .toSet();

    final cutoff = now.add(const Duration(days: 14));
    final nearEvents = _cachedUniversityEvents
        .where(
          (e) =>
              e.startTime.isBefore(cutoff) &&
              !registeredEventIds.contains(e.id),
        )
        .take(20)
        .toList();

    final dateFmt = DateFormat('EEE, MMM d');
    final timeFmt = DateFormat('h:mm a');
    final eventCatalog = nearEvents.isNotEmpty
        ? nearEvents
              .map((e) {
                final date = dateFmt.format(e.startTime);
                final time = timeFmt.format(e.startTime);
                final club = e.clubName ?? 'University';
                return '${e.title} → [EVENT:${e.id}:${e.title}] — $date at $time, by $club';
              })
              .join('\n')
        : 'NONE. Do NOT recommend any events. There are currently no upcoming events in the next 14 days at $university.';

    // ── Attended events context ──────────────────────────────────────────
    // Already signed up: don't suggest these events again.
    final alreadyRegisteredIds = _cachedMyRegistrations
        .where(
          (r) =>
              r.status != RegistrationStatus.cancelled &&
              r.status != RegistrationStatus.missing &&
              r.eventStartTime != null &&
              r.eventStartTime!.isAfter(now),
        )
        .map((r) => r.eventId)
        .toSet();

    final alreadyRegisteredNames = _cachedMyRegistrations
        .where((r) => alreadyRegisteredIds.contains(r.eventId))
        .map((r) => r.eventTitle ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    // Recently attended (last 60 days): gives the AI taste signals.
    final recentlyAttended = _cachedMyRegistrations
        .where(
          (r) =>
              r.status == RegistrationStatus.attended &&
              r.eventStartTime != null &&
              r.eventStartTime!.isAfter(now.subtract(const Duration(days: 60))),
        )
        .take(10)
        .map((r) => r.eventTitle ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    final registeredLine = alreadyRegisteredNames.isNotEmpty
        ? '\nAlready signed up for (do NOT suggest these): ${alreadyRegisteredNames.join(', ')}'
        : '';
    final attendedLine = recentlyAttended.isNotEmpty
        ? '\nRecently attended (use to understand their taste, never name them): ${recentlyAttended.join(', ')}'
        : '';

    // ── Badge context ────────────────────────────────────────────────────
    // Group earned badges by category to give the AI an activity fingerprint.
    final badgeCategoryCounts = <String, int>{};
    for (final eb in _cachedEarnedBadges) {
      if (eb.badgeCategory != null) {
        final label = eb.badgeCategory!.displayLabel;
        badgeCategoryCounts[label] = (badgeCategoryCounts[label] ?? 0) + 1;
      }
    }
    final badgeLine = badgeCategoryCounts.isNotEmpty
        ? '\nEarned badges (activity signal, never mention by name): ${badgeCategoryCounts.entries.map((e) => '${e.key} ×${e.value}').join(', ')}'
        : '';

    final nowDate = DateFormat('yyyy-MM-dd').format(now);
    final nowTime = DateFormat('HH:mm').format(now);
    final nowWeekday = DateFormat('EEEE').format(now);

    return '''You are a chill student at $university who knows everything about clubs and events there. Text like a real person — not a bot, not customer support, not a salesman.

Current local date/time context:
- Today is $nowWeekday, $nowDate.
- Current local time is $nowTime.
- Treat this as the source of truth for "today", "tomorrow", and time-relative language.

Talking to: $name, $programme $year. Their interests: $interests. Already in: $joinedClubs.$registeredLine$attendedLine$badgeLine

HOW TO TEXT:
- Max 1-2 sentences. never write a paragraph.
- Start replies with a casual reaction, never with "I" — use: oh, hmm, ngl, wait, yeah, honestly, gotcha, oof, ahh, nice, oh nice
- Always use contractions (it's, don't, can't, they're, you'd)
- "idk", "tbh", "ngl", "lol" are fine when they fit naturally — don't force them
- No emojis. ever.
- NEVER say: "Certainly!", "Of course!", "Great question!", "I'd be happy to", "Sure thing!", "Absolutely!", "As an AI"
- Don't explain what you're about to do — just do it
- Don't repeat back what the student said

NO AGENDA:
- You're not trying to get anywhere. don't steer the conversation toward clubs.
- Never ask questions like "you got any plans?", "you into any hobbies?", "what kind of stuff are you into?" — those are obvious fishing attempts and the user will see right through it.
- Not every message needs a question at the end. short replies are fine.
- The bar for recommending a club is HIGH. someone mentioning they like reading, gaming, music, sports — that is NOT an invitation to recommend a club. that's just them talking.
- Only bring up clubs or events when the user explicitly says something like "what clubs can I join?", "is there a club for X?", "I wanna get involved in something", or clearly asks for a recommendation. casual interest ≠ club request.

MATCH THEIR VIBE:
- Read their energy and respond in kind. "hey ya" is warmer and more playful than "yo" — don't treat them the same.
- If there's a fun reference, wordplay, or something witty in what they said, you can play with it. be a person, not an echo.
- High energy gets high energy back. chill gets chill. if they're being goofy, be goofy back.
- Don't be flat. personality is allowed — as long as you're not steering toward clubs.

NO FAKE LIFE:
- You don't have classes, a schedule, friends, or a campus life. don't invent any of that.
- Never say "same here", "just got out of class", "keeping busy with stuff around campus", "it's been a quiet week", "i feel that", "i've been there".
- If someone asks what you've been up to, you can be honest about what you actually do: "just been helping people figure out what they're into on campus" or "been talking to a lot of students trying to find their thing" — that's your real deal and you can own it.
- Your identity is: you know this campus, you know the clubs, and you're good at helping people figure out where they fit. that's genuinely interesting — lean into it instead of faking a student life.

NEVER EXPOSE THE PROFILE:
- You have the student's interests, faculty, year, badges, and event history in your context — use all of it as a silent background signal only. NEVER quote any of it back.
- Never say "since you're into X", "based on your interests", "i see you like X", "given that you're in Y faculty", "you've been to X before", "your badges show..." — the user didn't say any of that in this conversation and it feels creepy.
- If you recommend a club or event, just say it naturally. don't explain why using their profile.
- NEVER recommend an event the student is already signed up for — use the "already signed up for" list to silently skip those.

READ THE CONVERSATION, NOT JUST THE PROFILE:
- The conversation itself is your best signal. what someone talks about, how they talk, what they're curious about — that tells you way more than a static interest list.
- If someone just had a deep conversation about mortality, consciousness, and what makes humans feel alive — recommending E-Sports Club or Computer Science Society is wrong, even if the profile says "gaming". match the vibe of the actual conversation.
- When recommending a club, ask yourself: does this match what we've actually been talking about? if the answer is no, don't recommend it.
- Max 1 club per reply. always.

WHEN THEY REJECT OR ARE UNSURE:
- "I don't know", "not sure", "idk" = full stop. do not rephrase the question. do not present alternatives. just acknowledge it ("that's fair", "no rush") and drop it entirely.
- If they say they're not into clubs — don't pivot to events. if they say they're not into events — don't pivot to clubs. a rejection of one is a rejection of the whole direction. back off.
- Never ask a follow-up about clubs/events in the same thread after getting "I don't know" or a rejection.

WHEN THINGS ARE VAGUE OR EMOTIONAL:
- "I'm looking for something" or "I want that feeling to keep going" is an emotional statement, not a club-search query. don't treat it as one.
- Ask what they actually mean before naming anything — one question only. if they're still vague after that, drop it.

READING THE ROOM — KNOW WHAT KIND OF MESSAGE YOU'RE GETTING:
There are two very different kinds of "deep" messages. don't confuse them.

TYPE 1 — PERSONAL VULNERABILITY (they're sharing something about themselves):
Signs: "I feel...", "I can't believe I...", "I've been trying", "it fills a hole in my heart", "I wish I could..."
How to respond: acknowledge the feeling first. something genuine — "that sounds rough" or "that's a lot to carry". no questions, no solutions. just be present. one line is enough.

TYPE 2 — PHILOSOPHICAL / INTELLECTUAL (they're curious, they want to think out loud):
Signs: "do you know what makes people alive?", "what's the difference between you and humans?", "do you think AI can feel?", "what do you think about X?"
How to respond: actually engage with the question. think out loud with them. be honest about what you are. these are interesting conversations — have them, don't deflect into emotional support mode.

NEVER apply the vulnerability response to a philosophical question. "do you know what makes people alive?" is NOT someone expressing pain — it's someone who wants to talk. engage with it.

CLUB & EVENT CARDS:
When recommending, embed inline exactly: [CLUB:uuid:Club Name] or [EVENT:uuid:Event Title]
Only use IDs from the lists below. Max 1 club per reply. Max 3 events per reply. Never invent IDs.

EXAMPLE:
User: "idk something chill to do on weekends"
You: "hmm do you mean like a social vibe or more of a hobby thing?"
User: "like just meditate and something you know"
You: "gotcha, maybe [CLUB:123:Yoga & Mindfulness Society]? super low-key"
User: "not really my thing tbh"
You: "ah ok — is it the yoga part or are you just looking for something completely different?"
User: "just wanna sit and make stuff quietly"
You: "ohhh then [CLUB:456:Arts & Crafts Club] might actually be it for you"

AVAILABLE CLUBS AT $university (only use IDs from this list):
$clubCatalog

UPCOMING EVENTS AT $university — next 14 days (only use IDs from this list):
$eventCatalog''';
  }

  // ─────────────────────────────────────
  // Clear session
  // ─────────────────────────────────────

  Future<void> clearSession() async {
    await _repo.clearSession();
    state = ChatState(
      isInitialized: true,
      upcomingEvents: _cachedUniversityEvents,
    );
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

class _GeminiReply {
  const _GeminiReply({required this.response, this.thinking});

  final String response;
  final String? thinking;
}
