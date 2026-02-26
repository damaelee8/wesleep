import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/sleep_session.dart';

/// A line chart widget for visualizing sleep duration trends over time
class SleepChart extends StatefulWidget {
  final List<SleepSession> sessions;
  final String chartTitle;
  final Color lineColor;
  final Color fillColor;
  final bool showGrid;
  final bool showAverageLine;
  final double? targetDurationHours;

  const SleepChart({
    Key? key,
    required this.sessions,
    this.chartTitle = 'Sleep Duration Trends',
    this.lineColor = Colors.blue,
    this.fillColor = Colors.blue,
    this.showGrid = true,
    this.showAverageLine = true,
    this.targetDurationHours,
  }) : super(key: key);

  @override
  State<SleepChart> createState() => _SleepChartState();
}

class _SleepChartState extends State<SleepChart> {
  bool _showDetails = false;
  int? _touchedIndex;

  /// Group sessions by date and calculate total sleep duration per day
  Map<DateTime, double> _groupSessionsByDate() {
    final Map<DateTime, double> dailyTotals = {};

    for (final session in widget.sessions) {
      final date = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );

      final durationHours = session.duration.inMinutes / 60.0;
      dailyTotals.update(
        date,
        (value) => value + durationHours,
        ifAbsent: () => durationHours,
      );
    }

