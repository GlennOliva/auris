import 'package:flutter/material.dart';
import '../../shared/widgets/auris_button.dart';
import '../../shared/widgets/badge_chip.dart';

class ResultsScreen extends StatelessWidget {
  final double accuracy;
  final String label;
  final String title;
  final String mode;

  const ResultsScreen({
    super.key,
    required this.accuracy,
    required this.label,
    required this.title,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final color = accuracy >= 90
        ? Colors.green
        : (accuracy >= 75 ? Colors.amber : Colors.red);

    return Scaffold(
      appBar: AppBar(title: const Text('Results')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    BadgeChip(text: mode, color: color),
                    const SizedBox(height: 14),
                    Text(
                      '${accuracy.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _helpText(label),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withOpacity(0.7)),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            AurisButton(
              label: 'Back to Home',
              onPressed: () {
                Navigator.popUntil(context, (route) => route.isFirst);
              },
            ),
          ],
        ),
      ),
    );
  }

  String _helpText(String label) {
    switch (label) {
      case 'Excellent':
        return 'Amazing control. Keep practicing to maintain consistency.';
      case 'Great':
        return 'Solid! Focus on the sections where you drift sharp/flat.';
      default:
        return 'You’re improving. Try warmups first, then come back to songs.';
    }
  }
}
