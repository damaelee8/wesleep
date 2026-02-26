import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sleep_session.dart';
import '../providers/sleep_provider.dart';
import '../widgets/metric_card.dart';
import '../widgets/sleep_chart.dart';
import '../widgets/tip_card.dart';
import '../widgets/sleep_timer.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab = 0;
  bool _isRefreshing = false;

  Future<void> _refreshData() async {
    setState(() {
      _isRefreshing = true;
    });
    await context.read<SleepProvider>().refreshData();
    if (!mounted) return;
    setState(() {
      _isRefreshing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SleepProvider>();
    final tabs = <String>['Overview', 'Statistics', 'Insights'];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Sleep Dashboard',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: List.generate(
                tabs.length,
                (index) => ChoiceChip(
                  label: Text(tabs[index]),
                  selected: _selectedTab == index,
                  onSelected: (_) {
                    setState(() {
                      _selectedTab = index;
                    });
                  },
                ),
              ),
            ),
            if (_isRefreshing) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 16),
            if (_selectedTab == 0) _buildOverviewTab(provider),
            if (_selectedTab == 1) _buildStatisticsTab(provider),
            if (_selectedTab == 2) _buildInsightsTab(provider),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(SleepProvider provider) {
    final recent = provider.recentStats;
    final overall = provider.overallStats;
    final sessions = provider.sessions.take(7).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.2,
          children: [
            MetricCard(
              title: 'Avg Sleep',
              value: recent?.averageDuration.toStringAsFixed(1) ?? '0.0',
              unit: 'hours',
              icon: Icons.bedtime,
              iconColor: Colors.blue,
              cardColor: Colors.blue.shade50,
              isHighlighted: (recent?.averageDuration ?? 0) >= 7.0,
              onTap: () => _showStatDetails(
                'Average Sleep Duration',
                recent?.averageDuration ?? 0,
              ),
            ),
            MetricCard(
              title: 'Quality',
              value: recent?.averageQuality.toStringAsFixed(1) ?? '0.0',
              unit: '/5',
              icon: Icons.star,
              iconColor: Colors.amber,
              cardColor: Colors.amber.shade50,
              isHighlighted: (recent?.averageQuality ?? 0) >= 3.5,
              onTap: () => _showStatDetails(
                'Average Sleep Quality',
                recent?.averageQuality ?? 0,
              ),
            ),
            MetricCard(
              title: 'Consistency',
              value: recent?.consistencyScore.toStringAsFixed(0) ?? '0',
              unit: '%',
              icon: Icons.stacked_line_chart,
              iconColor: Colors.green,
              cardColor: Colors.green.shade50,
              isHighlighted: (recent?.consistencyScore ?? 0) >= 80,
              onTap: () => _showStatDetails(
                'Sleep Consistency',
                recent?.consistencyScore ?? 0,
              ),
            ),
            MetricCard(
              title: 'Sessions',
              value: overall?.totalSessions.toString() ?? '0',
              unit: '',
              icon: Icons.history,
              iconColor: Colors.purple,
              cardColor: Colors.purple.shade50,
              onTap: () => _showStatDetails(
                'Total Sessions',
                (overall?.totalSessions ?? 0).toDouble(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const SleepTimer(),
        const SizedBox(height: 16),
        if (sessions.isNotEmpty)
          SleepChart(
            sessions: sessions,
            chartTitle: 'Last 7 Sessions',
            lineColor: Theme.of(context).colorScheme.primary,
            fillColor: Theme.of(context).colorScheme.primary,
          ),
        const SizedBox(height: 16),
        _buildTips(),
        const SizedBox(height: 16),
        _buildQuickActions(provider),
      ],
    );
  }

  Widget _buildStatisticsTab(SleepProvider provider) {
    final recent = provider.recentStats;
    final overall = provider.overallStats;

    return Column(
      children: [
        _buildStatisticsCard('Recent', recent),
        const SizedBox(height: 12),
        _buildStatisticsCard('Overall', overall),
        const SizedBox(height: 12),
        _buildQualityDistribution(provider.sessions),
      ],
    );
  }

  Widget _buildStatisticsCard(String title, SleepStats? stats) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$title Statistics',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            _buildStatRow(
              'Average Duration',
              '${(stats?.averageDuration ?? 0).toStringAsFixed(1)}h',
            ),
            _buildStatRow(
              'Average Quality',
              '${(stats?.averageQuality ?? 0).toStringAsFixed(1)}/5',
            ),
            _buildStatRow(
              'Consistency',
              '${(stats?.consistencyScore ?? 0).toStringAsFixed(0)}%',
            ),
            _buildStatRow(
              'Best Duration',
              '${(stats?.bestDuration ?? 0).toStringAsFixed(1)}h',
            ),
            _buildStatRow(
              'Worst Duration',
              '${(stats?.worstDuration ?? 0).toStringAsFixed(1)}h',
            ),
            _buildStatRow('Sessions', '${stats?.totalSessions ?? 0}'),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label), Text(value)],
      ),
    );
  }

  Widget _buildQualityDistribution(List<SleepSession> sessions) {
    final counts = <String, int>{
      'Excellent': 0,
      'Good': 0,
      'Fair': 0,
      'Poor': 0,
    };
    for (final session in sessions) {
      counts[session.quality.label] = (counts[session.quality.label] ?? 0) + 1;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quality Distribution',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            ...counts.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _getQualityColor(entry.key),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(entry.key)),
                    Text('${entry.value}'),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightsTab(SleepProvider provider) {
    final recent = provider.recentStats;
    final overall = provider.overallStats;
    final recommendations = _buildRecommendations(recent);
    final areas = _buildImprovementAreas(recent, overall);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recommendations',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                ...recommendations.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('- $item'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...areas.map(_buildImprovementAreaCard),
      ],
    );
  }

  List<String> _buildRecommendations(SleepStats? stats) {
    if (stats == null || stats.totalSessions == 0) {
      return ['Track a few sessions to unlock personalized recommendations.'];
    }
    final items = <String>[];
    if (stats.averageDuration < 7.0) {
      items.add('Increase average sleep duration toward 7-9 hours.');
    }
    if (stats.averageQuality < 3.5) {
      items.add('Improve room darkness and reduce pre-sleep screen exposure.');
    }
    if (stats.consistencyScore < 80) {
      items.add('Keep wake-up time consistent across weekdays and weekends.');
    }
    if (items.isEmpty) {
      items.add('You are doing well. Maintain your current routine.');
    }
    return items;
  }

  List<Map<String, dynamic>> _buildImprovementAreas(
    SleepStats? recentStats,
    SleepStats? overallStats,
  ) {
    if (recentStats == null || overallStats == null) return [];
    final areas = <Map<String, dynamic>>[];
    if (recentStats.averageDuration < 7.0) {
      areas.add({
        'title': 'Sleep Duration',
        'current': recentStats.averageDuration,
        'target': 7.0,
        'unit': 'hours',
        'priority': 'High',
      });
    }
    if (recentStats.averageQuality < 3.5) {
      areas.add({
        'title': 'Sleep Quality',
        'current': recentStats.averageQuality,
        'target': 3.5,
        'unit': '/5',
        'priority': 'Medium',
      });
    }
    if (recentStats.consistencyScore < 80) {
      areas.add({
        'title': 'Consistency',
        'current': recentStats.consistencyScore,
        'target': 80.0,
        'unit': '%',
        'priority': 'Medium',
      });
    }
    return areas;
  }

  Widget _buildImprovementAreaCard(Map<String, dynamic> area) {
    final current = (area['current'] as num).toDouble();
    final target = (area['target'] as num).toDouble();
    final progress = (current / target).clamp(0.0, 1.0);
    final priority = area['priority'] as String;
    final priorityColor = priority == 'High' ? Colors.red : Colors.orange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  area['title'] as String,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: priorityColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    priority,
                    style: TextStyle(
                      color: priorityColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${current.toStringAsFixed(1)} / ${target.toStringAsFixed(1)} ${area['unit']}',
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: progress),
          ],
        ),
      ),
    );
  }

  Widget _buildTips() {
    final tips = <Map<String, dynamic>>[
      {
        'title': 'Keep a Schedule',
        'description': 'Go to bed and wake up at the same time each day.',
        'icon': Icons.schedule,
        'category': 'Routine',
      },
      {
        'title': 'Limit Caffeine Late',
        'description': 'Avoid caffeine 6-8 hours before bedtime.',
        'icon': Icons.local_cafe,
        'category': 'Nutrition',
      },
      {
        'title': 'Wind Down',
        'description': 'Use 30 minutes of low-light, quiet activity before bed.',
        'icon': Icons.self_improvement,
        'category': 'Habits',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: tips.map((tip) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TipCard(
            title: tip['title'] as String,
            description: tip['description'] as String,
            icon: tip['icon'] as IconData,
            category: tip['category'] as String,
            iconColor: Colors.blue,
            onTap: () => _showTipDetails(
              tip['title'] as String,
              tip['description'] as String,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuickActions(SleepProvider provider) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildActionButton(
              icon: Icons.add,
              label: 'Add',
              onTap: () => _showAddSessionDialog(context, provider),
            ),
            _buildActionButton(
              icon: Icons.history,
              label: 'History',
              onTap: () => Navigator.pushNamed(context, '/history'),
            ),
            _buildActionButton(
              icon: Icons.sync,
              label: 'Refresh',
              onTap: _refreshData,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        IconButton(
          onPressed: onTap,
          icon: Icon(icon),
        ),
        Text(label),
      ],
    );
  }

  Color _getQualityColor(String quality) {
    switch (quality) {
      case 'Excellent':
        return Colors.green;
      case 'Good':
        return Colors.blue;
      case 'Fair':
        return Colors.orange;
      case 'Poor':
      default:
        return Colors.red;
    }
  }

  void _showStatDetails(String title, double value) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text('Current value: ${value.toStringAsFixed(2)}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTipDetails(String title, String description) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddSessionDialog(BuildContext context, SleepProvider provider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Session'),
        content: const Text(
          'Use the Tracker tab to add a manual session with start/end time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
