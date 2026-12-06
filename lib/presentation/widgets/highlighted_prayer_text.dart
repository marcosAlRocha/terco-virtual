import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:terco_virtual/domain/speech/speech_range.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Texto da oração com o trecho que está sendo lido em destaque.
///
/// Sem [range], mostra o texto puro. Com ele, pinta o fundo do trecho e, se o
/// texto estiver dentro de uma área rolável, rola o suficiente para o trecho
/// continuar visível (orações longas, como o Creio e a Salve Rainha).
class HighlightedPrayerText extends StatefulWidget {
  const HighlightedPrayerText({
    super.key,
    required this.text,
    required this.range,
    this.style,
  });

  final String text;
  final SpeechRange? range;
  final TextStyle? style;

  @override
  State<HighlightedPrayerText> createState() => _HighlightedPrayerTextState();
}

class _HighlightedPrayerTextState extends State<HighlightedPrayerText> {
  // Onde, na área visível, a linha lida deve ficar depois de rolar (0 = topo).
  static const _scrollTarget = 0.3;
  // Passando desta fração da altura visível, rola antes de a palavra sumir.
  static const _scrollTrigger = 0.6;

  final _anchor = GlobalKey();

  @override
  void didUpdateWidget(HighlightedPrayerText old) {
    super.didUpdateWidget(old);
    if (widget.range != null && widget.range != old.range) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _keepVisible());
    }
  }

  /// Rola **antes** de a palavra sair de vista: quando a linha lida passa de
  /// [_scrollTrigger] da altura visível (ou fica acima do topo), leva-a para
  /// [_scrollTarget]. Assim o leitor sempre vê a palavra e as linhas seguintes.
  void _keepVisible() {
    final anchorContext = _anchor.currentContext;
    if (!mounted || anchorContext == null) return;
    final box = anchorContext.findRenderObject();
    final scrollable = Scrollable.maybeOf(anchorContext);
    if (box is! RenderBox || !box.attached || scrollable == null) return;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;

    final position = scrollable.position;
    final extent = position.viewportDimension;
    // Posição da palavra em relação ao topo da área visível.
    final y = viewport.getOffsetToReveal(box, 0).offset - position.pixels;
    if (y >= 0 && y <= extent * _scrollTrigger) return;

    final target = viewport
        .getOffsetToReveal(box, _scrollTarget)
        .offset
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) return;
    position.animateTo(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final range = widget.range?.clampedTo(widget.text.length);
    if (range == null) return Text(widget.text, style: widget.style);

    final highlight = TextStyle(
      backgroundColor: PearlPalette.softGold.withValues(alpha: 0.35),
      color: PearlPalette.ink,
    );
    return Text.rich(
      TextSpan(
        style: widget.style,
        children: [
          TextSpan(text: widget.text.substring(0, range.start)),
          // Marca de posição sem tamanho, só para saber onde rolar.
          WidgetSpan(child: SizedBox.shrink(key: _anchor)),
          TextSpan(
            text: widget.text.substring(range.start, range.end),
            style: highlight,
          ),
          TextSpan(text: widget.text.substring(range.end)),
        ],
      ),
    );
  }
}
