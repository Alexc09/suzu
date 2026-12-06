import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../platform/models.dart';
import 'battery_helper_view_model.dart';
import 'battery_status_card.dart';
import 'battery_steps.dart';
import 'battery_still_stops.dart';

/// Settings › Battery helper (design `renderBattery`): why music can stop, the app's battery
/// state, a button to the system settings, steps for the phone's brand, and how to check.
/// The state is read again each time the app comes back, for example from the Settings app.
class BatteryHelperPage extends ConsumerStatefulWidget {
  const BatteryHelperPage({super.key});

  @override
  ConsumerState<BatteryHelperPage> createState() => _BatteryHelperPageState();
}

class _BatteryHelperPageState extends ConsumerState<BatteryHelperPage> {
  /// Whether the folded steps are open (Unrestricted only); page-only state, not saved.
  bool _isStepsOpen = false;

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
    final isOpened = await ref.read(batteryHelperProvider.notifier).openBatterySettings();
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
    // Design: when Android already lets the app run, the button is outlined and the steps fold
    // away under "Still stops? See the steps". Restricted has the button inside its red card.
    final isFine = state.batteryUse == BatteryUse.unrestricted;
    final hasButtonInCard = state.batteryUse == BatteryUse.restricted;
    final steps = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasButtonInCard)
          // Design: the red card's 16 px bottom margin, then "Steps for your phone".
          const SizedBox(height: AppSpacing.lg)
        else
          // Design: the card's 16 bottom margin plus the button row's 16 top padding
          // (tonal-settings.css:12, 48).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              AppSpacing.lg * 2,
              AppSpacing.listSide,
              AppSpacing.sm,
            ),
            child: PillButton(
              label: l10n.batteryOpenSettings,
              icon: AppIcons.openInNew,
              style: isFine ? PillButtonStyle.outline : PillButtonStyle.filled,
              onPressed: _openSettings,
            ),
          ),
        BatterySteps(shownMaker: state.shownMaker, onPickMaker: viewModel.pickMaker),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.batteryHelperTitle, style: context.appText.pageBarTitle),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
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
            child: BatteryStatusCard(batteryUse: state.batteryUse, onOpenSettings: _openSettings),
          ),
          if (isFine) ...[
            BatteryStillStopsRow(
              isOpen: _isStepsOpen,
              onToggle: () => setState(() => _isStepsOpen = !_isStepsOpen),
            ),
            if (AppMotion.isReduced(context))
              _isStepsOpen ? steps : const SizedBox.shrink()
            else
              AnimatedSize(
                duration: AppMotion.standard.settleDuration,
                curve: AppMotion.standard.curve,
                alignment: Alignment.topCenter,
                child: _isStepsOpen ? steps : const SizedBox(width: double.infinity),
              ),
          ] else
            steps,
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
