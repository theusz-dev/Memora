class DeckText {
  const DeckText._();

  static const String title = 'Seus decks';
  static const String subtitle = 'Biblioteca';
  static const String newDeck = 'Novo deck';
  static const String editDeck = 'Editar deck';
  static const String deckName = 'Nome do deck';
  static const String deckNameHint = 'Ex.: Biologia molecular';
  static const String description = 'Descrição';
  static const String descriptionHint = 'Contexto, objetivo ou prova';
  static const String createManually = 'Criar manualmente';
  static const String importDecksJson = 'Importar decks por JSON';
  static const String importingDecks = 'Importando decks...';
  static const String importDecksFailed =
      'Não foi possível importar os arquivos selecionados.';
  static const String importDecksResultTitle = 'Importação concluída';
  static const String importDecksFailuresTitle = 'Arquivos não importados';
  static const String importDecksFileFailed =
      'Não foi possível criar o deck deste arquivo.';
  static const String importedDeckFallbackName = 'Deck importado';
  static const String close = 'Fechar';
  static String importedDeckDuplicateSuffix(int number) => ' ($number)';
  static String importFailureDetail(String fileName, String message) =>
      '• $fileName: $message';
  static String importDecksSummary({
    required int decks,
    required int cards,
    required int failures,
    required int ignored,
  }) {
    final parts = <String>[];
    if (decks == 0) {
      parts.add('Nenhum deck foi criado.');
    } else {
      final created = decks == 1 ? '1 deck criado' : '$decks decks criados';
      final importedCards = cards == 1
          ? '1 card importado'
          : '$cards cards importados';
      parts.add('$created, com $importedCards.');
    }
    if (ignored > 0) {
      parts.add(
        ignored == 1
            ? '1 card inválido ou repetido foi ignorado.'
            : '$ignored cards inválidos ou repetidos foram ignorados.',
      );
    }
    if (failures > 0) {
      parts.add(
        failures == 1
            ? '1 arquivo não foi importado.'
            : '$failures arquivos não foram importados.',
      );
    }
    return parts.join(' ');
  }

  static const String save = 'Salvar';
  static const String syncNow = 'Sincronizar agora';
  static const String syncSuccess = 'Sincronização concluída.';
  static const String cancel = 'Cancelar';
  static const String delete = 'Excluir';
  static const String edit = 'Editar';
  static const String study = 'Estudar';
  static const String chat = 'Chat';
  static const String agentConfig = 'Configurar agente';
  static const String addCard = 'Adicionar card';
  static const String generateCards = 'Gerar com IA';
  static const String emptyTitle = 'Nenhum deck ainda';
  static const String emptyMessage = 'Crie seu primeiro deck para começar.';
  static const String cards = 'cards';
  static const String noDescription = 'Sem descrição';
  static const String synced = 'Sincronizado';
  static const String pending = 'Pendente';
  static const String offline =
      'Offline: alterações serão sincronizadas depois.';
  static const String confirmDeleteDeckTitle = 'Excluir deck?';
  static const String confirmDeleteDeckMessage =
      'Os cards deste deck também serão removidos.';
  static const String titleRequired = 'Informe o nome do deck.';
  static const String titleTooLong = 'Use até 60 caracteres.';
  static const String descriptionTooLong = 'Use até 200 caracteres.';
  static const String loadError = 'Não foi possível carregar os decks.';
  static const String deckNotFound = 'Deck não encontrado.';
  static const String syncErrorFallback =
      'Não foi possível sincronizar. Verifique os logs.';

  static const String dashboard = 'Dashboard';
  static const String decks = 'Decks';
  static const String profile = 'Perfil';
  static const String goodMorning = 'Bom dia';
  static const String goodAfternoon = 'Boa tarde';
  static const String goodEvening = 'Boa noite';
  static const String cardsDue = 'Cards para revisar';
  static const String progress = 'Progresso';
  static const String remaining = 'Restantes';
  static const String startReview = 'Começar Revisão';
  static const String recentDecks = 'Decks Recentes';
  static const String seeAll = 'Ver todos';
  static const String createAiDeck = 'Criar Deck com IA';
  static const String aiDeckCaption =
      'Use IA para gerar flashcards de suas notas ou PDFs';
  static const String dueToday = 'para hoje';
  static const String dueTodayLabel = 'HOJE';
  static const String upToDateToday = 'Em dia hoje';
  static const String totalCards = 'cards no total';
  static const String searchDecks = 'Pesquisar decks...';
  static const String noDecksFound = 'Nenhum deck encontrado.';
  static const String searchCards = 'Pesquisar flashcards...';
  static const String studyNow = 'Estudar Agora';
  static const String chatTutor = 'Tutor IA';
  static const String importAi = 'Gerar IA';
  static const String deckSettings = 'Configurar';
  static const String yourCards = 'Seus Flashcards';
  static const String webWorkspaceTagline = 'Aprendizado com IA';
  static const String statusOnline = 'Online';
  static const String statusOffline = 'Offline';
  static const String switchToLightTheme = 'Modo claro';
  static const String switchToDarkTheme = 'Modo escuro';
  static const String webFocusLabel = 'Em foco';
  static const String openDeck = 'Abrir deck';
  static const String webSettingsSection = 'Preferências e dados';
  static String decksCount(int count) => count == 1 ? '1 deck' : '$count decks';
  static const String backToDecks = 'Decks';
  static const String deckDetails = 'Detalhes do Deck';
  static const String noCardsMatchSearch =
      'Nenhum flashcard corresponde à busca.';
}
