import 'dart:math' as math;
import 'dart:ui';

/// Geometria do terço desenhado: onde fica cada uma das 59 contas, a medalha e
/// a cruz, para um dado tamanho de área. É pura (sem canvas), então é testável.
///
/// Forma clássica: um laço oval com as 55 contas das 5 dezenas, a medalha na
/// base do laço e, pendurados abaixo dela, o Pai-Nosso, as 3 Ave-Marias e a
/// cruz. Os índices seguem `RosaryStep.beadIndex` (0 a 58): 0 a 3 são a cauda
/// (0 é o Pai-Nosso junto da cruz) e 4 a 58 percorrem o laço no sentido
/// horário a partir da medalha.
class RosaryGeometry {
  RosaryGeometry._({
    required this.size,
    required this.unit,
    required this.loopCenter,
    required this.loopRadiusX,
    required this.loopRadiusY,
    required this.medalCenter,
    required this.medalSize,
    required this.crossCenter,
    required this.crossSize,
    required List<Offset> beads,
    required List<double> radii,
  }) : beads = List.unmodifiable(beads),
       radii = List.unmodifiable(radii);

  static const beadCount = 59;
  static const tailBeadCount = 4;
  static const loopBeadCount = 55;

  // Perímetro do laço em "unidades" de espaçamento: 55 contas + 2 de folga da medalha.
  static const _perimeterUnits = 57.0;
  static const _loopStartUnits = 1.5;
  // Altura além do laço: margem do topo (0,7) + cauda até a base da cruz (8,3).
  static const _extraHeightUnits = 9.0;
  static const _extraWidthUnits = 1.4;

  final Size size;

  /// Espaçamento entre contas vizinhas, em pixels. Todo o resto é proporcional.
  final double unit;

  final Offset loopCenter;
  final double loopRadiusX;
  final double loopRadiusY;
  final Offset medalCenter;
  final Size medalSize;
  final Offset crossCenter;
  final Size crossSize;

  /// Centro de cada conta, indexado de 0 a 58.
  final List<Offset> beads;

  /// Raio de cada conta (as contas do Pai-Nosso são maiores).
  final List<double> radii;

  Rect get loopRect => Rect.fromCenter(
    center: loopCenter,
    width: loopRadiusX * 2,
    height: loopRadiusY * 2,
  );

  /// Ajusta o terço à maior escala possível dentro de [size].
  factory RosaryGeometry.fit(Size size, {double margin = 8}) {
    final width = math.max(size.width - 2 * margin, 1.0);
    final height = math.max(size.height - 2 * margin, 1.0);

    // Testa vários achatamentos do laço e fica com o que dá o maior espaçamento.
    var unit = 0.0;
    var rho = 1.0;
    for (var i = 0; i <= 14; i++) {
      final candidate = 0.7 + i * 0.05;
      final k = _perimeterUnits / _ellipsePerimeter(1, candidate);
      final fitWidth = width / (2 * k + _extraWidthUnits);
      final fitHeight = height / (2 * candidate * k + _extraHeightUnits);
      final best = math.min(fitWidth, fitHeight);
      if (best > unit) {
        unit = best;
        rho = candidate;
      }
    }

    final k = _perimeterUnits / _ellipsePerimeter(1, rho);
    final rx = k * unit;
    final ry = rho * rx;
    final used = 2 * ry + _extraHeightUnits * unit;
    final top = margin + (height - used) / 2;
    final center = Offset(size.width / 2, top + 0.7 * unit + ry);
    final medal = Offset(center.dx, center.dy + ry);

    final beads = List<Offset>.filled(beadCount, Offset.zero);
    final radii = List<double>.filled(beadCount, 0.42 * unit);

    // Cauda, de baixo (junto da cruz) para cima (junto da medalha).
    for (var i = 0; i < tailBeadCount; i++) {
      beads[i] = Offset(medal.dx, medal.dy + (4.7 - i) * unit);
    }
    radii[0] = 0.62 * unit;

    // Laço: espaçamento igual ao longo do arco, no sentido horário.
    final path = _ArcLengthTable(rx, ry, center);
    for (var j = 0; j < loopBeadCount; j++) {
      beads[tailBeadCount + j] = path.pointAt((_loopStartUnits + j) * unit);
      if (j % 11 == 0) radii[tailBeadCount + j] = 0.62 * unit;
    }

    return RosaryGeometry._(
      size: size,
      unit: unit,
      loopCenter: center,
      loopRadiusX: rx,
      loopRadiusY: ry,
      medalCenter: medal,
      medalSize: Size(1.5 * unit, 2.0 * unit),
      crossCenter: Offset(medal.dx, medal.dy + 6.6 * unit),
      crossSize: Size(2.0 * unit, 3.2 * unit),
      beads: beads,
      radii: radii,
    );
  }

  /// Perímetro de uma elipse (aproximação de Ramanujan).
  static double _ellipsePerimeter(double a, double b) {
    return math.pi * (3 * (a + b) - math.sqrt((3 * a + b) * (a + 3 * b)));
  }
}

/// Tabela de comprimento de arco de uma elipse, para posicionar pontos a
/// distâncias iguais a partir da base (sentido horário na tela).
class _ArcLengthTable {
  _ArcLengthTable(double rx, double ry, Offset center) {
    for (var k = 0; k <= _samples; k++) {
      final t = math.pi / 2 + 2 * math.pi * k / _samples;
      final p = Offset(
        center.dx + rx * math.cos(t),
        center.dy + ry * math.sin(t),
      );
      _points.add(p);
      _lengths.add(
        k == 0 ? 0.0 : _lengths.last + (p - _points[k - 1]).distance,
      );
    }
  }

  static const _samples = 2048;
  final _points = <Offset>[];
  final _lengths = <double>[];

  Offset pointAt(double distance) {
    var low = 0;
    var high = _lengths.length - 1;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_lengths[mid] < distance) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low == 0) return _points.first;
    final span = _lengths[low] - _lengths[low - 1];
    final fraction = span == 0 ? 0.0 : (distance - _lengths[low - 1]) / span;
    return Offset.lerp(_points[low - 1], _points[low], fraction)!;
  }
}
