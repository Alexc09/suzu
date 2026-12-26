import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/widgets/analysis_indicator.dart';

void main() {
  // The Kotlin job rounds (AnalysisTimeLeftTest.kt); these are the same examples as the
  // notification's titles in AnalysisNotificationTest.kt.
  for (final (minutes, words) in [
    (null, 'Working out the time left'),
    (0, 'Less than a minute left'),
    (1, 'About 1\u00A0min left'),
    (4, 'About 4\u00A0min left'),
    (45, 'About 45\u00A0min left'),
    (60, 'About 1\u00A0h left'),
    (75, 'About 1\u00A0h 15\u00A0min left'),
    (165, 'About 2\u00A0h 45\u00A0min left'),
    (540, 'About 9\u00A0h left'),
  ]) {
    test('$minutes minutes: "$words"', () {
      expect(analysisTimeLeft(AppLocalizationsEn(), minutes), words);
    });
  }
}
