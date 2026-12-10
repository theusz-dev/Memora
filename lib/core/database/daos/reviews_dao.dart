import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/reviews_table.dart';

part 'reviews_dao.g.dart';

@DriftAccessor(tables: [ReviewsTable])
class ReviewsDao extends DatabaseAccessor<AppDatabase> with _$ReviewsDaoMixin {
  ReviewsDao(super.db);

  Future<void> insertReview(ReviewsTableCompanion review) {
    return into(reviewsTable).insertOnConflictUpdate(review);
  }

  /// Revisões a partir de um instante, para streak e estatísticas.
  Future<List<LocalReview>> getReviewsSince(int fromEpochMs) {
    return (select(reviewsTable)
          ..where((table) => table.reviewedAt.isBiggerOrEqualValue(fromEpochMs))
          ..orderBy([(table) => OrderingTerm.asc(table.reviewedAt)]))
        .get();
  }

  /// Revisões a partir de um instante, opcionalmente restritas a alguns decks.
  ///
  /// O filtro por deck existe porque o banco pode conter decks vindos de outra
  /// instalação por um backup. Sem ele, o dashboard somaria um histórico que
  /// não é o deste aparelho.
  Stream<List<LocalReview>> watchReviewsSince(
    int fromEpochMs, {
    List<String>? deckIds,
  }) {
    final query = select(reviewsTable)
      ..where((table) => table.reviewedAt.isBiggerOrEqualValue(fromEpochMs))
      ..orderBy([(table) => OrderingTerm.asc(table.reviewedAt)]);

    if (deckIds != null) {
      query.where((table) => table.deckId.isIn(deckIds));
    }

    return query.watch();
  }

  /// Todo o histórico dos decks informados, para exportação.
  Future<List<LocalReview>> getReviewsForDecks(List<String> deckIds) {
    if (deckIds.isEmpty) {
      return Future.value(const []);
    }

    return (select(reviewsTable)
          ..where((table) => table.deckId.isIn(deckIds))
          ..orderBy([(table) => OrderingTerm.asc(table.reviewedAt)]))
        .get();
  }

  /// Ids já existentes, para o import não duplicar revisão nem sobrescrever
  /// uma linha de uma tabela que é append-only.
  Future<Set<String>> getExistingReviewIds(Iterable<String> ids) async {
    final idList = ids.toList();
    if (idList.isEmpty) {
      return <String>{};
    }

    final rows =
        await (selectOnly(reviewsTable)
              ..addColumns([reviewsTable.id])
              ..where(reviewsTable.id.isIn(idList)))
            .get();

    return rows
        .map((row) => row.read(reviewsTable.id))
        .whereType<String>()
        .toSet();
  }

  Future<int> countReviewsForDeck(String deckId) async {
    final count = reviewsTable.id.count();
    final query = selectOnly(reviewsTable)
      ..addColumns([count])
      ..where(reviewsTable.deckId.equals(deckId));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  /// Quantos cards distintos tiveram sua **primeira** revisão agendada no
  /// intervalo `[fromEpochMs, toEpochMs]` neste deck.
  ///
  /// Revisões de estudo livre (`review_kind = 1`) não consomem a cota diária.
  Stream<int> watchNewCardsStudiedCount({
    required String deckId,
    required int fromEpochMs,
    required int toEpochMs,
  }) {
    return customSelect(
      '''
      SELECT COUNT(*) AS cnt FROM (
        SELECT card_id
        FROM reviews
        WHERE deck_id = ? AND COALESCE(review_kind, 0) = 0
        GROUP BY card_id
        HAVING MIN(reviewed_at) >= ? AND MIN(reviewed_at) <= ?
      )
      ''',
      variables: [
        Variable.withString(deckId),
        Variable.withInt(fromEpochMs),
        Variable.withInt(toEpochMs),
      ],
      readsFrom: {reviewsTable},
    ).watchSingle().map((row) => row.read<int>('cnt'));
  }

  /// Contagem de cards novos introduzidos hoje, agrupada por deck.
  Future<Map<String, int>> getNewCardsStudiedByDeck({
    required List<String> deckIds,
    required int fromEpochMs,
    required int toEpochMs,
  }) async {
    if (deckIds.isEmpty) {
      return const {};
    }

    final placeholders = List.filled(deckIds.length, '?').join(', ');
    final rows = await customSelect(
      '''
      SELECT deck_id, COUNT(*) AS cnt FROM (
        SELECT deck_id, card_id
        FROM reviews
        WHERE deck_id IN ($placeholders) AND COALESCE(review_kind, 0) = 0
        GROUP BY deck_id, card_id
        HAVING MIN(reviewed_at) >= ? AND MIN(reviewed_at) <= ?
      )
      GROUP BY deck_id
      ''',
      variables: [
        for (final id in deckIds) Variable.withString(id),
        Variable.withInt(fromEpochMs),
        Variable.withInt(toEpochMs),
      ],
      readsFrom: {reviewsTable},
    ).get();

    return {
      for (final row in rows) row.read<String>('deck_id'): row.read<int>('cnt'),
    };
  }
}
