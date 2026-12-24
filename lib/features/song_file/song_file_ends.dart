import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/song_file_service.dart';

/// How a save ended, for whoever tells the user.
@immutable
class SongFileEnd {
  const SongFileEnd(this.status, {this.search});

  final SongFileStatus status;

  /// The library is looking for the new file already.
  final Future<void>? search;
}

/// Whether the user can see a message now. The phone has said nothing yet when the app has just been
/// opened.
bool get isAppInFront =>
    (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) ==
    AppLifecycleState.resumed;

/// Decides who says how a save ended, so that exactly one does: the sheet that is open for that
/// song, else the app (`lib/app/wiring/song_file_end_messages.dart`). A sheet that closes before it
/// could say it hands the end over. Whoever has said it calls [SongFileService.closed]; until then
/// the phone's side tells the end again when the app is opened again.
class SongFileEnds {
  /// The song of each open sheet.
  final Map<Object, int> _sheets = {};
  final StreamController<SongFileEnd> _handedOver = StreamController.broadcast();

  void sheetOpened(Object sheet, int songId) => _sheets[sheet] = songId;

  void sheetClosed(Object sheet) => _sheets.remove(sheet);

  bool isShownInSheet(int songId) => _sheets.containsValue(songId);

  void handOver(SongFileEnd end) {
    if (!_handedOver.isClosed) _handedOver.add(end);
  }

  Stream<SongFileEnd> get handedOver => _handedOver.stream;

  void dispose() => unawaited(_handedOver.close());
}

final songFileEndsProvider = Provider<SongFileEnds>((ref) {
  final ends = SongFileEnds();
  ref.onDispose(ends.dispose);
  return ends;
});
