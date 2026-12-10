import 'study_text.dart';

/// A ordem importa: o índice é persistido em `reviews.rating`.
enum CardRating {
  again,
  hard,
  good,
  easy;

  String get label {
    return switch (this) {
      CardRating.again => StudyText.again,
      CardRating.hard => StudyText.hard,
      CardRating.good => StudyText.good,
      CardRating.easy => StudyText.easy,
    };
  }
}
