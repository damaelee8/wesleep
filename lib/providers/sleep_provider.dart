import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../models/sleep_session.dart';
import '../services/sleep_data_service.dart';

/// Central state management provider for sleep tracking application
/// Manages sleep sessions, tracking state, statistics, and data persistence
class SleepProvider extends ChangeNotifier {
  // Services
  final SleepDataService _dataService = SleepDataService();
  
  // State
  bool _isLoading = false;
  bool _isTracking = false;
  DateTime? _trackingStartTime;
  Duration _currentDuration = Duration.zero;
  List<SleepSession> _sessions = [];
  SleepStats? _recentStats;
  SleepStats? _overallStats;
  
  // Timer for tracking updates
  Timer? _trackingTimer;
  
  // Getters
  bool get isLoading => _isLoading;
  bool get isTracking => _isTracking;
  DateTime? get trackingStartTime => _trackingStartTime;
  Duration get currentDuration => _currentDuration;
  List<SleepSession> get sessions => List.unmodifiable(_sessions);
  SleepStats? get recentStats => _recentStats;
  SleepStats? get overallStats => _overallStats;
  
  SleepProvider() {
    _initialize();
  }
  
  /// Initialize the provider by loading existing data
  Future<void> _initialize() async {
    await _loadSessions();
  }
  
