# Memora

O Memora é um app de flashcards para criar decks, estudar offline e revisar cada card de acordo com a dificuldade. Você pode cadastrar as perguntas e respostas no navegador e estudar no celular. A IA é opcional e ajuda a gerar cards a partir de textos ou PDFs, explicar uma resposta e tirar dúvidas com o tutor do deck.

[Abrir o Memora Web](https://memora-web.matheustae.workers.dev/) · [Baixar o APK para Android](https://github.com/matheusz-nied/Memora/releases)

Mais informações e canais de distribuição estão no [site oficial](https://matheusz-nied.github.io/Memora/).

<p align="center">
  <img src="docs/screenshots/onboarding.png" alt="Onboarding" width="180" />
  <img src="docs/screenshots/decks.png" alt="Biblioteca de decks" width="180" />
  <img src="docs/screenshots/study.png" alt="Estudo" width="180" />
  <img src="docs/screenshots/generate.png" alt="Geração com IA" width="180" />
  <img src="docs/screenshots/chat.png" alt="Chat com tutor" width="180" />
</p>

## Tecnologias

| Tecnologia | Papel no projeto |
| --- | --- |
| Flutter e Dart | Interface para Android, iOS e Web, com Riverpod para estado e go_router para navegação. |
| Drift e SQLite | Armazenamento local dos decks, cards, revisões e conversas com o tutor. |
| FSRS e flutter_tts | Agendamento das revisões e leitura dos cards em voz alta. |
| DeepSeek | Geração de cards, explicações e chat com a chave de API do usuário. O texto de PDFs é extraído no aparelho. |
| Google Drive API | Transferência opcional de conteúdo entre navegador e celular, autorizada pela conta Google. |

## Como usar

Você pode começar a estudar assim que concluir a apresentação inicial. A chave de IA e a conexão com o Drive são opcionais.

1. **Crie um deck.** Abra a aba **Decks**, toque em **+** e dê um nome ao tema que vai estudar.
2. **Adicione cards.** Abra o deck e toque em **+**. Escreva a pergunta na frente e a resposta no verso. Se já tiver material em JSON, use a opção de importação no menu de criação.
3. **Estude.** Toque em **Estudar Agora**, tente responder e vire o card. Avalie sua resposta com **Não sei**, **Difícil**, **Bom** ou **Fácil**. O Memora usa essa avaliação para agendar a próxima revisão.

### Estudar com o tutor e gerar cards

Cadastre sua chave no fim da apresentação inicial ou em **Perfil → Chave da DeepSeek**. Os recursos de IA usam internet e enviam o conteúdo da solicitação diretamente à DeepSeek. [Obter uma chave da DeepSeek](https://platform.deepseek.com/)

- **Gerar IA** permite colar suas anotações ou selecionar um PDF. Revise as perguntas e respostas sugeridas antes de adicioná-las ao deck.
- **Tutor IA** abre uma conversa sobre o tema do deck. Em **Configurar**, você pode ajustar o idioma e o nível do tutor para aquele assunto.
- **Durante o estudo**, peça uma explicação para o card que gerou dúvida. Depois de salva, ela fica disponível para consulta offline. Você também pode ouvir o card em voz alta.

### Cadastrar na Web e estudar no celular

1. No celular, abra **Perfil → Google Drive**, conecte sua conta e toque em **Sincronizar agora** para disponibilizar os títulos dos seus decks na Web.
2. No navegador, clique em **Sincronizar com o Google Drive** e autorize a mesma conta. Na aba **Decks**, abra um deck existente ou crie um novo.
3. Adicione os cards e clique em **Enviar para o celular**. Ao abrir o app ou voltar a ele com internet, os novos cards aparecem no deck correspondente.

Do celular para a Web, o Drive envia os títulos e identificadores dos decks. Da Web para o celular, cada envio acrescenta os cards novos ao deck correspondente. Para alterar um card já recebido, edite-o no celular.

### Fazer backup e trocar de aparelho

O histórico de estudo fica no aparelho. Para guardá-lo ou trocar de celular, exporte um arquivo JSON em **Perfil → Backup dos seus dados** e restaure-o pelo mesmo menu no novo aparelho.

## Privacidade, suporte e licença

O Memora funciona sem conta própria ou telemetria. Para relatar um problema, abra uma issue ou escreva para matheusz.nied@gmail.com.

[Política de privacidade](https://matheusz-nied.github.io/Memora/politica-de-privacidade) · [Suporte](https://github.com/matheusz-nied/Memora/issues) · [Licença MIT do código](LICENSE)

Os mockups em `memora_view_design/` são referências visuais e ficam fora da licença do código.
