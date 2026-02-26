import 'dart:convert';
import 'dart:math' as math;

enum SleepQuality {
  poor(1, 'Poor', ':('),
  fair(2, 'Fair', ':|'),
  good(3, 'Good', ':)'),
  excellent(4, 'Excellent', '*');

  final int value;
  final String label;
  final String emoji;

  const SleepQuality(this.value, this.label, this.emoji);

  static SleepQuality fromValue(int value) {
    return SleepQuality.values.firstWhere(
      (q) => q.value == value,
      orElse: () => SleepQuality.good,
    );
  }
}

class SleepSession {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final Duration duration;
  final SleepQuality quality;
  final String? notes;
  final DateTime createdAt;

  SleepSession({
    required this.startTime,
    required this.endTime,
    required this.quality,
    this.notes,
    String? id,
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        duration = endTime.difference(startTime),
        createdAt = DateTime.now();

  factory SleepSession.fromMap(Map<String, dynamic> map) {
    return SleepSession(
      id: map['id'] as String,
      startTime: DateTime.parse(map['startTime'] as String),
      endTime: DateTime.parse(map['endTime'] as String),
      quality: SleepQuality.fromValue(map['quality'] as int),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'duration': duration.inMinutes,
      'quality': quality.value,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  String toJson() => json.encode(toMap());

  factory SleepSession.fromJson(String jsonString) =>
      SleepSession.fromMap(json.decode(jsonString) as Map<String, dynamic>);

  double get durationInHours => duration.inMinutes / 60.0;

  String get formattedDuration {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  String get formattedDateRange {
    final start = '${_formatDate(startTime)}, ${_formatTime(startTime)}';
    final end = '${_formatDate(endTime)}, ${_formatTime(endTime)}';
    return '$start - $end';
  }

  String _formatDate(DateTime date) => '${_monthAbbr[date.month - 1]} ${date.day}';

  String _formatTime(DateTime date) {
    final hour = date.hour % 12;
    final hourStr = hour == 0 ? '12' : hour.toString();
    final minuteStr = date.minute.toString().padLeft(2, '0');
    final period = date.hour < 12 ? 'AM' : 'PM';
    return '$hourStr:$minuteStr $period';
  }

  static const List<String> _monthAbbr = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is SleepSession && other.id == id);

  @override
  int get hashCode => id.hashCode;
}

class SleepStats {
  final int totalSessions;
  final double averageDurationHours;
  final Duration totalDuration;
  final double averageQuality;
  final double bestDurationHours;
  final double worstDurationHours;
  final DateTime? earliestSession;
  final DateTime? latestSession;
  final Map<SleepQuality, int> qualityDistribution;
  final double consistencyScore;

  SleepStats({
    required this.totalSessions,
    required this.averageDurationHours,
    required this.totalDuration,
    required this.averageQuality,
    required this.bestDurationHours,
    required this.worstDurationHours,
    required this.earliestSession,
    required this.latestSession,
    required this.qualityDistribution,
    required this.consistencyScore,
  });

  factory SleepStats.fromSessions(List<SleepSession> sessions) {
    if (sessions.isEmpty) {
      return SleepStats.empty();
    }

    final totalDuration = sessions.fold<Duration>(
      Duration.zero,
      (sum, session) => sum + session.duration,
    );
    final averageDurationHours = totalDuration.inMinutes / sessions.length / 60.0;
    final averageQuality =
        sessions.fold<double>(0, (sum, s) => sum + s.quality.value) / sessions.length;

    final qualityDistribution = <SleepQuality, int>{
      for (final q in SleepQuality.values) q: 0,
    };
    for (final session in sessions) {
      qualityDistribution[session.quality] =
          (qualityDistribution[session.quality] ?? 0) + 1;
    }

    final sortedByStart = List<SleepSession>.from(sessions)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final earliestSession = sortedByStart.first.startTime;
    final latestSession = sortedByStart.last.startTime;

    final durationHours = sessions.map((s) => s.durationInHours).toList();
    final bestDurationHours = durationHours.reduce(math.max);
    final worstDurationHours = durationHours.reduce(math.min);

    final durationMinutes = sessions.map((s) => s.duration.inMinutes.toDouble()).toList();
    final mean =
        durationMinutes.reduce((a, b) => a + b) / durationMinutes.length;
    final variance = durationMinutes
            .map((d) => (d - mean) * (d - mean))
            .reduce((a, b) => a + b) /
        durationMinutes.length;
    final stdDev = math.sqrt(variance);
    final consistencyScore = mean == 0 ? 0 : (100 - (stdDev / mean * 100)).clamp(0, 100);

    return SleepStats(
      totalSessions: sessions.length,
      averageDurationHours: averageDurationHours,
      totalDuration: totalDuration,
      averageQuality: averageQuality,
      bestDurationHours: bestDurationHours,
      worstDurationHours: worstDurationHours,
      earliestSession: earliestSession,
      latestSession: latestSession,
      qualityDistribution: qualityDistribution,
      consistencyScore: consistencyScore.toDouble(),
    );
  }

  factory SleepStats.empty() {
    return SleepStats(
      totalSessions: 0,
      averageDurationHours: 0,
      totalDuration: Duration.zero,
      averageQuality: 0,
      bestDurationHours: 0,
      worstDurationHours: 0,
      earliestSession: null,
      latestSession: null,
      qualityDistribution: {for (final q in SleepQuality.values) q: 0},
      consistencyScore: 0,
    );
  }

  String get formattedAverageDuration {
    if (averageDurationHours == 0) return '0h';
    final hours = averageDurationHours.floor();
    final minutes = ((averageDurationHours - hours) * 60).round();
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  String get formattedTotalDuration {
    final hours = totalDuration.inHours;
    final minutes = totalDuration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  String get formattedConsistencyScore => '${consistencyScore.toStringAsFixed(0)}%';

  SleepQuality get dominantQuality {
    if (qualityDistribution.isEmpty) return SleepQuality.good;
    final entries = qualityDistribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }

  Map<String, dynamic> toMap() {
    return {
      'totalSessions': totalSessions,
      'averageDurationHours': averageDurationHours,
      'totalDuration': totalDuration.inMinutes,
      'averageQuality': averageQuality,
      'bestDurationHours': bestDurationHours,
      'worstDurationHours': worstDurationHours,
      'earliestSession': earliestSession?.toIso8601String(),
      'latestSession': latestSession?.toIso8601String(),
      'qualityDistribution': qualityDistribution.map(
        (key, value) => MapEntry(key.value.toString(), value),
      ),
      'consistencyScore': consistencyScore,
    };
  }

  factory SleepStats.fromMap(Map<String, dynamic> map) {
    final qualityDistribution = <SleepQuality, int>{};
    final distMap = map['qualityDistribution'] as Map<String, dynamic>? ?? {};
    for (final entry in distMap.entries) {
      final quality = SleepQuality.fromValue(int.parse(entry.key));
      qualityDistribution[quality] = entry.value as int;
    }
    return SleepStats(
      totalSessions: map['totalSessions'] as int,
      averageDurationHours: (map['averageDurationHours'] as num).toDouble(),
      totalDuration: Duration(minutes: map['totalDuration'] as int),
      averageQuality: (map['averageQuality'] as num).toDouble(),
      bestDurationHours: (map['bestDurationHours'] as num?)?.toDouble() ?? 0,
      worstDurationHours: (map['worstDurationHours'] as num?)?.toDouble() ?? 0,
      earliestSession: map['earliestSession'] != null
          ? DateTime.parse(map['earliestSession'] as String)
          : null,
      latestSession: map['latestSession'] != null
          ? DateTime.parse(map['latestSession'] as String)
          : null,
      qualityDistribution: qualityDistribution,
      consistencyScore: (map['consistencyScore'] as num).toDouble(),
    );
  }

  double get averageDuration => averageDurationHours;
  double get bestDuration => bestDurationHours;
  double get worstDuration => worstDurationHours;
}
