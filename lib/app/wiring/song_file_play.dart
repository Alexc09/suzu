import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/config/tuning.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/providers.dart';
import '../../data/sound/effects_controller.dart';
import '../../data/sound/sound_saves.dart';
import '../../features/library_scan/library_scan_view_model.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/song_file/song_file_state.dart';
import '../../features/sound/sound_view_model.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';
import 'now_playing_front.dart';
import 'player_wiring.dart';
import 'song_file_wiring.dart';

/// What Play switched off, and how it was before.
typedef _SwitchedOff = ({
  EffectsSnapshot before,
  bool wereEffectsPlaying,
  SpeedPitch speedPitchLeft,
  SoundContent soundLeft,

  /// The output whose equalizer was switched off; null when none was.
  String? equalizerOutputId,
  String? message,
});

/// Play on "Saved": plays the new file without the effects, speed, pitch and equalizer that are in
/// it already, else they would be heard twice. Undo works as long as its message shows, also when
/// the sheet and the player are closed.
class SongFilePlay {
  SongFilePlay(this._ref);

  final Ref _ref;
  int _latest = 0;

  Future<void> play(SongFileSaved saved) async {
    final latest = ++_latest;
    final songId = await _songIdOf(saved.mediaStoreId);
    if (latest != _latest) return;
    if (songId == null) return _tellCannotPlay();
    // All of it before the file starts: not even its first moment has the old sound.
    final off = await _switchOff(hasEqualizer: saved.hasEqualizer);
    try {
      await _ref
          .read(playerControllerProvider.notifier)
          .playFromLibrary(songId, listName: wholeLibraryNameOf(_ref));
    } on Object catch (error) {
      debugPrint('Could not play the new song file: $error');
      await _undo(off);
      return _tellCannotPlay();
    }
    final navigator = _key.currentState;
    if (navigator == null) return;
    showNowPlaying(navigator, isOpen: _ref.read(nowPlayingObserverProvider).isOpen);
    if (off.message case final message?) {
      showRootSnackBar(_key, message: message, onUndo: () => _undo(off));
    }
  }

  /// The song in the library, after a scan when it is not there yet.
  Future<int?> _songIdOf(int? mediaStoreId) async {
    if (mediaStoreId == null) return null;
    Future<int?> find() async =>
        (await _ref
                .read(databaseProvider)
                .songQueries
                .presentSongOfFile(mediaStoreId: mediaStoreId, fileName: '', sizeBytes: 0))
            ?.id;
    try {
      final songId = await find();
      if (songId != null) return songId;
      await _ref.read(libraryScanProvider.notifier).scanAfterChange();
      return await find();
    } on Object catch (error) {
      debugPrint('Could not look for the new song file: $error');
      return null;
    }
  }

  Future<_SwitchedOff> _switchOff({required bool hasEqualizer}) async {
    final effects = _ref.read(effectsProvider.notifier);
    final summary = _ref.read(effectsSummaryProvider);
    final before = effects.snapshot;
    // First the speed and pitch: the user's own are then normal when the sound's go.
    await _setSpeedPitch(_normal(before.speedPitch));
    if (summary.isPlaying) await _setEffectsOn(isOn: false);
    final equalizerOutputId = hasEqualizer ? await _switchEqualizerOff() : null;
    return (
      before: before,
      wereEffectsPlaying: summary.isPlaying,
      speedPitchLeft: _ref.read(speedPitchProvider),
      soundLeft: effects.content,
      equalizerOutputId: equalizerOutputId,
      message: _message(
        hadEffects: summary.isPlaying && summary.effects.isNotEmpty,
        hadSpeedPitch: !before.speedPitch.isNormal,
        hadEqualizer: equalizerOutputId != null,
      ),
    );
  }

  /// Neither the sound's speed and pitch nor the user's own. The sound keeps its own for later.
  static SpeedPitch _normal(SpeedPitch value) {
    final next = value
        .withLoansPlaying(false)
        .withOwnSpeed(SpeedPitchTuning.normalSpeed, areLoansPlaying: false);
    // A pitch that follows the speed is normal by now.
    return next.isPitchNormal
        ? next
        : next.withOwnPitch(
            SpeedPitchTuning.normalPitchSemitones.toDouble(),
            areLoansPlaying: false,
          );
  }

  String? _message({
    required bool hadEffects,
    required bool hadSpeedPitch,
    required bool hadEqualizer,
  }) {
    if (_key.currentContext == null) return null;
    final AppLocalizations l10n = appL10nOf(_key);
    return switch ((hadEffects, hadSpeedPitch, hadEqualizer)) {
      (true, _, false) => l10n.songFileEffectsOff,
      (true, _, true) => l10n.songFilePlayEffectsEqualizerOff,
      (false, true, false) => l10n.songFilePlaySpeedPitchNormal,
      (false, true, true) => l10n.songFilePlaySpeedPitchEqualizerOff,
      (false, false, true) => l10n.songFilePlayEqualizerOff,
      (false, false, false) => null,
    };
  }

