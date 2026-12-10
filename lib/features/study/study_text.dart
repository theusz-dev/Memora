class StudyText {
  const StudyText._();

  static const String title = 'Estudo';
  static const String loadingError = 'Não foi possível carregar o estudo.';
  static const String emptyTitle = 'Nenhum card para estudar';
  static const String emptyMessage =
      'Adicione cards neste deck para iniciar uma sessão.';
  static const String allCaughtUpTitle = 'Tudo em dia!';
  static const String allCaughtUpMessage =
      'Nenhum card vence hoje neste deck. Volte amanhã ou use o estudo livre '
      'para revisar tudo.';
  static const String freeStudy = 'Estudo livre';
  static const String freeStudyBanner =
      'Estudo livre: revisando todos os cards, inclusive os que ainda não '
      'venceram. Esta prática não altera os vencimentos.';
  static const String retryBanner =
      'Reforço da sessão: você errou este card há pouco. Esta repetição '
      'não altera o próximo vencimento.';
  static const String backToDeck = 'Voltar ao deck';
  static const String offline =
      'Offline: seu progresso será salvo localmente e sincronizado depois.';
  static const String revealAnswer = 'Ver resposta';
  static const String tapToReveal = 'Toque para revelar';
  static const String nextReview = 'Próxima revisão';
  static const String progress = 'Progresso';
  static String sessionLabel(String deckTitle) => 'Sessão: $deckTitle';
  static const String front = 'Pergunta';
  static const String back = 'Resposta';
  static const String speak = 'Ouvir';
  static const String restart = 'Estudar novamente';
  static const String finishTitle = 'Sessão concluída';
  static const String finishMessage = 'Seu progresso foi salvo no dispositivo.';
  static const String again = 'Não sei';
  static const String hard = 'Difícil';
  static const String good = 'Bom';
  static const String easy = 'Fácil';
  static const String dueToday = 'hoje';

  /// Rótulo compacto de intervalo nos botões de avaliação (ex.: `1d`, `3d`, `2m`, `1,5a`).
  static String intervalLabel(int days) {
    final safeDays = days < 1 ? 1 : days;
    if (safeDays < 30) {
      return '${safeDays}d';
    }
    if (safeDays < 365) {
      final months = (safeDays / 30).round();
      if (months >= 12) {
        return '1a';
      }
      return '${months}m';
    }
    final years = safeDays / 365.0;
    if (years >= 10 || (years - years.round()).abs() < 0.05) {
      return '${years.round()}a';
    }
    return '${years.toStringAsFixed(1).replaceAll('.', ',')}a';
  }

  static const String summaryCards = 'Cards';
  static const String summaryKnown = 'Bons';
  static const String summaryReview = 'Revisar';
  static const String nextCard = 'Próximo card';
  static const String finish = 'Finalizar';
  static const String insightTitle = 'Insight da IA';
  static const String insightMessage =
      'Gere uma explicação aprofundada para este card quando quiser revisar com mais contexto.';
  static const String generateInsight = 'Gerar insight';
  static const String viewInsight = 'Ver explicação';
  static const String insightOffline =
      'Requer conexão com a internet para gerar um novo insight.';
  static const String insightOfflineTooltip = 'Requer conexão com a internet';
  static const String insightEmpty = 'A IA retornou um insight vazio.';
  static const String insightError =
      'Não foi possível gerar o insight agora. Tente novamente.';
  static const String insightScreenTitle = 'Explicação';
  static const String insightEmptyTitle = 'Insight ainda não gerado';
  static const String insightEmptyMessage =
      'Volte para o estudo e gere uma explicação para este card.';
  static const String insightQuestion = 'Pergunta';
  static const String insightAnswer = 'Resposta';
  static const String webClickOrSpaceToReveal =
      'Clique ou pressione Espaço para revelar';
  static const String webShortcutsHint =
      'Espaço virar  ·  1–4 avaliar  ·  A ouvir  ·  Esc sair';
}
