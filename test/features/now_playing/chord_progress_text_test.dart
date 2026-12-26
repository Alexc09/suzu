import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/features/now_playing/chords/chord_progress_text.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

void main() {
  String text(ChordModel model, Duration? left) =>
      chordProgress(AppLocalizationsEn(), model, 42, left);

  test('Detailed says the time left, rounded up, over an hour in steps of 5 minutes', () {
    String detailed(Duration? left) => text(ChordModel.detailed, left);
    expect(detailed(null), '42% · Working out the time left');
    expect(detailed(const Duration(seconds: 59)), '42% · Less than a minute left');
    expect(detailed(const Duration(minutes: 2, seconds: 10)), '42% · About 3\u00A0min left');
    expect(detailed(const Duration(minutes: 60)), '42% · About 1\u00A0h left');
    expect(detailed(const Duration(hours: 3, minutes: 1)), '42% · About 3\u00A0h 5\u00A0min left');
  });

  test('Fast says it only for a very long song', () {
    expect(text(ChordModel.fast, null), '42%');
    expect(text(ChordModel.fast, const Duration(seconds: 20)), '42%');
    expect(text(ChordModel.fast, const Duration(minutes: 4)), '42% · About 4\u00A0min left');
  });
}
