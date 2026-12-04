import 'package:flutter/material.dart';
import 'package:terco_virtual/domain/logging/logger.dart';
import 'package:terco_virtual/presentation/screens/home_screen.dart';
import 'package:terco_virtual/presentation/screens/settings_screen.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Rotas nomeadas do app.
abstract final class AppRoutes {
  static const home = '/';
  static const settings = '/configuracoes';
}

class TercoApp extends StatelessWidget {
  const TercoApp({super.key, required this.logger});

  final Logger logger;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Terço Virtual',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.home: (_) => const HomeScreen(),
        AppRoutes.settings: (_) => const SettingsScreen(),
      },
    );
  }
}
