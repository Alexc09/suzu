import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/player_failure_messages.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('the message names the song and says whether it was skipped', () {
    expect(
      songFailureMessage(l10n, 'Paper Lanterns', isSkipped: true),
      'Couldn’t play “Paper Lanterns”, so it was skipped.',
    );
    expect(
      songFailureMessage(l10n, 'Paper Lanterns', isSkipped: false),
      'Couldn’t play “Paper Lanterns”.',
    );
    expect(
      songFailureMessage(l10n, null, isSkipped: true),
      'Couldn’t play a song, so it was skipped.',
    );
  });

  test('each failure from the player is shown with the song title', () async {
    final player = FakePlayerService();
    addTearDown(player.dispose);
    final shown = <(SongFailure, String?)>[];
    final messages = PlayerFailureMessages(
      player: player,
      titleOf: (songId) async => songId == 7 ? 'Night Bus' : throw StateError('gone'),
      show: (failure, title) => shown.add((failure, title)),
    );
    addTearDown(messages.dispose);

    player.emitFailure(7);
    player.emitFailure(8, isSkipped: false);
    await pumpEventQueue();

    expect(shown, [
      (const SongFailure(songId: 7, isSkipped: true), 'Night Bus'),
      (const SongFailure(songId: 8, isSkipped: false), null),
    ]);
  });
}
