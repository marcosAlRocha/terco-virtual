# Instalar o Terço Virtual (Android)

O app é gratuito, funciona **sem internet** e não coleta nenhum dado. Por enquanto ele não está na Play Store: a instalação é feita a partir de um arquivo `.apk`.

## Para quem vai testar

1. No celular, abra a página das versões: https://github.com/marcosAlRocha/terco-virtual/releases/latest
2. Toque em `terco-virtual-<versão>.apk` para baixar.
3. Abra o arquivo baixado. Se o Android avisar que o navegador (ou o app de arquivos) não pode instalar apps desconhecidos, toque em **Configurações** e ative **Permitir desta fonte**. Volte e toque em **Instalar**.
4. Se o Play Protect perguntar sobre o app, escolha **Instalar mesmo assim**: o aviso aparece porque o app não vem da Play Store.
5. Abra o **Terço Virtual**.

**Atualizar:** baixe e instale a versão nova por cima. A configuração é mantida.

**Voz:** o app usa a voz do próprio aparelho, sem internet. Se não houver voz em português, instale uma em Configurações do Android > Idioma > Síntese de voz.

Depois de instalar, desative "Permitir desta fonte" para o navegador, se quiser.

### Aviso de verificação (Brasil)

Desde 30/09/2026 o Google exige que apps instalados fora da loja estejam registrados por um desenvolvedor verificado. O Terço Virtual será registrado para até 20 aparelhos. Se a instalação for bloqueada, avise o Marcos: o aparelho precisa ser incluído no registro.

### Conferir o arquivo (opcional)

Cada versão traz um arquivo `.sha256`. No Windows (PowerShell): `Get-FileHash terco-virtual-<versão>.apk`. O valor deve ser igual ao do arquivo `.sha256`.

## Para o mantenedor: publicar uma versão

1. Ajuste `version:` no `pubspec.yaml` (por exemplo `1.1.0+2`; o número depois do `+` sobe a cada versão) e integre na `main`.
2. Gere o APK com a chave de upload (`android/key.properties` presente): `flutter build apk --release`. O arquivo sai como `build/app/outputs/flutter-apk/terco-virtual-<versão>.apk`.
3. Gere o hash: `Get-FileHash <apk> -Algorithm SHA256`, gravado em `terco-virtual-<versão>.apk.sha256` no formato `<hash>  <nome do arquivo>`.
4. Crie a release: `gh release create v<versão> <apk> <apk>.sha256 --title "Terço Virtual <versão>" --notes "<o que mudou>"`.

Nunca troque a chave de upload entre versões: o Android recusa atualizar um app assinado com outra chave.
