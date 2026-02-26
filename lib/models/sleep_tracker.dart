import 'dart:async';
import 'package:flutter/foundation.dart';
import 'sleep_session.dart';

/// Manages sleep tracking state including timer, current session, and statistics
class SleepTracker extends ChangeNotifier {
  // Timer for tracking sleep duration
  Timer? _trackingTimer;
  
  // Current tracking state
  bool _isTracking = false;
  DateTime? _trackingStartTime;
  Duration _currentDuration = Duration.zero;
  
  // Sleep sessions history
  List<SleepSession> _sessions = [];
  
  // Loading state
  bool _isLoading = false;
  
  // Statistics
  SleepStats? _recentStats;
  SleepStats? _overallStats;
  
  // Getters
  bool get isTracking => _isTracking;
  DateTime? get trackingStartTime => _trackingStartTime;
  Duration get currentDuration => _currentDuration;
  List<SleepSession> get sessions => List.unmodifiable(_sessions);
  bool get isLoading => _isLoading;
  SleepStats? get recentStats => _recentStats;
  SleepStats? get overallStats => _overallStats;
  
  SleepTracker() {
    _loadSessions();
  }
  
  /// Start tracking sleep
  void startTracking() {
    if (_isTracking) return;
    
    _isTracking = true;
    _trackingStartTime = DateTime.now();
    _currentDuration = Duration.zero;
    
    // Start timer to update duration every second
    _trackingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_trackingStartTime != null) {
        _currentDuration = DateTime.now().difference(_trackingStartTime!);
        notifyListeners();
      }
    });
    
    notifyListeners();
  }
  
  /// Stop tracking and save the session
  Future<void> stopTracking({SleepQuality quality = SleepQuality.good, String? notes}) async {
    if (!_isTracking || _trackingStartTime == null) return;
    
    _trackingTimer?.cancel();
    _trackingTimer = null;
    
    final endTime = DateTime.now();
    final session = SleepSession(
      startTime: _trackingStartTime!,
      endTime: endTime,
      quality: quality,
      notes: notes,
    );
    
    _sessions.add(session);
    _isTracking = false;
    _trackingStartTime = null;
    _currentDuration = Duration.zero;
    
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Add a manual sleep session
  Future<void> addManualSession({
    required DateTime startTime,
    required DateTime endTime,
    required SleepQuality quality,
    String? notes,
  }) async {
    final session = SleepSession(
      startTime: startTime,
      endTime: endTime,
      quality: quality,
      notes: notes,
    );
    
    _sessions.add(session);
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Update an existing session
  Future<void> updateSession(String sessionId, {
    DateTime? startTime,
    DateTime? endTime,
    SleepQuality? quality,
    String? notes,
  }) async {
    final index = _sessions.indexWhere((session) => session.id == sessionId);
    if (index == -1) return;
    
    final oldSession = _sessions[index];
    final updatedSession = SleepSession(
      id: sessionId,
      startTime: startTime ?? oldSession.startTime,
      endTime: endTime ?? oldSession.endTime,
      quality: quality ?? oldSession.quality,
      notes: notes ?? oldSession.notes,
    );
    
    _sessions[index] = updatedSession;
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Delete a session
  Future<void> deleteSession(String sessionId) async {
    _sessions.removeWhere((session) => session.id == sessionId);
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Get sessions for a specific date range
  List<SleepSession> getSessionsInRange(DateTime startDate, DateTime endDate) {
    return _sessions.where((session) {
      return session.startTime.isAfter(startDate) && 
             session.startTime.isBefore(endDate);
    }).toList();
  }
  
  /// Get sessions for the last N days
  List<SleepSession> getRecentSessions(int days) {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    return _sessions.where((session) {
      return session.startTime.isAfter(cutoffDate);
    }).toList();
  }
  
  /// Calculate average sleep duration for the last N days
  double getAverageDuration(int days) {
    final recentSessions = getRecentSessions(days);
    if (recentSessions.isEmpty) return 0.0;
    
    final totalMinutes = recentSessions.fold<int>(
      0, 
      (sum, session) => sum + session.duration.inMinutes
    );
    
    return totalMinutes / recentSessions.length / 60.0; // Convert to hours
  }
  
  /// Calculate sleep consistency score (0-100)
  double getConsistencyScore(int days) {
    final recentSessions = getRecentSessions(days);
    if (recentSessions.length < 2) return 100.0;
    
    // Calculate variance in sleep durations
    final durations = recentSessions
        .map((s) => s.duration.inMinutes.toDouble())
        .toList();
    
    final mean = durations.reduce((a, b) => a + b) / durations.length;
    final variance = durations
        .map((d) => (d - mean) * (d - mean))
        .reduce((a, b) => a + b) / durations.length;
    
    // Convert variance to consistency score (0-100)
    // Lower variance = higher consistency
    final maxExpectedVariance = 120.0; // 2 hours variance
    final consistency = 100.0 - (variance / maxExpectedVariance * 100.0).clamp(0.0, 100.0);
    
    return consistency;
  }
  
  /// Get best sleep session in terms of duration
  SleepSession? getBestSession() {
    if (_sessions.isEmpty) return null;
    
    return _sessions.reduce((a, b) {
      return a.duration.inMinutes > b.duration.inMinutes ? a : b;
    });
  }
  
  /// Get worst sleep session in terms of duration
  SleepSession? getWorstSession() {
    if (_sessions.isEmpty) return null;
    
    return _sessions.reduce((a, b) {
      return a.duration.inMinutes < b.duration.inMinutes ? a : b;
    });
  }
  
  /// Get sleep quality distribution
  Map<SleepQuality, int> getQualityDistribution() {
    final distribution = <SleepQuality, int>{};
    
    for (final quality in SleepQuality.values) {
      distribution[quality] = 0;
    }
    
    for (final session in _sessions) {
      distribution[session.quality] = (distribution[session.quality] ?? 0) + 1;
    }
    
    return distribution;
  }
  
  /// Import sessions from another source
  Future<void> importSessions(List<SleepSession> importedSessions) async {
    _sessions.addAll(importedSessions);
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Clear all sessions
  Future<void> clearAllSessions() async {
    _sessions.clear();
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Load sessions from persistent storage
  Future<void> _loadSessions() async {
    _setLoading(true);
    
    try {
      // In a real app, this would load from shared_preferences or Hive
      // For now, we'll use an empty list
      _sessions = [];
      _updateStats();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading sessions: $e');
      }
    } finally {
      _setLoading(false);
    }
  }
  
  /// Save sessions to persistent storage
  Future<void> _saveSessions() async {
    try {
      // In a real app, this would save to shared_preferences or Hive
      // For now, we'll just update the stats
      _updateStats();
    } catch (e) {
      if (kDebugMode) {
        print('Error saving sessions: $e');
      }
    }
  }
  
  /// Update statistics
  void _updateStats() {
    // Calculate recent stats (last 7 days)
    final recentSessions = getRecentSessions(7);
    _recentStats = SleepStats.fromSessions(recentSessions);
    
    // Calculate overall stats
    _overallStats = SleepStats.fromSessions(_sessions);
  }
  
  /// Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  @override
  void dispose() {
    _trackingTimer?.cancel();
    super.dispose();
  }
}

/// Sleep statistics calculated from sessions
class SleepStats {
  final double averageDurationHours;
  final double averageQuality;
  final int totalSessions;
  final double consistencyScore;
  final Duration totalDuration;
  final Duration bestDuration;
  final Duration worstDuration;
  final DateTime? lastSleepDate;
  final Map<SleepQuality, int> qualityDistribution;

  SleepStats({
    required this.averageDurationHours,
    required this.averageQuality,
    required this.totalSessions,
    required this.consistencyScore,
    required this.totalDuration,
    required this.bestDuration,
    required this.worstDuration,
    this.lastSleepDate,
    required this.qualityDistribution,
  });

  factory SleepStats.fromSessions(List<SleepSession> sessions) {
    if (sessions.isEmpty) {
      return SleepStats(
        averageDurationHours: 0.0,
        averageQuality: 0.0,
        totalSessions: 0,
        consistencyScore: 0.0,
        totalDuration: Duration.zero,
        bestDuration: Duration.zero,
        worstDuration: Duration.zero,
        qualityDistribution: {},
      );
    }

    // Calculate total duration
    final totalDuration = sessions.fold<Duration>(
      Duration.zero,
      (total, session) => total + session.duration,
    );

    // Calculate average duration in hours
    final averageDurationHours = totalDuration.inMinutes / sessions.length / 60.0;

    // Calculate average quality (1-4 scale)
    final averageQuality = sessions.fold<double>(
      0.0,
      (sum, session) => sum + session.quality.value,
    ) / sessions.length;

    // Find best and worst durations
    final durations = sessions.map((s) => s.duration).toList();
    final bestDuration = durations.reduce((a, b) => a.inMinutes > b.inMinutes ? a : b);
    final worstDuration = durations.reduce((a, b) => a.inMinutes < b.inMinutes ? a : b);

    // Calculate consistency score
    double consistencyScore = 0.0;
    if (sessions.length > 1) {
      final durationMinutes = sessions.map((s) => s.duration.inMinutes.toDouble()).toList();
      final mean = durationMinutes.reduce((a, b) => a + b) / durationMinutes.length;
      final variance = durationMinutes.fold<double>(
        0.0,
        (sum, duration) => sum + (duration - mean) * (duration - mean),
      ) / durationMinutes.length;
      
      // Convert to 0-100 score (lower variance = higher score)
      consistencyScore = (100.0 - (variance / 100.0).clamp(0.0, 100.0));
    } else {
      consistencyScore = 100.0;
    }

    // Get last sleep date
    final lastSleepDate = sessions.map((s) => s.startTime).reduce((a, b) => a.isAfter(b) ? a : b);

    // Calculate quality distribution
    final qualityDistribution = <SleepQuality, int>{};
    for (final quality in SleepQuality.values) {
      qualityDistribution[quality] = 0;
    }
    for (final session in sessions) {
      qualityDistribution[session.quality] = (qualityDistribution[session.quality] ?? 0) + 1;
    }

    return SleepStats(
      averageDurationHours: averageDurationHours,
      averageQuality: averageQuality,
      totalSessions: sessions.length,
      consistencyScore: consistencyScore,
      totalDuration: totalDuration,
      bestDuration: bestDuration,
      worstDuration: worstDuration,
      lastSleepDate: lastSleepDate,
      qualityDistribution: qualityDistribution,
    );
  }

  /// Get formatted average duration (e.g., "7.5h")
  String get formattedAverageDuration {
    return '${averageDurationHours.toStringAsFixed(1)}h';
  }

  /// Get formatted total duration (e.g., "52h 30m")
  String get formattedTotalDuration {
    final hours = totalDuration.inHours;
    final minutes = totalDuration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  /// Get formatted best duration
  String get formattedBestDuration {
    final hours = bestDuration.inHours;
    final minutes = bestDuration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  /// Get formatted worst duration
  String get formattedWorstDuration {
    final hours = worstDuration.inHours;
    final minutes = worstDuration.inMinutes % 60;
    if (hours == 0) return '${minutes}m';
    if (minutes == 0) return '${hours}h';
    return '${hours}h ${minutes}m';
  }

  /// Get quality rating as stars (1-5)
  int get qualityStars {
    return (averageQuality * 1.25).round().clamp(1, 5);
  }

  /// Get consistency rating (Poor, Fair, Good, Excellent)
  String get consistencyRating {
    if (consistencyScore >= 90) return 'Excellent';
    if (consistencyScore >= 75) return 'Good';
    if (consistencyScore >= 60) return 'Fair';
    return 'Poor';
  }

  /// Get most common sleep quality
  SleepQuality get mostCommonQuality {
    if (qualityDistribution.isEmpty) return SleepQuality.good;
    
    final entries = qualityDistribution.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }
}