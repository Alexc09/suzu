import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/fading_scroll_edges.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/sheet_layout.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../platform/providers.dart';
import '../sound_format.dart';
import '../sound_page.dart';
import 'effect_settings_panel.dart';
import 'clip_under_pinned.dart';
import 'effect_tile.dart';
import 'effects_bar.dart';
import 'open_effect_settings.dart';
import 'ready_made_chips.dart';
import 'speed_pitch_tiles.dart';
import 'tile_ground.dart';
import 'tile_room.dart';

/// Opens "EQ & FX" over the player or Settings. "Equalizer" closes it, so Back from that page
/// returns to [context]'s page. Whether the song is mono is read once here, so the mono line is
/// there from the first frame and never appears or goes while the sheet is open.
Future<void> showEffectsSheet(BuildContext context) async {
  final page = ScaffoldMessenger.of(context);
  final effects = ProviderScope.containerOf(context, listen: false).read(effectsServiceProvider);
  final isMono = await effects.isSongMono.first;
  if (!context.mounted) return;
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    size: SheetSize.large,
    builder: (_) => EffectsSheet(message: message, isMono: isMono),
  );
  message.moveToPage(page);
}

/// The equalizer's row, the bar, the ready-made sounds, Speed and pitch, and a tile for each effect.
class EffectsSheet extends ConsumerWidget {
  const EffectsSheet({super.key, required this.message, required this.isMono});

  /// "Effects cleared", with Undo.
  final SheetMessage message;

  /// The song was mono when the sheet opened: one line below the tiles says what that means.
  final bool isMono;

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
    final tiles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.speedPitchTitle, bottom: AppSpacing.sm),
        SpeedPitchTiles(isOneColumn: isLargeText && !isLandscape),
        _Heading(l10n.effectsBarTitle, bottom: AppSpacing.sm),
        _Tiles(mostColumns: (isLandscape ? 3 : 2) - (isLargeText ? 1 : 0), isMono: isMono),
      ],
    );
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
          ClipUnderPinned(sliver: SliverList.list(children: below)),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOff = ref.watch(effectsSummaryProvider.select((summary) => summary.isOff));
    return Dimming(isDimmed: isOff, child: child);
  }
}

/// "Ready-made", "Speed and pitch", "Effects".
class _Heading extends StatelessWidget {
  const _Heading(this.text, {required this.bottom});

  final String text;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpacing.textSide, AppSpacing.md, AppSpacing.textSide, bottom),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}

class _ReadyMade extends StatelessWidget {
  const _ReadyMade({required this.isWrapped});

  final bool isWrapped;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      // The chips' touch targets reach up into the space below it.
      _Heading(AppLocalizations.of(context).effectsReadyMade, bottom: 0),
      _Dimmed(child: ReadyMadeChips(isWrapped: isWrapped)),
    ],
  );
}

/// Reverb in a row of its own, the others side by side (one left alone fills its row), the open settings below their tile's row,
/// the line for a mono song, and how long effects stay.
class _Tiles extends ConsumerStatefulWidget {
  const _Tiles({required this.mostColumns, required this.isMono});

  /// Fewer when the tiles' words need the room ([TileRoom]).
  final int mostColumns;
  final bool isMono;

  static const double _gap = 8;

  @override
  ConsumerState<_Tiles> createState() => _TilesState();
}

class _TilesState extends ConsumerState<_Tiles> {
  /// The row whose settings are open.
  final _openRowKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final open = ref.watch(openEffectSettingsProvider);
    final tuning = ref.watch(tuningProvider.select((tuning) => tuning.effects));
    final filterType = ref.watch(
      effectsProvider.select((state) => filterTypeOf(state.effects, tuning)),
    );
    final room = TileRoom(context, tuning);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.md,
          ),
          child: LayoutBuilder(
            builder: (_, constraints) =>
                _rows(room, width: constraints.maxWidth, open: open, filterType: filterType),
          ),
        ),
        if (widget.isMono) const _MonoLine(),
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

  Widget _rows(
    TileRoom room, {
    required double width,
    required SoundEffect? open,
    required int filterType,
  }) {
    final small = SoundEffect.shownInSheet.where((effect) => effect != SoundEffect.reverb).toList();
    final (:columns, :clearance) = room.planFor(
      small,
      width: width,
      tileGap: _Tiles._gap,
      most: widget.mostColumns,
    );
    final rows = [
      [SoundEffect.reverb],
      for (var first = 0; first < small.length; first += columns)
        small.skip(first).take(columns).toList(),
    ];
    Widget tile(SoundEffect effect, List<SoundEffect> row) => EffectTile(
      key: ValueKey(effect),
      effect: effect,
      clearance: clearance,
      hasAmountBelowName:
          effect == SoundEffect.filter &&
          !room.isFilterOnOneLine(
            (width - (row.length - 1) * _Tiles._gap) / row.length,
            filterType,
          ),
    );
    return Column(
      spacing: _Tiles._gap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in rows) ...[
          // Not the settings: they can be changed while the effects are off.
          _Dimmed(
            child: KeyedSubtree(
              key: row.contains(open) ? _openRowKey : null,
              child: row.first == SoundEffect.reverb
                  ? const EffectTile(effect: SoundEffect.reverb)
                  : IntrinsicHeight(
                      child: Row(
                        spacing: _Tiles._gap,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final effect in row) Expanded(child: tile(effect, row))],
                      ),
                    ),
            ),
          ),
          if (open != null && row.contains(open))
            EffectSettingsPanel(
              key: ValueKey(open),
              effect: open,
              column: row.indexOf(open),
              // A tile alone in its row (Reverb; Stereo width in landscape) is as wide as it.
              columns: row.length == 1 ? 1 : columns,
              gap: _Tiles._gap,
              rowKey: _openRowKey,
            ),
        ],
      ],
    );
  }
}

/// A mono song: Stereo width won't change it, and Lower the vocals works only a little. Shown
/// whether those effects are on or off, so no tile moves when one is switched on.
class _MonoLine extends StatelessWidget {
  const _MonoLine();

  static const double _iconSize = 16;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final style = AppEffectsText.monoLine.copyWith(color: context.colors.onSurface);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
      child: Row(
        spacing: _gap,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.info, size: _iconSize, color: style.color),
          Expanded(child: Text(AppLocalizations.of(context).effectsMono, style: style)),
        ],
      ),
    );
  }
}
