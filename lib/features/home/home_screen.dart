import 'package:auris_app/features/practice/controllers/practice_setup_screen.dart';
import 'package:auris_app/features/progress/profile_progress_screen.dart';
import 'package:flutter/material.dart';
import '../auth/auth_store.dart';
import '../../theme/auris_theme.dart';
import '../../shared/widgets/auris_button.dart';
import '../progress/progress_screen.dart';

class HomeScreen extends StatelessWidget {
  final LocalUser user;
  final Future<void> Function()? onSignOut;

  const HomeScreen({super.key, required this.user, this.onSignOut});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/logo/auris.png', height: 28),
            const SizedBox(width: 10),
            const Text('AURIS'),
          ],
        ),
        actions: [
          if (onSignOut != null)
            TextButton(
              onPressed: () async {
                await onSignOut?.call();
              },
              child: const Text('Sign Out'),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Beginner-friendly pitch practice.',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Live feedback, clear colors, and simple scoring.',
                      style: TextStyle(color: Colors.white.withOpacity(0.65)),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Welcome, ${user.name}!',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _legendDot(Colors.green, 'Correct'),
                        const SizedBox(width: 12),
                        _legendDot(Colors.amber, 'Slightly Off'),
                        const SizedBox(width: 12),
                        _legendDot(Colors.red, 'Wrong'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            AurisButton(
              label: 'Practice Mode',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PracticeSetupScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            AurisButton(
              label: 'Do Pitch Test',
              isPrimary: false,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProgressScreen()),
                );
              },
            ),
            const SizedBox(height: 12),
            AurisButton(
              label: 'Profile progress Summary',
              isPrimary: false,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileProgressScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color c, String label) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7))),
      ],
    );
  }
}
