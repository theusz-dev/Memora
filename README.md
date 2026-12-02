# Memora

**Flashcards com repetição espaçada e um tutor de IA configurável por deck.**

Crie decks, gere cards a partir de texto ou PDF, estude com auto-avaliação, peça insights por card e converse com um agente tutor — tudo no mesmo app. Android, iOS e web.

---

## Baixar

**Site oficial:** [matheusz-nied.github.io/Memora](https://matheusz-nied.github.io/Memora/)

Lá você encontra os links de download, a política de privacidade e suporte.

| Plataforma | Onde baixar |
|---|---|
| **Android** | [GitHub Releases](https://github.com/matheusz-nied/Memora/releases) (APK) · Google Play *(em breve)* |
| **iOS** | App Store *(em breve)* |
| **Web** | Em breve no site |

> O histórico de estudo fica no aparelho. O Google Drive é opcional. Ele leva os decks e cards enviados pela Web ao celular e disponibiliza à Web uma lista com títulos dos decks do celular. Os pedidos de IA vão direto à DeepSeek com a sua chave. O Memora funciona sem conta própria, servidor próprio ou telemetria.

---

## O que o app faz

- **Decks e cards** — organize o que quer aprender em baralhos com título, descrição e agente tutor próprio.
- **Geração com IA** — cole um texto ou envie um PDF e receba flashcards prontos para revisar antes de salvar.
- **Estudo offline** — repetição espaçada simplificada (Não sei / Difícil / Bom / Fácil), TTS no idioma do deck e sessão completa sem internet.
- **Insights por card** — explicação aprofundada gerada uma vez e guardada para sempre.
- **Chat com o tutor** — pratique inglês, biologia, programação ou qualquer tema com um agente configurável por deck.
- **Backup** — exporte e importe um `.json` para recuperar decks, cards e revisões se trocar de aparelho.

Para usar geração, chat e insights, cadastre sua chave da [DeepSeek](https://platform.deepseek.com/) no fim do onboarding. Sem ela o app funciona normalmente para criar decks, estudar e fazer backup — só as funções de IA ficam indisponíveis.

---

## Telas

<p align="center">
  <img src="docs/screenshots/onboarding.png" alt="Onboarding" width="180" />
  <img src="docs/screenshots/decks.png" alt="Biblioteca de decks" width="180" />
  <img src="docs/screenshots/study.png" alt="Estudo" width="180" />
  <img src="docs/screenshots/generate.png" alt="Geração com IA" width="180" />
  <img src="docs/screenshots/chat.png" alt="Chat com tutor" width="180" />
</p>

---

## Como foi construído

Resumo técnico para quem quiser entender o projeto antes de abrir o código.

**Flutter** em três plataformas (Android, iOS, web), com **Riverpod** para estado, **go_router** para navegação e **Drift** como banco local offline-first — toda escrita vai primeiro para o aparelho.

A IA roda via **DeepSeek** com a chave do próprio usuário; nada passa por servidor nosso. PDFs são lidos no dispositivo; o chat e os insights também saem direto do app para a API.

**Persistência local.** Drift é a fonte da verdade. O Google Drive leva o conteúdo cadastrado na Web para o celular e disponibiliza o catálogo local de decks na Web. O backup JSON guarda o histórico de estudo.

Design system próprio (`AppColors`, `AppTypography`, `AppDimensions`), textos centralizados por feature, CI com testes e análise estática. Código aberto sob licença MIT.

Detalhes de arquitetura, schema do banco e regras de contribuição: [`AGENTS.md`](AGENTS.md).

---

## Enviar decks da Web para o celular

No celular, abra **Perfil → Google Drive** e conecte sua conta Google. O celular disponibiliza à Web os títulos e IDs dos decks. Na Web, abra **Sincronizar com o Google Drive**, autorize a mesma conta e abra o deck pela aba **Decks**. Você também pode criar um deck novo na Web.

Cadastre os cards e escolha **Enviar para o celular**. O celular busca novos decks e cards ao abrir o Memora, voltar ao app ou recuperar a conexão. O perfil oferece **Sincronizar agora** para atualizar a lista e buscar novos cards imediatamente.

O envio acrescenta decks e cards pelos IDs originais. Revisões e exclusões locais são preservadas. Edite no aparelho os decks e cards que já tiver recebido. Exporte um backup JSON do celular para guardar o progresso de estudo.

### Configurar o Google Drive para desenvolvimento

A integração foi verificada com Flutter 3.44.9.

1. Em um projeto Google Cloud, habilite a Drive API, configure a tela de consentimento e solicite o escopo `https://www.googleapis.com/auth/drive.appdata`. Em modo de teste, cadastre os e-mails que vão autorizar o acesso.
2. Crie clientes OAuth Web, Android e iOS no mesmo projeto. No cliente Web, informe a origem HTTPS da publicação e a origem local usada nos testes, por exemplo `http://localhost:7357`. No Android, cadastre `app.theusz.dev.memora` com o SHA-1 do certificado usado no build. Cadastre o certificado de assinatura da Play para os builds distribuídos pela loja.
3. No iOS, crie `ios/Flutter/GoogleDrive.xcconfig` com `MEMORA_GOOGLE_IOS_URL_SCHEME = com.googleusercontent.apps.123-abc`, substituindo o exemplo pelo identificador invertido do cliente iOS. Compile com `--dart-define=MEMORA_GOOGLE_IOS_CLIENT_ID=<cliente-iOS>`. Para Android e Web, compile com `--dart-define=MEMORA_GOOGLE_WEB_CLIENT_ID=<cliente-Web>`. Use os IDs públicos dos clientes OAuth.

Teste a Web em uma porta fixa, cadastrada na origem autorizada:

```bash
flutter run -d chrome --web-hostname=localhost --web-port=7357 --dart-define=MEMORA_GOOGLE_WEB_CLIENT_ID=SEU_ID_WEB
```

### Publicar o Flutter Web

Gere a pasta estática `build/web`:

```bash
flutter build web --release --dart-define=MEMORA_GOOGLE_WEB_CLIENT_ID=SEU_ID_WEB
```

Publique a pasta na raiz de um site estático. No Cloudflare Workers Static Assets, use o envio de arquivos estáticos e cadastre a origem HTTPS final no cliente OAuth Web. Se usar GitHub Pages em um subdiretório, acrescente o argumento `--base-href=/NOME_DO_REPO/` ao build.

- [Cloudflare Workers Static Assets](https://developers.cloudflare.com/workers/static-assets/get-started/)
- [Flutter Web em subdiretório](https://docs.flutter.dev/ui/navigation/url-strategies#hosting-a-flutter-app-at-a-non-root-location)
- [Configuração OAuth por plataforma](https://developers.google.com/identity/siwg/best-practices)

## Privacidade e suporte

- [Política de Privacidade](https://matheusz-nied.github.io/Memora/politica-de-privacidade)
- Dúvidas, erros e sugestões: [issues no GitHub](https://github.com/matheusz-nied/Memora/issues) ou matheusz.nied@gmail.com

---

## Licença

O código do Memora está sob a licença [MIT](LICENSE).

Todas as dependências de runtime são livres (MIT, BSD ou Apache-2.0), sem registro nem licença de uso. A extração de texto de PDF é feita por um extrator próprio, em `lib/core/backend/local/pdf/` — Dart puro, sem binário nativo e igual nas três plataformas.

Os mockups em `memora_view_design/` são referência visual gerada no Stitch e não fazem parte do software licenciado acima.
