import 'package:intl/intl.dart';

String formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  if (hours > 0) return '${hours}h ${minutes}m';
  if (minutes > 0) return '${minutes}m ${seconds}s';
  return '${seconds}s';
}

/// Utility functions for formatting dates, durations, and numbers.
class Formatters {
  /// Formats a DateTime to a localized date string (e.g., "Mar 15, 2025").
  static String formatDate(DateTime date, {bool includeTime = false}) {
    if (includeTime) {
      return DateFormat.yMMMd().add_jm().format(date);
    }
    return DateFormat.yMMMd().format(date);
  }

  /// Formats a duration in seconds to a human-readable string (e.g., "8h 30m").
  static String formatDuration(int totalSeconds) {
    if (totalSeconds < 0) return '0s';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  /// Formats a duration in seconds to a detailed string (e.g., "8 hours 30 minutes 15 seconds").
  static String formatDurationDetailed(int totalSeconds) {
    if (totalSeconds < 0) return '0 seconds';
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final parts = <String>[];
    if (hours > 0) parts.add('${hours} hour${hours > 1 ? 's' : ''}');
    if (minutes > 0) parts.add('${minutes} minute${minutes > 1 ? 's' : ''}');
    if (seconds > 0 || parts.isEmpty) parts.add('${seconds} second${seconds != 1 ? 's' : ''}');
    return parts.join(' ');
  }

  /// Formats a number to a compact string (e.g., "1.5k", "2.3M").
  static String formatNumberCompact(double value) {
    if (value < 1000) return value.toStringAsFixed(0);
    if (value < 1000000) return '${(value / 1000).toStringAsFixed(1)}k';
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }

  /// Formats a percentage value (e.g., 0.85 -> "85%").
  static String formatPercentage(double ratio, {int decimalPlaces = 0}) {
    final percentage = ratio * 100;
    return '${percentage.toStringAsFixed(decimalPlaces)}%';
  }

  /// Formats a time of day from a DateTime (e.g., "10:30 PM").
  static String formatTimeOfDay(DateTime date) {
    return DateFormat.jm().format(date);
  }

  /// Formats a relative time (e.g., "2 hours ago", "Just now").
  static String formatRelativeTime(DateTime pastTime) {
    final now = DateTime.now();
    final difference = now.difference(pastTime);
    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes minute${minutes > 1 ? 's' : ''} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours hour${hours > 1 ? 's' : ''} ago';
    } else if (difference.inDays < 30) {
      final days = difference.inDays;
      return '$days day${days > 1 ? 's' : ''} ago';
    } else {
      return formatDate(pastTime);
    }
  }
}
