import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

/// Lets go of the sound data when Android is short of memory. Android's signal also comes when the
/// app leaves the screen, so the data is loaded again at its next use. Read once by the main shell.
final memoryPressureProvider = Provider<void>((ref) {
  final observer = _MemoryPressureObserver(() => ref.read(soundRepositoryProvider).releaseMemory());
  WidgetsBinding.instance.addObserver(observer);
  ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
});

class _MemoryPressureObserver with WidgetsBindingObserver {
  _MemoryPressureObserver(this._onMemoryPressure);

  final VoidCallback _onMemoryPressure;

  @override
  void didHaveMemoryPressure() => _onMemoryPressure();
}
