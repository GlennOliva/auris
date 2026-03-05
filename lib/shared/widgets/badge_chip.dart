import 'package:flutter/material.dart';
import '../../theme/auris_theme.dart';

class BadgeChip extends StatelessWidget {
  final String text;
  final Color color;

  const BadgeChip({super.key, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        border: Border.all(color: color.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: AurisTheme.white, fontWeight: FontWeight.w700),
      ),
    );
  }
}
