import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Imagens das peças do terço, renderizadas no Blender com fundo transparente
/// (ver `tools/blender/render_pecas.py`).
///
/// Cada imagem tem uma margem em volta da peça; as constantes `*Bleed` dizem
/// quanto o quadro é maior que a peça, para o desenho acertar o tamanho.
class RosarySprites {
  RosarySprites({
    required this.crystalBead,
    required this.goldBead,
    required this.medal,
    required this.cross,
  });

  final ui.Image crystalBead;
  final ui.Image goldBead;
  final ui.Image medal;
  final ui.Image cross;

  /// Quadro da conta: 2,6 vezes o raio da esfera (que mede 2 de diâmetro).
  static const beadFrame = 2.6;

  /// Altura do quadro da medalha dividida pela altura da medalha desenhada.
  static const medalBleed = 3.1 / 2.92;

  /// Altura do quadro do crucifixo dividida pela altura do crucifixo.
  static const crossBleed = 3.6 / 3.26;

  static const _paths = [
    'assets/rosary/conta_cristal.webp',
    'assets/rosary/conta_ouro.webp',
    'assets/rosary/medalha.webp',
    'assets/rosary/crucifixo.webp',
  ];

  /// Carrega as quatro imagens. Falha (lança) se alguma não puder ser lida.
  static Future<RosarySprites> load({AssetBundle? bundle}) async {
    final source = bundle ?? rootBundle;
    final images = <ui.Image>[];
    try {
      for (final path in _paths) {
        images.add(await _decode(await source.load(path)));
      }
    } catch (_) {
      for (final image in images) {
        image.dispose();
      }
      rethrow;
    }
    return RosarySprites(
      crystalBead: images[0],
      goldBead: images[1],
      medal: images[2],
      cross: images[3],
    );
  }

  static Future<ui.Image> _decode(ByteData data) async {
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  void dispose() {
    crystalBead.dispose();
    goldBead.dispose();
    medal.dispose();
    cross.dispose();
  }
}
