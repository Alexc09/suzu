import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../platform/providers.dart';
import '../../platform/trim_service.dart';
import 'trim_selection.dart';
import 'trim_song_seams.dart';

/// How many slices the waveform has (the brief's 300–500; one slice is about 1 dp on a phone).
const int trimWaveformBins = 400;

/// Which preview plays now.
enum TrimPreviewKind { none, fromStart, last }

@immutable
class TrimSongState {
  const TrimSongState({
    this.isLoading = true,
    this.song,
    this.info,
    this.peaks,
    this.hasPeaksFailed = false,
    this.selection,
    this.preview = TrimPreviewKind.none,
    this.isSaving = false,
  });

  final bool isLoading;
  final Song? song;
  final TrimFileInfo? info;

  /// The waveform, null while it is worked out.
  final List<double>? peaks;
  final bool hasPeaksFailed;
  final TrimSelection? selection;
  final TrimPreviewKind preview;
  final bool isSaving;

  bool get isSupported => info?.isSupported ?? false;

  /// Save is on only when a handle moved (and the file type can be cut).
  bool get canSave => isSupported && (selection?.isChanged ?? false) && !isSaving;

  TrimSongState copyWith({
    bool? isLoading,
    Song? song,
    TrimFileInfo? info,
    List<double>? peaks,
    bool? hasPeaksFailed,
    TrimSelection? selection,
    TrimPreviewKind? preview,
    bool? isSaving,
  }) => TrimSongState(
    isLoading: isLoading ?? this.isLoading,
    song: song ?? this.song,
    info: info ?? this.info,
    peaks: peaks ?? this.peaks,
    hasPeaksFailed: hasPeaksFailed ?? this.hasPeaksFailed,
    selection: selection ?? this.selection,
    preview: preview ?? this.preview,
    isSaving: isSaving ?? this.isSaving,
  );
}

/// A saved or failed trim, with what the snackbar names.
class TrimSaveResult {
  const TrimSaveResult({
    required this.title,
    required this.oldDurationMs,
    required this.keptMs,
    required this.outcome,
  });

  final String title;
  final int oldDurationMs;

  /// The length the user chose. The saved file is within 0.1 s of it (an AAC cut lands on a
  /// frame, so 6.0 s can come out as 5.99 s), so the message says this, as the question did.
  final int keptMs;
  final TrimOutcome outcome;
}

/// The Trim song page: reads the song's file facts and waveform, keeps the two handles, plays
/// previews on the Kotlin preview player (pausing the app's player first, queue untouched) and
/// saves through [TrimService.trim] with the app's steps before and after ([TrimSongSeams]).
class TrimSongViewModel extends Notifier<TrimSongState> {
  TrimSongViewModel(this.songId);

  final int songId;

  TrimService get _service => ref.read(trimServiceProvider);

  /// Whether the preview player may be playing (state can't be read while the page closes).
  bool _mayBePreviewing = false;

  @override
  TrimSongState build() {
    final service = ref.read(trimServiceProvider);
    final ended = service.previewEnded.listen((_) {
      _mayBePreviewing = false;
      if (ref.mounted) state = state.copyWith(preview: TrimPreviewKind.none);
    });
    ref.onDispose(() {
      unawaited(ended.cancel());
      if (_mayBePreviewing) unawaited(service.stopPreview());
    });
    unawaited(_load());
    return const TrimSongState();
  }

  Future<void> _load() async {
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (!ref.mounted || rows.isEmpty) return;
    final song = rows.single;
    final TrimFileInfo info;
    try {
      info = await _service.readInfo(song.mediaStoreId);
    } on Exception catch (error) {
      debugPrint('Trim song: could not read song $songId: $error');
      if (ref.mounted) state = state.copyWith(isLoading: false, song: song, hasPeaksFailed: true);
      return;
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      isLoading: false,
      song: song,
      info: info,
      selection: TrimSelection.whole(info.durationMs),
    );
    if (!info.isSupported) return;
    try {
      final peaks = await _service.loadPeaks(song.mediaStoreId, trimWaveformBins);
      if (ref.mounted) state = state.copyWith(peaks: peaks);
    } on Exception catch (error) {
      debugPrint('Trim song: no waveform for song $songId: $error');
      if (ref.mounted) state = state.copyWith(hasPeaksFailed: true);
    }
  }

  void setStart(int ms) => _select(state.selection?.withStart(ms));

  void setEnd(int ms) => _select(state.selection?.withEnd(ms));

  void nudgeStart(int deltaMs) => setStart((state.selection?.startMs ?? 0) + deltaMs);

  void nudgeEnd(int deltaMs) => setEnd((state.selection?.endMs ?? 0) + deltaMs);

  void _select(TrimSelection? selection) {
    if (selection == null || state.isSaving) return;
    state = state.copyWith(selection: selection);
  }

  /// Starts [kind], or stops it when it is playing now.
  Future<void> togglePreview(TrimPreviewKind kind) async {
    final song = state.song;
    final selection = state.selection;
    if (song == null || selection == null) return;
    if (state.preview == kind) {
      state = state.copyWith(preview: TrimPreviewKind.none);
      _mayBePreviewing = false;
      await _service.stopPreview();
      return;
    }
    final player = ref.read(playerServiceProvider);
    if (player.state.isPlaying) await player.pause();
    final part = kind == TrimPreviewKind.last ? selection.previewLast : selection.previewFromStart;
    state = state.copyWith(preview: kind);
    _mayBePreviewing = true;
    await _service.startPreview(song.mediaStoreId, fromMs: part.fromMs, toMs: part.toMs);
  }

  /// Cuts the file. The page may close while this runs; the result still arrives.
  Future<TrimSaveResult?> save() async {
    final song = state.song;
    final selection = state.selection;
    if (song == null || selection == null || !state.canSave) return null;
    final keepAlive = ref.keepAlive();
    final seams = ref.read(trimSongSeamsProvider);
    try {
      state = state.copyWith(isSaving: true, preview: TrimPreviewKind.none);
      _mayBePreviewing = false;
      await _service.stopPreview();
      await seams.releaseSong(songId);
      final outcome = await _service.trim(
        song.mediaStoreId,
        startMs: selection.startMs,
        endMs: selection.endMs,
      );
      if (outcome.isSaved) await seams.afterTrim(songId, outcome);
      return TrimSaveResult(
        title: song.title,
        oldDurationMs: selection.durationMs,
        keptMs: selection.keptMs,
        outcome: outcome,
      );
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
      keepAlive.close();
    }
  }
}

final trimSongViewModelProvider = NotifierProvider.autoDispose
    .family<TrimSongViewModel, TrimSongState, int>(TrimSongViewModel.new);
