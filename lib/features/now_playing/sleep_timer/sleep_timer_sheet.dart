import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../platform/models.dart';
import 'sleep_timer.dart';

/// The name of a minutes choice, or of the time left: "30 minutes", "1 hour".
String sleepTimerChoiceName(AppLocalizations l10n, int minutes) =>
    minutes == Duration.minutesPerHour ? l10n.sleepTimerOneHour : l10n.sleepTimerMinutes(minutes);

/// Opens the Sleep timer sheet (design `openSleep`): 15, 30, 45 minutes, 1 hour, End of this
/// song, and "Turn off the timer" while it is on (with when the music stops under the title). A
/// pick closes the sheet and says what happens in a pop-up on [context] (Now playing), with Cancel.
Future<void> showSleepTimerSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (sheetContext) => _SleepTimerSheet(pageContext: context),
);

class _SleepTimerSheet extends ConsumerStatefulWidget {
  const _SleepTimerSheet({required this.pageContext});

  /// Where the pop-up shows after the sheet closes.
  final BuildContext pageContext;

  @override
  ConsumerState<_SleepTimerSheet> createState() => _SleepTimerSheetState();
}

class _SleepTimerSheetState extends ConsumerState<_SleepTimerSheet> {
  /// A timer picked here closes the sheet; its line under the title stays the same meanwhile.
  late final bool _wasOnAtOpen = ref.read(sleepTimerProvider).isOn;

  @override
  Widget build(BuildContext context) {
    final pageContext = widget.pageContext;
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final timer = ref.watch(sleepTimerProvider);
    final controller = ref.read(sleepTimerProvider.notifier);

    final minutesLeft = _wasOnAtOpen ? ref.watch(sleepTimerMinutesLeftProvider) : null;

    void done(String message, {bool canCancel = true}) {
      Navigator.of(context).pop();
      if (!pageContext.mounted) return;
      showAppSnackBar(
        pageContext,
        message: message,

        action: canCancel ? (label: l10n.sleepTimerCancel, onPressed: controller.turnOff) : null,
      );
    }

    Widget choice({
      required IconData icon,
      required String title,
      required bool isPicked,
      required VoidCallback onTap,
    }) => Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      child: OptionRow(
        icon: icon,
        title: title,
        isPicked: isPicked,
        isChoice: true,
        trailing: isPicked ? Icon(AppIcons.check, color: colors.primary) : null,
        onTap: onTap,
      ),
    );

    return BottomSheetFrame(
      title: l10n.sleepTimerTitle,
      subtitle: switch (minutesLeft) {
        final minutesLeft? => l10n.sleepTimerStopsIn(sleepTimerChoiceName(l10n, minutesLeft)),
        null when _wasOnAtOpen && timer is SleepTimerEndOfSong => l10n.sleepTimerStopsAfterSong,
        null => l10n.sleepTimerSubtitle,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsGroup(
            label: '',
            bottom: timer.isOn ? ActionRows.gapToCard : AppSpacing.lg,
            children: [
              for (final minutes in sleepTimerMinuteChoices)
                choice(
                  icon: AppIcons.timer,
                  title: sleepTimerChoiceName(l10n, minutes),
                  isPicked: timer is SleepTimerAfterMinutes && timer.minutes == minutes,
                  onTap: () {
                    controller.startMinutes(minutes);
                    done(l10n.sleepTimerStopsIn(sleepTimerChoiceName(l10n, minutes)));
                  },
                ),
              choice(
                icon: AppIcons.musicOff,
                title: l10n.sleepTimerEndOfSong,
                isPicked: timer is SleepTimerEndOfSong,
                onTap: () {
                  controller.startEndOfSong();
                  done(l10n.sleepTimerStopsAfterSong);
                },
              ),
            ],
          ),
          // An action on the list: a small outlined button under it (design 2026-12-21).
          if (timer.isOn)
            ListMoreButton(
              icon: AppIcons.timerOff,
              label: l10n.sleepTimerTurnOff,
              isInSheet: true,
              onPressed: () {
                controller.turnOff();
                done(l10n.sleepTimerOff, canCancel: false);
              },
            ),
        ],
      ),
    );
  }
}
