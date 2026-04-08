/// Shared interest taxonomy and recommendation hints.
library;

abstract final class InterestCatalog {
  /// Minimum and maximum interests required for profile quality.
  static const int minSelection = 3;
  static const int maxSelection = 5;

  /// Canonical interest labels used in registration/profile flows.
  static const List<String> options = [
    'Sports & Fitness',
    'Arts & Culture',
    'Technology',
    'Music',
    'Photography',
    'Gaming',
    'Volunteering',
    'Debate & Public Speaking',
    'Entrepreneurship',
    'Reading',
    'Environmental',
    'Film & Media',
    'Dance',
    'Fashion',
    'Food & Cooking',
    'Travel',
  ];

  static const Map<String, List<String>> _keywordsByInterest = {
    'sports & fitness': [
      'sports',
      'fitness',
      'recreation',
      'football',
      'badminton',
      'basketball',
      'athletics',
      'gym',
      'run',
    ],
    'arts & culture': [
      'arts',
      'art',
      'culture',
      'cultural',
      'creative',
      'creativity',
      'theatre',
      'craft',
      'performance',
    ],
    'technology': [
      'technology',
      'tech',
      'coding',
      'programming',
      'developer',
      'ai',
      'robotics',
      'data',
      'hackathon',
      'academic',
    ],
    'music': [
      'music',
      'band',
      'choir',
      'singing',
      'vocal',
      'instrument',
      'jam',
      'performance',
      'arts',
    ],
    'photography': [
      'photography',
      'photo',
      'camera',
      'videography',
      'editing',
      'media',
      'arts',
    ],
    'gaming': [
      'gaming',
      'esports',
      'e-sports',
      'game',
      'tournament',
      'digital',
    ],
    'volunteering': [
      'volunteer',
      'volunteering',
      'community',
      'service',
      'charity',
      'outreach',
      'social impact',
    ],
    'debate & public speaking': [
      'debate',
      'public speaking',
      'speaking',
      'speech',
      'oratory',
      'model un',
      'academic',
    ],
    'entrepreneurship': [
      'entrepreneurship',
      'startup',
      'business',
      'pitch',
      'innovation',
      'leadership',
      'academic',
    ],
    'reading': [
      'reading',
      'book',
      'books',
      'literature',
      'writing',
      'academic',
    ],
    'environmental': [
      'environment',
      'environmental',
      'sustainability',
      'sustainable',
      'climate',
      'green',
      'eco',
      'community',
      'volunteer',
    ],
    'film & media': [
      'film',
      'media',
      'movie',
      'cinema',
      'video',
      'production',
      'storytelling',
      'arts',
    ],
    'dance': [
      'dance',
      'choreography',
      'performance',
      'movement',
      'arts',
      'cultural',
    ],
    'fashion': ['fashion', 'style', 'design', 'textile', 'arts'],
    'food & cooking': [
      'food',
      'cooking',
      'culinary',
      'bake',
      'baking',
      'chef',
      'social',
    ],
    'travel': [
      'travel',
      'trip',
      'tourism',
      'exploration',
      'exchange',
      'cultural',
      'social',
    ],
  };

  static String normalize(String value) => value.trim().toLowerCase();

  static bool isValidSelectionCount(int count) =>
      count >= minSelection && count <= maxSelection;

  static Set<String> normalizedInterestSet(List<String> interests) {
    return interests.map(normalize).where((e) => e.isNotEmpty).toSet();
  }

  /// Returns normalized keyword hints for recommendation scoring.
  static Set<String> keywordsForInterests(List<String> interests) {
    final result = <String>{};
    final normalized = normalizedInterestSet(interests);

    for (final interest in normalized) {
      result.add(interest);
      result.addAll(_keywordsByInterest[interest] ?? const []);
      result.addAll(_tokenize(interest).where((token) => token.length >= 3));
    }

    return result;
  }

  static Iterable<String> _tokenize(String value) {
    final matches = RegExp(r'[a-z0-9]+').allMatches(normalize(value));
    return matches.map((match) => match.group(0)!);
  }
}
