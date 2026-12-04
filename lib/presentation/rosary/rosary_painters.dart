import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:terco_virtual/presentation/rosary/rosary_geometry.dart';
import 'package:terco_virtual/presentation/rosary/rosary_sprites.dart';

abstract final class _Rosary {
  static const chain = Color(0xFFC9B27A);
  static const outline = Color(0xFF9C8F73);

  // Contas de cristal.
  static const crystalLit = [
    Color(0xFFFFFFFF),
    Color(0xFFE4EEF5),
    Color(0xFFA9BCC8),
  ];
  static const crystalDim = [
    Color(0xFFF3F2EE),
    Color(0xFFDDDAD2),
    Color(0xFFC4C0B6),
  ];

  // Contas, medalha e cruz de ouro.
  static const goldLit = [
    Color(0xFFFFEBB0),
    Color(0xFFDDB44D),
    Color(0xFF8A6A1C),
  ];
  static const goldDim = [
    Color(0xFFE4D6AE),
    Color(0xFFC7B27A),
    Color(0xFFA8935C),
  ];

  static const halo = Color(0xFFE9B93A);
}

/// Camada estática do terço: corrente, contas, medalha e cruz.
///
/// Só é redesenhada quando o progresso muda. Contas já rezadas (e a atual)
/// ficam acesas e com um brilho suave; as demais ficam foscas.
class RosaryBeadsPainter extends CustomPainter {
  RosaryBeadsPainter({
    required this.geometry,
    required this.currentBead,
    this.sprites,
  });

  final RosaryGeometry geometry;

  /// Imagens das peças. Sem elas (ainda carregando ou falha), o terço é
  /// desenhado só com gradientes.
  final RosarySprites? sprites;

  /// Conta do passo atual (0 a 58); nulo quando o passo é na cruz.
  final int? currentBead;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;

