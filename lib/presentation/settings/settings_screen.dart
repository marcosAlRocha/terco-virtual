import 'package:flutter/material.dart';
import 'package:terco_virtual/application/settings_controller.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/domain/settings/app_settings.dart';
import 'package:terco_virtual/domain/settings/playback_mode.dart';
import 'package:terco_virtual/domain/settings/voice_choice.dart';
import 'package:terco_virtual/presentation/settings/about_dialog.dart';
import 'package:terco_virtual/presentation/settings/voice_labels.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Voz, velocidade e modo de reprodução. Tudo é aplicado na hora e salvo.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.appInfo,
  });

  final SettingsController controller;
  final AppInfoProvider appInfo;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _showAllLanguages = false;

  SettingsController get controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      // O Android desenha o app por baixo da barra de navegação: sem a área
      // segura, o último botão ficaria escondido atrás dela.
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (controller.voiceUnavailable) _UnavailableBanner(controller),
                _Section(title: 'Voz', children: _voiceTiles(context)),
                _Section(
                  title: 'Velocidade da fala',
                  children: [_speedControls(context)],
                ),
                _Section(
                  title: 'Reprodução',
                  children: [_playbackControls(context)],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await controller.resetToDefaults();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Configurações restauradas'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Restaurar padrões'),
                ),
                _Section(
                  title: 'Aplicativo',
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: const Text('Sobre'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showAboutTercoDialog(
                        context,
                        provider: widget.appInfo,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- voz

  List<Widget> _voiceTiles(BuildContext context) {
    final unavailable = controller.voiceUnavailable;
    final choice = controller.settings.voiceChoice;
    final auto = controller.automaticVoice;
    final autoText = auto == null
        ? 'Nenhuma voz em português: usa a padrão do aparelho'
        : 'Usa: ${shortVoiceLabel(auto, controller.orderedVoices)}';

    final shown = _showAllLanguages
        ? controller.orderedVoices
        : controller.portugueseVoices;
    final options = describeVoices(shown);

    return [
      _ChoiceTile(
        title: 'Automática (recomendada)',
        subtitle: autoText,
        selected: choice is AutomaticVoice,
        onTap: unavailable
            ? null
            : () => controller.selectVoice(const AutomaticVoice()),
      ),
      _ChoiceTile(
        title: 'Padrão do aparelho',
        subtitle: 'A voz definida no sistema',
        selected: choice is DeviceDefaultVoice,
        onTap: unavailable
            ? null
            : () => controller.selectVoice(const DeviceDefaultVoice()),
      ),
      const Divider(height: 1),
      if (options.isEmpty && !unavailable)
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Nenhuma voz em português encontrada neste aparelho.'),
        ),
      for (final option in options)
        _ChoiceTile(
          title: option.title,
          subtitle: option.subtitle,
          highlight: option.voice.isBrazilianPortuguese,
          selected: choice is SpecificVoice && choice.voice == option.voice,
          onTap: unavailable
              ? null
              : () => controller.selectVoice(SpecificVoice(option.voice)),
        ),
      SwitchListTile(
        title: const Text('Mostrar vozes de todos os idiomas'),
        value: _showAllLanguages,
        onChanged: unavailable
            ? null
            : (value) => setState(() => _showAllLanguages = value),
      ),
    ];
  }

  // ----------------------------------------------------------- velocidade

  Widget _speedControls(BuildContext context) {
    final rate = controller.settings.rate;
    final unavailable = controller.voiceUnavailable;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_rateName(rate)} · ${_decimal(rate, 2)}',
            style: theme.textTheme.titleMedium,
          ),
          Slider(
            value: rate,
            min: AppSettings.minRate,
            max: AppSettings.maxRate,
            divisions: 12,
            label: _decimal(rate, 2),
            semanticFormatterCallback: (value) =>
                '${_rateName(value)}, ${_decimal(value, 2)}',
            onChanged: unavailable
                ? null
                : (value) => controller.setRate(value, commit: false),
            onChangeEnd: unavailable
                ? null
                : (value) async {
                    await controller.setRate(value);
                    await controller.playSample();
                  },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Lenta', style: theme.textTheme.bodySmall),
              Text('Rápida', style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: unavailable ? null : controller.playSample,
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Ouvir amostra'),
          ),
        ],
      ),
    );
  }

  String _rateName(double rate) {
    if (rate < 0.4) return 'Lenta';
    if (rate > 0.6) return 'Rápida';
    return 'Normal';
  }

  // ------------------------------------------------------------ reprodução

  Widget _playbackControls(BuildContext context) {
    final settings = controller.settings;
    final unavailable = controller.voiceUnavailable;
    final theme = Theme.of(context);
    final seconds = settings.pauseBetweenPrayers.inMilliseconds / 1000;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<PlaybackMode>(
            segments: [
              const ButtonSegment(
                value: PlaybackMode.manual,
                label: Text('Manual'),
                icon: Icon(Icons.touch_app_outlined),
              ),
              ButtonSegment(
                value: PlaybackMode.automatic,
                label: const Text('Automática'),
                icon: const Icon(Icons.play_circle_outline),
                enabled: !unavailable,
              ),
            ],
            selected: {settings.mode},
            onSelectionChanged: (selection) =>
                controller.setMode(selection.first),
          ),
          const SizedBox(height: 8),
          Text(
            settings.isAutomatic
                ? 'Ao terminar de falar cada oração, o app avança sozinho até o fim do terço.'
                : 'Você avança os passos; com a leitura ligada, cada passo novo é falado.',
            style: theme.textTheme.bodyMedium,
          ),
          if (unavailable) ...[
            const SizedBox(height: 4),
            Text(
              'A reprodução automática precisa da voz.',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (settings.isAutomatic) ...[
            const SizedBox(height: 16),
            Text(
              'Pausa entre orações: ${_decimal(seconds, 1)} s',
              style: theme.textTheme.titleMedium,
            ),
            Slider(
              value: seconds.clamp(0.0, 3.0).toDouble(),
              min: 0,
              max: 3,
              divisions: 15,
              label: '${_decimal(seconds, 1)} s',
              semanticFormatterCallback: (value) =>
                  '${_decimal(value, 1)} segundos',
              onChanged: (value) => controller.setPause(
                Duration(milliseconds: (value * 1000).round()),
                commit: false,
              ),
              onChangeEnd: (value) => controller.setPause(
                Duration(milliseconds: (value * 1000).round()),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _decimal(double value, int digits) =>
      value.toStringAsFixed(digits).replaceAll('.', ',');
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: PearlPalette.deepGold,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Material(
            color: PearlPalette.ivory,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: PearlPalette.pearlGray),
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.highlight = false,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? PearlPalette.deepGold : null,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: highlight
          ? const Icon(
              Icons.star_rounded,
              color: PearlPalette.softGold,
              semanticLabel: 'Português do Brasil',
            )
          : null,
      selected: selected,
      onTap: onTap,
    );
  }
}

class _UnavailableBanner extends StatelessWidget {
  const _UnavailableBanner(this.controller);

  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: PearlPalette.pearlGray,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.voice_over_off_outlined),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Voz indisponível neste aparelho. As opções de voz e a '
                'reprodução automática ficam desligadas.',
              ),
            ),
            TextButton(
              onPressed: controller.retryVoice,
              child: const Text('Tentar de novo'),
            ),
          ],
        ),
      ),
    );
  }
}