  /// Brings back only what the user has not changed since. The song that plays goes on.
  Future<void> _undo(_SwitchedOff off) async {
    final effects = _ref.read(effectsProvider.notifier);
    final isSoundSame = effects.content == off.soundLeft;
    final isOn = _ref.read(effectsProvider).effects.isOn || (off.wereEffectsPlaying && isSoundSame);
    await _setSpeedPitch(
      _broughtBack(
        off,
        now: _ref.read(speedPitchProvider),
        isSoundSame: isSoundSame,
      ).withLoansPlaying(isOn),
    );
    if (off.wereEffectsPlaying && isSoundSame) await _setEffectsOn(isOn: true);
    if (off.equalizerOutputId case final id?) await _switchEqualizerOn(id);
  }

  /// The user's own speed and pitch, each only where it is still as Play left it. The sound's come
  /// back with them, unless it is another sound [now].
  static SpeedPitch _broughtBack(
    _SwitchedOff off, {
    required SpeedPitch now,
    required bool isSoundSame,
  }) {
    final before = off.before.speedPitch;
    final own = before.givenBack;
    final ownLeft = off.speedPitchLeft.givenBack;
    final ownNow = now.givenBack;
    final isSpeedSame = ownNow.speed == ownLeft.speed;
    final isPitchSame = ownNow.pitchSemitones == ownLeft.pitchSemitones;
    final isSwitchSame = ownNow.pitchFollowsSpeed == ownLeft.pitchFollowsSpeed;
    final speed = isSpeedSame ? own.speed : ownNow.speed;
    final pitchSemitones = isPitchSame ? own.pitchSemitones : ownNow.pitchSemitones;
    final pitchFollowsSpeed = isSwitchSame ? own.pitchFollowsSpeed : ownNow.pitchFollowsSpeed;
    return SpeedPitch(
      speed: speed,
      pitchSemitones: pitchSemitones,
      pitchFollowsSpeed: pitchFollowsSpeed,
    ).withLoansOf(
      SpeedPitch(
        speed: speed,
        pitchSemitones: pitchSemitones,
        speedLoan: (isSoundSame && isSpeedSame ? before : now).speedLoan,
        pitchLoan: (isSoundSame && isPitchSame ? before : now).pitchLoan,
        followLoan: (isSoundSame && isSwitchSame ? before : now).followLoan,
      ),
    );
  }

  Future<void> _setSpeedPitch(SpeedPitch value) =>
      _tryTo('set the speed and pitch', () => _ref.read(speedPitchProvider.notifier).change(value));

  Future<void> _setEffectsOn({required bool isOn}) {
    final effects = _ref.read(effectsProvider.notifier)..setOn(isOn: isOn);
    return effects.sent;
  }

  /// The equalizer of the output that plays now. Null when it changes nothing there.
  Future<String?> _switchEqualizerOff() async {
    String? outputId;
    await _tryTo('switch the equalizer off', () async {
      final output = (await _ref.read(soundServiceProvider).read()).activeOutput;
      if (output == null || !doesEqualizerChange(output.sound)) return;
      await _setEqualizerOn(output, isOn: false);
      outputId = output.id;
    });
    return outputId;
  }

  Future<void> _switchEqualizerOn(String outputId) => _tryTo('switch the equalizer on', () async {
    final output = (await _ref.read(soundServiceProvider).read()).outputById(outputId);
    // Forgotten since: saving it would bring it back.
    if (output == null || output.sound.isEqOn) return;
    await _setEqualizerOn(output, isOn: true);
  });

  Future<void> _setEqualizerOn(SoundOutput output, {required bool isOn}) async {
    final saves = _ref.read(soundSavesProvider.notifier);
    try {
      await _ref
          .read(soundServiceProvider)
          .save(output.copyWith(sound: output.sound.copyWith(isEqOn: isOn)));
      saves.worked(SoundSave.output);
    } on PlatformException catch (error) {
      // It plays all the same, so Undo has to bring the equalizer back.
      saves.failed(SoundSave.output, error);
    }
    // An open equalizer page would save its old copy with its next change.
    _ref.invalidate(soundViewModelProvider);
  }

  /// One part that fails does not keep the others, or the song, back.
  Future<void> _tryTo(String what, Future<void> Function() step) async {
    try {
      await step();
    } on Object catch (error) {
      debugPrint('Could not $what for the song file: $error');
    }
  }

  void _tellCannotPlay() {
    if (_key.currentContext == null) return;
    showRootSnackBar(_key, message: appL10nOf(_key).playerSongFailedNoTitle);
  }

  GlobalKey<NavigatorState> get _key => _ref.read(rootNavigatorKeyProvider);
}

final songFilePlayProvider = Provider<SongFilePlay>(SongFilePlay.new);
