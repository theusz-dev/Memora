import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/database/review_kind.dart';
import '../../core/utils/current_day_provider.dart';
import '../../core/utils/stream_combiner.dart';
import 'card_draft.dart';
import 'card_model.dart';

final cardRepositoryProvider = Provider<CardRepository>((ref) {
  return CardRepository(database: ref.watch(appDatabaseProvider));
});

final cardsStreamProvider = StreamProvider.family<List<CardModel>, String>((
  ref,
  deckId,
) {
  return ref.watch(cardRepositoryProvider).watchCards(deckId);
});

final cardStreamProvider = StreamProvider.family<CardModel?, String>((
  ref,
  cardId,
) {
  return ref.watch(cardRepositoryProvider).watchCard(cardId);
});

/// Fim do dia local. Um card que vence hoje entra na sessão de hoje.
DateTime endOfDay(DateTime moment) {
  return DateTime(moment.year, moment.month, moment.day, 23, 59, 59, 999);
}

typedef DueCardsQuery = ({String deckId, int newCardLimit});

/// Cards a estudar hoje neste deck, com o limite diário real de cards novos e
/// reativo à virada de dia.
final dueCardsStreamProvider = StreamProvider.autoDispose
    .family<List<CardModel>, DueCardsQuery>((ref, query) {
      final today = ref.watch(currentDayProvider);
      return ref
          .watch(cardRepositoryProvider)
          .watchDueCardsForDay(
            query.deckId,
            dailyNewCardLimit: query.newCardLimit,
            day: today,
          );
    });

typedef CardsPageQuery = ({String deckId, int limit});

final cardsPageProvider =
    StreamProvider.family<List<CardModel>, CardsPageQuery>((ref, query) {
      return ref
          .watch(cardRepositoryProvider)
          .watchCardsPage(query.deckId, limit: query.limit);
    });

class CardRepository {
  CardRepository({required AppDatabase database}) : _database = database;

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Stream<List<CardModel>> watchCards(String deckId) {
    return _database.cardsDao
        .watchCardsForDeck(deckId)
        .map((cards) => cards.map(CardModel.fromLocal).toList());
  }

  Stream<List<CardModel>> watchCardsPage(String deckId, {required int limit}) {
    return _database.cardsDao
        .watchCardsPage(deckId: deckId, limit: limit)
        .map((cards) => cards.map(CardModel.fromLocal).toList());
  }

  Stream<CardModel?> watchCard(String cardId) {
    return _database.cardsDao
        .watchCardById(cardId)
        .map((card) => card == null ? null : CardModel.fromLocal(card));
  }

  /// Cards vencidos hoje, já com o limite de cards novos aplicado.
  Stream<List<CardModel>> watchDueCards(
    String deckId, {
    required int newCardLimit,
    DateTime? now,
  }) {
    return _database.cardsDao
        .watchDueCards(
          deckId: deckId,
          dueBefore: endOfDay(now ?? DateTime.now()).millisecondsSinceEpoch,
          newCardLimit: newCardLimit,
        )
        .map((cards) => cards.map(CardModel.fromLocal).toList());
  }

  /// Cards a estudar em [day], descontando os cards novos já introduzidos no
  /// mesmo dia para que [dailyNewCardLimit] seja um teto diário real.
  Stream<List<CardModel>> watchDueCardsForDay(
    String deckId, {
    required int dailyNewCardLimit,
    required DateTime day,
  }) {
    final dueBefore = endOfDay(day).millisecondsSinceEpoch;
    final dueStream = _database.cardsDao
        .watchDueCards(deckId: deckId, dueBefore: dueBefore, newCardLimit: -1)
        .map((cards) => cards.map(CardModel.fromLocal).toList());

    if (dailyNewCardLimit < 0) {
      return dueStream;
    }

    return combineLatest2(
      dueStream,
      watchNewCardsStudiedCount(deckId, day: day),
      (cards, studiedNewToday) {
        final remainingLimit = math.max(0, dailyNewCardLimit - studiedNewToday);
        final result = <CardModel>[];
        var newCards = 0;
        for (final card in cards) {
          if (card.isNewForScheduling) {
            if (newCards >= remainingLimit) {
              continue;
            }
            newCards += 1;
          }
          result.add(card);
        }
        return result;
      },
    );
  }

