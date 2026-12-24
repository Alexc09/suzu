import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/config/tuning.dart';
import '../../data/providers.dart';
import 'search_engine.dart';

/// Where the Search tab's index lives and its queries run.
abstract interface class SearchBackend {
  /// Builds the index from [source], replacing the one before. Searches sent after this call
  /// use the new index.
  Future<void> load(SearchSource source);

  /// Runs [request]. Completes with null when a newer request of the same kind (main results or
  /// lyrics) replaced it before it ran, or when nothing is loaded yet.
  Future<SearchResults?> search(SearchRequest request);

  void dispose();
}

/// The index in a long-lived background isolate: built once per library change, queried there,
/// so typing never scans the library on the UI thread. While a query runs, only the newest
/// waiting query of each kind is kept; older ones complete with null without running.
class IsolateSearchBackend implements SearchBackend {
  IsolateSearchBackend(this._tuning);

  final SearchTuning _tuning;
  final ReceivePort _replies = ReceivePort();
  Future<SendPort?>? _worker;

  /// The isolate's port, or null when [dispose] came before it had started.
  final Completer<SendPort?> _ready = Completer();
  Isolate? _isolate;
  bool _isDisposed = false;
  int _nextId = 0;
  final Map<int, Completer<Object?>> _pending = {};

  /// Per kind (true: lyrics): the query running now, and the newest one waiting.
  final Map<bool, bool> _isRunning = {};
  final Map<bool, (SearchRequest, Completer<SearchResults?>)> _waiting = {};

  Future<SendPort?> _start() => _worker ??= () async {
    _replies.listen((message) {
      if (message is SendPort) {
        _ready.complete(message);
      } else if (message case (final int id, final Object? result)) {
        _pending.remove(id)?.complete(result);
      } else if (message case (
        final int id,
        final String error,
        final String stack,
      )) {
        _pending.remove(id)?.completeError(error, StackTrace.fromString(stack));
      }
    });
    final isolate = await Isolate.spawn(_runWorker, _replies.sendPort);
    if (_isDisposed) {
      isolate.kill(priority: Isolate.immediate);
    } else {
      _isolate = isolate;
    }
    return _ready.future;
  }();

  Future<Object?> _send(Object message) async {
    final port = await _start();
    if (_isDisposed || port == null) return null;
    final id = _nextId++;
    final reply = Completer<Object?>();
    _pending[id] = reply;
    port.send((id, message));
    return reply.future;
  }

  @override
  Future<void> load(SearchSource source) async {
    if (_isDisposed) return;
    await _send(_Load(source, _tuning));
  }

  @override
  Future<SearchResults?> search(SearchRequest request) {
    if (_isDisposed) return Future.value();
    final kind = request.isLyrics;
    final result = Completer<SearchResults?>();
    if (_isRunning[kind] ?? false) {
      _waiting.remove(kind)?.$2.complete(null); // replaced before it ran
      _waiting[kind] = (request, result);
    } else {
      _run(request, result);
    }
    return result.future;
  }

  void _run(SearchRequest request, Completer<SearchResults?> result) {
    final kind = request.isLyrics;
    _isRunning[kind] = true;
    _send(request)
        .then(
          (reply) => result.complete(reply as SearchResults?),
          onError: result.completeError,
        )
        .whenComplete(() {
          _isRunning[kind] = false;
          final next = _waiting.remove(kind);
          if (next != null && !_isDisposed) _run(next.$1, next.$2);
        });
  }

  @override
  void dispose() {
    _isDisposed = true;
    _isolate?.kill(priority: Isolate.immediate);
    _replies.close();
    if (!_ready.isCompleted) _ready.complete(null);
    for (final reply in _pending.values) {
      reply.complete(null);
    }
    _pending.clear();
    for (final (_, result) in _waiting.values) {
      result.complete(null);
    }
    _waiting.clear();
  }
}

class _Load {
  const _Load(this.source, this.tuning);
  final SearchSource source;
  final SearchTuning tuning;
}

/// The background isolate: keeps one [SearchCatalog] and answers requests in order.
void _runWorker(SendPort replies) {
  final requests = ReceivePort();
  replies.send(requests.sendPort);
  SearchCatalog? catalog;
  requests.listen((message) {
    final (int id, Object request) = message as (int, Object);
    try {
      switch (request) {
        case _Load(:final source, :final tuning):
          catalog = SearchCatalog(source, tuning);
          replies.send((id, null));
        case SearchRequest():
          replies.send((id, catalog?.search(request)));
      }
    } catch (error, stack) {
      replies.send((id, '$error', '$stack'));
    }
  });
}

/// The index on the calling thread, for widget tests: a background isolate never finishes inside
/// a widget test's fake clock. Answers at once (synchronous futures).
class SameThreadSearchBackend implements SearchBackend {
  SameThreadSearchBackend(this._tuning);

  final SearchTuning _tuning;
  SearchCatalog? _catalog;

  @override
  Future<void> load(SearchSource source) {
    _catalog = SearchCatalog(source, _tuning);
    return SynchronousFuture(null);
  }

  @override
  Future<SearchResults?> search(SearchRequest request) =>
      SynchronousFuture(_catalog?.search(request));

  @override
  void dispose() {}
}

/// The Search page's backend: one background isolate from the page's first index until the page
/// closes (each opening builds a new index anyway). Widget tests override this with
/// [SameThreadSearchBackend].
final searchBackendProvider = Provider.autoDispose<SearchBackend>((ref) {
  final backend = IsolateSearchBackend(ref.watch(tuningProvider).search);
  ref.onDispose(backend.dispose);
  return backend;
});
