import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/presentation/rosary/rosary_geometry.dart';
import 'package:terco_virtual/presentation/rosary/rosary_painters.dart';
import 'package:terco_virtual/presentation/rosary/rosary_sprites.dart';

/// Desenha o terço numa imagem de verdade, sem passar pela tela.
Future<ui.Image> render(RosaryBeadsPainter painter, Size size) async {
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), size);
  return recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RosarySprites', () {
    testWidgets('carrega as quatro peças com transparência', (tester) async {
      await tester.runAsync(() async {
        final sprites = await RosarySprites.load();

        expect(sprites.crystalBead.width, 256);
        expect(sprites.goldBead.width, 256);
        expect(sprites.medal.height, greaterThan(sprites.medal.width));
        expect(sprites.cross.height, greaterThan(sprites.cross.width));

        sprites.dispose();
      });
    });

    testWidgets('falha ao carregar lança e não deixa imagens soltas', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await expectLater(
          RosarySprites.load(bundle: _EmptyBundle()),
          throwsA(isA<FlutterError>()),
        );
      });
    });
  });

  group('RosaryBeadsPainter', () {
    const size = Size(360, 360);
    final geometry = RosaryGeometry.fit(size);

    testWidgets('desenha com as imagens das peças, em todos os estados', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final sprites = await RosarySprites.load();
        for (final bead in [null, 0, 3, 4, 30, 58]) {
          final image = await render(
            RosaryBeadsPainter(
              geometry: geometry,
              currentBead: bead,
              sprites: sprites,
            ),
            size,
          );
          expect(image.width, 360);
          image.dispose();
        }
        sprites.dispose();
      });
    });

    testWidgets('sem as imagens, desenha só com gradientes', (tester) async {
      await tester.runAsync(() async {
        for (final bead in [null, 0, 30, 58]) {
          final image = await render(
            RosaryBeadsPainter(geometry: geometry, currentBead: bead),
            size,
          );
          expect(image.height, 360);
          image.dispose();
        }
      });
    });

    testWidgets('shouldRepaint reage a progresso, geometria e imagens', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final sprites = await RosarySprites.load();
        final base = RosaryBeadsPainter(geometry: geometry, currentBead: 5);

        expect(
          base.shouldRepaint(
            RosaryBeadsPainter(geometry: geometry, currentBead: 5),
          ),
          isFalse,
        );
        expect(
          base.shouldRepaint(
            RosaryBeadsPainter(geometry: geometry, currentBead: 6),
          ),
          isTrue,
        );
        expect(
          base.shouldRepaint(
            RosaryBeadsPainter(
              geometry: RosaryGeometry.fit(size),
              currentBead: 5,
            ),
          ),
          isTrue,
        );
        expect(
          base.shouldRepaint(
            RosaryBeadsPainter(
              geometry: geometry,
              currentBead: 5,
              sprites: sprites,
            ),
          ),
          isTrue,
        );
        sprites.dispose();
      });
    });
  });
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      Future.error(FlutterError('sem asset: $key'));
}
