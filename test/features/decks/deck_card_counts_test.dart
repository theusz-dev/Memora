import 'package:flutter_test/flutter_test.dart';
import 'package:memora/core/constants/app_constants.dart';
import 'package:memora/features/cards/card_model.dart';
import 'package:memora/features/decks/deck_card_counts_provider.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9);

  CardModel card(int i, {int repetitions = 0, DateTime? dueDate}) => CardModel(
    id: 'c$i',
    deckId: 'd',
    front: 'f$i',
    back: 'b$i',
    easeFactor: 2.5,
    intervalDays: 1,
    repetitions: repetitions,
    dueDate: dueDate ?? now,
    createdAt: now,
    updatedAt: now,
  );

  test('deck novo nunca estudado tem 0% e só a meta do dia na fila', () {
    final cards = List.generate(119, card);

    final counts = countDeckCards(cards, now);

    expect(counts.total, 119);
    expect(counts.due, AppConstants.kNewCardsPerSession);
    expect(counts.learned, 0);
    expect(counts.progressPercent, 0);
  });

  test('progresso conta cards estudados, não os que saíram da fila', () {
    final tomorrow = now.add(const Duration(days: 1));
    final cards = [
      for (var i = 0; i < 3; i++) card(i, repetitions: 1, dueDate: tomorrow),
      for (var i = 3; i < 10; i++) card(i),
    ];

    final counts = countDeckCards(cards, now);

    expect(counts.due, 7);
    expect(counts.learned, 3);
    expect(counts.progressPercent, 30);
  });

  test('deck vazio tem 0%', () {
    expect(countDeckCards(const [], now).progress, 0);
  });

  test('desconta cards novos já estudados hoje da cota diária', () {
    final cards = List.generate(40, card);

    final partial = countDeckCards(cards, now, newCardsStudiedToday: 7);
    expect(partial.due, AppConstants.kNewCardsPerSession - 7);

    final exhausted = countDeckCards(
      cards,
      now,
      newCardsStudiedToday: AppConstants.kNewCardsPerSession,
    );
    expect(exhausted.due, 0);
  });
}
