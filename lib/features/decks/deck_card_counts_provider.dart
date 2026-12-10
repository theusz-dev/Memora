import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../cards/card_model.dart';
import '../cards/card_repository.dart';

/// `due` é a fila de hoje (novos limitados a `kNewCardsPerSession`);
/// `learned` são os cards estudados ao menos uma vez.
typedef DeckCardCounts = ({int total, int due, int learned});

extension DeckCardCountsProgress on DeckCardCounts {
  /// Fração do deck já estudada, de 0 a 1.
  double get progress => total == 0 ? 0 : learned / total;

  int get progressPercent => (progress * 100).round();
}

DeckCardCounts countDeckCards(List<CardModel> cards, DateTime now) {
  final dueBefore = endOfDay(now).millisecondsSinceEpoch;
  var newCards = 0;
  var due = 0;
  var learned = 0;
  for (final card in cards) {
    if (!card.isNewForScheduling) learned += 1;
    if (card.dueDate.millisecondsSinceEpoch > dueBefore) continue;
    if (card.isNewForScheduling) {
      if (newCards >= AppConstants.kNewCardsPerSession) continue;
      newCards += 1;
    }
    due += 1;
  }
  return (total: cards.length, due: due, learned: learned);
}

final deckCardCountsStreamProvider =
    StreamProvider.family<DeckCardCounts, String>((ref, deckId) {
      return ref
          .watch(cardRepositoryProvider)
          .watchCards(deckId)
          .map((cards) => countDeckCards(cards, DateTime.now()));
    });
