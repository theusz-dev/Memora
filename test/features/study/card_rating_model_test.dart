import 'package:flutter_test/flutter_test.dart';
import 'package:memora/features/study/card_rating_model.dart';
import 'package:memora/features/study/study_text.dart';

void main() {
  test('índices de CardRating são estáveis: são persistidos em reviews', () {
    expect(CardRating.again.index, 0);
    expect(CardRating.hard.index, 1);
    expect(CardRating.good.index, 2);
    expect(CardRating.easy.index, 3);
  });

  test('StudyText.intervalLabel formata dias, meses e anos', () {
    expect(StudyText.intervalLabel(0), '1d');
    expect(StudyText.intervalLabel(1), '1d');
    expect(StudyText.intervalLabel(3), '3d');
    expect(StudyText.intervalLabel(29), '29d');
    expect(StudyText.intervalLabel(30), '1m');
    expect(StudyText.intervalLabel(60), '2m');
    expect(StudyText.intervalLabel(350), '1a');
    expect(StudyText.intervalLabel(365), '1a');
    expect(StudyText.intervalLabel(548), '1,5a');
    expect(StudyText.intervalLabel(730), '2a');
  });
}
