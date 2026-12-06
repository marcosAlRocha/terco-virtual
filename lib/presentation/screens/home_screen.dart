import 'package:flutter/material.dart';
import 'package:terco_virtual/application/rosary_controller.dart';
import 'package:terco_virtual/domain/rosary/mystery_set.dart';
import 'package:terco_virtual/presentation/app.dart';
import 'package:terco_virtual/presentation/rosary/rosary_view.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';
import 'package:terco_virtual/presentation/widgets/highlighted_prayer_text.dart';
import 'package:terco_virtual/presentation/widgets/rosary_controls.dart';

/// Tela inicial: fundo, terço desenhado, texto da oração e controles.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final RosaryController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Terço Virtual'),
        actions: [
          IconButton(
            tooltip: 'Configurações',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              // A amostra de voz das configurações não pode ser confundida com a leitura do terço.
              controller.pauseReading();
              Navigator.of(context).pushNamed(AppRoutes.settings);
            },
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _Background(),
          SafeArea(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => _Content(controller: controller),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundo discreto (variante B), no tamanho certo para celular ou tablet.
class _Background extends StatelessWidget {
  const _Background();

  @override
  Widget build(BuildContext context) {
    final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;
    return ColoredBox(
      color: PearlPalette.ivory,
      child: Image.asset(
        tablet
            ? 'assets/images/fundo_tablet_discreto.webp'
            : 'assets/images/fundo_celular_discreto.webp',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.controller});

  final RosaryController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final landscape = constraints.maxWidth > constraints.maxHeight * 1.1;
        final tabletPortrait =
            !landscape && MediaQuery.sizeOf(context).shortestSide >= 600;
        final rosary = _RosarySection(controller: controller);
        final prayer = _ReadableWidth(
          child: _PrayerSection(controller: controller),
        );
        final controls = _ReadableWidth(
          child: RosaryControls(controller: controller, compact: landscape),
        );
        // Pouca altura: celular pequeno ou fonte grande. A oração precisa de
        // mais espaço que o desenho do terço.
        final short = constraints.maxHeight < 700;

        // O SafeArea já desce o conteúdo abaixo da barra de título. Com altura
        // sobrando há um respiro maior; com pouca altura o cabeçalho fica
        // colado na barra.
        final header = Padding(
          padding: EdgeInsets.only(top: landscape || short ? 4 : 56),
          child: Column(
            children: [
              if (controller.voiceUnavailable) const _VoiceUnavailableBanner(),
              _MysteryChip(controller: controller),
            ],
          ),
        );

        if (landscape) {
          // O chip de mistérios fica na coluna do terço, deixando a coluna da
          // direita só para a oração e os controles.
          return Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    header,
                    Expanded(child: rosary),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(child: prayer),
                    controls,
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            header,
            Expanded(
              flex: tabletPortrait ? 13 : (short ? 4 : 11),
              child: rosary,
            ),
            Expanded(flex: tabletPortrait ? 7 : (short ? 5 : 9), child: prayer),
            controls,
          ],
        );
      },
    );
  }
}

/// Limita a largura do conteúdo de leitura. Em tablet em retrato o cartão e os
/// controles ficariam esticados pela tela toda, com os botões nas bordas.
class _ReadableWidth extends StatelessWidget {
  const _ReadableWidth({required this.child});

  static const maxWidth = 560.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class _RosarySection extends StatelessWidget {
  const _RosarySection({required this.controller});

  final RosaryController controller;

  @override
  Widget build(BuildContext context) {
    final bead = controller.currentBead;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: RosaryView(
        currentBead: bead,
        semanticsLabel: bead == null
            ? 'Terço, na cruz'
            : 'Terço, conta ${bead + 1} de 59',
      ),
    );
  }
}

class _PrayerSection extends StatelessWidget {
  const _PrayerSection({required this.controller});

  final RosaryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = controller.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: PearlPalette.ivory.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: PearlPalette.pearlGray),
        ),
        child: Scrollbar(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.positionLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: PearlPalette.deepGold,
                        ),
                      ),
                    ),
                    if (controller.isSpeaking)
                      Semantics(
                        label: 'Falando',
                        child: const Icon(
                          Icons.volume_up_rounded,
                          color: PearlPalette.deepGold,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(step.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                HighlightedPrayerText(
                  text: step.text,
                  range: controller.spokenRange,
                  style: theme.textTheme.titleMedium?.copyWith(height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MysteryChip extends StatelessWidget {
  const _MysteryChip({required this.controller});

  final RosaryController controller;

  Future<void> _choose(BuildContext context) async {
    final chosen = await showModalBottomSheet<MysterySet>(
      context: context,
      builder: (context) => _MysterySheet(
        selected: controller.mysterySet,
        suggested: controller.suggestedMysterySet,
      ),
    );
    if (chosen == null || chosen == controller.mysterySet) return;
    if (!context.mounted) return;

    if (controller.progress.index > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Trocar os mistérios?'),
          content: const Text('O terço será reiniciado.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Trocar'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    controller.selectMystery(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: const Icon(Icons.auto_stories_outlined, size: 18),
      label: Text('Mistérios ${controller.mysterySet.label}'),
      tooltip: 'Trocar os mistérios',
      onPressed: () => _choose(context),
    );
  }
}

class _MysterySheet extends StatelessWidget {
  const _MysterySheet({required this.selected, required this.suggested});

  final MysterySet selected;
  final MysterySet suggested;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final set in MysterySet.values)
            ListTile(
              leading: Icon(
                set == selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text('Mistérios ${set.label}'),
              subtitle: set == suggested ? const Text('Mistério do dia') : null,
              onTap: () => Navigator.of(context).pop(set),
            ),
        ],
      ),
    );
  }
}

class _VoiceUnavailableBanner extends StatelessWidget {
  const _VoiceUnavailableBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: PearlPalette.pearlGray,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            Icon(Icons.voice_over_off_outlined, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Voz indisponível neste aparelho. O terço segue só com texto.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
