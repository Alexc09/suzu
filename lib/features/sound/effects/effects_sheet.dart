import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/fading_scroll_edges.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/sheet_layout.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../platform/providers.dart';
import '../../../shared/effects/effects_wording.dart';
import '../sound_format.dart';
import '../sound_page.dart';
import 'effect_tile.dart';
import 'effects_bar.dart';
import 'ready_made_chips.dart';

/// Opens "EQ & FX" over the player or Settings. "Equalizer" closes it, so Back from that page
/// returns to [context]'s page.
Future<void> showEffectsSheet(BuildContext context) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    size: SheetSize.large,
    builder: (_) => EffectsSheet(message: message),
  );
  message.moveToPage(page);
}

/// The equalizer's row, the bar, the ready-made sounds and a tile for each effect.
class EffectsSheet extends ConsumerWidget {
  const EffectsSheet({super.key, required this.message});

  /// "Effects cleared", with Undo.
  final SheetMessage message;

  /// Above this, one tile in a row, and Clear under the words of the bar.
  static const double _largeTextFrom = 1.3;

  static const int _leftShare = 100;
  static const int _rightShare = 115;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > _largeTextFrom;
    final screen = MediaQuery.sizeOf(context);
    final isLandscape = screen.width > screen.height;
    final head = SheetHead(title: l10n.effectsTitle);
    const equalizer = _EqualizerRow();
    final bar = EffectsBar(
      key: const GlobalObjectKey(EffectsBar),
      isLargeText: isLargeText,
      onCleared: (cleared) => _sayCleared(context, ref, cleared),
    );
    final readyMade = _ReadyMade(isWrapped: isLandscape);
    final tiles = _Tiles(columns: (isLandscape ? 3 : 2) - (isLargeText ? 1 : 0));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isLargeText) head,
          Flexible(
            child: isLandscape
                ? _Columns(left: [if (isLargeText) head, equalizer, bar, readyMade], right: tiles)
                : _OneColumn(
                    top: [if (isLargeText) head, equalizer],
                    bar: bar,
                    below: [readyMade, tiles],
                  ),
          ),
        ],
      ),
    );
  }

  void _sayCleared(BuildContext context, WidgetRef ref, ClearedEffects cleared) {
    final l10n = AppLocalizations.of(context);
    final effects = ref.read(effectsProvider.notifier);
    message.show(
      context,
      message: l10n.effectsCleared,
      actionLabel: l10n.undo,
      // The sheet can be closed by then.
      onAction: () => effects.undoClear(cleared),
    );
  }
}

/// Upright. While something is set, the bar stays at the top as the rest scrolls.
class _OneColumn extends ConsumerWidget {
  const _OneColumn({required this.top, required this.bar, required this.below});

  final List<Widget> top;
  final Widget bar;
  final List<Widget> below;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSet = ref.watch(effectsSummaryProvider.select((summary) => summary.isAnySet));
    return FadingScrollEdges(
      // The fade would lie over the bar.
      hasTop: !isSet,
      hasBottom: false,
      child: CustomScrollView(
        shrinkWrap: true,
        slivers: [
          SliverList.list(children: top),
          if (isSet) PinnedHeaderSliver(child: bar) else SliverToBoxAdapter(child: bar),
          SliverList.list(children: below),
          const SliverToBoxAdapter(child: SizedBox(height: SheetLayout.bodyBottom)),
        ],
      ),
    );
  }
}

/// Landscape: each half scrolls by itself.
class _Columns extends StatelessWidget {
  const _Columns({required this.left, required this.right});

  final List<Widget> left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: EffectsSheet._leftShare,
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left),
        ),
      ),
      Expanded(
        flex: EffectsSheet._rightShare,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: SheetLayout.bodyBottom),
          child: right,
        ),
      ),
    ],
  );
}

/// The output that plays now, with its equalizer.
final _playingOutputProvider = StreamProvider.autoDispose<SoundOutput?>((ref) async* {
  final sound = ref.watch(soundServiceProvider);
  yield (await sound.read()).activeOutput;
  yield* sound.states.map((state) => state.activeOutput);
});

class _EqualizerRow extends ConsumerWidget {
  const _EqualizerRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final output = ref.watch(_playingOutputProvider).value;
    return OptionList(
      children: [
        OptionRow(
          icon: AppIcons.equalizer,
          title: l10n.soundEqualizer,
          // A space keeps the row's height until the output is known.
          subtitle: output == null ? ' ' : SoundFormat(l10n).summary(output),
          trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
          onTap: () => Navigator.of(context)
            ..pop()
            ..push(SoundPage.route()),
        ),
      ],
    );
  }
}

/// Chips and tiles turn pale while the effects are off, as the equalizer does.
class _Dimmed extends ConsumerWidget {
  const _Dimmed({required this.child});

  final Widget child;

  static const double _offOpacity = 0.55;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOff = ref.watch(effectsSummaryProvider.select((summary) => summary.isOff));
    return AnimatedOpacity(
      opacity: isOff ? _offOpacity : 1,
      duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectsDim,
      child: child,
    );
  }
}

class _ReadyMade extends StatelessWidget {
  const _ReadyMade({required this.isWrapped});

  final bool isWrapped;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.textSide,
          AppSpacing.md,
          AppSpacing.textSide,
          0,
        ),
        child: Semantics(
          header: true,
          child: Text(
            AppLocalizations.of(context).effectsReadyMade,
            style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
          ),
        ),
      ),
      _Dimmed(child: ReadyMadeChips(isWrapped: isWrapped)),
    ],
  );
}

/// Reverb in a row of its own, the others side by side, the notes for a mono song, and how long
/// effects stay.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.columns});

  final int columns;

  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final small = SoundEffect.values.where((effect) => effect != SoundEffect.reverb).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Dimmed(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              0,
              AppSpacing.listSide,
              AppSpacing.md,
            ),
            child: Column(
              spacing: _gap,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const EffectTile(effect: SoundEffect.reverb),
                for (var first = 0; first < small.length; first += columns)
                  IntrinsicHeight(
                    child: Row(
                      spacing: _gap,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final effect in small.skip(first).take(columns))
                          Expanded(
                            child: EffectTile(key: ValueKey(effect), effect: effect),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const _MonoNotes(),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 0),
          child: Text(
            AppLocalizations.of(context).effectsStay,
            textAlign: TextAlign.center,
            style: AppEffectsText.lastLine.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// While a mono song plays: which of the effects that are set do little or nothing.
class _MonoNotes extends ConsumerWidget {
  const _MonoNotes();

  static const double _iconSize = 16;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(ref.watch(isSongMonoProvider).value ?? false)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final wording = EffectsWording(l10n);
    final set = ref.watch(effectsSummaryProvider.select((summary) => summary.effects));
    final style = AppEffectsText.monoLine.copyWith(color: context.colors.onSurface);
    return Column(
      children: [
        for (final (effect, note) in [
          (SoundEffect.lowerVocals, l10n.effectsMonoVocals),
          (SoundEffect.stereoWidth, l10n.effectsMonoWidth),
        ])
          if (set.contains(effect))
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
              child: Row(
                spacing: _gap,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.info, size: _iconSize, color: style.color),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: l10n.effectsMonoLine(wording.nameOf(effect)),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        children: [
                          TextSpan(
                            text: note,
                            style: const TextStyle(fontWeight: FontWeight.w400),
                          ),
                        ],
                      ),
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}
