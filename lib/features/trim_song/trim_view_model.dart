import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config/tuning.dart' show TrimSongTuning;
import '../../data/database/app_database.dart';
import '../../data/logic/guessed_length.dart';
import '../../data/providers.dart';
import '../../data/settings/settings_providers.dart';
import '../../platform/providers.dart';
import '../../platform/trim_service.dart';
import 'trim_selection.dart';
import 'trim_song_seams.dart';
import 'trim_viewport.dart';
import 'waveform_bars.dart';

/// What the page shows under the song's name.
enum TrimPageView { reading, unreadable, unsupported, androidTooOld, ready }

/// Which preview plays now: from the start handle, from a tapped place, or the last seconds.
enum TrimPreviewKind { none, fromStart, fromPoint, last }

@immutable
class TrimSongState {
  const TrimSongState({
    this.view = TrimPageView.reading,
    this.song,
    this.info,
    this.bars,
    this.selection,
    this.viewport,
    this.playheadMs = 0,
    this.preview = TrimPreviewKind.none,
    this.sound,
    this.isSaving = false,
  });

  final TrimPageView view;
  final Song? song;
  final TrimFileInfo? info;

  /// Set when [view] is ready, as are [selection] and [viewport].
  final WaveformBars? bars;
  final TrimSelection? selection;
  final TrimViewport? viewport;

  /// Where the preview is, or the handle that moved last.
  final double playheadMs;
  final TrimPreviewKind preview;

  /// The preview player's last start or pause of sound; null until it starts.
  final TrimPreviewMoment? sound;
  final bool isSaving;

  bool get isPreviewing => preview != TrimPreviewKind.none;

  /// Save is on only when a handle moved.
  bool get canSave => view == TrimPageView.ready && (selection?.isChanged ?? false) && !isSaving;

  TrimSongState copyWith({
    TrimPageView? view,
    Song? song,
    TrimFileInfo? info,
    WaveformBars? bars,
    TrimSelection? selection,
    TrimViewport? viewport,
    double? playheadMs,
    TrimPreviewKind? preview,
    TrimPreviewMoment? Function()? sound,
    bool? isSaving,
  }) => TrimSongState(
    view: view ?? this.view,
    song: song ?? this.song,
    info: info ?? this.info,
    bars: bars ?? this.bars,
    selection: selection ?? this.selection,
    viewport: viewport ?? this.viewport,
    playheadMs: playheadMs ?? this.playheadMs,
    preview: preview ?? this.preview,
    sound: sound == null ? this.sound : sound(),
    isSaving: isSaving ?? this.isSaving,
  );
}

/// A saved or failed trim, with what the message names.
class TrimSaveResult {
  const TrimSaveResult({required this.title, required this.oldDurationMs, required this.outcome});

  final String title;
  final int oldDurationMs;

  /// The message names its length, not the one the user chose: a cut can land a few hundredths of
  /// a second off (7.0 s comes out as 6.97 s), and the song lists show the saved length.
  final TrimOutcome outcome;
}

/// The Trim song page: reads the song's file facts and waveform, keeps the two handles and the
/// part in view, plays previews on the Kotlin preview player (pausing the app's player first,
/// queue untouched) and saves through [TrimService.trim] with the app's steps before and after
/// ([TrimSongSeams]).
class TrimSongViewModel extends Notifier<TrimSongState> {
  TrimSongViewModel(this.songId);

  final int songId;

  TrimService get _service => ref.read(trimServiceProvider);
  TrimSongTuning get _tuning => ref.read(tuningProvider).trimSong;
  TrimDecoders get _decoding => (perCore: _tuning.decodersPerCore, max: _tuning.maxDecoders);

  /// Whether the preview player may be playing (state can't be read while the page closes).
  bool _mayBePreviewing = false;

  /// Whether the view turns the page with the playhead: until the user scrolls or pinches.
  bool _isFollowing = false;

  /// The zoom buttons keep this handle in sight.
  TrimEdge _lastMoved = TrimEdge.start;

  /// A preview that stops this close to its end was played to the end.
  static const double _endToleranceMs = 500;

  /// The length to work with: a media store length that is clearly not the sound's would hide a
  /// part of the song, which a cut would then remove unseen.
  static int _lengthOf(TrimFileInfo info, TrimWaveformLevels waveform) =>
      isLengthGuessed(androidMs: info.durationMs, decodedMs: waveform.durationMs)
      ? waveform.durationMs
      : info.durationMs;

  @override
  TrimSongState build() {
    final service = ref.read(trimServiceProvider);
    final playing = service.previewPlaying.listen(_onSound);
    final ended = service.previewEnded.listen((_) => _onPreviewEnded());
    ref.onDispose(() {
      unawaited(playing.cancel());
      unawaited(ended.cancel());
      if (_mayBePreviewing) unawaited(service.stopPreview());
    });
    unawaited(_load());
    return const TrimSongState();
  }

