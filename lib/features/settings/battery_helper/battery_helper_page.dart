import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import 'battery_helper_view_model.dart';
import 'battery_status_card.dart';
import 'battery_steps.dart';

/// Settings › Battery helper (design `renderBattery`): why music can stop, the app's battery
/// state, a button to the system settings, steps for the phone's brand, and how to check.
/// The state is read again each time the app comes back, for example from the Settings app.
class BatteryHelperPage extends ConsumerStatefulWidget {
  const BatteryHelperPage({super.key});

  @override
  ConsumerState<BatteryHelperPage> createState() => _BatteryHelperPageState();
}

class _BatteryHelperPageState extends ConsumerState<BatteryHelperPage> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => ref.read(batteryHelperProvider.notifier).refresh(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // Starts listening.
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openSettings() async {
    final l10n = AppLocalizations.of(context);
    final isOpened = await ref
        .read(batteryHelperProvider.notifier)
        .openBatterySettings();
    if (!isOpened && mounted) {
      showAppSnackBar(context, message: l10n.batteryOpenSettingsFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(batteryHelperProvider);
    final viewModel = ref.read(batteryHelperProvider.notifier);
    final muted = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(
          l10n.batteryHelperTitle,
          style: context.appText.pageBarTitle,
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xs,
              AppSpacing.textSide,
              AppSpacing.lg,
            ),
            child: Text(l10n.batteryHelperIntro, style: muted),
          ),
          Semantics(
            liveRegion: true,
            child: BatteryStatusCard(batteryUse: state.batteryUse),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              AppSpacing.lg,
              AppSpacing.listSide,
              AppSpacing.sm,
            ),
            child: PillButton(
              label: l10n.batteryOpenSettings,
              icon: AppIcons.openInNew,
              onPressed: _openSettings,
            ),
          ),
          BatterySteps(
            shownMaker: state.shownMaker,
            onPickMaker: viewModel.pickMaker,
          ),
          SettingsGroup(
            label: l10n.batteryCheckHeader,
            children: [
              SettingsRow(
                icon: AppIcons.lockIcon,
                title: l10n.batteryCheckLockTitle,
                subtitle: l10n.batteryCheckLockBody,
              ),
              SettingsRow(
                icon: AppIcons.batterySaver,
                title: l10n.batteryCheckSaverTitle,
                subtitle: l10n.batteryCheckSaverBody,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              0,
              AppSpacing.textSide,
              AppSpacing.lg,
            ),
            child: Text(
              l10n.batteryCredit,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
