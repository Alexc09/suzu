import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/settings/battery_helper_store.dart';
import '../../../platform/models.dart';
import '../../../platform/providers.dart';
import 'phone_maker.dart';

/// What the battery helper page shows.
@immutable
class BatteryHelperState {
  const BatteryHelperState({
    required this.batteryUse,
    required this.detectedMaker,
    required this.shownMaker,
  });

  /// Before the first read: the page shows "unknown" for a moment.
  static const BatteryHelperState loading = BatteryHelperState(
    batteryUse: BatteryUse.unknown,
    detectedMaker: PhoneMaker.other,
    shownMaker: PhoneMaker.other,
  );

  final BatteryUse batteryUse;

  /// The brand this phone reports.
  final PhoneMaker detectedMaker;

  /// The brand whose steps show: the one the user picked, else [detectedMaker].
  final PhoneMaker shownMaker;

  BatteryHelperState copyWith({
    BatteryUse? batteryUse,
    PhoneMaker? shownMaker,
  }) => BatteryHelperState(
    batteryUse: batteryUse ?? this.batteryUse,
    detectedMaker: detectedMaker,
    shownMaker: shownMaker ?? this.shownMaker,
  );

  @override
  bool operator ==(Object other) =>
      other is BatteryHelperState &&
      other.batteryUse == batteryUse &&
      other.detectedMaker == detectedMaker &&
      other.shownMaker == shownMaker;

  @override
  int get hashCode => Object.hash(batteryUse, detectedMaker, shownMaker);
}

/// Settings › Battery helper: reads the battery state and the phone's brand, keeps the brand the
/// user picks, and opens the system settings. The page calls [refresh] when the app comes back
/// from the Settings app, so the card shows the new state.
class BatteryHelperViewModel extends Notifier<BatteryHelperState> {
  PhoneMaker? _pickedMaker;

  @override
  BatteryHelperState build() {
    unawaited(_load());
    return BatteryHelperState.loading;
  }

  Future<void> _load() async {
    final pickedName = await ref
        .read(batteryHelperStoreProvider)
        .readPickedMaker();
    _pickedMaker ??= phoneMakerNamed(pickedName);
    if (ref.mounted) await refresh();
  }

  /// Reads the battery state again (it changes while the user is in the Settings app).
  Future<void> refresh() async {
    final info = await ref.read(batteryServiceProvider).read();
    if (!ref.mounted) return;
    final detected = phoneMakerOf(
      info.manufacturer,
      ref.read(tuningProvider).batteryHelper,
    );
    state = BatteryHelperState(
      batteryUse: info.batteryUse,
      detectedMaker: detected,
      shownMaker: _pickedMaker ?? detected,
    );
  }

  /// Shows [maker]'s steps, now and after a restart.
  Future<void> pickMaker(PhoneMaker maker) async {
    _pickedMaker = maker;
    state = state.copyWith(shownMaker: maker);
    await ref.read(batteryHelperStoreProvider).savePickedMaker(maker.name);
  }

  /// Opens the system battery settings. False when no settings screen could be opened.
  Future<bool> openBatterySettings() async {
    try {
      await ref.read(batteryServiceProvider).openBatterySettings();
      return true;
    } on PlatformException {
      return false;
    }
  }
}

final batteryHelperProvider =
    NotifierProvider.autoDispose<BatteryHelperViewModel, BatteryHelperState>(
      BatteryHelperViewModel.new,
    );
