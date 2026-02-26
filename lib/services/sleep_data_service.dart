import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sleep_session.dart';

/// Service for managing sleep session data persistence using SharedPreferences
class SleepDataService {
  static const String _sleepSessionsKey = 'sleep_sessions';
  static const String _sleepStatsKey = 'sleep_stats';
  static const String _lastSyncKey = 'last_sync';
  
  static final SleepDataService _instance = SleepDataService._internal();
  factory SleepDataService() => _instance;
  SleepDataService._internal();

  /// Save a list of sleep sessions to persistent storage
  Future<void> saveSleepSessions(List<SleepSession> sessions) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionMaps = sessions.map((session) => session.toMap()).toList();
      final jsonString = json.encode(sessionMaps);
      await prefs.setString(_sleepSessionsKey, jsonString);
      
      // Update last sync timestamp
      await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());
      
      if (kDebugMode) {
        print('Saved ${sessions.length} sleep sessions');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving sleep sessions: $e');
      }
      rethrow;
    }
  }

  /// Load sleep sessions from persistent storage
  Future<List<SleepSession>> loadSleepSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_sleepSessionsKey);
      
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }
      
      final List<dynamic> sessionMaps = json.decode(jsonString);
      final sessions = sessionMaps
          .map((map) => SleepSession.fromMap(Map<String, dynamic>.from(map)))
          .toList();
      
      // Sort by start time (newest first)
      sessions.sort((a, b) => b.startTime.compareTo(a.startTime));
      
      if (kDebugMode) {
        print('Loaded ${sessions.length} sleep sessions');
      }
      
      return sessions;
    } catch (e) {
      if (kDebugMode) {
        print('Error loading sleep sessions: $e');
      }
      return [];
    }
  }

  /// Add a new sleep session
  Future<void> addSleepSession(SleepSession session) async {
    try {
      final sessions = await loadSleepSessions();
      sessions.add(session);
      await saveSleepSessions(sessions);
    } catch (e) {
      if (kDebugMode) {
        print('Error adding sleep session: $e');
      }
      rethrow;
    }
  }

  /// Update an existing sleep session
  Future<void> updateSleepSession(SleepSession updatedSession) async {
    try {
      final sessions = await loadSleepSessions();
      final index = sessions.indexWhere((session) => session.id == updatedSession.id);
      
      if (index != -1) {
        sessions[index] = updatedSession;
        await saveSleepSessions(sessions);
      } else {
        throw Exception('Sleep session not found with id: ${updatedSession.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error updating sleep session: $e');
      }
      rethrow;
    }
  }

  /// Delete a sleep session by ID
  Future<void> deleteSleepSession(String sessionId) async {
    try {
      final sessions = await loadSleepSessions();
      sessions.removeWhere((session) => session.id == sessionId);
      await saveSleepSessions(sessions);
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting sleep session: $e');
      }
      rethrow;
    }
  }

  /// Get sleep sessions within a date range
  Future<List<SleepSession>> getSleepSessionsInRange(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final sessions = await loadSleepSessions();
      return sessions
          .where((session) =>
              session.startTime.isAfter(startDate.subtract(const Duration(days: 1))) &&
              session.startTime.isBefore(endDate.add(const Duration(days: 1))))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting sessions in range: $e');
      }
      return [];
    }
  }

  /// Get recent sleep sessions (last N days)
  Future<List<SleepSession>> getRecentSleepSessions(int days) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: days));
      final sessions = await loadSleepSessions();
      return sessions
          .where((session) => session.startTime.isAfter(cutoffDate))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error getting recent sessions: $e');
      }
      return [];
    }
  }

  /// Clear all sleep session data
  Future<void> clearAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sleepSessionsKey);
      await prefs.remove(_sleepStatsKey);
      await prefs.remove(_lastSyncKey);
      
      if (kDebugMode) {
        print('Cleared all sleep data');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error clearing data: $e');
      }
      rethrow;
    }
  }

  /// Get the last sync timestamp
  Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamp = prefs.getString(_lastSyncKey);
      return timestamp != null ? DateTime.parse(timestamp) : null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting last sync time: $e');
      }
      return null;
    }
  }

  /// Export all sleep sessions as JSON
  Future<String> exportData() async {
    try {
      final sessions = await loadSleepSessions();
      final sessionMaps = sessions.map((session) => session.toMap()).toList();
      final exportData = {
        'exportDate': DateTime.now().toIso8601String(),
        'sessionCount': sessions.length,
        'sessions': sessionMaps,
      };
      return json.encode(exportData);
    } catch (e) {
      if (kDebugMode) {
        print('Error exporting data: $e');
      }
      rethrow;
    }
  }

  /// Import sleep sessions from JSON
  Future<void> importData(String jsonData) async {
    try {
      final Map<String, dynamic> importData = json.decode(jsonData);
      final List<dynamic> sessionMaps = importData['sessions'] as List<dynamic>;
      
      final importedSessions = sessionMaps
          .map((map) => SleepSession.fromMap(Map<String, dynamic>.from(map)))
          .toList();
      
      // Merge with existing sessions (avoid duplicates by ID)
      final existingSessions = await loadSleepSessions();
      final existingIds = existingSessions.map((s) => s.id).toSet();
      
      final newSessions = importedSessions
          .where((session) => !existingIds.contains(session.id))
          .toList();
      
      final allSessions = [...existingSessions, ...newSessions];
      await saveSleepSessions(allSessions);
      
      if (kDebugMode) {
        print('Imported ${newSessions.length} new sleep sessions');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error importing data: $e');
      }
      rethrow;
    }
  }

  /// Get statistics about stored data
  Future<Map<String, dynamic>> getDataStats() async {
    try {
      final sessions = await loadSleepSessions();
      final lastSync = await getLastSyncTime();
      
      if (sessions.isEmpty) {
        return {
          'sessionCount': 0,
          'lastSync': lastSync?.toIso8601String(),
          'dataSize': 0,
          'dateRange': null,
        };
      }
      
      // Calculate date range
      final oldestSession = sessions.reduce(
        (a, b) => a.startTime.isBefore(b.startTime) ? a : b,
      );
      final newestSession = sessions.reduce(
        (a, b) => a.startTime.isAfter(b.startTime) ? a : b,
      );
      
      // Estimate data size (rough approximation)
      final jsonString = json.encode(sessions.map((s) => s.toMap()).toList());
      final dataSize = utf8.encode(jsonString).length;
      
      return {
        'sessionCount': sessions.length,
        'lastSync': lastSync?.toIso8601String(),
        'dataSize': dataSize,
        'dateRange': {
          'oldest': oldestSession.startTime.toIso8601String(),
          'newest': newestSession.startTime.toIso8601String(),
          'days': newestSession.startTime.difference(oldestSession.startTime).inDays,
        },
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting data stats: $e');
      }
      return {
        'sessionCount': 0,
        'lastSync': null,
        'dataSize': 0,
        'dateRange': null,
      };
    }
  }
}