import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/colours_follow_song.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_theme_choice.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/whole_words.dart';
import 'app_settings_view_model.dart';

/// Opens the Theme list. A pick changes the app at once and the list stays open.
Future<void> showThemeSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const ThemeSheet());

String themeChoiceName(AppLocalizations l10n, AppThemeChoice choice) => switch (choice) {
  AppThemeChoice.system => l10n.settingsThemeSystem,
  AppThemeChoice.light => l10n.settingsThemeLight,
  AppThemeChoice.dark => l10n.settingsThemeDark,
  AppThemeChoice.amoledBlack => l10n.settingsThemeAmoled,
  AppThemeChoice.candy => l10n.settingsThemeCandy,
  AppThemeChoice.sky => l10n.settingsThemeSky,
  AppThemeChoice.cloud => l10n.settingsThemeCloud,
  AppThemeChoice.fox => l10n.settingsThemeFox,
};

/// The row subtitle in Settings › Look: the theme, and for Follow system what it is now.
String themeChoiceSummary(
  AppLocalizations l10n,
  AppThemeChoice choice,
  Brightness phoneBrightness,
) => switch (choice) {
  AppThemeChoice.system =>
    phoneBrightness == Brightness.dark
        ? l10n.settingsThemeSystemNowDark
        : l10n.settingsThemeSystemNowLight,
  _ => themeChoiceName(l10n, choice),
};

/// The Theme list (tonal-themes.css `.thx`): a wide picture for Follow system, then the others beside
/// each other, as many as the names leave room for.
class ThemeSheet extends ConsumerWidget {
  const ThemeSheet({super.key});

  static const double _columnGap = 10;
  static const double _rowGap = 16;

  /// A column is at least this many times the text size wide.
  static const double _columnTextSizes = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(appSettingsProvider.select((settings) => settings.theme));
    Widget option(AppThemeChoice choice) => _ThemeOption(
      choice: choice,
      isPicked: choice == current,
      onTap: () => ref.read(appSettingsProvider.notifier).setTheme(choice),
    );
    final others = [
      for (final choice in AppThemeChoice.values)
        if (choice != AppThemeChoice.system) choice,
    ];
    final minColumnWidth =
        MediaQuery.textScalerOf(context).scale(context.appText.note.fontSize!) * _columnTextSizes;
    return BottomSheetFrame(
      title: l10n.settingsTheme,
      subtitle: l10n.settingsThemeSheetSubtitle,
      footer: SheetActions(
        children: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.settingsThemeDone),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = ((constraints.maxWidth + _columnGap) / (minColumnWidth + _columnGap))
                .floor()
                .clamp(1, others.length);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _rowGap,
              children: [
                option(AppThemeChoice.system),
                for (var first = 0; first < others.length; first += columns)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: _columnGap,
                    children: [
                      for (var i = first; i < first + columns; i++)
                        Expanded(child: i < others.length ? option(others[i]) : const SizedBox()),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// One theme: its picture and its name. Picked: a ring, a tick and a bold name.
class _ThemeOption extends ConsumerWidget {
  const _ThemeOption({required this.choice, required this.isPicked, required this.onTap});

  final AppThemeChoice choice;
  final bool isPicked;
  final VoidCallback onTap;

  static const BorderRadius _radius = BorderRadius.all(Radius.circular(18));
  static const double _height = 92;
  static const double _wideHeight = 72;
  static const double _nameGap = 8;
  static const double _tickInset = 6;
  static const Duration _ringChange = Duration(milliseconds: 200);

  bool get _isWide => choice == AppThemeChoice.system;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isPhoneDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isPicked,
        child: Pressable(
          onTap: onTap,
          borderRadius: _radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _picture(context, ref.watch(coverHueProvider)),
              const SizedBox(height: _nameGap),
              WholeWords(
                child: Text(
                  themeChoiceName(l10n, choice),
                  textAlign: TextAlign.center,
                  style: context.appText.note.copyWith(
                    color: colors.onSurface,
                    fontWeight: isPicked ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (_isWide)
                Text(
                  isPhoneDark
                      ? l10n.settingsThemeSystemNoteNowDark
                      : l10n.settingsThemeSystemNoteNowLight,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picture(BuildContext context, double? coverHue) {
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    final shown = switch (choice.themeMode) {
      ThemeMode.system => [Brightness.light, Brightness.dark],
      ThemeMode.light => [Brightness.light],
      ThemeMode.dark => [Brightness.dark],
    };
    return AnimatedContainer(
      duration: isReduced ? Duration.zero : _ringChange,
      height: _isWide ? _wideHeight : _height,
      foregroundDecoration: BoxDecoration(
        borderRadius: _radius,
        border: Border.all(
          color: isPicked ? colors.primary : colors.outlineVariant,
          width: isPicked ? 3 : 1,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: _radius,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final brightness in shown)
                  Expanded(
                    child: CustomPaint(
                      painter: _LittlePagePainter(
                        choice.palette(brightness, coverHue: coverHue),
                        isWide: _isWide,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          PositionedDirectional(
            top: _tickInset,
            end: _tickInset,
            child: AnimatedScale(
              scale: isPicked ? 1 : 0,
              duration: isReduced ? Duration.zero : AppMotion.bouncy.settleDuration,
              curve: AppMotion.bouncy.curve,
              child: const _Tick(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick();

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: context.colors.primary, shape: BoxShape.circle),
    child: Icon(AppIcons.check, size: 18, color: context.colors.onPrimary),
  );
}

/// A little page in a theme's real colours (`.tp`): a card with a tile and a line, a button and the
/// mini player, which is beside the button in the [isWide] picture.
class _LittlePagePainter extends CustomPainter {
  const _LittlePagePainter(this.palette, {required this.isWide});

  final AppPalette palette;
  final bool isWide;

  static const double _side = 8;

  @override
  void paint(Canvas canvas, Size size) {
    void box(Rect rect, double radius, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius)),
      Paint()..color = color,
    );
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.surface);
    final card = Rect.fromLTRB(_side, 10, size.width - _side, 36);
    box(card, 9, palette.surfaceContainer);
    box(Rect.fromLTWH(card.left + 5, card.top + 5, 16, 16), 5, palette.secondaryContainer);
    final lineLeft = card.left + 27;
    final lineRight = math.max(lineLeft, card.right - card.width * 0.22);
    box(
      Rect.fromLTRB(lineLeft, card.top + 11, lineRight, card.top + 15),
      2,
      palette.onSurface.withValues(alpha: 0.75),
    );
    box(const Rect.fromLTWH(_side, 43, 34, 14), 7, palette.primary);
    final mini = isWide
        ? Rect.fromLTRB(50, size.height - 29, size.width - _side, size.height - 13)
        : Rect.fromLTRB(_side, size.height - 24, size.width - _side, size.height - 8);
    box(mini.inflate(0.5), 8.5, palette.onSurface.withValues(alpha: 0.18));
    box(mini, 8, palette.miniPlayer);
  }

  @override
  bool shouldRepaint(_LittlePagePainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.isWide != isWide;
}
