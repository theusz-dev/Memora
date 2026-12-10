import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:go_router/go_router.dart';

import '../../core/ai/agent_templates.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/connectivity_service.dart';
import '../../core/utils/current_day_provider.dart';
import '../../core/utils/responsive.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import '../../core/widgets/neon_button.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/scaffold_shell.dart';
import '../cards/card_model.dart';
import '../cards/card_repository.dart';
import '../decks/deck_model.dart';
import '../decks/deck_card_counts_provider.dart';
import '../decks/deck_repository.dart';
import 'card_rating_model.dart';
import 'study_scheduler.dart';
import 'study_session_controller.dart';
import 'study_session_model.dart';
import 'study_text.dart';
import 'widgets/insight_widget.dart';
import 'widgets/study_flashcard.dart';
import 'widgets/study_rating_bar.dart';
import 'widgets/study_progress_header.dart';
import 'widgets/study_summary.dart';

class StudyScreen extends ConsumerStatefulWidget {
  const StudyScreen({super.key, required this.deckId, this.freeStudy = false});

  final String deckId;

  /// Revisa o deck inteiro, ignorando o vencimento. Opção explícita do menu do
  /// deck — a sessão normal traz só o que vence hoje.
  final bool freeStudy;

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  final FlutterTts _tts = FlutterTts();
  final StudyScheduler _scheduler = StudyScheduler();
  List<CardModel>? _sessionCards;
  StudySessionController? _sessionController;
  final Set<String> _reviewedCardIds = {};
  final Set<String> _needsReviewCardIds = {};
  var _currentIndex = 0;
  var _showBack = false;
  var _isSavingRating = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(currentDayProvider.notifier).refresh();
      }
    });
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deck = ref.watch(deckStreamProvider(widget.deckId));
    final cards = widget.freeStudy
        ? ref.watch(cardsStreamProvider(widget.deckId))
        : ref.watch(
            dueCardsStreamProvider((
              deckId: widget.deckId,
              newCardLimit: AppConstants.kNewCardsPerSession,
            )),
          );
    final isOnline = ref
        .watch(onlineStatusProvider)
        .maybeWhen(data: (value) => value, orElse: () => true);
    final deckHasCards = ref
        .watch(deckCardCountsStreamProvider(widget.deckId))
        .maybeWhen(data: (counts) => counts.total > 0, orElse: () => false);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isWebDesktop = Responsive.isWebDesktop(context);
    final deckValue = deck.asData?.value;

    final bodyContent = deck.when(
      loading: () => const LoadingState(),
      error: (_, __) => const ErrorState(message: StudyText.loadingError),
      data: (deckValue) {
        if (deckValue == null) {
          return const ErrorState(message: StudyText.loadingError);
        }
        return cards.when(
          loading: () => const LoadingState(),
          error: (_, __) => const ErrorState(message: StudyText.loadingError),
          data: (items) {
            final sessionCards = _cardsForSession(items);
            final isRetry = _sessionController?.isCurrentCardRetry ?? false;
            final activeCard = _sessionController?.currentCard;
            final intervalLabels =
                widget.freeStudy || isRetry || activeCard == null
                ? null
                : {
                    for (final entry
                        in _scheduler.previewIntervals(activeCard).entries)
                      entry.key: StudyText.intervalLabel(entry.value),
                  };

            return _StudyContent(
              deck: deckValue,
              freeStudy: widget.freeStudy,
              isRetry: isRetry,
              intervalLabels: intervalLabels,
              deckHasCards: deckHasCards,
              cards: sessionCards,
              currentIndex: _currentIndex,
              showBack: _showBack,
              isOnline: isOnline,
              isSavingRating: _isSavingRating,
              reviewedCardIds: _reviewedCardIds,
              needsReviewCardIds: _needsReviewCardIds,
              onToggleCard: _toggleCard,
              onSpeak: _speak,
              onRating: _rateCurrentCard,
              onInsightGenerated: _updateCurrentCardInsight,
              onViewInsight: (cardId) => context.push(
                RouteConstants.cardInsightPath(deckValue.id, cardId),
              ),
              totalCards: _sessionController?.totalCards ?? items.length,
              onRestart: widget.freeStudy ? () => _restartSession(items) : null,
              onBackToDeck: _exitStudy,
            );
          },
        );
      },
    );

    final constrainedBody = isWebDesktop
        ? Focus(
            autofocus: true,
            onKeyEvent: (node, event) => _handleWebKeyEvent(event, deckValue),
            child: Responsive.constrainedWebContent(
              maxWidth: Responsive.webStudyMaxWidth,
              child: bodyContent,
            ),
          )
        : Responsive.constrainedContent(child: bodyContent);

    return ScaffoldShell(
      isDark: isDark,
      body: SafeArea(child: constrainedBody),
    );
  }

  void _toggleCard() {
    setState(() {
      _showBack = !_showBack;
    });
  }

  void _exitStudy() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RouteConstants.deckPath(widget.deckId));
    }
  }

  KeyEventResult _handleWebKeyEvent(KeyEvent event, DeckModel? deck) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _exitStudy();
      return KeyEventResult.handled;
    }

    final sessionCards = _sessionCards;
    if (deck == null ||
        sessionCards == null ||
        sessionCards.isEmpty ||
        _currentIndex >= sessionCards.length) {
      return KeyEventResult.ignored;
    }

    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _toggleCard();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.keyA) {
      final currentCard = sessionCards[_currentIndex];
      _speak(_showBack ? currentCard.back : currentCard.front, deck);
      return KeyEventResult.handled;
    }

    if (!_showBack || _isSavingRating) {
      return KeyEventResult.ignored;
    }

    final rating = switch (key) {
      LogicalKeyboardKey.digit1 ||
      LogicalKeyboardKey.numpad1 => CardRating.again,
      LogicalKeyboardKey.digit2 ||
      LogicalKeyboardKey.numpad2 => CardRating.hard,
      LogicalKeyboardKey.digit3 ||
      LogicalKeyboardKey.numpad3 => CardRating.good,
      LogicalKeyboardKey.digit4 ||
      LogicalKeyboardKey.numpad4 => CardRating.easy,
      _ => null,
    };

    if (rating != null) {
      _rateCurrentCard(rating);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  List<CardModel> _cardsForSession(List<CardModel> cards) {
    if (_sessionController == null ||
        (_sessionController!.totalCards == 0 && cards.isNotEmpty)) {
      _sessionController = StudySessionController(
        cards: cards,
        freeStudy: widget.freeStudy,
        scheduler: _scheduler,
      );
    } else {
      // A sessão é congelada depois de começar: o stream reemite a cada
      // avaliação, mas só substitui snapshots que realmente são mais novos.
      _sessionController!.replaceLatestCards(cards);
    }

    final controller = _sessionController!;
    _sessionCards = controller.cards;
    _currentIndex = controller.currentIndex;
    _reviewedCardIds
      ..clear()
      ..addAll(controller.reviewedIds);
    _needsReviewCardIds
      ..clear()
      ..addAll(controller.needsReviewIds);
    return _sessionCards!;
  }

  Future<void> _speak(String text, DeckModel deck) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.duckOthers,
      ], IosTextToSpeechAudioMode.spokenAudio);
      await _tts.setSharedInstance(true);
    }

    final lang = _ttsLanguage(deck.agentLanguage, text, deck.title);
    try {
      final result = await _tts.setLanguage(lang);
      if (result == 0 || result == false) {
        await _tts.setLanguage('en-US');
      }
    } catch (_) {
      await _tts.setLanguage('en-US');
    }
    await _tts.setSpeechRate(0.48);
    await _tts.speak(text);
  }

  Future<void> _rateCurrentCard(CardRating rating) async {
    final cards = _sessionCards ?? const <CardModel>[];
    final controller = _sessionController;
    final currentCard = controller?.currentCard;
    if (_isSavingRating ||
        currentCard == null ||
        _currentIndex >= cards.length) {
      return;
    }

    final card = currentCard;
    final isRetry = controller?.isCurrentCardRetry ?? false;

    if (isRetry) {
      // Reforço local dentro da mesma sessão: não re-executa FSRS nem grava
      // uma segunda revisão agendada para não distorcer estabilidade ou acurácia.
      controller!.recordAnswer(updatedCard: card, rating: rating);
      setState(() {
        _sessionCards = controller.cards;
        _currentIndex = controller.currentIndex;
        _reviewedCardIds
          ..clear()
          ..addAll(controller.reviewedIds);
        _needsReviewCardIds
          ..clear()
          ..addAll(controller.needsReviewIds);
        _showBack = false;
      });
      return;
    }

    setState(() {
      _isSavingRating = true;
    });

    try {
      late final CardModel updatedCard;
      if (widget.freeStudy) {
        await ref
            .read(cardRepositoryProvider)
            .recordFreePractice(card: card, rating: rating.index);
        updatedCard = card;
      } else {
        final result = _scheduler.schedule(card, rating);
        await ref
            .read(cardRepositoryProvider)
            .updateScheduledProgress(
              card: card,
              fsrsState: result.fsrsState,
              fsrsStep: result.fsrsStep,
              stability: result.stability,
              difficulty: result.difficulty,
              lastReview: result.lastReview,
              intervalDays: result.intervalDays,
              repetitions: result.repetitions,
              dueDate: result.dueDate,
              rating: rating.index,
            );
        updatedCard = card.copyWith(
          fsrsState: result.fsrsState,
          fsrsStep: result.fsrsStep,
          stability: result.stability,
          difficulty: result.difficulty,
          lastReview: result.lastReview,
          intervalDays: result.intervalDays,
          repetitions: result.repetitions,
          dueDate: result.dueDate,
          updatedAt: DateTime.now(),
        );
      }
      if (!mounted) {
        return;
      }
      final sessionController = _sessionController;
      if (sessionController == null) {
        return;
      }
      sessionController.recordAnswer(updatedCard: updatedCard, rating: rating);
      setState(() {
        _sessionCards = sessionController.cards;
        _currentIndex = sessionController.currentIndex;
        _reviewedCardIds
          ..clear()
          ..addAll(sessionController.reviewedIds);
        _needsReviewCardIds
          ..clear()
          ..addAll(sessionController.needsReviewIds);
        _showBack = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSavingRating = false;
        });
      }
    }
  }

  void _updateCurrentCardInsight(String insight) {
    final cards = _sessionCards;
    if (cards == null || _currentIndex >= cards.length) {
      return;
    }

    setState(() {
      final currentCard = cards[_currentIndex];
      final updatedCard = currentCard.copyWith(
        insight: insight,
        updatedAt: DateTime.now(),
      );
      _sessionController?.replaceLatestCards([updatedCard]);
      _sessionCards = [
        for (final card in cards)
          if (card.id == currentCard.id) updatedCard else card,
      ];
    });
  }

  void _restartSession(List<CardModel> cards) {
    setState(() {
      _sessionController?.restart(cards);
      _sessionCards = _sessionController?.cards ?? cards;
      _reviewedCardIds.clear();
      _needsReviewCardIds.clear();
      _currentIndex = 0;
      _showBack = false;
    });
  }

  String _ttsLanguage(String language, String text, String deckTitle) {
    final normalized = language.toLowerCase();
    // Idioma configurado no deck vence: o mapa central conhece os sotaques
    // ('inglês (Reino Unido)' → en-GB). Heurísticas abaixo só valem quando o
    // idioma não diz nada (valor antigo/vazio).
    if (normalized.contains('reino unido') ||
        normalized.contains('brit') ||
        normalized.contains('ingl') ||
        normalized.contains('english') ||
        normalized.contains('espan') ||
        normalized.contains('spanish') ||
        normalized.contains('portug')) {
      return ttsLocaleForAgentLanguage(language);
    }
    final normalizedTitle = deckTitle.toLowerCase();
    final normalizedText = text.toLowerCase().trim();

    // Heuristics: Check deck title for hints
    if (normalizedTitle.contains('ingl') ||
        normalizedTitle.contains('english') ||
        normalizedTitle.contains('vocab') ||
        normalizedTitle.contains('english study')) {
      return 'en-US';
    }
    if (normalizedTitle.contains('espan') ||
        normalizedTitle.contains('spanish')) {
      return 'es-ES';
    }

    // Heuristics: Check for common English words in card text
    final englishStopwords = {
      'the',
      'be',
      'to',
      'of',
      'and',
      'a',
      'in',
      'that',
      'have',
      'i',
      'it',
      'for',
      'not',
      'on',
      'with',
      'he',
      'as',
      'you',
      'do',
      'at',
      'this',
      'but',
      'his',
      'by',
      'from',
      'they',
      'we',
      'say',
      'her',
      'she',
      'or',
      'an',
      'will',
      'my',
      'one',
      'all',
      'would',
      'there',
      'their',
      'what',
      'so',
      'up',
      'out',
      'if',
      'about',
      'who',
      'get',
      'which',
      'go',
      'me',
    };

    final words = normalizedText
        .replaceAll(RegExp(r'[^a-z\s]'), '')
        .split(RegExp(r'\s+'));

    int englishCount = 0;
    for (final word in words) {
      if (englishStopwords.contains(word)) {
        englishCount++;
      }
    }

    if (englishCount >= 1) {
      return 'en-US';
    }

    return 'pt-BR';
  }
}

