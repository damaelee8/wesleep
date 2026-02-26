import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sleep_provider.dart';
import '../widgets/sleep_timer.dart';
import '../widgets/quality_rating.dart';
import '../models/sleep_session.dart';
import '../utils/formatters.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({Key? key}) : super(key: key);

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  final _notesController = TextEditingController();
  int _selectedQuality = 3; // Default to "Good"
  DateTime? _manualStartTime;
  DateTime? _manualEndTime;
  bool _showManualEntry = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _showDateTimePicker(bool isStart) async {
    final initialDate = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    
    if (pickedDate != null) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDate),
      );
      
      if (pickedTime != null) {
        final pickedDateTime = DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        );
        
        setState(() {
          if (isStart) {
            _manualStartTime = pickedDateTime;
          } else {
            _manualEndTime = pickedDateTime;
          }
        });
      }
    }
  }

  void _submitManualSession() async {
    if (_manualStartTime == null || _manualEndTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both start and end times'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_manualEndTime!.isBefore(_manualStartTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End time must be after start time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final sleepProvider = Provider.of<SleepProvider>(context, listen: false);
    final quality = SleepQuality.fromValue(_selectedQuality);

    try {
      await sleepProvider.addManualSession(
        startTime: _manualStartTime!,
        endTime: _manualEndTime!,
        quality: quality,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      // Reset form
      setState(() {
        _manualStartTime = null;
        _manualEndTime = null;
        _selectedQuality = 3;
        _notesController.clear();
        _showManualEntry = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sleep session added successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error adding session: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _stopTrackingWithQuality() async {
    final sleepProvider = Provider.of<SleepProvider>(context, listen: false);
    final quality = SleepQuality.fromValue(_selectedQuality);

    await sleepProvider.stopTracking(
      quality: quality,
      notes: _notesController.text.isNotEmpty ? _notesController.text : null,
    );

    _notesController.clear();
    setState(() {
      _selectedQuality = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    final sleepProvider = Provider.of<SleepProvider>(context);
    final isTracking = sleepProvider.isTracking;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep Tracker'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () {
              // Navigate to history screen
              Navigator.pushNamed(context, '/history');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Real-time tracking section
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const SleepTimer(),
                    const SizedBox(height: 20),
                    
                    if (isTracking) ...[
                      // Quality rating for active tracking
                      Column(
                        children: [
                          Text(
                            'Rate Sleep Quality:',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          QualityRating(
                            initialRating: _selectedQuality,
                            onRatingChanged: (rating) {
                              setState(() {
                                _selectedQuality = rating;
                              });
                            },
                            size: 36,
                            activeColor: Colors.amber,
                          ),
                          const SizedBox(height: 20),
                          
                          // Notes input
                          TextField(
                            controller: _notesController,
                            decoration: InputDecoration(
                              labelText: 'Notes (optional)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              prefixIcon: const Icon(Icons.note),
                            ),
                            maxLines: 3,
                          ),
                          const SizedBox(height: 20),
                          
                          // Stop tracking button
                          ElevatedButton(
                            onPressed: _stopTrackingWithQuality,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.error,
                              foregroundColor: theme.colorScheme.onError,
                              minimumSize: const Size(double.infinity, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.stop),
                                SizedBox(width: 8),
                                Text(
                                  'Stop & Save Session',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Start tracking button
                      ElevatedButton(
                        onPressed: sleepProvider.startTracking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.play_arrow),
                            SizedBox(width: 8),
                            Text(
                              'Start Sleep Tracking',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Manual entry toggle
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Manual Sleep Entry',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _showManualEntry ? Icons.expand_less : Icons.expand_more,
                    size: 30,
                  ),
                  onPressed: () {
                    setState(() {
                      _showManualEntry = !_showManualEntry;
                    });
                  },
                ),
              ],
            ),
            
            if (_showManualEntry) ...[
              const SizedBox(height: 16),
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      // Start time picker
                      ListTile(
                        leading: const Icon(Icons.access_time, color: Colors.blue),
                        title: Text(
                          'Start Time',
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          _manualStartTime != null
                              ? DateFormat('MMM d, yyyy h:mm a').format(_manualStartTime!)
                              : 'Not selected',
                          style: theme.textTheme.bodyLarge,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () => _showDateTimePicker(true),
                        ),
                        onTap: () => _showDateTimePicker(true),
                      ),
                      
                      // End time picker
                      ListTile(
                        leading: const Icon(Icons.access_time, color: Colors.red),
                        title: Text(
                          'End Time',
                          style: theme.textTheme.titleMedium,
                        ),
                        subtitle: Text(
                          _manualEndTime != null
                              ? DateFormat('MMM d, yyyy h:mm a').format(_manualEndTime!)
                              : 'Not selected',
                          style: theme.textTheme.bodyLarge,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.calendar_today),
                          onPressed: () => _showDateTimePicker(false),
                        ),
                        onTap: () => _showDateTimePicker(false),
                      ),
                      
                      // Duration display
                      if (_manualStartTime != null && _manualEndTime != null)
                        ListTile(
                          leading: const Icon(Icons.timer, color: Colors.green),
                          title: Text(
                            'Duration',
                            style: theme.textTheme.titleMedium,
                          ),
                          subtitle: Text(
                            formatDuration(_manualEndTime!.difference(_manualStartTime!)),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      
                      const SizedBox(height: 16),
                      
                      // Quality rating
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sleep Quality:',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: QualityRating(
                              initialRating: _selectedQuality,
                              onRatingChanged: (rating) {
                                setState(() {
                                  _selectedQuality = rating;
                                });
                              },
                              size: 36,
                              activeColor: Colors.amber,
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Notes input
                      TextField(
                        controller: _notesController,
                        decoration: InputDecoration(
                          labelText: 'Notes (optional)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.note),
                        ),
                        maxLines: 3,
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Submit button
                      ElevatedButton(
                        onPressed: _submitManualSession,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save),
                            SizedBox(width: 8),
                            Text(
                              'Save Manual Entry',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // Quick tips
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tracking Tips',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildTipItem(
                      icon: Icons.timer,
                      title: 'Consistent Schedule',
                      description: 'Try to sleep and wake up at the same time every day',
                    ),
                    const SizedBox(height: 12),
                    _buildTipItem(
                      icon: Icons.dark_mode,
                      title: 'Dark Environment',
                      description: 'Keep your bedroom dark and cool for better sleep',
                    ),
                    const SizedBox(height: 12),
                    _buildTipItem(
                      icon: Icons.phonelink_off,
                      title: 'Screen Time',
                      description: 'Avoid screens 30 minutes before bedtime',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
