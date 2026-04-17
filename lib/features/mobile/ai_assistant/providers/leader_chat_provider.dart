library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../../../../core/constants/ai_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../club/providers/club_providers.dart';
import '../../event/models/venue_model.dart';
import '../../event/repositories/event_repository.dart';
import '../models/chat_models.dart';
import '../repositories/leader_chat_repository.dart';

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
      streamingContent: clearStreaming
          ? null
          : (streamingContent ?? this.streamingContent),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

final leaderChatProvider =
    NotifierProvider.family<LeaderChatNotifier, LeaderChatState, String>(
      LeaderChatNotifier.new,
    );

class LeaderChatNotifier extends Notifier<LeaderChatState> {
  LeaderChatNotifier(this._clubId);

  final String _clubId;
  LeaderChatRepository get _repo => LeaderChatRepository.instance;
  List<VenueModel> _cachedVenues = [];
  bool _didLoadVenues = false;

  @override
  LeaderChatState build() {
    Future.microtask(_initSession);
    return const LeaderChatState();
  }

  Future<void> _initSession() async {
    final session = await _repo.loadSession(_clubId);
    if (!ref.mounted) return;

    if (state.session != null) {
      state = state.copyWith(isInitialized: true);
      return;
    }

    state = state.copyWith(session: session, isInitialized: true);
    await _loadVenueCatalog();
  }

  Future<void> _loadVenueCatalog() async {
    if (_didLoadVenues) return;

    try {
      final club = await ref.read(clubDetailProvider(_clubId).future);
      _cachedVenues = await EventRepository.instance.getVenues(
        club.universityId,
      );
    } catch (_) {
      _cachedVenues = [];
    } finally {
      _didLoadVenues = true;
    }
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || !state.canSend) return;

    final userMsg = ChatMessage(
      id: const Uuid().v4(),
      role: ChatRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    );

    final withUser = await _repo.appendMessage(_clubId, userMsg);
    state = state.copyWith(
      session: withUser,
      isLoading: true,
      clearError: true,
    );

