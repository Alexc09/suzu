import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/settings_group.dart';
import 'car_settings_view_model.dart';

/// Settings › Car and Bluetooth (design tonal-app.js › Settings): one switch, off by default.
class CarSection extends ConsumerWidget {
  const CarSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isOn = ref.watch(bluetoothAutoPlayProvider).value ?? false;
    return SettingsGroup(
      label: l10n.settingsGroupCar,
      children: [
        SettingsSwitchRow(
          icon: AppIcons.bluetooth,
          title: l10n.settingsBluetoothAutoPlay,
          value: isOn,
          onChanged: ref.read(bluetoothAutoPlayProvider.notifier).setOn,
        ),
      ],
    );
  }
}
