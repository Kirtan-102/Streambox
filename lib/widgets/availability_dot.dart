import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Small green (playable) or red (not available) light.
class AvailabilityDot extends StatelessWidget {
  final bool available;
  const AvailabilityDot({super.key, required this.available});

  @override
  Widget build(BuildContext context) {
    final color = available ? AppTheme.available : AppTheme.unavailable;
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [BoxShadow(color: color, blurRadius: 6)],
      ),
    );
  }
}
