import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/database/daos/cards_dao.dart';
import '../../core/utils/current_day_provider.dart';
import '../cards/card_repository.dart';
import '../decks/deck_repository.dart';
import 'study_stats.dart';

/// Estatísticas de estudo do usuário atual.
///
/// Reativo: sai da mesma stream do Drift que a UI de estudo usa e acompanha
/// [currentDayProvider], então terminar uma sessão ou virar o dia atualiza o
/// dashboard sem nenhum refresh manual.
final studyStatsProvider = StreamProvider<StudyStats>((ref) async* {
  // Os decks vêm de [decksStreamProvider] — a mesma lista que a home mostra —
  // e não de uma leitura direta no banco, por dois motivos: "os decks do
  // usuário" precisa significar a mesma coisa na tela e nos números (deck
  // apagado fora dos dois), e a lista precisa ser acompanhada. Lida uma vez
  // só, quem acabasse de criar o primeiro deck ficaria preso no "sem
  // histórico" até reabrir o app.
  //
  // O preço é reconstruir isto a cada escrita em `decks`; a stream de revisões
  // abaixo é barata de refazer, e edição de deck não acontece em rajada.
  final decks = await ref.watch(decksStreamProvider.future);
  final deckIds = decks.map((deck) => deck.id).toList();
  if (deckIds.isEmpty) {
    yield const StudyStats.empty();
    return;
  }

  final today = ref.watch(currentDayProvider);
  final database = ref.watch(appDatabaseProvider);

  final queryFrom = today
      .subtract(const Duration(days: kStatsWindowDays * 2))
      .millisecondsSinceEpoch;

  await for (final reviews in database.reviewsDao.watchReviewsSince(
    queryFrom,
    deckIds: deckIds,
  )) {
    final windowStart = today
        .subtract(const Duration(days: kStatsWindowDays - 1))
        .millisecondsSinceEpoch;
    final until = endOfDay(
      today.add(const Duration(days: kUpcomingDays - 1)),
    ).millisecondsSinceEpoch;

    final upcomingCards = await database.cardsDao.getUpcomingCards(
      deckIds: deckIds,
      untilEpochMs: until,
    );
    final studiedNewByDeck = await database.reviewsDao.getNewCardsStudiedByDeck(
      deckIds: deckIds,
      fromEpochMs: today.millisecondsSinceEpoch,
      toEpochMs: endOfDay(today).millisecondsSinceEpoch,
    );

    final newCountByDeck = <String, int>{};
    final upcomingDueDates = <int>[];
    for (final card in upcomingCards) {
      if (isLocalCardNewForScheduling(card)) {
        final remaining = math.max(
          0,
          AppConstants.kNewCardsPerSession -
              (studiedNewByDeck[card.deckId] ?? 0),
        );
        final used = newCountByDeck[card.deckId] ?? 0;
        if (used >= remaining) {
          continue;
        }
        newCountByDeck[card.deckId] = used + 1;
      }
      upcomingDueDates.add(card.dueDate);
    }

    yield buildStudyStats(
      reviews: reviews
          .where((review) => review.reviewedAt >= windowStart)
          .toList(),
      upcomingDueDates: upcomingDueDates,
      now: today,
    );
  }
});
