import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/song_file/song_file_seam.dart';
import '../../core/widgets/sheet_message.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../features/song_file/song_file_ends.dart';
import '../../features/song_file/song_file_state.dart';
import '../../platform/providers.dart';
import '../../platform/song_file_service.dart';
import 'app_navigation.dart';
import 'song_file_play.dart';
import 'song_file_wiring.dart';

/// Says how a save of "Save as a song file" ended when its sheet is not open; an open sheet says it
/// itself ([SongFileEnds]). A save often ends while the user is in another app: the message waits
/// until Suzu is in front again. Read once by the main shell.
final songFileEndMessagesProvider = Provider<void>((ref) {
  if (!ref.watch(isSongFileServiceReadyProvider)) return;
  final ends = ref.watch(songFileEndsProvider);
  final files = ref.watch(songFileServiceProvider);
  final messages = _SongFileEndMessages(ref);
  final statuses = files.statuses.listen(
    (status) {
      messages.newest = status.isRunning ? null : status;
      if (status.isRunning || ends.isShownInSheet(status.songId)) return;
      unawaited(messages.tell(SongFileEnd(status)));
    },
    onError: (Object error, StackTrace stack) =>
        debugPrint('Song file status failed: $error\n$stack'),
  );
  final handedOver = ends.handedOver.listen((end) {
    messages.newest = end.status;
    unawaited(messages.tell(end));
  });
  final lifecycle = AppLifecycleListener(onResume: messages.showWaiting);
  ref.onDispose(statuses.cancel);
  ref.onDispose(handedOver.cancel);
  // An end that nobody has seen, from before the app was opened, is told once this asks.
  unawaited(_ask(files));
  ref.onDispose(lifecycle.dispose);
});

Future<void> _ask(SongFileService files) async {
  try {
    await files.status();
  } catch (error, stack) {
    debugPrint('Song file status could not be read: $error\n$stack');
  }
}

class _SongFileEndMessages {
  _SongFileEndMessages(this._ref);

  final Ref _ref;
  SheetMessage? _overSheet;

  /// The newest end, also one that a sheet says; null while a save runs. The phone's side keeps only
  /// that one, so the message of an older one must not let go of it.
  SongFileStatus? newest;

  /// Shows the message that came while Suzu was not in front; the newest one, if several did.
  VoidCallback? _waiting;

  GlobalKey<NavigatorState> get _key => _ref.read(rootNavigatorKeyProvider);

  Future<void> tell(SongFileEnd end) async {
    final status = end.status;
    if (status.isSaved) return _tellSaved(end);
    final l10n = _l10n;
    // Not said, so not let go: told again at the next opening.
    if (l10n == null) return;
    if (status.problem == null) return _show(status, l10n.songFileStopped(status.fileName));
    var isTriedAgain = false;
    _show(
      status,
      [
        l10n.songFileFailedMessage(status.fileName),
        // The one reason the user can do something about before Try again.
        if (status.problem == SongFileProblem.noSpace) l10n.songFileNoRoomTitle,
      ].join('\n'),
      action: (
        label: l10n.songFileTryAgain,
        onPressed: () {
          isTriedAgain = true;
          _tryAgain(status);
        },
      ),
      // Try again needs the finished file; the sheet lets go of it then.
      onClosed: () {
        if (!isTriedAgain) _letGo(status);
      },
    );
  }

  Future<void> _tellSaved(SongFileEnd end) async {
    final status = end.status;
    await (end.search ?? _findFile());
    final isInLibrary = await _isInLibrary(status);
    final l10n = _ref.mounted ? _l10n : null;
    if (l10n == null) return;
    if (!isInLibrary) {
      return _show(
        status,
        l10n.songFileSavedOutsideMessage(status.fileName, songFileFolderLabel(status.folder)),
      );
    }
    _show(
      status,
      l10n.songFileSavedMessage(status.fileName),
      // As in the sheet: only a file that Android knows can be played.
      action: status.savedMediaStoreId == null
          ? null
          : (label: l10n.play, onPressed: () => _play(status)),
    );
  }

  Future<void> _findFile() async {
    try {
      await _ref.read(findSavedSongFileProvider)?.call();
    } catch (error, stack) {
      debugPrint('The new song file could not be looked for: $error\n$stack');
    }
  }

  Future<bool> _isInLibrary(SongFileStatus status) async {
    if (!_ref.mounted) return false;
    try {
      final isInLibrary = await _ref.read(songFileFolderCheckProvider)();
      return isInLibrary(status.folder);
    } catch (error, stack) {
      debugPrint('The music folders could not be read: $error\n$stack');
      return false;
    }
  }

  void _play(SongFileStatus status) => unawaited(
    _ref
        .read(songFilePlayProvider)
        .play(
          SongFileSaved(
            fileName: status.fileName,
            bytes: status.savedBytes!,
            mediaStoreId: status.savedMediaStoreId,
            isFolderKnown: true,
            hasEqualizer: status.hasEqualizer,
          ),
        ),
  );

  void _tryAgain(SongFileStatus status) {
    final context = _key.currentContext;
    if (context == null) return;
    unawaited(
      openSongFileSheet(
        context,
        status.songId,
        failedSave: status,
        onPlay: (saved) => unawaited(_ref.read(songFilePlayProvider).play(saved)),
      ),
    );
  }

  /// The user has seen how the save ended.
  void _letGo(SongFileStatus end) {
    if (_ref.mounted && identical(end, newest)) unawaited(_tellClosed());
  }

  Future<void> _tellClosed() async {
    try {
      await _ref.read(songFileServiceProvider).closed();
    } catch (error, stack) {
      debugPrint('Song file could not be put away: $error\n$stack');
    }
  }

  AppLocalizations? get _l10n => switch (_key.currentContext) {
    null => null,
    final context => AppLocalizations.of(context),
  };

  /// Now, or when Suzu is in front again. [end] is let go once the message shows, or by [onClosed].
  void _show(
    SongFileStatus end,
    String message, {
    ({String label, VoidCallback onPressed})? action,
    VoidCallback? onClosed,
  }) {
    void show() {
      _showNow(message, action: action, onClosed: onClosed);
      if (onClosed == null) _letGo(end);
    }

    if (isAppInFront) return show();
    // One whose file the library looked for longer than the next save took is not the newest.
    if (_waiting == null || identical(end, newest)) _waiting = show;
  }

  void showWaiting() {
    final show = _waiting;
    _waiting = null;
    show?.call();
  }

  /// On the page, or over the sheet that is open: the page's messages lie under it.
  void _showNow(
    String message, {
    ({String label, VoidCallback onPressed})? action,
    VoidCallback? onClosed,
  }) {
    final navigator = _key.currentState!;
    _overSheet?.hide();
    _overSheet = null;
    if (_openSheetOf(navigator) case final sheet?) {
      final over = _overSheet = SheetMessage();
      return over.show(
        sheet,
        message: message,
        action: action,
        onClosed: () {
          over.hide();
          onClosed?.call();
        },
      );
    }
    final shown = showAppSnackBarOn(
      ScaffoldMessenger.of(navigator.context),
      message: message,
      action: action,
    );
    unawaited(shown.closed.then((_) => onClosed?.call()));
  }

  /// Inside the sheet, menu or question on top; null when a page is on top.
  static BuildContext? _openSheetOf(NavigatorState navigator) {
    Route<void>? top;
    navigator.popUntil((route) {
      top = route;
      return true;
    });
    return switch (top) {
      final PopupRoute<void> sheet => sheet.subtreeContext,
      _ => null,
    };
  }
}
