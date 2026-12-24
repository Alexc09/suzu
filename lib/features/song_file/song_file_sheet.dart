import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/sheet_message.dart';
import 'song_file_form.dart';
import 'song_file_saving.dart';
import 'song_file_state.dart';
import 'song_file_view_model.dart';
import 'song_file_words.dart';

/// "Save as a song file" (design tonal-bounce.js): the form, then how the save goes on and ends.
/// What it shows of the rest of the app comes in from outside, because features never import each
/// other.
class SongFileSheet extends ConsumerStatefulWidget {
  const SongFileSheet({
    super.key,
    required this.source,
    required this.artist,
    required this.heard,
    required this.musicPlaces,
    required this.areEffectsOn,
    required this.onPlay,
    required this.onClosedWhileSaving,
  });

  final SongFileSource source;

  /// As shown under a song.
  final String artist;

  /// What goes into the file: "Slowed + reverb · speed 0.85× · pitch −2.8 st".
  final String heard;

  /// The folders Suzu looks for songs in, from Settings.
  final List<String> musicPlaces;

  /// Play then switches them off, and the sheet says so.
  final bool areEffectsOn;

  /// Play, after a save. The sheet is closed already.
  final ValueChanged<SongFileSaved> onPlay;

  /// The sheet was closed, by Close or by a swipe, and the save goes on.
  final VoidCallback onClosedWhileSaving;

  @override
  ConsumerState<SongFileSheet> createState() => _SongFileSheetState();
}

class _SongFileSheetState extends ConsumerState<SongFileSheet> {
  final _message = SheetMessage();

  /// Cancel was tapped while this file was being saved.
  String? _cancelledFile;

  SongFileViewModel get _model => ref.read(songFileViewModelProvider(widget.source).notifier);

  void _onPhase(SongFilePhase? before, SongFilePhase now) {
    if (now is SongFileSaving) return;
    final stopped = _cancelledFile;
    _cancelledFile = null;
    if (stopped == null || before is! SongFileSaving || now is! SongFileForm) return;
    _message.show(context, message: AppLocalizations.of(context).songFileStopped(stopped));
  }

  void _cancelSave(String fileName) {
    _cancelledFile = fileName;
    _model.cancel();
  }

  void _close() => Navigator.of(context).pop();

  void _onClosed(ScaffoldMessengerState? page) {
    if (page != null) _message.moveToPage(page);
    if (ref.read(songFileViewModelProvider(widget.source)).phase is SongFileSaving) {
      widget.onClosedWhileSaving();
    }
  }

  @override
  void dispose() {
    _message.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = songFileViewModelProvider(widget.source);
    ref.listen(provider.select((state) => state.phase), _onPhase);
    final state = ref.watch(provider);
    final page = ScaffoldMessenger.maybeOf(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _onClosed(page);
      },
      child: switch (state.phase) {
        SongFileForm() => SongFileFormView(
          state: state,
          model: _model,
          subtitle: AppLocalizations.of(
            context,
          ).songFileSubtitle(widget.source.title, widget.artist),
          heard: widget.heard,
          musicPlaces: widget.musicPlaces,
          onCancel: _close,
        ),
        final SongFileSaving saving => SongFileSavingView(
          saving: saving,
          onCancel: () => _cancelSave(saving.fileName),
          onClose: _close,
        ),
        final SongFileSaved saved => SongFileSavedView(
          saved: saved,
          folder: state.folderLabel,
          isInLibrary: state.isInLibrary(widget.musicPlaces),
          areEffectsOn: widget.areEffectsOn,
          onDone: _close,
          onPlay: () {
            _close();
            widget.onPlay(saved);
          },
        ),
        final SongFileFailed failed => SongFileFailedView(
          problem: failed.problem,
          message: SongFileWords(AppLocalizations.of(context)).failure(failed, state),
          onCancel: _close,
          onTryAgain: _model.tryAgain,
        ),
      },
    );
  }
}
