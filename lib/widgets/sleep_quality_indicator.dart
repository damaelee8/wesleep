import 'package:flutter/material.dart';

class SleepQualityIndicator extends StatelessWidget {
  final double qualityScore; // 0.0 to 1.0
  final double size;
  final bool showLabel;

  const SleepQualityIndicator({
    super.key,
    required this.qualityScore,
    this.size = 100.0,
    this.showLabel = true,
  }) : assert(qualityScore >= 0.0 && qualityScore <= 1.0);

  Color _getColorForScore(double score) {
    if (score >= 0.8) return Colors.green;
    if (score >= 0.6) return Colors.lightGreen;
    if (score >= 0.4) return Colors.yellow;
    if (score >= 0.2) return Colors.orange;
    return Colors.red;
  }

  String _getLabelForScore(double score) {
    if (score >= 0.8) return 'Excellent';
    if (score >= 0.6) return 'Good';
    if (score >= 0.4) return 'Fair';
    if (score >= 0.2) return 'Poor';
    return 'Very Poor';
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColorForScore(qualityScore);
    final label = _getLabelForScore(qualityScore);
    final percentage = (qualityScore * 100).toInt();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 3.0),
          ),
          child: Center(
            child: Text(
              '$percentage%',
              style: TextStyle(
                fontSize: size * 0.25,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(height: 8.0),
          Text(
            label,
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ],
    );
  }
}