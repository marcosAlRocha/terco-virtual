# Terço Virtual

App móvel simples, offline, para ajudar a rezar o terço. Escopo atual: somente Android.

As decisões do projeto estão em [`docs/DECISOES.md`](docs/DECISOES.md).

Para instalar o app no celular, veja [`docs/INSTALACAO.md`](docs/INSTALACAO.md) e a [última versão](https://github.com/marcosAlRocha/terco-virtual/releases/latest).

## Como rodar

Requisitos: Flutter estável e Android SDK (`flutter doctor`).

```bash
flutter pub get
flutter run            # em emulador ou aparelho Android
flutter analyze        # lint (flutter_lints)
flutter test           # todos os testes
flutter test test/data/console_logger_test.dart   # um único arquivo
```

## Estrutura

- `lib/domain`: núcleo em Dart puro (sem Flutter nem plugins); verificado por `test/domain/domain_purity_test.dart`.
- `lib/data`: implementações que tocam o SO ou plugins.
- `lib/presentation`: telas, tema e navegação.
- `lib/bootstrap.dart`: inicialização com tratamento global de erros registrados no `Logger`.
