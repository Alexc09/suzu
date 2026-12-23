import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/features/playlists/smart/smart_wording.dart';

import '../../data/chords/own_progressions_kit.dart';

/// What an empty smart playlist with a chord progression rule says.
void main() {
  final l10n = AppLocalizationsEn();

  String? reason(
    List<String> names, {
    SmartOp op = SmartOp.isAny,
    SmartSoFar? soFar,
    int waitingSongCount = 0,
    List<KnownProgression> progressions = const [],
  }) => SmartWording(l10n, progressions).noMatchReason(
    [SmartRule(field: SmartField.progression, op: op, values: names)],
    soFar,
    waitingSongCount: waitingSongCount,
    analysisText: l10n.smartAnalysisRunning,
  );

  test('songs still to come are not blamed on the analysis', () {
    expect(reason(['axis']), isNull);
    expect(
      reason(['axis'], soFar: SmartSoFar.progressions, waitingSongCount: 2),
      l10n.progressionWorkingOut,
    );
    expect(
      reason(['axis'], soFar: SmartSoFar.progressionsFailed, waitingSongCount: 2),
      startsWith('Suzu couldn’t work out the chord progressions of 2 songs'),
    );
    expect(reason(['axis'], soFar: SmartSoFar.analysis), l10n.smartAnalysisRunning);
  });

  test('a rule on names of another version of the app says so', () {
    expect(reason(['fromANewerApp']), l10n.progressionUnknownRule);
    expect(reason(['fromANewerApp', 'axis']), isNull);
    expect(reason(['fromANewerApp'], op: SmartOp.isNot), isNull);
  });

  test('a rule that has only deleted ones of the user says so, for "is" and "is not"', () {
    final kept = ownProgression('Rainy day', ['1', '4', '6m']).asKnown;
    for (final op in [SmartOp.isAny, SmartOp.isNot]) {
      for (final soFar in [null, SmartSoFar.progressions]) {
        expect(
          reason(['own-gone', 'own-gone2'], op: op, soFar: soFar, waitingSongCount: 2),
          l10n.progressionDeletedRule,
        );
      }
      expect(reason(['own-gone', kept.name], op: op, progressions: [kept]), isNull);
      expect(reason(['own-gone', 'axis'], op: op), isNull);
    }
  });
}
