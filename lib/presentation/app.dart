import 'package:flutter/material.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/presentation/screens/home_screen.dart';
import 'package:terco_virtual/presentation/settings/settings_screen.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Rotas nomeadas do app.
abstract final class AppRoutes {
  static const home = '/';
  static const settings = '/configuracoes';
}

class TercoApp extends StatelessWidget {
  const TercoApp({super.key, required this.controller, required this.settings});

  final RosaryController controller;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Terço Virtual',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.home,
      routes: {
        AppRoutes.home: (_) => HomeScreen(controller: controller),
        AppRoutes.settings: (_) => SettingsScreen(controller: settings),
      },
    );
  }
}