class _StudyContent extends StatelessWidget {
  const _StudyContent({
    required this.deck,
    required this.freeStudy,
    required this.isRetry,
    this.intervalLabels,
    required this.deckHasCards,
    required this.cards,
    required this.currentIndex,
    required this.showBack,
    required this.isOnline,
    required this.isSavingRating,
    required this.reviewedCardIds,
    required this.needsReviewCardIds,
    required this.totalCards,
    required this.onToggleCard,
    required this.onSpeak,
    required this.onRating,
    required this.onInsightGenerated,
    required this.onViewInsight,
    this.onRestart,
    required this.onBackToDeck,
  });

  final DeckModel deck;
  final bool freeStudy;
  final bool isRetry;
  final Map<CardRating, String>? intervalLabels;
  final bool deckHasCards;
  final List<CardModel> cards;
  final int currentIndex;
  final bool showBack;
  final bool isOnline;
  final bool isSavingRating;
  final Set<String> reviewedCardIds;
  final Set<String> needsReviewCardIds;
  final int totalCards;
  final VoidCallback onToggleCard;
  final void Function(String text, DeckModel deck) onSpeak;
  final ValueChanged<CardRating> onRating;
  final ValueChanged<String> onInsightGenerated;
  final ValueChanged<String> onViewInsight;
  final VoidCallback? onRestart;
  final VoidCallback onBackToDeck;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (cards.isEmpty) {
      // Deck com cards mas nada vencido é sucesso, não estado de erro.
      final caughtUp = deckHasCards && !freeStudy;
      return EmptyState(
        title: caughtUp ? StudyText.allCaughtUpTitle : StudyText.emptyTitle,
        message: caughtUp
            ? StudyText.allCaughtUpMessage
            : StudyText.emptyMessage,
        actionLabel: StudyText.backToDeck,
        onAction: onBackToDeck,
      );
    }

