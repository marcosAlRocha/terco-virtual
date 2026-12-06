import 'package:flutter/material.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/presentation/screens/home_screen.dart';
import 'package:terco_virtual/presentation/screens/splash_screen.dart';
import 'package:terco_virtual/presentation/settings/settings_screen.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Rotas nomeadas do app.
abstract final class AppRoutes {
  static const home = '/';
  static const settings = '/configuracoes';
}

class TercoApp extends StatelessWidget {
  const TercoApp({
    super.key,
    required this.controller,
    required this.settings,
    required this.appInfo,
    this.splashDuration = Duration.zero,
  });

  final RosaryController controller;
  final SettingsController settings;
  final AppInfoProvider appInfo;

  /// Tempo mínimo do splash dentro do app (zero pula). O `main` usa
  /// [SplashGate.defaultDuration].
  final Duration splashDuration;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Terço Virtual',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.home: (_) => SplashGate(
          duration: splashDuration,
          child: HomeScreen(controller: controller),
        ),
        AppRoutes.settings: (_) =>
            SettingsScreen(controller: settings, appInfo: appInfo),
      },
    );
  }
}
