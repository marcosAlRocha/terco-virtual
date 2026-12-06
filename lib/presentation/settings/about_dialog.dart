import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:terco_virtual/domain/about/app_info.dart';
import 'package:terco_virtual/presentation/theme/app_theme.dart';

/// Abre o modal "Sobre": nome, versão e contato por e-mail.
Future<void> showAboutTercoDialog(
  BuildContext context, {
  required AppInfoProvider provider,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _AboutDialog(provider: provider),
  );
}

class _AboutDialog extends StatefulWidget {
  const _AboutDialog({required this.provider});

  final AppInfoProvider provider;

  @override
  State<_AboutDialog> createState() => _AboutDialogState();
}

class _AboutDialogState extends State<_AboutDialog> {
  late final Future<AppInfo> _info = widget.provider.load();
  bool _copied = false;

  Future<void> _copy(String email) async {
    await Clipboard.setData(ClipboardData(text: email));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      backgroundColor: PearlPalette.ivory,
      title: const Text('Sobre'),
      content: FutureBuilder<AppInfo>(
        future: _info,
        builder: (context, snapshot) {
          final info = snapshot.data;
          if (info == null) {
            return const SizedBox(
              height: 64,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Terço Virtual', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text('Versão ${info.displayVersion}'),
              const SizedBox(height: 16),
              Text(
                'Contato',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: PearlPalette.deepGold,
                ),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () => _copy(info.contactEmail),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          info.contactEmail,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        size: 20,
                        semanticLabel: _copied
                            ? 'Endereço copiado'
                            : 'Copiar endereço',
                      ),
                    ],
                  ),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  _copied ? 'Endereço copiado' : 'Toque para copiar o endereço',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}
