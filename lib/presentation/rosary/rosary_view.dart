import 'package:flutter/material.dart';
import 'package:terco_virtual/presentation/rosary/rosary_geometry.dart';
import 'package:terco_virtual/presentation/rosary/rosary_painters.dart';

/// O terço desenhado, com a conta atual pulsando.
///
/// Duas camadas dentro de um `RepaintBoundary`: a estática (contas) só muda
/// com o progresso e a animada (brilho) é a única redesenhada a cada quadro.
/// Com "reduzir animações" ligado no sistema, o brilho fica parado.
class RosaryView extends StatefulWidget {
  const RosaryView({
    super.key,
    required this.currentBead,
    required this.semanticsLabel,
  });

  /// Conta do passo atual (0 a 58); nulo na cruz.
  final int? currentBead;

  final String semanticsLabel;

  @override
  State<RosaryView> createState() => _RosaryViewState();
}

class _RosaryViewState extends State<RosaryView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _pulse,
    curve: Curves.easeInOut,
  );

  Size? _geometrySize;
  RosaryGeometry? _geometry;
  bool _animating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce && _animating) {
      _pulse
        ..stop()
        ..value = 0.5;
      _animating = false;
    } else if (!reduce && !_animating) {
      _pulse.repeat(reverse: true);
      _animating = true;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  RosaryGeometry _geometryFor(Size size) {
    if (_geometry == null || _geometrySize != size) {
      _geometrySize = size;
      _geometry = RosaryGeometry.fit(size);
    }
    return _geometry!;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticsLabel,
      image: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              if (!size.isFinite || size.isEmpty) {
                return const SizedBox.shrink();
              }
              final geometry = _geometryFor(size);
              return Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: RosaryBeadsPainter(
                      geometry: geometry,
                      currentBead: widget.currentBead,
                    ),
                  ),
                  CustomPaint(
                    painter: RosaryGlowPainter(
                      geometry: geometry,
                      currentBead: widget.currentBead,
                      pulse: _curve,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