    final chain = Paint()
      ..color = _Rosary.chain
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, g.unit * 0.1)
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(g.loopRect, chain);
    canvas.drawLine(g.medalCenter, g.crossCenter, chain);

    // Brilho suave das contas já rezadas, por baixo das contas.
    final current = currentBead;
    if (current != null) {
      for (var i = 0; i < current; i++) {
        _paintHalo(canvas, g.beads[i], g.radii[i] * 2.0, 0.28);
      }
    }
    // A cruz é o início do terço: depois do primeiro passo, fica rezada.
    if (current != null) {
      _paintHalo(canvas, g.crossCenter, g.crossSize.height * 0.75, 0.22);
    }

    final medalLit = current != null && current >= 3;
    final art = sprites;
    if (art != null) {
      _paintSpriteMedal(canvas, g, art, lit: medalLit);
      _paintSpriteCross(canvas, g, art);
    } else {
      _paintMedal(canvas, g, lit: medalLit);
      _paintCross(canvas, g, lit: true);
    }

    for (var i = 0; i < RosaryGeometry.beadCount; i++) {
      final lit = current != null && i <= current;
      final gold =
          i == 0 ||
          (i >= RosaryGeometry.tailBeadCount &&
              (i - RosaryGeometry.tailBeadCount) % 11 == 0);
      if (art != null) {
        _paintSpriteBead(
          canvas,
          g.beads[i],
          g.radii[i],
          art,
          lit: lit,
          gold: gold,
        );
      } else {
        _paintBead(canvas, g.beads[i], g.radii[i], lit: lit, gold: gold);
      }
    }
  }

  /// Contas foscas (ainda não rezadas): menos cor e mais transparência.
  static final _dimFilter = ColorFilter.matrix(<double>[
    0.78, 0.20, 0.05, 0, 8, //
    0.14, 0.82, 0.05, 0, 8,
    0.14, 0.20, 0.66, 0, 8,
    0, 0, 0, 0.86, 0,
  ]);

  void _paintShadow(Canvas canvas, Offset center, double radius) {
    final shadowCenter = center.translate(radius * 0.18, radius * 0.3);
    final paint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              const Color(0xFF5A4A2A).withValues(alpha: 0.4),
              const Color(0xFF5A4A2A).withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(center: shadowCenter, radius: radius * 1.25),
          );
    canvas.drawCircle(shadowCenter, radius * 1.25, paint);
  }

  void _paintSpriteBead(
    Canvas canvas,
    Offset center,
    double radius,
    RosarySprites art, {
    required bool lit,
    required bool gold,
  }) {
    _paintShadow(canvas, center, radius);
    final image = gold ? art.goldBead : art.crystalBead;
    final side = radius * RosarySprites.beadFrame;
    final dst = Rect.fromCenter(center: center, width: side, height: side);
    _drawSprite(canvas, image, dst, lit: lit);
  }

  void _paintSpriteMedal(
    Canvas canvas,
    RosaryGeometry g,
    RosarySprites art, {
    required bool lit,
  }) {
    final height = g.medalSize.height * RosarySprites.medalBleed;
    final width = height * art.medal.width / art.medal.height;
    final dst = Rect.fromCenter(
      center: g.medalCenter,
      width: width,
      height: height,
    );
    _paintShadow(canvas, g.medalCenter, g.medalSize.height * 0.5);
    _drawSprite(canvas, art.medal, dst, lit: lit);
  }

  void _paintSpriteCross(Canvas canvas, RosaryGeometry g, RosarySprites art) {
    final height = g.crossSize.height * RosarySprites.crossBleed;
    final width = height * art.cross.width / art.cross.height;
    final dst = Rect.fromCenter(
      center: g.crossCenter,
      width: width,
      height: height,
    );
    _paintShadow(canvas, g.crossCenter, g.crossSize.height * 0.4);
    _drawSprite(canvas, art.cross, dst, lit: true);
  }

  void _drawSprite(
    Canvas canvas,
    ui.Image image,
    Rect dst, {
    required bool lit,
  }) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (!lit) paint.colorFilter = _dimFilter;
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(image, src, dst, paint);
  }

  void _paintHalo(Canvas canvas, Offset center, double radius, double alpha) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          _Rosary.halo.withValues(alpha: alpha),
          _Rosary.halo.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _paintBead(
    Canvas canvas,
    Offset center,
    double radius, {
    required bool lit,
    required bool gold,
  }) {
    final colors = gold
        ? (lit ? _Rosary.goldLit : _Rosary.goldDim)
        : (lit ? _Rosary.crystalLit : _Rosary.crystalDim);
    final body = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 1.0,
        colors: colors,
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, body);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, radius * 0.1)
        ..color = _Rosary.outline.withValues(alpha: lit ? 0.55 : 0.4),
    );
    if (lit) {
      canvas.drawCircle(
        center.translate(-radius * 0.3, -radius * 0.32),
        radius * 0.24,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }
  }

  void _paintMedal(Canvas canvas, RosaryGeometry g, {required bool lit}) {
    final rect = Rect.fromCenter(
      center: g.medalCenter,
      width: g.medalSize.width,
      height: g.medalSize.height,
    );
    final colors = lit ? _Rosary.goldLit : _Rosary.goldDim;
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: colors,
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, g.unit * 0.08)
        ..color = _Rosary.outline.withValues(alpha: 0.6),
    );
    canvas.drawOval(
      rect.deflate(g.unit * 0.22),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, g.unit * 0.05)
        ..color = Colors.white.withValues(alpha: lit ? 0.5 : 0.25),
    );
  }

  void _paintCross(Canvas canvas, RosaryGeometry g, {required bool lit}) {
    final w = g.crossSize.width;
    final h = g.crossSize.height;
    final bar = g.unit * 0.5;
    final top = g.crossCenter.dy - h / 2;
    final vertical = Rect.fromLTWH(g.crossCenter.dx - bar / 2, top, bar, h);
    final horizontal = Rect.fromLTWH(
      g.crossCenter.dx - w / 2,
      top + h * 0.28,
      w,
      bar,
    );
    final colors = lit ? _Rosary.goldLit : _Rosary.goldDim;
    final shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: colors,
      stops: const [0.0, 0.5, 1.0],
    ).createShader(Rect.fromCenter(center: g.crossCenter, width: w, height: h));
    final fill = Paint()..shader = shader;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, g.unit * 0.05)
      ..color = _Rosary.outline.withValues(alpha: 0.6);
    for (final rect in [vertical, horizontal]) {
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(bar * 0.3));
      canvas.drawRRect(rrect, fill);
      canvas.drawRRect(rrect, border);
    }
  }

  @override
  bool shouldRepaint(RosaryBeadsPainter old) =>
      !identical(old.geometry, geometry) ||
      old.currentBead != currentBead ||
      !identical(old.sprites, sprites);
}

/// Camada animada: o brilho pulsante da conta (ou da cruz) do passo atual.
///
/// Fica separada da camada estática para que só ela seja redesenhada a cada
/// quadro da animação.
class RosaryGlowPainter extends CustomPainter {
  RosaryGlowPainter({
    required this.geometry,
    required this.currentBead,
    required this.pulse,
  }) : super(repaint: pulse);

  final RosaryGeometry geometry;
  final int? currentBead;

  /// De 0 a 1, em ciclo.
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final t = pulse.value;
    final bead = currentBead;

    final Offset center;
    final double base;
    if (bead == null) {
      center = g.crossCenter;
      base = g.crossSize.height * 0.7;
    } else {
      center = g.beads[bead];
      base = g.radii[bead] * 2.1;
    }

    final radius = base * (1.0 + 0.55 * t);
    final alpha = 0.75 - 0.35 * t;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          _Rosary.halo.withValues(alpha: alpha),
          _Rosary.halo.withValues(alpha: alpha * 0.35),
          _Rosary.halo.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);

    if (bead != null) {
      canvas.drawCircle(
        center,
        g.radii[bead] * 1.25,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, g.unit * 0.12)
          ..color = _Rosary.halo.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(RosaryGlowPainter old) =>
      !identical(old.geometry, geometry) || old.currentBead != currentBead;
}