  /// Quantos cards novos deste deck já tiveram a 1ª revisão agendada em [day].
  Stream<int> watchNewCardsStudiedCount(
    String deckId, {
    required DateTime day,
  }) {
    final start = localStartOfDay(day).millisecondsSinceEpoch;
    final end = endOfDay(day).millisecondsSinceEpoch;
    return _database.reviewsDao.watchNewCardsStudiedCount(
      deckId: deckId,
      fromEpochMs: start,
      toEpochMs: end,
    );
  }

  Future<int> countDueCards(String deckId, {DateTime? now}) {
    return _database.cardsDao.countDueCards(
      deckId: deckId,
      dueBefore: endOfDay(now ?? DateTime.now()).millisecondsSinceEpoch,
    );
  }

  Future<int> countCards(String deckId) {
    return _database.cardsDao.countCardsForDeck(deckId);
  }

  Future<void> createCard({
    required String deckId,
    required String front,
    required String back,
  }) {
    return createCards(
      deckId: deckId,
      cards: [CardDraft(front: front, back: back)],
    );
  }

  /// Insere uma importação ou revisão inteira de uma vez.
  ///
  /// O usuário só vê os cards quando todos foram persistidos com sucesso.
  Future<void> createCards({
    required String deckId,
    required List<CardDraft> cards,
  }) async {
    if (cards.isEmpty) {
      throw ArgumentError.value(cards, 'cards', 'Não pode estar vazio.');
    }

    final now = DateTime.now();
    await _database.transaction(() async {
      for (var index = 0; index < cards.length; index++) {
        final card = cards[index];
        final timestamp = now.millisecondsSinceEpoch + index;
        await _database.cardsDao.upsertCard(
          CardsTableCompanion.insert(
            id: _uuid.v4(),
            deckId: deckId,
            front: card.front.trim(),
            back: card.back.trim(),
            dueDate: now.millisecondsSinceEpoch,
            createdAt: timestamp,
            updatedAt: timestamp,
          ),
        );
      }
    });
  }

  Future<bool> hasDuplicateCards({
    required String deckId,
    required List<CardDraft> cards,
  }) async {
    final seen = {
      for (final card in await _database.cardsDao.getCardsForDeck(deckId))
        _cardKey(card.front, card.back),
    };
    return cards.any((card) => !seen.add(_cardKey(card.front, card.back)));
  }

  String _cardKey(String front, String back) =>
      '${_normalizeCardPart(front)}\u0000${_normalizeCardPart(back)}';

