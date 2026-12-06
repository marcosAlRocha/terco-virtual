import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/presentation/widgets/highlighted_prayer_text.dart';

void main() {
  const text =
      'Creio em Deus Pai Todo-Poderoso, Criador do céu e da terra, e em Jesus '
      'Cristo, seu Único Filho, Nosso Senhor; que foi concebido pelo poder do '
      'Espírito Santo, nasceu da Virgem Maria, padeceu sob Pôncio Pilatos, foi '
      'crucificado, morto e sepultado; desceu à mansão dos mortos, ressuscitou '
      'ao terceiro dia, subiu aos céus, está sentado à direita de Deus Pai '
      'Todo-Poderoso, donde há de vir a julgar os vivos e os mortos.';
  const height = 200.0;

  final controller = ScrollController();

  Future<void> pump(WidgetTester tester, SpeechRange? range) {
    return tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            height: height,
            width: 300,
            child: SingleChildScrollView(
              controller: controller,
              child: HighlightedPrayerText(text: text, range: range),
            ),
          ),
        ),
      ),
    );
  }

  /// Altura (a partir do topo da área visível) da linha com o trecho.
  double highlightTop(WidgetTester tester) {
    final scroll = tester.getTopLeft(find.byType(SingleChildScrollView)).dy;
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText),
    );
    final boxes = paragraph.getBoxesForSelection(
      // +1: o marcador invisível de posição ocupa um caractere antes do trecho.
      TextSelection(baseOffset: _start + 1, extentOffset: _end + 1),
    );
    return paragraph.localToGlobal(boxes.first.toRect().topLeft).dy - scroll;
  }

  int start = 0;
  int end = 0;

  Future<void> read(WidgetTester tester, String word) async {
    start = text.indexOf(word);
    end = start + word.length;
    _start = start;
    _end = end;
    await pump(tester, SpeechRange(start, end));
    await tester.pumpAndSettle();
  }

  testWidgets('palavra no começo não rola', (tester) async {
    await pump(tester, null);
    await read(tester, 'Deus');

    expect(controller.offset, 0);
  });

  testWidgets('rola antes de a palavra sair da área visível', (tester) async {
    await pump(tester, null);

    // Lê palavra a palavra e confere, a cada uma, que ela está visível e que
    // sobra espaço abaixo dela (rolou antes, não depois).
    var index = 0;
    for (final word in text.split(' ')) {
      index = text.indexOf(word, index);
      _start = index;
      _end = index + word.length;
      index = _end;
      await pump(tester, SpeechRange(_start, _end));
      await tester.pumpAndSettle();

      final top = highlightTop(tester);
      expect(top, greaterThanOrEqualTo(0), reason: word);
      expect(top, lessThanOrEqualTo(height * 0.6 + 1), reason: word);
    }
    expect(controller.offset, greaterThan(0));
  });
}

int _start = 0;
int _end = 0;
