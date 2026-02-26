import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/sleep_tracker.dart';
import '../models/sleep_session.dart';
import '../widgets/quality_rating.dart';

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen> {
  final SleepTracker _tracker = SleepTracker();
  bool _isRecording = false;
  DateTime? _startTime;
  Duration _elapsedDuration = Duration.zero;
  Timer? _timer;
  int _selectedQuality = 3;

  @override
  void initState() {
    super.initState();
    _loadLastSession();
  }

  void _loadLastSession() {
    setState(() {
      _isRecording = false;
      _elapsedDuration = Duration.zero;
    });
  }

  void _startRecording() {
    if (_isRecording) return;
    setState(() {
      _isRecording = true;
      _startTime = DateTime.now();
      _elapsedDuration = Duration.zero;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_startTime != null) {
        setState(() {
          _elapsedDuration = DateTime.now().difference(_startTime!);
        });
      }
    });
    _tracker.addSession(SleepSession(
      startTime: _startTime!,
      endTime: _startTime!.add(const Duration(hours: 7)),
      quality: _selectedQuality,
      notes: '',
    ));
  }

  void _stopRecording() {
    if (!_isRecording) return;
    _timer?.cancel();
    setState(() {
      _isRecording = false;
    });
    if (_tracker.sessions.isNotEmpty && _startTime != null) {
      final lastSession = _tracker.sessions.last;
      _tracker.updateSession(
        _tracker.sessions.length - 1,
        SleepSession(
          startTime: lastSession.startTime,
          endTime: DateTime.now(),
          quality: lastSession.quality,
          notes: lastSession.notes,
        ),
      );
    }
    _showCompletionDialog();
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sleep Recorded'),
        content: Text(
            'Sleep session of ${_formatDuration(_elapsedDuration)} recorded. Quality rating: $_selectedQuality/5'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _resetRecording() {
    _timer?.cancel();
    setState(() {
      _isRecording = false;
      _startTime = null;
      _elapsedDuration = Duration.zero;
      _selectedQuality = 3;
    });
  }

  void _onQualitySelected(int rating) {
    setState(() {
      _selectedQuality = rating;
    });
    if (_isRecording && _tracker.sessions.isNotEmpty) {
      final lastSession = _tracker.sessions.last;
      _tracker.updateSession(
        _tracker.sessions.length - 1,
        SleepSession(
          startTime: lastSession.startTime,
          endTime: lastSession.endTime,
          quality: rating,
          notes: lastSession.notes,
        ),
      );
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 40.0 : 20.0,
            vertical: 20.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sleep Recorder',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Track your sleep duration and rate quality',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 32),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Current Session',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _formatDuration(_elapsedDuration),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w300,
                        color: Color(0xFF4A6FA5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isRecording ? 'Recording...' : 'Not recording',
                      style: TextStyle(
                        fontSize: 14,
                        color: _isRecording
                            ? const Color(0xFF34C759)
                            : Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: _isRecording ? null : _startRecording,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4A6FA5),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 32 : 24,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow, size: 20),
                              SizedBox(width: 8),
                              Text('Start', style: TextStyle(fontSize: 16)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: _isRecording ? _stopRecording : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD9534F),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 32 : 24,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.stop, size: 20),
                              SizedBox(width: 8),
                              Text('Stop', style: TextStyle(fontSize: 16)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: _resetRecording,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey[400]!),
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 32 : 24,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF666666),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sleep Quality',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Rate how well you slept',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 24),
                    QualityRating(
                      initialRating: _selectedQuality,
                      onRatingChanged: _onQualitySelected,
                    ),
                    const SizedBox(height: 16),
                    if (_selectedQuality > 0)
                      Center(
                        child: Text(
                          'Selected: $_selectedQuality/5',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF4A6FA5),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (_tracker.sessions.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F2F5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Last Session',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('MMM d, h:mm a')
                                    .format(_tracker.sessions.last.startTime),
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Duration: ${_formatDuration(_tracker.sessions.last.duration)}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF4A6FA5),
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F4FF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${_tracker.sessions.last.quality}/5',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4A6FA5),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat('Sessions', _tracker.sessions.length.toString()),
                    _buildStat('Avg Hours',
                        (_tracker.averageDuration.inHours).toStringAsFixed(1)),
                    _buildStat('Avg Quality',
                        _tracker.averageQuality.toStringAsFixed(1)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A1A2E),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}