  String _normalizeCardPart(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<void> updateCard({
    required CardModel card,
    required String front,
    required String back,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _database.cardsDao.upsertCard(
      CardsTableCompanion.insert(
        id: card.id,
        deckId: card.deckId,
        front: front.trim(),
        back: back.trim(),
        easeFactor: Value(card.easeFactor),
        intervalDays: Value(card.intervalDays),
        repetitions: Value(card.repetitions),
        dueDate: card.dueDate.millisecondsSinceEpoch,
        fsrsState: Value(card.fsrsState),
        fsrsStep: Value<int?>(card.fsrsStep),
        stability: Value<double?>(card.stability),
        difficulty: Value<double?>(card.difficulty),
        lastReview: Value<int?>(card.lastReview?.millisecondsSinceEpoch),
        insight: Value(card.insight),
        createdAt: card.createdAt.millisecondsSinceEpoch,
        updatedAt: now,
      ),
    );
  }

  Future<void> deleteCard(CardModel card) async {
    await _database.cardsDao.markCardDeleted(
      card.id,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Grava o novo agendamento do card e a revisão correspondente na mesma
  /// transação: sem isso o histórico pode divergir do estado do card se o app
  /// morrer entre as duas escritas.
  Future<void> updateProgress({
    required CardModel card,
    required double easeFactor,
    required int intervalDays,
    required int repetitions,
    required DateTime dueDate,
    required int rating,
    DateTime? reviewedAt,
    int? fsrsState,
    int? fsrsStep,
    double? stability,
    double? difficulty,
    DateTime? lastReview,
    ReviewKind reviewKind = ReviewKind.scheduled,
    bool persistFsrsState = false,
  }) async {
    final reviewTime = reviewedAt ?? DateTime.now();
    final shouldPersistFsrs = persistFsrsState || fsrsState != null;

    await _database.transaction(() async {
      await _database.cardsDao.updateProgress(
        cardId: card.id,
        easeFactor: easeFactor,
        intervalDays: intervalDays,
        repetitions: repetitions,
        dueDate: dueDate,
        fsrsState: fsrsState,
        fsrsStep: fsrsStep,
        stability: stability,
        difficulty: difficulty,
        lastReview: lastReview,
        persistFsrsState: shouldPersistFsrs,
      );
      await _database.reviewsDao.insertReview(
        ReviewsTableCompanion.insert(
          id: _uuid.v4(),
          cardId: card.id,
          deckId: card.deckId,
          rating: rating,
          easeBefore: card.easeFactor,
          easeAfter: easeFactor,
          intervalBefore: card.intervalDays,
          intervalAfter: intervalDays,
          reviewKind: Value(reviewKind.value),
          reviewedAt: reviewTime.millisecondsSinceEpoch,
        ),
      );
    });
  }

  /// Persists an FSRS state transition and its scheduled review atomically.
  Future<void> updateScheduledProgress({
    required CardModel card,
    required int fsrsState,
    required int? fsrsStep,
    required double? stability,
    required double? difficulty,
    required DateTime? lastReview,
    required int intervalDays,
    required int repetitions,
    required DateTime dueDate,
    required int rating,
    DateTime? reviewedAt,
  }) async {
    final reviewTime = reviewedAt ?? DateTime.now();

    await _database.transaction(() async {
      await _database.cardsDao.updateProgress(
        cardId: card.id,
        easeFactor: card.easeFactor,
        intervalDays: intervalDays,
        repetitions: repetitions,
        dueDate: dueDate,
        fsrsState: fsrsState,
        fsrsStep: fsrsStep,
        stability: stability,
        difficulty: difficulty,
        lastReview: lastReview,
        persistFsrsState: true,
      );
      await _database.reviewsDao.insertReview(
        ReviewsTableCompanion.insert(
          id: _uuid.v4(),
          cardId: card.id,
          deckId: card.deckId,
          rating: rating,
          easeBefore: card.easeFactor,
          easeAfter: card.easeFactor,
          intervalBefore: card.intervalDays,
          intervalAfter: intervalDays,
          reviewKind: Value(ReviewKind.scheduled.value),
          reviewedAt: reviewTime.millisecondsSinceEpoch,
        ),
      );
    });
  }

  /// Records a voluntary practice attempt without changing the card's due
  /// date or FSRS state.
  Future<void> recordFreePractice({
    required CardModel card,
    required int rating,
    DateTime? reviewedAt,
  }) {
    return _database.reviewsDao.insertReview(
      ReviewsTableCompanion.insert(
        id: _uuid.v4(),
        cardId: card.id,
        deckId: card.deckId,
        rating: rating,
        easeBefore: card.easeFactor,
        easeAfter: card.easeFactor,
        intervalBefore: card.intervalDays,
        intervalAfter: card.intervalDays,
        reviewKind: Value(ReviewKind.freePractice.value),
        reviewedAt: (reviewedAt ?? DateTime.now()).millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> updateInsight({
    required CardModel card,
    required String insight,
  }) async {
    await _database.cardsDao.updateInsight(cardId: card.id, insight: insight);
  }
}
