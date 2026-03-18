library;

class TimetableEntry {
  const TimetableEntry({
    required this.subjectCode,
    required this.sessionType,
    required this.venue,
    required this.lecturer,
    required this.date,
    required this.startTime,
    required this.endTime,
    this.isReplacement = false,
    this.replacesDate,
    required this.week,
  });

  final String subjectCode;
  final String sessionType; // 'T', 'P', 'L', 'W'
  final String venue;
  final String lecturer;
  final String date;       // 'YYYY-MM-DD'
  final String startTime;  // '9:00 AM'
  final String endTime;    // '10:00 AM'
  final bool isReplacement;
  final String? replacesDate; // date this replaces, if any
  final String week;       // 'Week 8 : 2026-03-16 – 2026-03-22'

  DateTime get dateTime {
    try {
      return DateTime.parse(date);
    } catch (_) {
      return DateTime.now();
    }
  }

  String get sessionTypeLabel {
    switch (sessionType) {
      case 'L':
        return 'Lecture';
      case 'T':
        return 'Tutorial';
      case 'P':
        return 'Practical';
      case 'W':
        return 'Workshop';
      default:
        return sessionType;
    }
  }

  Map<String, dynamic> toJson() => {
        'subjectCode': subjectCode,
        'sessionType': sessionType,
        'venue': venue,
        'lecturer': lecturer,
        'date': date,
        'startTime': startTime,
        'endTime': endTime,
        'isReplacement': isReplacement,
        'replacesDate': replacesDate,
        'week': week,
      };

  factory TimetableEntry.fromJson(Map<String, dynamic> json) => TimetableEntry(
        subjectCode: json['subjectCode'] as String? ?? '',
        sessionType: json['sessionType'] as String? ?? '',
        venue: json['venue'] as String? ?? '',
        lecturer: json['lecturer'] as String? ?? '',
        date: json['date'] as String? ?? '',
        startTime: json['startTime'] as String? ?? '',
        endTime: json['endTime'] as String? ?? '',
        isReplacement: json['isReplacement'] as bool? ?? false,
        replacesDate: json['replacesDate'] as String?,
        week: json['week'] as String? ?? '',
      );
}
