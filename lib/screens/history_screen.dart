import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sleep_provider.dart';
import '../models/sleep_session.dart';
import '../widgets/history_item.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({Key? key}) : super(key: key);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final List<String> _filterOptions = ['All', 'Last 7 Days', 'Last 30 Days', 'By Quality'];
  String _selectedFilter = 'All';
  SleepQuality? _selectedQuality;
  final List<String> _sortOptions = ['Newest First', 'Oldest First', 'Longest Duration', 'Shortest Duration'];
  String _selectedSort = 'Newest First';
  final List<String> _viewOptions = ['List', 'Compact', 'Calendar'];
  String _selectedView = 'List';
  final TextEditingController _searchController = TextEditingController();
  List<String> _selectedSessionIds = [];
  bool _isSelectionMode = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SleepSession> _filterAndSortSessions(List<SleepSession> sessions) {
    List<SleepSession> filtered = List.from(sessions);

    // Apply search filter
    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((session) {
        final notes = session.notes?.toLowerCase() ?? '';
        final dateStr = DateFormat('MMM d, yyyy').format(session.startTime).toLowerCase();
        final qualityStr = session.quality.label.toLowerCase();
        return notes.contains(searchTerm) ||
            dateStr.contains(searchTerm) ||
            qualityStr.contains(searchTerm);
      }).toList();
    }

    // Apply time filter
    switch (_selectedFilter) {
      case 'Last 7 Days':
        final cutoff = DateTime.now().subtract(const Duration(days: 7));
        filtered = filtered.where((session) => session.startTime.isAfter(cutoff)).toList();
        break;
      case 'Last 30 Days':
        final cutoff = DateTime.now().subtract(const Duration(days: 30));
        filtered = filtered.where((session) => session.startTime.isAfter(cutoff)).toList();
        break;
      case 'By Quality':
        if (_selectedQuality != null) {
          filtered = filtered.where((session) => session.quality == _selectedQuality).toList();
        }
        break;
    }

    // Apply sorting
    switch (_selectedSort) {
      case 'Newest First':
        filtered.sort((a, b) => b.startTime.compareTo(a.startTime));
        break;
      case 'Oldest First':
        filtered.sort((a, b) => a.startTime.compareTo(b.startTime));
        break;
      case 'Longest Duration':
        filtered.sort((a, b) => b.duration.compareTo(a.duration));
        break;
      case 'Shortest Duration':
        filtered.sort((a, b) => a.duration.compareTo(b.duration));
        break;
    }

    return filtered;
  }

  void _toggleSessionSelection(String sessionId) {
    setState(() {
      if (_selectedSessionIds.contains(sessionId)) {
        _selectedSessionIds.remove(sessionId);
      } else {
        _selectedSessionIds.add(sessionId);
      }
      _isSelectionMode = _selectedSessionIds.isNotEmpty;
    });
  }

  void _selectAllSessions(List<SleepSession> sessions) {
    setState(() {
      if (_selectedSessionIds.length == sessions.length) {
        _selectedSessionIds.clear();
      } else {
        _selectedSessionIds = sessions.map((s) => s.id).toList();
      }
      _isSelectionMode = _selectedSessionIds.isNotEmpty;
    });
  }

  Future<void> _deleteSelectedSessions(BuildContext context) async {
    final provider = Provider.of<SleepProvider>(context, listen: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Sessions'),
        content: Text('Are you sure you want to delete ${_selectedSessionIds.length} session(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final sessionId in _selectedSessionIds) {
        await provider.deleteSession(sessionId);
      }
      setState(() {
        _selectedSessionIds.clear();
        _isSelectionMode = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Deleted ${_selectedSessionIds.length} session(s)'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _exportSelectedSessions(List<SleepSession> sessions) {
    final selectedSessions = sessions.where((s) => _selectedSessionIds.contains(s.id)).toList();
    if (selectedSessions.isEmpty) return;

    final exportData = selectedSessions.map((session) => session.toMap()).toList();
    final jsonString = json.encode(exportData);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Export ${selectedSessions.length} Session(s)'),
        content: SingleChildScrollView(
          child: SelectableText(jsonString),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonString));
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied to clipboard')),
              );
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildQualityFilter() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SleepQuality.values.map((quality) {
        final isSelected = _selectedQuality == quality;
        return GestureDetector(
          onTap: () {
            setState(() {
              if (_selectedQuality == quality) {
                _selectedQuality = null;
              } else {
                _selectedQuality = quality;
                _selectedFilter = 'By Quality';
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? _getQualityColor(quality)
                  : Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected
                    ? _getQualityColor(quality)
                    : Theme.of(context).colorScheme.outline,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  quality.emoji,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(width: 4),
                Text(
                  quality.label,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Color _getQualityColor(SleepQuality quality) {
    switch (quality) {
      case SleepQuality.excellent:
        return Colors.green;
      case SleepQuality.good:
        return Colors.blue;
      case SleepQuality.fair:
        return Colors.orange;
      case SleepQuality.poor:
        return Colors.red;
    }
  }

  Widget _buildStatsSummary(List<SleepSession> sessions) {
    if (sessions.isEmpty) return const SizedBox();

    final totalDuration = sessions.fold<Duration>(
      Duration.zero,
      (sum, session) => sum + session.duration,
    );
    final avgDuration = totalDuration.inMinutes / sessions.length;
    final avgQuality = sessions.fold<double>(
      0,
      (sum, session) => sum + session.quality.value,
    ) / sessions.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            '${sessions.length}',
            'Sessions',
            Icons.night_shelter,
          ),
          _buildStatItem(
            '${avgDuration ~/ 60}h ${avgDuration % 60}m',
            'Avg Duration',
            Icons.timer,
          ),
          _buildStatItem(
            avgQuality.toStringAsFixed(1),
            'Avg Quality',
            Icons.star,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SleepProvider>(context);
    final sessions = provider.sessions;
    final filteredSessions = _filterAndSortSessions(sessions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sleep History'),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _selectedSessionIds.isNotEmpty
                  ? () => _deleteSelectedSessions(context)
                  : null,
              tooltip: 'Delete Selected',
            ),
            IconButton(
              icon: const Icon(Icons.ios_share),
              onPressed: _selectedSessionIds.isNotEmpty
                  ? () => _exportSelectedSessions(filteredSessions)
                  : null,
              tooltip: 'Export Selected',
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _selectedSessionIds.clear();
                  _isSelectionMode = false;
                });
              },
              tooltip: 'Cancel Selection',
            ),
          ] else ...[
            IconButton(
              icon: const Icon(Icons.filter_list),
              onPressed: () {
                showModalBottomSheet(
                  context: context,
                  builder: (context) => _buildFilterSheet(),
                );
              },
              tooltip: 'Filter & Sort',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search sessions...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),

          // Quick filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                ..._filterOptions.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _buildFilterChip(filter, isSelected, () {
                      setState(() {
                        _selectedFilter = filter;
                        if (filter != 'By Quality') {
                          _selectedQuality = null;
                        }
                      });
                    }),
                  );
                }),
              ],
            ),
          ),

          if (_selectedFilter == 'By Quality') ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: _buildQualityFilter(),
            ),
          ],

          // Stats summary
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildStatsSummary(filteredSessions),
          ),

          // Session count and selection
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filteredSessions.length} session${filteredSessions.length != 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (filteredSessions.isNotEmpty)
                  TextButton(
                    onPressed: () => _selectAllSessions(filteredSessions),
                    child: Text(
                      _selectedSessionIds.length == filteredSessions.length
                          ? 'Deselect All'
                          : 'Select All',
                    ),
                  ),
              ],
            ),
          ),

          // Sessions list
          Expanded(
            child: filteredSessions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.night_shelter,
                          size: 64,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No sleep sessions found',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchController.text.isNotEmpty
                              ? 'Try a different search term'
                              : 'Start tracking your sleep to see history here',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredSessions.length,
                    itemBuilder: (context, index) {
                      final session = filteredSessions[index];
                      final isSelected = _selectedSessionIds.contains(session.id);
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: HistoryItem(
                          session: session,
                          onEdit: () => _editSession(context, session),
                          onDelete: () => _deleteSession(context, session),
                          onTap: () {
                            if (_isSelectionMode) {
                              _toggleSessionSelection(session.id);
                            } else {
                              _viewSessionDetails(context, session);
                            }
                          },
                          isSelected: isSelected,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSheet() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter & Sort',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          const Text('Filter by:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _filterOptions.map((filter) {
              final isSelected = _selectedFilter == filter;
              return ChoiceChip(
                label: Text(filter),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedFilter = filter;
                    if (filter != 'By Quality') {
                      _selectedQuality = null;
                    }
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
          
          const SizedBox(height: 16),
          const Text('Sort by:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _sortOptions.map((sort) {
              final isSelected = _selectedSort == sort;
              return ChoiceChip(
                label: Text(sort),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedSort = sort;
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
          
          const SizedBox(height: 16),
          const Text('View as:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _viewOptions.map((view) {
              final isSelected = _selectedView == view;
              return ChoiceChip(
                label: Text(view),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedView = view;
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
          
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedFilter = 'All';
                    _selectedSort = 'Newest First';
                    _selectedView = 'List';
                    _selectedQuality = null;
                    _searchController.clear();
                  });
                  Navigator.pop(context);
                },
                child: const Text('Reset All'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Apply'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _editSession(BuildContext context, SleepSession session) async {
    final notesController = TextEditingController(text: session.notes ?? '');
    SleepQuality selectedQuality = session.quality;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Session'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${DateFormat('MMM d, yyyy HH:mm').format(session.startTime)} - '
                '${DateFormat('HH:mm').format(session.endTime)}',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text('Quality', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              DropdownButtonFormField<SleepQuality>(
                value: selectedQuality,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: SleepQuality.values.map((q) => DropdownMenuItem(
                  value: q,
                  child: Text(q.label),
                )).toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedQuality = v);
                },
              ),
              const SizedBox(height: 16),
              const Text('Notes', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Add notes...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (result == true && context.mounted) {
      final provider = Provider.of<SleepProvider>(context, listen: false);
      await provider.updateSession(
        session.id,
        quality: selectedQuality,
        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Session updated')),
        );
      }
    }
  }

  Future<void> _deleteSession(BuildContext context, SleepSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Session'),
        content: Text('Delete session from ${DateFormat('MMM d, yyyy').format(session.startTime)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final provider = Provider.of<SleepProvider>(context, listen: false);
      await provider.deleteSession(session.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session deleted')),
      );
    }
  }

  void _viewSessionDetails(BuildContext context, SleepSession session) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Session Details',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildDetailItem('Date', DateFormat('EEEE, MMMM d, yyyy').format(session.startTime)),
            _buildDetailItem('Start Time', DateFormat('h:mm a').format(session.startTime)),
            _buildDetailItem('End Time', DateFormat('h:mm a').format(session.endTime)),
            _buildDetailItem('Duration', session.formattedDuration),
            _buildDetailItem('Quality', '${session.quality.emoji} ${session.quality.label}'),
            if (session.notes != null && session.notes!.isNotEmpty)
              _buildDetailItem('Notes', session.notes!),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _editSession(context, session),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
