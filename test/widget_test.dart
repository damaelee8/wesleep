import 'package:flutter_test/flutter_test.dart';
import 'package:wesleep/models/sleep_session.dart';

void main() {
  group('SleepSession', () {
    test('creates session with correct duration', () {
      final session = SleepSession(
        startTime: DateTime(2025, 1, 1, 23, 0),
        endTime: DateTime(2025, 1, 2, 7, 0),
        quality: SleepQuality.good,
      );

      expect(session.duration.inHours, 8);
      expect(session.durationInHours, 8.0);
    });

    test('serializes to map and back', () {
      final session = SleepSession(
        id: 'test-id-1',
        startTime: DateTime(2025, 1, 1, 23, 0),
        endTime: DateTime(2025, 1, 2, 7, 30),
        quality: SleepQuality.excellent,
        notes: 'Slept well',
      );

      final map = session.toMap();
      final restored = SleepSession.fromMap(map);

      expect(restored.id, session.id);
      expect(restored.startTime, session.startTime);
      expect(restored.endTime, session.endTime);
      expect(restored.quality, session.quality);
      expect(restored.notes, session.notes);
    });

    test('formattedDuration returns correct format', () {
      final session = SleepSession(
        startTime: DateTime(2025, 1, 1, 23, 0),
        endTime: DateTime(2025, 1, 2, 7, 30),
        quality: SleepQuality.good,
      );
      expect(session.formattedDuration, '8h 30m');
    });

    test('SleepQuality.fromValue returns correct enum', () {
      expect(SleepQuality.fromValue(1), SleepQuality.poor);
      expect(SleepQuality.fromValue(2), SleepQuality.fair);
      expect(SleepQuality.fromValue(3), SleepQuality.good);
      expect(SleepQuality.fromValue(4), SleepQuality.excellent);
      // unknown value defaults to good
      expect(SleepQuality.fromValue(99), SleepQuality.good);
    });
  });

  group('SleepStats', () {
    test('empty sessions produce empty stats', () {
      final stats = SleepStats.fromSessions([]);
      expect(stats.totalSessions, 0);
      expect(stats.averageDurationHours, 0);
    });

    test('calculates average duration correctly', () {
      final sessions = [
        SleepSession(
          startTime: DateTime(2025, 1, 1, 23, 0),
          endTime: DateTime(2025, 1, 2, 7, 0), // 8h
          quality: SleepQuality.good,
        ),
        SleepSession(
          startTime: DateTime(2025, 1, 2, 23, 0),
          endTime: DateTime(2025, 1, 3, 5, 0), // 6h
          quality: SleepQuality.fair,
        ),
      ];
      final stats = SleepStats.fromSessions(sessions);
      expect(stats.totalSessions, 2);
      expect(stats.averageDurationHours, 7.0);
    });
  });
}