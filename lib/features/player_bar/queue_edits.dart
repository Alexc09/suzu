import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs everything that reads the queue and then changes it one after another. The queue lives in
/// the playback service, so between the read and the change another edit could slip in: it would be
/// lost, or the places read before would mean other songs.
class QueueEdits {
  Future<void>? _last;

  /// Runs [edit] after every edit asked for before it, also when one of them failed. With none
  /// running it starts now. [edit] must not wait for another [run]: that one waits for it.
  Future<T> run<T>(Future<T> Function() edit) {
    final earlier = _last;
    final result = earlier == null ? Future.sync(edit) : earlier.then((_) => edit());
    late final Future<void> ended;
    ended = result.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_last, ended)) _last = null;
    });
    _last = ended;
    return result;
  }
}

/// Shared by all that edits the queue: the player controller, Delete from phone and the pages that
/// change song files.
final queueEditsProvider = Provider<QueueEdits>((ref) => QueueEdits());
