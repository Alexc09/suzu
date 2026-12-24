import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/sheet_message.dart';
import '../../platform/song_file_service.dart';
import 'song_file_ends.dart';
import 'song_file_form.dart';
import 'song_file_notifications.dart';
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
    required this.isInLibrary,
    required this.areEffectsOn,
    required this.onPlay,
    required this.onClosedWhileSaving,
  });

  final SongFileSource source;

  /// As shown under a song.
  final String artist;

  /// What goes into the file: "Slowed + reverb · speed 0.85× · pitch −2.8 st".
  final String heard;

  /// From the places and the ticked folders in Settings.
  final SongFileFolderCheck isInLibrary;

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

  /// A save that ended while the user was in another app is seen when they come back.
  late final AppLifecycleListener _lifecycle;

  SongFileViewModel get _model => ref.read(songFileViewModelProvider(widget.source).notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _tellSeen);
  }

  void _onPhase(SongFilePhase? before, SongFilePhase now) {
    if (now case SongFileForm(stoppedFile: final stopped?)) {
      _message.show(context, message: AppLocalizations.of(context).songFileStopped(stopped));
    }
    if (isAppInFront) _tellSeen();
  }

  void _tellSeen() {
    final isEndShown = switch (ref.read(songFileViewModelProvider(widget.source)).phase) {
      SongFileSaved() || SongFileForm(stoppedFile: _?) => true,
      _ => false,
    };
    if (isEndShown) _model.endSeen();
  }

  void _close() => Navigator.of(context).pop();

  void _onClosed(ScaffoldMessengerState? page) {
    if (page != null) _message.moveToPage(page);
    if (_model.sheetClosed()) widget.onClosedWhileSaving();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _message.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = songFileViewModelProvider(widget.source);
    ref.listen(provider.select((state) => state.phase), _onPhase);
    // There is nothing to type, and the keyboard would hide why.
    ref.listen(provider.select((state) => state.plan?.problem == SongFileProblem.notSupported), (
      _,
      isRefused,
    ) {
      if (isRefused) FocusManager.instance.primaryFocus?.unfocus();
    });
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
          isInLibrary: widget.isInLibrary,
          onCancel: _close,
        ),
        final SongFileSaving saving => SongFileSavingView(
          saving: saving,
          hasNotifications: ref.watch(songFileNotificationsProvider),
          onCancel: _model.cancel,
          onClose: _close,
        ),
        final SongFileSaved saved => SongFileSavedView(
          saved: saved,
          folder: state.folderLabel,
          isInLibrary: widget.isInLibrary(state.folder),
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