  /// "Try again" after the song could not be read.
  Future<void> retry() {
    state = state.copyWith(view: TrimPageView.reading);
    return _load();
  }

  Future<void> _load() async {
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (!ref.mounted || rows.isEmpty) return;
    final song = rows.single;
    state = state.copyWith(song: song);
    try {
      final info = await _service.readInfo(song.mediaStoreId);
      if (!ref.mounted) return;
      state = state.copyWith(info: info);
      if (!info.canChangeFiles || !info.isSupported) {
        state = state.copyWith(
          view: info.canChangeFiles ? TrimPageView.unsupported : TrimPageView.androidTooOld,
        );
        return;
      }
      final waveform = await _service.loadWaveform(song.mediaStoreId, decoding: _decoding);
      if (!ref.mounted) return;
      final durationMs = _lengthOf(info, waveform);
      state = state.copyWith(
        view: TrimPageView.ready,
        bars: WaveformBars(waveform),
        selection: TrimSelection.whole(durationMs, stepMs: _tuning.smallStepMs),
        viewport: TrimViewport.whole(
          durationMs: durationMs,
          closestMs: _tuning.closestViewSeconds * Duration.millisecondsPerSecond,
        ),
      );
    } on Exception catch (error) {
      debugPrint('Trim song: could not read song $songId: $error');
      if (ref.mounted) state = state.copyWith(view: TrimPageView.unreadable);
    }
  }

  // ---------- the kept part ----------

  void dragEdge(TrimEdge edge, double ms) =>
      _select(state.selection?.withEdge(edge, ms), moved: edge);

  /// A fine-tune button or a screen reader's step: also brings the handle into view.
  void nudge(TrimEdge edge, int deltaMs) {
    final selection = state.selection;
    final viewport = state.viewport;
    if (selection == null || viewport == null || state.isSaving) return;
    final moved = selection.withEdge(edge, (selection.msOf(edge) + deltaMs).toDouble());
    state = state.copyWith(viewport: viewport.revealing(moved.msOf(edge)));
    _select(moved, moved: edge);
  }

  /// Puts the kept part [deltaMs] away from where it was at [from].
  void moveKept(TrimSelection from, double deltaMs) => _select(from.movedBy(deltaMs));

  /// The second finger cancels what the first one dragged.
  void restore(TrimSelection selection, double playheadMs) {
    if (state.isSaving) return;
    state = state.copyWith(selection: selection, playheadMs: playheadMs);
  }

  /// Moving a handle stops the preview, and the playhead goes to the handle.
  void _select(TrimSelection? selection, {TrimEdge? moved}) {
    if (selection == null || state.isSaving) return;
    unawaited(stopPreview());
    if (moved != null) _lastMoved = moved;
    state = state.copyWith(
      selection: selection,
      playheadMs: selection.msOf(moved ?? TrimEdge.start).toDouble(),
    );
  }

  // ---------- the part in view ----------

  /// The user scrolled or zoomed with a finger (or the strip).
  void showByHand(TrimViewport viewport) {
    _isFollowing = false;
    state = state.copyWith(viewport: viewport);
  }

  /// A frame of a zoom button's move, or a held handle scrolling on.
  void show(TrimViewport viewport) => state = state.copyWith(viewport: viewport);

  /// Pressing a zoom button: round the playhead while playing, else round the handle that moved
  /// last.
  TrimZoomMove? zoomMove({required bool isZoomingIn}) {
    final viewport = state.viewport;
    final selection = state.selection;
    if (viewport == null || selection == null) return null;
    return TrimZoomMove(
      viewport,
      aroundMs: state.isPreviewing ? state.playheadMs : selection.msOf(_lastMoved).toDouble(),
      isZoomingIn: isZoomingIn,
    );
  }

  // ---------- previews ----------

  /// The two buttons: starts [kind], or stops it when it is playing now. "Play" also stops a
  /// preview started by a tap on the waveform.
  Future<void> togglePreview(TrimPreviewKind kind) {
    final playing = state.preview;
    final isPlaying =
        playing == kind ||
        (kind == TrimPreviewKind.fromStart && playing == TrimPreviewKind.fromPoint);
    final selection = state.selection;
    if (isPlaying || selection == null) return stopPreview();
    final fromMs = kind == TrimPreviewKind.last
        ? selection.lastSecondsFromMs(_tuning.previewLastSeconds)
        : selection.startMs;
    return _play(kind, fromMs);
  }

  /// A tap inside the kept part.
  Future<void> playFrom(double ms) async {
    final selection = state.selection;
    if (selection == null) return;
    await _play(TrimPreviewKind.fromPoint, ms.round().clamp(selection.startMs, selection.endMs));
  }