    try {
      if (!_didLoadVenues) {
        await _loadVenueCatalog();
      }

      final geminiReply = await _callGemini(withUser.messages);
      final collapsed = geminiReply.response
          .replaceAll(RegExp(r'\n{3,}'), '\n\n')
          .trim();
      final validated = _validateCreateEventMarkers(collapsed);

      state = state.copyWith(
        isLoading: false,
        isStreaming: true,
        streamingContent: '',
      );
      await _animateText(validated);

      if (!ref.mounted) return;
      final assistantMsg = ChatMessage(
        id: const Uuid().v4(),
        role: ChatRole.assistant,
        content: validated,
        thinkingContent: geminiReply.thinking,
        timestamp: DateTime.now(),
      );
      final withReply = await _repo.appendMessage(_clubId, assistantMsg);
      state = state.copyWith(
        session: withReply,
        isStreaming: false,
        clearStreaming: true,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isStreaming: false,
        clearStreaming: true,
        errorMessage:
            'I couldn\'t reach the planner service. Please try again.',
      );
    }
  }

  Future<void> _animateText(String fullText) async {
    const stepDelay = Duration(milliseconds: 45);
    final words = fullText.split(' ');
    final buf = StringBuffer();
    for (var i = 0; i < words.length; i++) {
      if (!ref.mounted || !state.isStreaming) return;
      if (i > 0) buf.write(' ');
      buf.write(words[i]);
      await Future.delayed(stepDelay);
      if (!ref.mounted || !state.isStreaming) return;
      state = state.copyWith(streamingContent: buf.toString());
    }
    if (!ref.mounted) return;
    state = state.copyWith(streamingContent: fullText);
  }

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
        'maxOutputTokens': 700,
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

  String _buildSystemPrompt() {
    final clubAsync = ref.read(clubDetailProvider(_clubId));
    final clubName = clubAsync.asData?.value.name ?? 'your club';
    final now = DateTime.now();
    final nowDate = _yyyyMmDd(now);
    final nowTime = _hhMm(now);
    final weekday = _weekdayName(now.weekday);
    final roomStart = AppConstants.roomBookingStartHour.toString().padLeft(
      2,
      '0',
    );
    final roomEnd = AppConstants.roomBookingEndHour.toString().padLeft(2, '0');
    final venueCatalog = _buildVenueCatalogPrompt();

    return '''
You are CLUBSO's event planning assistant for the President/Vice President of "$clubName".
Your only job is to help them draft event details that can be autofilled into CLUBSO's create-event form.

Current local date/time context:
- Today is $weekday, $nowDate.
- Current local time is $nowTime.
- Treat this as the source of truth for "today", "tomorrow", and all scheduling checks.
- Never suggest dates/times in the past relative to this timestamp.

Interaction style:
- Work like a collaborative back-and-forth co-writer.
- Do NOT dump a giant full plan unless the user explicitly asks for a full draft.
- Keep momentum by handling one planning area per turn:
  1) title
  2) description
  3) date/time/venue/capacity
  4) agenda
  5) final confirmation for autofill
- After the user approves one item, immediately move to the next item with a concise suggestion.

Response length and formatting:
- Keep each response concise (usually under 90 words).
- Use light markdown with small readable blocks, not long walls of text.
- Preferred reply shape:
  **Suggestion**
  ...
  **Quick check**
  ...
- If giving options, give at most 3 numbered options.
- Avoid repetitive filler such as "what's next?" or repeated boilerplate.

Revision behavior:
- If user asks to tweak wording (e.g. more playful, more professional), rewrite it directly in the next reply.
- Give the revised version first, then one short confirmation question.
- Use practical defaults for missing details and clearly mark them as assumptions.

Hard rules:
- New events must be at least ${AppConstants.minEventLeadDays} days in the future.
- For physical room bookings, the fixed room window is $roomStart:00-$roomEnd:00 on the selected date.
- If a room-booking time is outside that window, auto-correct it and clearly mention the correction.

Campus venue catalog (use this for physical events):
$venueCatalog

Venue selection rules:
- Prefer venues from the catalog above when planning physical events.
- If you pick a catalog venue, include BOTH `venueId` and `venueName` in the marker JSON.
- Use a custom venue only when the user explicitly asks for custom/off-campus/outdoor.
- For virtual events, set `isOnline` to true and use `venueName` as "Online".

Autofill behavior:
- Required details before autofill marker:
  - title
  - description
  - capacity (integer)
  - startTime
  - endTime
  - venueName
  - and for physical events, include `venueId` when known from the catalog
  - agenda
- If required details are missing, continue conversationally to gather them and DO NOT output marker yet.
- If the leader approves (e.g., "yes", "looks good", "go ahead", "autofill"), output exactly one marker on a new line:
[CREATE_EVENT:$_clubId:{"title":"...","description":"...","capacity":50,"startTime":"2026-06-20T10:00:00","endTime":"2026-06-20T18:00:00","isOnline":false,"venueId":"<catalog-venue-id>","venueName":"Seminar Room A","agenda":"10:00 - Registration\\n10:30 - Session starts"}]

Marker constraints:
- Use $_clubId exactly.
- JSON must be valid.
- Do not use markdown code fences.
- Do not output raw JSON outside the marker.

Tone:
- friendly, practical, and consultative
- natural and human (not robotic or overly formal)
- no emojis
''';
  }

  String _buildVenueCatalogPrompt() {
    if (_cachedVenues.isEmpty) {
      return '- (No campus venues loaded. Ask user to select custom/outdoor or online if needed.)';
    }

    const maxVenueLines = 30;
    final venueLines = _cachedVenues
        .take(maxVenueLines)
        .map((venue) {
          final details = [
            if (venue.building?.trim().isNotEmpty ?? false)
              venue.building!.trim(),
            if (venue.room?.trim().isNotEmpty ?? false)
              'Room ${venue.room!.trim()}',
            if (venue.capacity != null) 'Capacity ${venue.capacity}',
          ].join(' · ');
          final suffix = details.isEmpty ? '' : ' — $details';
          return '- ${venue.name} (id: ${venue.id})$suffix';
        })
        .join('\n');

    final hiddenCount = _cachedVenues.length - maxVenueLines;
    if (hiddenCount > 0) {
      return '$venueLines\n- ...and $hiddenCount more venues';
    }
    return venueLines;
  }

  String _validateCreateEventMarkers(String response) {
    return response.replaceAllMapped(
      RegExp(r'\[CREATE_EVENT:([^:]+):(.+?)\]', dotAll: true),
      (match) {
        final markerClubId = match.group(1)?.trim() ?? '';
        final eventJson = match.group(2)?.trim() ?? '';

        if (markerClubId != _clubId || eventJson.isEmpty) return '';

        try {
          final decoded = jsonDecode(eventJson);
          if (decoded is! Map<String, dynamic>) return '';

          final normalized = <String, dynamic>{
            'title': _requiredString(decoded['title']),
            'description': _requiredString(decoded['description']),
            'capacity': _capacity(decoded['capacity']),
            'startTime': _isoString(decoded['startTime']),
            'endTime': _isoString(decoded['endTime']),
            ..._normalizeVenueFields(
              venueId: _optionalString(decoded['venueId']),
              venueName: _optionalString(decoded['venueName']),
              isOnline: _boolValue(decoded['isOnline']) ?? false,
            ),
            'agenda': _optionalString(decoded['agenda']),
          };

          final isOnline = normalized['isOnline'] as bool;
          final venueName = normalized['venueName'] as String?;
          final hasVenueForPhysical =
              isOnline || (venueName?.isNotEmpty ?? false);

          if ((normalized['title'] as String).isEmpty ||
              (normalized['description'] as String).isEmpty ||
              normalized['startTime'] == null ||
              normalized['endTime'] == null ||
              !hasVenueForPhysical) {
            return '';
          }

          return '[CREATE_EVENT:$_clubId:${jsonEncode(normalized)}]';
        } catch (_) {
          return '';
        }
      },
    );
  }

  Map<String, dynamic> _normalizeVenueFields({
    required String? venueId,
    required String? venueName,
    required bool isOnline,
  }) {
    final cleanedVenueName = _optionalString(venueName);
    if (isOnline || _looksOnlineVenue(cleanedVenueName)) {
      return {'isOnline': true, 'venueId': null, 'venueName': 'Online'};
    }

    VenueModel? matched;
    if (venueId != null && venueId.isNotEmpty) {
      for (final venue in _cachedVenues) {
        if (venue.id == venueId) {
          matched = venue;
          break;
        }
      }
    }
    matched ??= _matchVenueByName(cleanedVenueName);

    if (matched != null) {
      return {
        'isOnline': false,
        'venueId': matched.id,
        'venueName': matched.name,
      };
    }

    return {'isOnline': false, 'venueId': null, 'venueName': cleanedVenueName};
  }

  VenueModel? _matchVenueByName(String? venueName) {
    final target = _normalizeText(venueName);
    if (target.isEmpty || _cachedVenues.isEmpty) return null;

    for (final venue in _cachedVenues) {
      final keys = _venueSearchKeys(venue);
      if (keys.contains(target)) return venue;
    }

    for (final venue in _cachedVenues) {
      final keys = _venueSearchKeys(venue);
      for (final key in keys) {
        if (key.contains(target) || target.contains(key)) {
          return venue;
        }
      }
    }

    return null;
  }

  Set<String> _venueSearchKeys(VenueModel venue) {
    final keys = <String>{
      _normalizeText(venue.name),
      _normalizeText(venue.displayName),
      _normalizeText(venue.locationInfo),
      _normalizeText('${venue.name} ${venue.locationInfo}'),
    };

    final building = venue.building?.trim();
    final room = venue.room?.trim();
    if (building != null && building.isNotEmpty) {
      keys.add(_normalizeText(building));
      keys.add(_normalizeText('${venue.name} $building'));
    }
    if (room != null && room.isNotEmpty) {
      keys.add(_normalizeText(room));
      keys.add(_normalizeText('${venue.name} $room'));
    }
    if (building != null &&
        building.isNotEmpty &&
        room != null &&
        room.isNotEmpty) {
      keys.add(_normalizeText('$building $room'));
    }

    keys.removeWhere((k) => k.isEmpty);
    return keys;
  }

  bool _looksOnlineVenue(String? venueName) {
    final normalized = _normalizeText(venueName);
    if (normalized.isEmpty) return false;
    return normalized == 'online' ||
        normalized == 'virtual' ||
        normalized == 'remote' ||
        normalized.contains('google meet') ||
        normalized.contains('zoom') ||
        normalized.contains('microsoft teams');
  }

  bool? _boolValue(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }

  String _normalizeText(String? value) {
    if (value == null) return '';
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _requiredString(dynamic value) {
    if (value is! String) return '';
    return value.trim();
  }

  String? _optionalString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String? _isoString(dynamic value) {
    if (value is! String) return null;
    final parsed = DateTime.tryParse(value.trim());
    return parsed?.toIso8601String();
  }

  int _capacity(dynamic value) {
    int? parsed;
    if (value is int) {
      parsed = value;
    } else if (value is num) {
      parsed = value.toInt();
    } else if (value is String) {
      parsed = int.tryParse(value.trim());
    }

    final capacity = parsed ?? 50;
    if (capacity < 1) return 1;
    if (capacity > 10000) return 10000;
    return capacity;
  }

  String _yyyyMmDd(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }

  String _hhMm(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _weekdayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      case DateTime.sunday:
        return 'Sunday';
      default:
        return 'Unknown day';
    }
  }

  Future<void> clearSession() async {
    await _repo.clearSession(_clubId);
    state = const LeaderChatState(isInitialized: true);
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