  /// Set loading state and notify listeners
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  /// Load sleep sessions from persistent storage
  Future<void> _loadSessions() async {
    _setLoading(true);
    try {
      _sessions = await _dataService.loadSleepSessions();
      _updateStats();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading sessions: $e');
      }
    } finally {
      _setLoading(false);
    }
  }

  /// Public refresh trigger used by the UI.
  Future<void> refreshData() async {
    await _loadSessions();
  }
  
  /// Update statistics based on current sessions
  void _updateStats() {
    // Calculate recent stats (last 7 days)
    final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
    final recentSessions = _sessions.where(
      (session) => session.startTime.isAfter(sevenDaysAgo)
    ).toList();
    
    _recentStats = SleepStats.fromSessions(recentSessions);
    _overallStats = SleepStats.fromSessions(_sessions);
  }
  
  /// Save sessions to persistent storage
  Future<void> _saveSessions() async {
    try {
      await _dataService.saveSleepSessions(_sessions);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving sessions: $e');
      }
      rethrow;
    }
  }
  
  /// Start tracking a new sleep session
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
  
  /// Stop tracking and save the completed sleep session
  Future<void> stopTracking({
    SleepQuality quality = SleepQuality.good,
    String? notes,
  }) async {
    if (!_isTracking || _trackingStartTime == null) return;
    
    // Stop the timer
    _trackingTimer?.cancel();
    _trackingTimer = null;
    
    final endTime = DateTime.now();
    final session = SleepSession(
      startTime: _trackingStartTime!,
      endTime: endTime,
      quality: quality,
      notes: notes,
    );
    
    // Add session and save
    _sessions.add(session);
    await _saveSessions();
    
    // Reset tracking state
    _isTracking = false;
    _trackingStartTime = null;
    _currentDuration = Duration.zero;
    
    // Update statistics
    _updateStats();
    
    notifyListeners();
  }
  
  /// Add a manually entered sleep session
  Future<void> addManualSession({
    required DateTime startTime,
    required DateTime endTime,
    required SleepQuality quality,
    String? notes,
  }) async {
    if (endTime.isBefore(startTime)) {
      throw ArgumentError('End time must be after start time');
    }
    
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
  
  /// Update an existing sleep session
  Future<void> updateSession(
    String sessionId, {
    DateTime? startTime,
    DateTime? endTime,
    SleepQuality? quality,
    String? notes,
  }) async {
    final index = _sessions.indexWhere((session) => session.id == sessionId);
    if (index == -1) {
      throw Exception('Session not found: $sessionId');
    }
    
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
  
  /// Delete a sleep session
  Future<void> deleteSession(String sessionId) async {
    _sessions.removeWhere((session) => session.id == sessionId);
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Get sessions within a specific date range
  List<SleepSession> getSessionsInRange(DateTime startDate, DateTime endDate) {
    return _sessions.where((session) {
      return session.startTime.isAfter(startDate) && 
             session.startTime.isBefore(endDate);
    }).toList();
  }
  
  /// Get sessions from the last N days
  List<SleepSession> getRecentSessions(int days) {
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    return _sessions.where(
      (session) => session.startTime.isAfter(cutoffDate)
    ).toList();
  }
  
  /// Get sleep sessions grouped by date
  Map<DateTime, List<SleepSession>> getSessionsByDate() {
    final Map<DateTime, List<SleepSession>> grouped = {};
    
    for (final session in _sessions) {
      final date = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      
      if (!grouped.containsKey(date)) {
        grouped[date] = [];
      }
      grouped[date]!.add(session);
    }
    
    return grouped;
  }
  
  /// Get average sleep duration for a specific period
  double getAverageDurationForPeriod(int days) {
    final recentSessions = getRecentSessions(days);
    if (recentSessions.isEmpty) return 0.0;
    
    final totalMinutes = recentSessions.fold<double>(
      0,
      (sum, session) => sum + session.duration.inMinutes,
    );
    
    return totalMinutes / recentSessions.length;
  }
  
  /// Get average sleep quality for a specific period
  double getAverageQualityForPeriod(int days) {
    final recentSessions = getRecentSessions(days);
    if (recentSessions.isEmpty) return 0.0;
    
    final totalQuality = recentSessions.fold<double>(
      0,
      (sum, session) => sum + session.quality.value,
    );
    
    return totalQuality / recentSessions.length;
  }
  
  /// Clear all sleep sessions (for testing/reset)
  Future<void> clearAllSessions() async {
    _sessions.clear();
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Import sessions from external source
  Future<void> importSessions(List<SleepSession> importedSessions) async {
    _sessions.addAll(importedSessions);
    await _saveSessions();
    _updateStats();
    
    notifyListeners();
  }
  
  /// Export sessions as JSON
  String exportSessionsAsJson() {
    final sessionMaps = _sessions.map((session) => session.toMap()).toList();
    return json.encode(sessionMaps);
  }
  
  /// Check if user has any sleep data
  bool get hasData => _sessions.isNotEmpty;
  
  /// Get streak of consecutive days with sleep data
  int get currentStreak {
    if (_sessions.isEmpty) return 0;
    
    final sortedSessions = List<SleepSession>.from(_sessions)
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    
    int streak = 0;
    DateTime currentDate = DateTime.now();
    
    while (true) {
      final hasSessionOnDate = sortedSessions.any((session) {
        final sessionDate = DateTime(
          session.startTime.year,
          session.startTime.month,
          session.startTime.day,
        );
        return sessionDate == currentDate;
      });
      
      if (!hasSessionOnDate) break;
      
      streak++;
      currentDate = currentDate.subtract(const Duration(days: 1));
    }
    
    return streak;
  }
  
  /// Get recommended bedtime based on average wake-up time
  DateTime? get recommendedBedtime {
    if (_sessions.isEmpty) return null;
    
    // Calculate average wake-up time
    final wakeUpTimes = _sessions.map((session) {
      return DateTime(
        2000,
        1,
        1,
        session.endTime.hour,
        session.endTime.minute,
      );
    }).toList();
    
    final averageWakeUpHour = wakeUpTimes.fold<int>(0, (sum, time) => sum + time.hour) ~/ wakeUpTimes.length;
    final averageWakeUpMinute = wakeUpTimes.fold<int>(0, (sum, time) => sum + time.minute) ~/ wakeUpTimes.length;
    
    // Recommend bedtime 8 hours before average wake-up time
    final recommendedTime = DateTime.now().copyWith(
      hour: averageWakeUpHour,
      minute: averageWakeUpMinute,
    ).subtract(const Duration(hours: 8));
    
    return recommendedTime;
  }
  
  @override
  void dispose() {
    _trackingTimer?.cancel();
    super.dispose();
  }
}

/// Helper function to create provider instance
SleepProvider createSleepProvider() {
  return SleepProvider();
}

/// Provider extension for easier access in widgets
extension SleepProviderExtension on BuildContext {
  SleepProvider get sleepProvider => Provider.of<SleepProvider>(this, listen: false);
  SleepProvider watchSleepProvider() => Provider.of<SleepProvider>(this);
}
