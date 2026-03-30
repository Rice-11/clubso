library;

class TimetableEntry {
  const TimetableEntry({
    required this.subjectCode,
    this.subjectName = '',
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
  final String subjectName; // Full name, e.g. "Mobile Software Engineering"
  final String sessionType; // 'T', 'P', 'L', 'W'
  final String venue;
  final String lecturer;
  final String date;       // 'YYYY-MM-DD'
  final String startTime;  // '9:00 AM'
  final String endTime;    // '10:00 AM'
  final bool isReplacement;
  final String? replacesDate; // date this replaces, if any
  final String week;       // 'Week 8 : 2026-03-16 – 2026-03-22'

  /// Display title — full name when available, otherwise falls back to code.
  String get displayTitle => subjectName.isNotEmpty ? subjectName : subjectCode;

  /// Parses '8:00 AM' / '12:30 PM' → minutes since midnight for sorting.
  int get startMinutes {
    try {
      final parts = startTime.trim().split(' ');
      final timeParts = parts[0].split(':');
      var hour = int.parse(timeParts[0]);
      final minute = int.parse(timeParts[1]);
      final isPm = parts[1].toUpperCase() == 'PM';
      if (isPm && hour != 12) hour += 12;
      if (!isPm && hour == 12) hour = 0;
      return hour * 60 + minute;
    } catch (_) {
      return 0;
    }
  }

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
        'subjectName': subjectName,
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
        subjectName: json['subjectName'] as String? ?? '',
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
