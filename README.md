# Memora

O Memora é um app de flashcards para criar decks, estudar offline e revisar cada card de acordo com a dificuldade. Você pode cadastrar as perguntas e respostas no navegador e estudar no celular, com tudo sincronizado pelo seu Google Drive. A IA é opcional e ajuda a gerar cards a partir de textos ou PDFs, explicar uma resposta e tirar dúvidas com o tutor do deck.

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
| Google Drive API | Sincronização opcional de tudo entre os aparelhos, na pasta privada do app no Drive do usuário. |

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

### Usar no celular e na Web

A versão Web fica em [memora-web.matheustae.workers.dev](https://memora-web.matheustae.workers.dev).

1. Em cada aparelho, abra **Perfil → Google Drive** e conecte a mesma conta Google.
2. Pronto: decks, cards, progresso de estudo, conversas com o tutor, a chave da IA e o tema ficam iguais em todos os aparelhos. O app sincroniza ao abrir, ao voltar a ele, quando a internet volta e logo depois de cada alteração. O botão **Sincronizar agora** força uma sincronização.

O estudo continua funcionando offline: o que você fizer sem internet é enviado quando a conexão voltar. Se o mesmo card for editado em dois aparelhos, vale a edição mais recente; as revisões dos dois se somam. Na Web, depois de recarregar a página, toque em **Reconectar Google Drive** para autorizar de novo.

Os arquivos ficam numa pasta oculta do seu Drive, que só o Memora acessa. Para apagá-los, use **Configurações → Gerenciar apps → Memora** no Google Drive pela Web.

### Fazer backup e trocar de aparelho

Com o Drive conectado, basta instalar o Memora no novo aparelho e conectar a mesma conta. Sem o Drive, exporte um arquivo JSON em **Perfil → Backup dos seus dados** e restaure-o pelo mesmo menu no novo aparelho.

## Privacidade, suporte e licença

O Memora funciona sem conta própria ou telemetria. Para relatar um problema, abra uma issue ou escreva para matheusz.nied@gmail.com.

[Política de privacidade](https://matheusz-nied.github.io/Memora/politica-de-privacidade) · [Suporte](https://github.com/matheusz-nied/Memora/issues) · [Licença MIT do código](LICENSE)

Os mockups em `memora_view_design/` são referências visuais e ficam fora da licença do código.
