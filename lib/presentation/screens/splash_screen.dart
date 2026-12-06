import 'dart:async';

import 'package:flutter/material.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Mantém a [SplashScreen] por pelo menos [duration] e então troca, com um
/// fade, pelo [child].
///
/// O splash nativo do Android some assim que o Flutter desenha o primeiro
/// quadro (rápido demais, e no Android 12+ o sistema não deixa prolongá-lo).
/// Esta tela continua exatamente de onde ele parou: mesmo fundo marfim e o
/// mesmo terço. Com [duration] zerada, o splash é pulado. Um toque também
/// pula.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.duration, required this.child});

  /// Tempo mínimo em que o splash fica na tela.
  static const defaultDuration = Duration(seconds: 5);

  final Duration duration;
  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  Timer? _timer;
  late bool _showing = widget.duration > Duration.zero;

  @override
  void initState() {
    super.initState();
    if (_showing) _timer = Timer(widget.duration, _finish);
  }

  void _finish() {
    _timer?.cancel();
    if (mounted && _showing) setState(() => _showing = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      switchInCurve: Curves.easeOut,
      child: _showing
          ? GestureDetector(
              key: const ValueKey('splash'),
              behavior: HitTestBehavior.opaque,
              onTap: _finish,
              child: const SplashScreen(),
            )
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

/// Marfim com o nome do app, o terço e a frase "Em ordem de batalha".
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Terço Virtual, carregando',
      child: ColoredBox(
        color: PearlPalette.ivory,
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOut,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: 0.94 + 0.06 * t, child: child),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Terço Virtual',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: PearlPalette.deepGold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Image.asset(
                  'assets/images/splash_logo.png',
                  width: 220,
                  height: 220,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox(height: 220),
                ),
                const SizedBox(height: 8),
                Text(
                  'Em ordem de batalha',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: PearlPalette.deepGold,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
