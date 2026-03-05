import 'package:flutter/material.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/auth_store.dart';
import 'features/home/home_screen.dart';
import 'theme/auris_theme.dart';

class AurisApp extends StatelessWidget {
  const AurisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AURIS',
      debugShowCheckedModeBanner: false,
      theme: AurisTheme.light(),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _loading = true;
  LocalUser? _currentUser;

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final user = await LocalAuthStore.instance.getCurrentUser();
    if (!mounted) {
      return;
    }
    setState(() {
      _currentUser = user;
      _loading = false;
    });
  }

  Future<void> _signOut() async {
    await LocalAuthStore.instance.signOut();
    if (!mounted) {
      return;
    }
    setState(() => _currentUser = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_currentUser == null) {
      return AuthScreen(
        onAuthenticated: (user) {
          setState(() => _currentUser = user);
        },
      );
    }

    return HomeScreen(user: _currentUser!, onSignOut: _signOut);
  }
}
