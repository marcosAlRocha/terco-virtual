# Play Store: ficha, formulários e publicação

Material pronto para colar na Play Console. Arquivos gráficos em `store/play/` (gerados por `tools/play/gerar_graficos.py` e `tools/play/preparar_capturas.py`).

## Ficha principal (pt-BR)

- **Nome do app** (até 30): `Terço Virtual`
- **Descrição curta** (até 80, 66 usados): `Reze o terço com leitura em voz alta, sem internet e sem anúncios.`
- **Descrição completa** (até 4000):

```
O Terço Virtual ajuda você a rezar o terço, passo a passo, em qualquer lugar, sem precisar de internet.

COMO FUNCIONA
• O app abre nos mistérios do dia: Gozosos (segunda e sábado), Luminosos (quinta), Dolorosos (terça e sexta) e Gloriosos (quarta e domingo). Você também pode escolher outro mistério.
• O terço aparece desenhado na tela, e a conta atual brilha enquanto você reza.
• Cada passo mostra a oração completa: Sinal da Cruz, Creio, Pai Nosso, Ave Maria, Glória, Ó meu Jesus, Salve Rainha e a oração final.

LEITURA EM VOZ ALTA
• O app pode ler as orações para você, com a voz do seu aparelho.
• Modo automático: ao terminar cada oração, o app espera uma pausa e avança sozinho até o fim do terço.
• Modo manual: você avança no seu ritmo.
• Você escolhe a voz, a velocidade da fala e o tamanho da pausa entre as orações.

SIMPLES E PRIVADO
• Funciona 100% offline.
• Sem cadastro, sem anúncios e sem coleta de dados.
• Visual claro, em tons de pérola e ouro, pensado para a oração.

Um projeto simples, feito com carinho, para acompanhar a sua oração.
```

- **Categoria:** Estilo de vida (alternativa: Livros e referências)
- **Tipo:** Aplicativo · **Gratuito**
- **E-mail de contato** (aparece publicamente na loja): `marcosar@gmail.com` (usar um endereço dedicado, se preferir)
- **Política de privacidade:** `https://marcosalrocha.github.io/terco-virtual/privacidade/` (precisa do GitHub Pages ativo, ver abaixo)

## Gráficos

| Item | Arquivo | Regra da Play |
|---|---|---|
| Ícone | `store/play/icone_512.png` | 512×512 PNG, até 1 MB |
| Imagem de destaque | `store/play/grafico_destaque.png` | 1024×500, sem transparência |
| Capturas de celular (mín. 2) | `store/play/capturas/1_inicio.png`, `2_passo.png`, `3_misterios.png` | lado maior até 2× o menor |

As capturas saem do emulador em release (borda de depuração removida). O emulador não tem voz em português; por isso não há captura da tela de voz.

## Respostas dos formulários (Conteúdo do app)

- **Política de privacidade:** o endereço acima.
- **Anúncios:** o app **não** contém anúncios.
- **Acesso ao app:** todas as funções estão disponíveis sem login.
- **Classificação de conteúdo:** questionário IARC com categoria "Referência, notícias ou educação" (ou "Utilitário"); responder **não** a violência, sexo, linguagem, drogas, jogos de azar e interação entre usuários. Resultado esperado: Livre.
- **Público-alvo:** 13 anos ou mais (não marcar menores de 13, para não cair na política de Famílias).
- **Aplicativo de notícias / COVID-19 / governo / financeiro / saúde:** não.
- **Segurança dos dados:**
  - Coleta ou compartilha dados do usuário? **Não.**
  - O resumo da loja deve mostrar "Nenhum dado coletado" e "Nenhum dado compartilhado".
  - Preferências ficam só no aparelho e não saem dele.
- **Permissões sensíveis:** nenhuma (o release não declara nem a de internet).
- **ID de publicidade:** o app não usa.

## Primeira publicação (teste interno)

1. Criar a conta (tipo "Você", taxa única) e concluir a verificação de identidade.
2. Criar o app: nome, idioma pt-BR, app, gratuito, aceitar as declarações.
3. Ativar o **Play App Signing** quando solicitado e enviar o `.aab` assinado com a chave de upload (gerado por `flutter build appbundle --release`, também anexado à GitHub Release a partir da v1.0.3).
4. **Teste > Teste interno:** criar a lista de testadores (os e-mails Google dos 4), salvar, criar a versão com o `.aab` e publicar. A Play gera um link de convite para os testadores.
5. Preencher os formulários da seção "Conteúdo do app" e a ficha principal acima.
6. O `versionCode` (número depois do `+` no `pubspec.yaml`) precisa subir a cada envio.

**Atenção:** com o Play App Signing, quem instalou o APK do GitHub (assinado com a chave de upload) precisa **desinstalar** antes de instalar pela Play, porque a assinatura final é a do Google.

## GitHub Pages (política de privacidade)

Settings > Pages > Source: **Deploy from a branch**, branch `main`, pasta `/docs`. O arquivo `docs/.nojekyll` evita que o GitHub processe os `.md` com Jekyll. A página fica em `https://marcosalrocha.github.io/terco-virtual/privacidade/`.
