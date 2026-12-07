import 'dart:async';

import 'bridge/bridge.g.dart' as pg;
import 'contrast_service.dart';

/// [ContrastService] backed by the Kotlin ContrastBridge.
class PigeonContrastService implements ContrastService {
  PigeonContrastService({pg.ContrastHostApi? hostApi})
    : _hostApi = hostApi ?? pg.ContrastHostApi() {
    pg.ContrastEvents.setUp(_ContrastEventsReceiver(_changes.add));
  }

  final pg.ContrastHostApi _hostApi;
  final _changes = StreamController<bool>.broadcast();

  @override
  Stream<bool> watchHighContrastText() {
    late final StreamController<bool> values;
    StreamSubscription<bool>? changes;
    values = StreamController<bool>(
      onListen: () async {
        // Listens before it asks, so no change in between is lost.
        var hasChanged = false;
        changes = _changes.stream.listen((isOn) {
          hasChanged = true;
          values.add(isOn);
        });
        try {
          final isOn = await _hostApi.isHighContrastText();
          if (!hasChanged && !values.isClosed) values.add(isOn);
        } on Exception catch (error, stack) {
          if (!values.isClosed) values.addError(error, stack);
        }
      },
      onCancel: () async {
        await changes?.cancel();
        await values.close();
      },
    );
    return values.stream;
  }

  void dispose() {
    pg.ContrastEvents.setUp(null);
    _changes.close();
  }
}

class _ContrastEventsReceiver implements pg.ContrastEvents {
  _ContrastEventsReceiver(this._onChanged);

  final void Function(bool) _onChanged;

  @override
  void onHighContrastTextChanged(bool isOn) => _onChanged(isOn);
}
