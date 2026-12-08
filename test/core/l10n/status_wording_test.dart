import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';

/// Wording fixes from review rounds 2 and 3 (R2-G06, R2-G08, R1-C16, R3-B04, R3-B06).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('the tag editor says "both" for 2 songs and "all N" from 3 (R2-G08)', () {
    expect(
      l10n.tagEditorMixedTitle(2),
      'Each song keeps its own title. Type only to give both the same one.',
    );
    expect(
      l10n.tagEditorMixedTitle(5),
      'Each song keeps its own title. Type only to give all 5 the same one.',
    );
    expect(l10n.tagEditorMixed('Rock, Pop', 2), endsWith('Type to set one value for both.'));
    expect(l10n.tagEditorMixed('Rock, Pop, Jazz', 3), endsWith('for all 3.'));
    expect(l10n.tagEditorForAll(2), 'For both songs');
    expect(l10n.tagEditorForAll(4), 'For all 4 songs');
  });

  test('the AI row names sound mixes whether on or off (R2-G06)', () {
    expect(l10n.settingsAiOnSubtitle, contains('sound mixes'));
    expect(l10n.settingsAiOffSubtitle, contains('sound mixes'));
  });

  test('the one-sentence AI on message ends without a full stop (C16)', () {
    expect(l10n.settingsAiOnSnack, isNot(endsWith('.')));
  });

  test('the album page\'s Edit tags button reads well for one song (R3-B06)', () {
    expect(l10n.tagEditorEditAlbumLabel(1), 'Edit tags for this song');
    expect(l10n.tagEditorEditAlbumLabel(4), 'Edit tags for all 4 songs');
  });

  test('the AI off snackbar lists what the Settings row lists (R3-B04)', () {
    expect(l10n.settingsAiOffSnack, 'AI features off. Tags, suggestions and sound mixes are hidden.');
    expect(l10n.settingsAiOffSubtitle, endsWith('Tags, suggestions and sound mixes are hidden.'));
  });
}
