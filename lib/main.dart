import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/trackbu_provider.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/biometric_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TrackBuApp());
}

class TrackBuApp extends StatelessWidget {
  const TrackBuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TrackBuProvider()..initialize(),
      child: MaterialApp(
        title: 'TrackBU',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        home: const _TrackBuRoot(),
      ),
    );
  }
}

class _TrackBuRoot extends StatefulWidget {
  const _TrackBuRoot();

  @override
  State<_TrackBuRoot> createState() => _TrackBuRootState();
}

class _TrackBuRootState extends State<_TrackBuRoot> with WidgetsBindingObserver {
  bool _unlocked = false;
  bool _authenticating = false;
  bool _checkedInitialLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final provider = context.read<TrackBuProvider>();
    if (state == AppLifecycleState.paused &&
        provider.biometricLockEnabled &&
        !_authenticating) {
      setState(() => _unlocked = false);
    } else if (state == AppLifecycleState.resumed &&
        provider.biometricLockEnabled &&
        !_unlocked &&
        !_authenticating) {
      _promptUnlock();
    }
  }

  Future<void> _promptUnlock() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    final ok = await BiometricService.authenticate();
    if (!mounted) return;
    setState(() {
      _authenticating = false;
      if (ok) _unlocked = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TrackBuProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!provider.onboardingCompleted) {
      _unlocked = true;
      _checkedInitialLock = false;
      return const OnboardingScreen();
    }

    if (provider.biometricLockEnabled && !_unlocked) {
      if (!_checkedInitialLock) {
        _checkedInitialLock = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _promptUnlock();
        });
      }
      return Scaffold(
        backgroundColor: AppTheme.surfaceBg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.brandPrimary.withAlpha(28),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 32,
                    color: AppTheme.brandPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'TrackBU is Locked',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Verify with fingerprint or device PIN to view your finances.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _authenticating ? null : _promptUnlock,
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Unlock TrackBU'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const HomeShell();
  }
}