  Future<void> _play(TrimPreviewKind kind, int fromMs) async {
    final song = state.song;
    final selection = state.selection;
    if (song == null || selection == null || state.isSaving) return;
    _isFollowing = true;
    _mayBePreviewing = true;
    state = state.copyWith(
      preview: kind,
      sound: () => null,
      playheadMs: fromMs.toDouble(),
      viewport: state.viewport?.startingAt(fromMs.toDouble()),
    );
    final player = ref.read(playerServiceProvider);
    if (player.state.isPlaying) await player.pause();
    // Stopped, or another preview started, while the app's player paused.
    if (!ref.mounted || state.preview != kind || state.playheadMs != fromMs) return;
    await _service.startPreview(song.mediaStoreId, fromMs: fromMs, toMs: selection.endMs);
  }

  Future<void> stopPreview() async {
    if (!state.isPreviewing) return;
    _mayBePreviewing = false;
    state = state.copyWith(preview: TrimPreviewKind.none, sound: () => null);
    await _service.stopPreview();
  }

  void _onSound(TrimPreviewMoment moment) {
    if (ref.mounted && state.isPreviewing) state = state.copyWith(sound: () => moment);
  }

  void _onPreviewEnded() {
    _mayBePreviewing = false;
    final selection = state.selection;
    if (selection == null || !state.isPreviewing) return;
    final isPlayedOut = selection.endMs - state.playheadMs < _endToleranceMs;
    state = state.copyWith(
      preview: TrimPreviewKind.none,
      sound: () => null,
      playheadMs: isPlayedOut ? selection.endMs.toDouble() : null,
    );
  }

  /// The preview is at [ms] now: moves the playhead and turns the page.
  void movePlayhead(double ms) {
    final selection = state.selection;
    if (selection == null || !state.isPreviewing) return;
    final playheadMs = ms.clamp(selection.startMs, selection.endMs).toDouble();
    if (playheadMs == state.playheadMs) return;
    state = state.copyWith(
      playheadMs: playheadMs,
      viewport: _isFollowing ? state.viewport?.following(playheadMs) : null,
    );
  }

  // ---------- saving ----------

  /// Cuts the file. The page may close while this runs; the result still arrives.
  Future<TrimSaveResult?> save() async {
    final song = state.song;
    final selection = state.selection;
    if (song == null || selection == null || !state.canSave) return null;
    final isGuessed = state.info?.durationMs != selection.durationMs;
    final keepAlive = ref.keepAlive();
    final seams = ref.read(trimSongSeamsProvider);
    final unfinished = ref.read(unfinishedTrimsStoreProvider);
    try {
      await stopPreview();
      state = state.copyWith(isSaving: true);
      // No scan between the cut and the row's new length: it would take the shorter file for
      // another song, and one that listed the files before would put the old length back.
      final outcome = await ref.read(libraryRepositoryProvider).oneAtATime(() async {
        // For a scan after the app was closed in here. It stays when a step throws: the file may be
        // cut then.
        final earlier = await unfinished.note(song.path, (
          lengthMs: selection.keptMs,
          isLengthGuessed: isGuessed,
          cutStartMs: selection.startMs,
        ));
        final outcome = await _cut(song, selection, seams);
        if (outcome.isSaved) {
          try {
            await seams.afterTrim(songId, outcome);
          } on Exception catch (error) {
            // The file is cut all the same. The note stays, and the next scan reads the new length.
            debugPrint('Could not store what a trim changed: $error');
            return outcome;
          }
        }
        if (!outcome.isSaved) {
          // A trim that left the file alone says nothing about an earlier one.
          await unfinished.note(song.path, earlier);
        } else if (outcome.isReadByAndroid) {
          await unfinished.note(song.path, null);
        } else {
          // The row still has the old file's size, and the next scan needs the note. The lyrics are
          // moved already.
          await unfinished.note(song.path, (
            lengthMs: selection.keptMs,
            isLengthGuessed: isGuessed,
            cutStartMs: 0,
          ));
        }
        return outcome;
      });
      return TrimSaveResult(
        title: song.title,
        oldDurationMs: selection.durationMs,
        outcome: outcome,
      );
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
      keepAlive.close();
    }
  }

  /// Android's question and the cut come first; the player leaves the song only for the write, and
  /// goes back to it when the file stayed as it was.
  Future<TrimOutcome> _cut(Song song, TrimSelection selection, TrimSongSeams seams) async {
    Future<void> Function()? goBack;
    try {
      final outcome = await _service.trim(
        song.mediaStoreId,
        startMs: selection.startMs,
        endMs: selection.endMs,
        shownMs: selection.durationMs,
        decoding: _decoding,
        beforeWrite: () async => goBack = await seams.releaseSong(songId),
      );
      final isAsItWas = !outcome.isSaved && outcome.problem != TrimProblem.restoreFailed;
      if (isAsItWas) await goBack?.call();
      return outcome;
    } on Exception {
      await goBack?.call();
      rethrow;
    }
  }
}

final trimSongViewModelProvider = NotifierProvider.autoDispose
    .family<TrimSongViewModel, TrimSongState, int>(TrimSongViewModel.new);
