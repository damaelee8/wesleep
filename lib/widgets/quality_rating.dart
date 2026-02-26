import 'package:flutter/material.dart';

class QualityRating extends StatefulWidget {
  final int initialRating;
  final ValueChanged<int> onRatingChanged;
  final double size;
  final Color activeColor;
  final Color inactiveColor;
  final bool readOnly;

  const QualityRating({
    Key? key,
    this.initialRating = 0,
    required this.onRatingChanged,
    this.size = 32.0,
    this.activeColor = Colors.amber,
    this.inactiveColor = Colors.grey,
    this.readOnly = false,
  }) : super(key: key);

  @override
  _QualityRatingState createState() => _QualityRatingState();
}

class _QualityRatingState extends State<QualityRating> {
  late int _currentRating;

  @override
  void initState() {
    super.initState();
    _currentRating = widget.initialRating;
  }

  @override
  void didUpdateWidget(QualityRating oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialRating != widget.initialRating) {
      setState(() {
        _currentRating = widget.initialRating;
      });
    }
  }

  void _handleStarTap(int rating) {
    if (widget.readOnly) return;
    
    setState(() {
      _currentRating = rating;
    });
    
    widget.onRatingChanged(rating);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        final isActive = starIndex <= _currentRating;
        
        return GestureDetector(
          onTap: () => _handleStarTap(starIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2.0),
            child: Icon(
              isActive ? Icons.star : Icons.star_border,
              size: widget.size,
              color: isActive ? widget.activeColor : widget.inactiveColor,
            ),
          ),
        );
      }),
    );
  }
}