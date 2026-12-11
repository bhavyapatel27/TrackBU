import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/trackbu_provider.dart';
import 'screens/home_shell.dart';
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
        home: const HomeShell(),
      ),
    );
  }
}