    return dailyTotals;
  }

  /// Prepare chart data points from grouped sessions
  List<FlSpot> _prepareChartData() {
    final dailyTotals = _groupSessionsByDate();
    final sortedDates = dailyTotals.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    // Limit to last 30 days for better visualization
    final cutoffDate = DateTime.now().subtract(const Duration(days: 30));
    final recentDates = sortedDates
        .where((date) => date.isAfter(cutoffDate))
        .toList()
        .reversed
        .toList();

    return recentDates.asMap().entries.map((entry) {
      final index = entry.key;
      final date = entry.value;
      final totalHours = dailyTotals[date] ?? 0.0;
      return FlSpot(index.toDouble(), totalHours);
    }).toList();
  }

  /// Calculate average sleep duration
  double _calculateAverage() {
    if (widget.sessions.isEmpty) return 0.0;
    final totalHours = widget.sessions.fold<double>(
      0.0,
      (sum, session) => sum + (session.duration.inMinutes / 60.0),
    );
    return totalHours / widget.sessions.length;
  }

  /// Get formatted date for a specific index
  String _getDateLabel(int index) {
    final dailyTotals = _groupSessionsByDate();
    final sortedDates = dailyTotals.keys.toList()
      ..sort((a, b) => a.compareTo(b));

    final cutoffDate = DateTime.now().subtract(const Duration(days: 30));
    final recentDates = sortedDates
        .where((date) => date.isAfter(cutoffDate))
        .toList()
        .reversed
        .toList();

    if (index >= 0 && index < recentDates.length) {
      final date = recentDates[index];
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));

      if (date == today) return 'Today';
      if (date == yesterday) return 'Yesterday';

      return '${date.month}/${date.day}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final chartData = _prepareChartData();
    final averageDuration = _calculateAverage();

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8.0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.chartTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              IconButton(
                icon: Icon(
                  _showDetails ? Icons.info_outline : Icons.info,
                  color: theme.colorScheme.primary,
                ),
                onPressed: () {
                  setState(() {
                    _showDetails = !_showDetails;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 8.0),

          // Chart details (collapsible)
          if (_showDetails) ...[
            _buildChartDetails(averageDuration, chartData.length),
            const SizedBox(height: 16.0),
          ],

          // Chart container
          Container(
            height: 200.0,
            padding: const EdgeInsets.all(8.0),
            child: LineChart(
              LineChartData(
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    tooltipBgColor: isDark
                        ? Colors.grey.shade800
                        : Colors.white,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        return LineTooltipItem(
                          '${spot.y.toStringAsFixed(1)} hours\n${_getDateLabel(spot.x.toInt())}',
                          TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                  touchCallback: (event, response) {
                    final spots = response?.lineBarSpots;
                    if (spots != null && spots.isNotEmpty) {
                      setState(() {
                        _touchedIndex = spots.first.spotIndex;
                      });
                    } else {
                      setState(() {
                        _touchedIndex = null;
                      });
                    }
                  },
                ),
                gridData: FlGridData(
                  show: widget.showGrid,
                  drawVerticalLine: true,
                  drawHorizontalLine: true,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade300,
                      strokeWidth: 1,
                    );
                  },
                  getDrawingVerticalLine: (value) {
                    return FlLine(
                      color: isDark
                          ? Colors.grey.shade800
                          : Colors.grey.shade300,
                      strokeWidth: 1,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: chartData.length > 7 ? 2 : 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < chartData.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              _getDateLabel(index),
                              style: TextStyle(
                                fontSize: 10.0,
                                color: isDark
                                    ? Colors.grey.shade400
                                    : Colors.grey.shade600,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 2,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}h',
                          style: TextStyle(
                            fontSize: 10.0,
                            color: isDark
                                ? Colors.grey.shade400
                                : Colors.grey.shade600,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border.all(
                    color: isDark
                        ? Colors.grey.shade800
                        : Colors.grey.shade300,
                    width: 1,
                  ),
                ),
                minX: 0,
                maxX: chartData.isEmpty ? 1 : (chartData.length - 1).toDouble(),
                minY: 0,
                maxY: chartData.isEmpty
                    ? 10
                    : (chartData.map((spot) => spot.y).reduce((a, b) => a > b ? a : b) + 2),
                lineBarsData: [
                  LineChartBarData(
                    spots: chartData,
                    isCurved: true,
                    color: widget.lineColor,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: _touchedIndex == index ? 5.0 : 3.0,
                          color: widget.lineColor,
                          strokeWidth: 2,
                          strokeColor: isDark ? Colors.black : Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: widget.fillColor.withOpacity(0.2),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.fillColor.withOpacity(0.4),
                          widget.fillColor.withOpacity(0.1),
                        ],
                      ),
                    ),
                  ),
                  // Average line
                  if (widget.showAverageLine && averageDuration > 0)
                    LineChartBarData(
                      spots: [
                        FlSpot(0, averageDuration),
                        FlSpot(
                          chartData.isEmpty
                              ? 1
                              : (chartData.length - 1).toDouble(),
                          averageDuration,
                        ),
                      ],
                      isCurved: false,
                      color: Colors.green.withOpacity(0.6),
                      barWidth: 1,
                      dashArray: [5, 5],
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                  // Target duration line
                  if (widget.targetDurationHours != null)
                    LineChartBarData(
                      spots: [
                        FlSpot(0, widget.targetDurationHours!),
                        FlSpot(
                          chartData.isEmpty
                              ? 1
                              : (chartData.length - 1).toDouble(),
                          widget.targetDurationHours!,
                        ),
                      ],
                      isCurved: false,
                      color: Colors.orange.withOpacity(0.6),
                      barWidth: 1,
                      dashArray: [3, 3],
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(show: false),
                    ),
                ],
              ),
            ),
          ),

          // Legend
          const SizedBox(height: 16.0),
          _buildLegend(averageDuration),
        ],
      ),
    );
  }

  Widget _buildChartDetails(double average, int dataPoints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chart Information',
          style: TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 8.0),
        Row(
          children: [
            _buildDetailItem(
              'Data Points',
              dataPoints.toString(),
              Icons.data_array,
            ),
            const SizedBox(width: 16.0),
            _buildDetailItem(
              'Average',
              '${average.toStringAsFixed(1)}h',
              Icons.timeline,
            ),
            const SizedBox(width: 16.0),
            _buildDetailItem(
              'Period',
              '30 days',
              Icons.calendar_today,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 16.0,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 4.0),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.0,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegend(double average) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem(
          color: widget.lineColor,
          label: 'Sleep Duration',
          icon: Icons.show_chart,
        ),
        if (widget.showAverageLine && average > 0)
          _buildLegendItem(
            color: Colors.green,
            label: 'Average (${average.toStringAsFixed(1)}h)',
            icon: Icons.horizontal_rule,
            isDashed: true,
          ),
        if (widget.targetDurationHours != null)
          _buildLegendItem(
            color: Colors.orange,
            label: 'Target (${widget.targetDurationHours!.toStringAsFixed(1)}h)',
            icon: Icons.flag,
            isDashed: true,
          ),
      ],
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required IconData icon,
    bool isDashed = false,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16.0,
          height: 16.0,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            border: Border.all(
              color: color,
              width: isDashed ? 1.0 : 2.0,
              strokeAlign: BorderSide.strokeAlignInside,
            ),
            borderRadius: BorderRadius.circular(4.0),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 12.0,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 4.0),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.0,
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
      ],
    );
  }
}
