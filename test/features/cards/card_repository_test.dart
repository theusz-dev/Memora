import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/database/app_database.dart';
import 'package:memora/features/cards/card_draft.dart';
import 'package:memora/features/cards/card_model.dart';
import 'package:memora/features/cards/card_repository.dart';

void main() {
  test('createCards grava todos os rascunhos com progresso inicial', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = CardRepository(database: database);

    await repository.createCards(
      deckId: 'deck-1',
      cards: const [
        CardDraft(front: 'Primeira', back: 'Resposta 1'),
        CardDraft(front: 'Segunda', back: 'Resposta 2'),
      ],
    );

    final cards = await database.cardsDao.getCardsForDeck('deck-1');
    expect(cards.map((card) => card.front), ['Primeira', 'Segunda']);
    expect(cards.every((card) => card.repetitions == 0), isTrue);
    expect(cards.every((card) => card.intervalDays == 1), isTrue);
    expect(cards.every((card) => card.easeFactor == 2.5), isTrue);
  });

  test('detecta duplicatas entre os rascunhos e o deck', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = CardRepository(database: database);

    await database.cardsDao.upsertCard(
      CardsTableCompanion.insert(
        id: 'card-existente',
        deckId: 'deck-1',
        front: 'O que é ATP?',
        back: 'Energia celular',
        dueDate: 1,
        createdAt: 1,
        updatedAt: 1,
      ),
    );

    expect(
      await repository.hasDuplicateCards(
        deckId: 'deck-1',
        cards: const [
          CardDraft(front: ' o que é atp? ', back: 'ENERGIA  CELULAR'),
        ],
      ),
      isTrue,
    );
    expect(
      await repository.hasDuplicateCards(
        deckId: 'deck-1',
        cards: const [
          CardDraft(front: 'Nova', back: 'Resposta'),
          CardDraft(front: ' nova ', back: ' resposta '),
        ],
      ),
      isTrue,
    );
  });

  test('createCards recusa lista vazia', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = CardRepository(database: database);

    await expectLater(
      repository.createCards(deckId: 'deck-1', cards: const []),
      throwsArgumentError,
    );
  });

  test('updateCard preserva repetitions e estado FSRS do card', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = CardRepository(database: database);
    final reviewedAt = DateTime(2026, 8, 10, 12);
    final dueDate = DateTime(2026, 8, 25);

    await database.cardsDao.upsertCard(
      CardsTableCompanion.insert(
        id: 'card-1',
        deckId: 'deck-1',
        front: 'Original',
        back: 'Resposta original',
        easeFactor: const Value(2.6),
        intervalDays: const Value(15),
        repetitions: const Value(4),
        fsrsState: const Value(2),
        stability: const Value(14.5),
        difficulty: const Value(4.8),
        lastReview: Value(reviewedAt.millisecondsSinceEpoch),
        dueDate: dueDate.millisecondsSinceEpoch,
        createdAt: reviewedAt.millisecondsSinceEpoch,
        updatedAt: reviewedAt.millisecondsSinceEpoch,
      ),
    );

    final before = CardModel.fromLocal(
      (await database.cardsDao.getCardById('card-1'))!,
    );
    await repository.updateCard(
      card: before,
      front: 'Editada',
      back: 'Resposta editada',
    );

    final after = (await database.cardsDao.getCardById('card-1'))!;
    expect(after.front, 'Editada');
    expect(after.back, 'Resposta editada');
    expect(after.repetitions, 4);
    expect(after.intervalDays, 15);
    expect(after.fsrsState, 2);
    expect(after.stability, closeTo(14.5, 0.0001));
    expect(after.difficulty, closeTo(4.8, 0.0001));
    expect(after.lastReview, reviewedAt.millisecondsSinceEpoch);
  });
}
