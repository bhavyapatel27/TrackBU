import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'data/trackbu_repository.dart';
import 'providers/trackbu_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/biometric_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  runApp(const TrackBuApp());
}

class TrackBuApp extends StatelessWidget {
  const TrackBuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TrackBuProvider(
        repository: SupabaseRepository(client: Supabase.instance.client),
      ),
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
  StreamSubscription<AuthState>? _authSub;
  Session? _session;
  String? _loadedUserId;

  bool _unlocked = false;
  bool _authenticating = false;
  bool _checkedInitialLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = Supabase.instance.client.auth.currentSession;

    if (_session != null) {
      _loadedUserId = _session!.user.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<TrackBuProvider>().initialize();
        }
      });
    }

    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (!mounted) return;
      final newSession = data.session;
      setState(() {
        _session = newSession;
      });
      final provider = context.read<TrackBuProvider>();
      if (newSession == null) {
        _loadedUserId = null;
        _unlocked = false;
        _checkedInitialLock = false;
        provider.clearInMemoryState();
      } else if (_loadedUserId != newSession.user.id) {
        _loadedUserId = newSession.user.id;
        provider.initialize();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _session == null) return;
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
    if (_session == null) {
      return const AuthScreen();
    }

    final provider = context.watch<TrackBuProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.lastError != null && provider.banks.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.surfaceBg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 48,
                  color: AppTheme.expenseColor,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Could not load your Supabase data',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  provider.lastError!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: provider.initialize,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Supabase.instance.client.auth.signOut(),
                  child: const Text('Sign Out'),
                ),
              ],
            ),
          ),
        ),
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
