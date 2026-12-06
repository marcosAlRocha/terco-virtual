import 'package:flutter/material.dart';
import 'package:terco_virtual/application/rosary_controller.dart';

/// Controles do terço: reiniciar, voltar, iniciar/pausar a leitura e avançar.
/// Todos com área de toque grande.
class RosaryControls extends StatelessWidget {
  const RosaryControls({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final RosaryController controller;

  /// Botões menores, para telas de pouca altura (paisagem em celular).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final reading = controller.isReading;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, compact ? 4 : 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _RoundButton(
            icon: Icons.restart_alt_rounded,
            tooltip: 'Reiniciar o terço',
            onPressed: controller.restart,
            size: compact ? 44 : 56,
          ),
          _RoundButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Voltar',
            onPressed: controller.canGoBack ? controller.previous : null,
            size: compact ? 44 : 56,
          ),
          _RoundButton(
            icon: reading ? Icons.pause_rounded : Icons.play_arrow_rounded,
            tooltip: reading
                ? 'Pausar a leitura'
                : 'Iniciar a leitura em voz alta',
            onPressed: controller.toggleReading,
            size: compact ? 52 : 68,
            filled: true,
          ),
          _RoundButton(
            icon: Icons.arrow_forward_rounded,
            tooltip: 'Avançar',
            onPressed: controller.canGoNext ? controller.next : null,
            size: compact ? 52 : 68,
            filled: true,
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 56,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      fixedSize: Size.square(size),
      iconSize: size * 0.5,
    );
    return filled
        ? IconButton.filled(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon),
            style: style,
          )
        : IconButton.filledTonal(
            tooltip: tooltip,
            onPressed: onPressed,
            icon: Icon(icon),
            style: style,
          );
  }
}