    if (currentIndex >= cards.length) {
      return StudySummary(
        summary: StudySessionSummary.fromRatings(
          totalCards: totalCards,
          reviewedCardIds: reviewedCardIds,
          needsReviewCardIds: needsReviewCardIds,
        ),
        onRestart: onRestart,
        onBackToDeck: onBackToDeck,
      );
    }

    final currentCard = cards[currentIndex];
    final isWebDesktop = Responsive.isWebDesktop(context);
    final stageMaxWidth = isWebDesktop ? 660.0 : 480.0;

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.xl,
            horizontal: AppDimensions.xl,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: AppDimensions.minTouchTarget),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Progress dots
                    if (cards.length <= 20)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(cards.length, (index) {
                          final isActive = index == currentIndex;
                          final isPast = index < currentIndex;
                          return Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.xs / 2,
                            ),
                            height: 6,
                            width: isActive ? 32 : 6,
                            decoration: BoxDecoration(
                              color: isActive || isPast
                                  ? AppColors.primary
                                  : (isDark
                                        ? AppColors.borderStrong
                                        : AppColors.borderStrong),
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusFull,
                              ),
                            ),
                          );
                        }),
                      )
                    else
                      SizedBox(
                        width: 200,
                        child: StudyProgressHeader(
                          currentIndex: currentIndex,
                          totalCards: cards.length,
                          isDark: isDark,
                        ),
                      ),
                    const SizedBox(height: AppDimensions.md),
                    // Deck title
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.school,
                          size: 14,
                          color: (AppColors.textPrimary).withValues(alpha: 0.6),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Flexible(
                          child: Text(
                            StudyText.sessionLabel(deck.title).toUpperCase(),
                            style: AppTypography.labelSmall.copyWith(
                              color: (AppColors.textPrimary).withValues(
                                alpha: 0.6,
                              ),
                              letterSpacing: 1.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                color: AppColors.textSecondary,
                onPressed: onBackToDeck,
              ),
            ],
          ),
        ),
        if (freeStudy)
          const OfflineBanner(message: StudyText.freeStudyBanner)
        else if (isRetry)
          const OfflineBanner(message: StudyText.retryBanner),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xl),
            child: Align(
              alignment: isWebDesktop
                  ? Alignment.center
                  : const Alignment(0, 0.45),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: stageMaxWidth),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StudyFlashcard(
                        front: currentCard.front,
                        back: currentCard.back,
                        showBack: showBack,
                        onToggle: onToggleCard,
                        onSpeak: () => onSpeak(
                          showBack ? currentCard.back : currentCard.front,
                          deck,
                        ),
                      ),
                      Opacity(
                        opacity: showBack ? 1.0 : 0.0,
                        child: IgnorePointer(
                          ignoring: !showBack,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(height: AppDimensions.md),
                              InsightWidget(
                                deckId: deck.id,
                                card: currentCard,
                                isOnline: isOnline,
                                onInsightGenerated: onInsightGenerated,
                                onViewInsight: () =>
                                    onViewInsight(currentCard.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // Footer
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.sm,
            AppDimensions.xl,
            AppDimensions.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: stageMaxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                showBack
                    ? StudyRatingBar(
                        enabled: !isSavingRating,
                        intervalLabels: intervalLabels,
                        onRating: onRating,
                      )
                    : NeonButton(
                        label: StudyText.revealAnswer,
                        icon: Icons.visibility,
                        onPressed: onToggleCard,
                      ),
                if (isWebDesktop) ...[
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    StudyText.webShortcutsHint,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textTertiary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
