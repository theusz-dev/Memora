import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/current_day_provider.dart';
import '../../core/utils/stream_combiner.dart';
import '../cards/card_model.dart';
import '../cards/card_repository.dart';

/// `due` é a fila de hoje (novos limitados à cota diária restante de
/// `kNewCardsPerSession`); `learned` são os cards estudados ao menos uma vez.
typedef DeckCardCounts = ({int total, int due, int learned});

extension DeckCardCountsProgress on DeckCardCounts {
  /// Fração do deck já estudada, de 0 a 1.
  double get progress => total == 0 ? 0 : learned / total;

  int get progressPercent => (progress * 100).round();
}

DeckCardCounts countDeckCards(
  List<CardModel> cards,
  DateTime now, {
  int newCardsStudiedToday = 0,
}) {
  final dueBefore = endOfDay(now).millisecondsSinceEpoch;
  final remainingNewLimit = math.max(
    0,
    AppConstants.kNewCardsPerSession - newCardsStudiedToday,
  );
  var newCards = 0;
  var due = 0;
  var learned = 0;
  for (final card in cards) {
    if (!card.isNewForScheduling) learned += 1;
    if (card.dueDate.millisecondsSinceEpoch > dueBefore) continue;
    if (card.isNewForScheduling) {
      if (newCards >= remainingNewLimit) continue;
      newCards += 1;
    }
    due += 1;
  }
  return (total: cards.length, due: due, learned: learned);
}

final deckCardCountsStreamProvider =
    StreamProvider.family<DeckCardCounts, String>((ref, deckId) {
      final today = ref.watch(currentDayProvider);
      final repository = ref.watch(cardRepositoryProvider);
      return combineLatest2(
        repository.watchCards(deckId),
        repository.watchNewCardsStudiedCount(deckId, day: today),
        (cards, studiedNewToday) =>
            countDeckCards(cards, today, newCardsStudiedToday: studiedNewToday),
      );
    });
