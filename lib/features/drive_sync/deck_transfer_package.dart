import 'dart:convert';

class DeckTransferPackage {
  const DeckTransferPackage({
    required this.deckId,
    required this.title,
    required this.description,
    required this.cards,
  });

  final String deckId;
  final String title;
  final String? description;
  final List<TransferCard> cards;

  factory DeckTransferPackage.decode(String source) {
    final data = _object(jsonDecode(source));
    final cards = data['cards'];
    final description = data['description'];
    if (data['version'] != 1 ||
        cards is! List ||
        (description != null && description is! String)) {
      throw const FormatException('Invalid deck transfer format');
    }

    return DeckTransferPackage(
      deckId: _text(data['deckId']),
      title: _text(data['title']),
      description: description as String?,
      cards: cards.map((item) {
        final card = _object(item);
        return TransferCard(
          id: _text(card['id']),
          front: _text(card['front']),
          back: _text(card['back']),
        );
      }).toList(),
    );
  }

  String encode() => jsonEncode({
    'version': 1,
    'deckId': deckId,
    'title': title,
    'description': description,
    'cards': [
      for (final card in cards)
        {'id': card.id, 'front': card.front, 'back': card.back},
    ],
  });
}

class TransferCard {
  const TransferCard({
    required this.id,
    required this.front,
    required this.back,
  });

  final String id;
  final String front;
  final String back;
}

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Expected a JSON object');
  }
  return value;
}

String _text(Object? value) {
  if (value is! String || value.trim().isEmpty) {
    throw const FormatException('Expected non-empty text');
  }
  return value;
}

typedef CatalogDeck = ({String id, String title});

String encodeDeckCatalog(Iterable<CatalogDeck> decks) => jsonEncode({
  'version': 1,
  'decks': [
    for (final deck in decks) {'id': deck.id, 'title': deck.title},
  ],
});

List<CatalogDeck> decodeDeckCatalog(String source) {
  final data = _object(jsonDecode(source));
  final decks = data['decks'];
  if (data['version'] != 1 || decks is! List) {
    throw const FormatException('Invalid deck catalog format');
  }
  return [
    for (final item in decks)
      (id: _text(_object(item)['id']), title: _text(_object(item)['title'])),
  ];
}
