import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sleep_provider.dart';
import '../widgets/history_item.dart';
import '../models/sleep_session.dart';

class HistoryList extends StatefulWidget {
  final VoidCallback? onItemSelected;
  final bool showActions;

  const HistoryList({
    Key? key,
    this.onItemSelected,
    this.showActions = true,
  }) : super(key: key);

  @override
  State<HistoryList> createState() => _HistoryListState();
}

class _HistoryListState extends State<HistoryList> {
  String? _selectedSessionId;

  void _handleItemTap(SleepSession session) {
    setState(() {
      _selectedSessionId = session.id;
    });
    widget.onItemSelected?.call();
  }

  void _handleDeleteSession(String sessionId) async {
    final provider = Provider.of<SleepProvider>(context, listen: false);
    // In a real app, you would call provider.deleteSession(sessionId)
    // For now, we'll just show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted sleep session'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            // Would restore the session here
          },
        ),
      ),
    );
  }

  void _handleEditSession(SleepSession session) {
    // Navigate to edit screen or show dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Sleep Session'),
        content: Text('Edit functionality would go here'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Save'),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildDateGroups(List<SleepSession> sessions) {
    if (sessions.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            children: [
              Icon(
                Icons.nightlight_round,
                size: 64,
                color: Colors.grey.shade400,
              ),
              SizedBox(height: 16),
              Text(
                'No sleep sessions yet',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Start tracking your sleep to see history here',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ];
    }

    final groups = <String, List<SleepSession>>{};
    
    for (final session in sessions) {
      final dateKey = '${session.startTime.year}-${session.startTime.month}-${session.startTime.day}';
      groups.putIfAbsent(dateKey, () => []).add(session);
    }

    final widgets = <Widget>[];
    final sortedDates = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    for (final dateKey in sortedDates) {
      final dateSessions = groups[dateKey]!;
      final firstSession = dateSessions.first;
      
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: Text(
            _formatGroupDate(firstSession.startTime),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
            ),
          ),
        ),
      );

      for (final session in dateSessions) {
        widgets.add(
          HistoryItem(
            session: session,
            onTap: () => _handleItemTap(session),
            onDelete: widget.showActions
                ? () => _handleDeleteSession(session.id)
                : null,
            isSelected: _selectedSessionId == session.id,
          ),
        );
      }
    }

    return widgets;
  }

  String _formatGroupDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final sessionDate = DateTime(date.year, date.month, date.day);

    if (sessionDate == today) {
      return 'Today';
    } else if (sessionDate == yesterday) {
      return 'Yesterday';
    } else {
      final difference = today.difference(sessionDate).inDays;
      if (difference < 7) {
        switch (date.weekday) {
          case 1: return 'Monday';
          case 2: return 'Tuesday';
          case 3: return 'Wednesday';
          case 4: return 'Thursday';
          case 5: return 'Friday';
          case 6: return 'Saturday';
          case 7: return 'Sunday';
        }
      }
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SleepProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final sessions = provider.sessions;

        return RefreshIndicator(
          onRefresh: () async {
            // In a real app, you would refresh data from provider
            await Future.delayed(const Duration(seconds: 1));
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 80),
            children: [
              if (sessions.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    '${sessions.length} sleep sessions',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ),
              ..._buildDateGroups(sessions),
              if (sessions.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(
                    child: Text(
                      'No more sessions',
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}