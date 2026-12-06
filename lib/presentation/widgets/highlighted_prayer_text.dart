import 'package:flutter/material.dart';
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
  final _anchor = GlobalKey();

  @override
  void didUpdateWidget(HighlightedPrayerText old) {
    super.didUpdateWidget(old);
    if (widget.range != null && widget.range != old.range) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _keepVisible());
    }
  }

  void _keepVisible() {
    final anchorContext = _anchor.currentContext;
    if (!mounted || anchorContext == null) return;
    Scrollable.ensureVisible(
      anchorContext,
      alignment: 0.35,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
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
