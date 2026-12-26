import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/double_tap_guard.dart';
import '../../../core/widgets/fading_scroll_edges.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/sheet_layout.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../platform/providers.dart';
import '../../../shared/sound/sound_sheet.dart';
import '../sound_format.dart';
import '../sound_page.dart';
import 'effect_settings_panel.dart';
import 'clip_under_pinned.dart';
import 'dimmed_while_off.dart';
import 'effect_tile.dart';
import 'effects_bar.dart';
import 'effects_heading.dart';
import 'form_above_keyboard.dart';
import 'open_effect_settings.dart';
import 'own_sounds_view.dart';
import 'pinned_card_sliver.dart';
import 'ready_made_chips.dart';
import 'save_step.dart';
import 'song_file_row.dart';
import 'speed_pitch_sliders.dart';
import 'steady_below_sliver.dart';
import 'tile_room.dart';
import 'your_sounds.dart';

/// Opens "EQ & FX" over the player or Settings. "Equalizer" closes it, so Back from that page
/// returns to [context]'s page. Whether the song is mono is read once here, so the mono line is
/// there from the first frame and never appears or goes while the sheet is open.
///
/// [songFileFor] is the song that "Save as a song file" is for, when it was picked in a menu; else it
/// is the one that plays.
Future<void> showEffectsSheet(BuildContext context, {int? songFileFor}) async {
  final page = ScaffoldMessenger.of(context);
  final effects = ProviderScope.containerOf(context, listen: false).read(effectsServiceProvider);
  final isMono = await effects.isSongMono.first;
  if (!context.mounted) return;
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    size: SheetSize.large,
    builder: (_) => EffectsSheet(message: message, isMono: isMono, songFileFor: songFileFor),
  );
  message.moveToPage(page);
}

/// The equalizer's row, the bar, the ready-made sounds, a tile for each effect, and Speed and pitch.
class EffectsSheet extends ConsumerStatefulWidget {
  const EffectsSheet({super.key, required this.message, required this.isMono, this.songFileFor});

  /// "Effects cleared", with Undo, and the messages of Your sounds.
  final SheetMessage message;

  /// The song was mono when the sheet opened: one line below the tiles says what that means.
  final bool isMono;

  /// See [showEffectsSheet].
  final int? songFileFor;

  /// Above this, one tile in a row, and Save and Clear under the words of the bar.
  static const double _largeTextFrom = 1.3;

  static const int _leftShare = 100;
  static const int _rightShare = 115;

  /// Below this (the keyboard is open), the title scrolls away too and the bar no longer stays, so
  /// that there is room for the name field.
  static const double _lowHeight = 400;
  static const double _lowHeightInLandscape = 240;

  @override
  ConsumerState<EffectsSheet> createState() => _EffectsSheetState();
}

class _EffectsSheetState extends ConsumerState<EffectsSheet> {
  /// Of what holds the bar: the whole sheet, or its left half.
  final _scroll = FormFollowingScrollController();
  final _saveButton = FocusNode();

  @override
  void dispose() {
    _scroll.dispose();
    _saveButton.dispose();
    super.dispose();
  }

  static const _saveStepKey = GlobalObjectKey<SaveStepState>(SaveStep);
  static const _barKey = GlobalObjectKey(EffectsBar);

  /// The save step opens under the bar, at the top of the sheet. Where large text pushes it down out
  /// of sight, the sheet starts with the step instead.
  void _showSaveStep() {
    if (!_scroll.hasClients) return;
    _scroll.jumpTo(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final step = _saveStepKey.currentContext;
      final view = step == null ? null : Scrollable.maybeOf(step)?.context.findRenderObject();
      if (step == null || view is! RenderBox) return;
      final top = (step.findRenderObject()! as RenderBox).localToGlobal(
        Offset.zero,
        ancestor: view,
      );
      if (top.dy > view.size.height / 2) unawaited(Scrollable.ensureVisible(step));
    });
  }

  /// Any of the step shows between the bar and the end of the sheet.
  bool get _isSaveStepInSight {
    final step = _saveStepKey.currentContext?.findRenderObject();
    final bar = _barKey.currentContext?.findRenderObject();
    final view = _scroll.hasClients
        ? _scroll.position.context.storageContext.findRenderObject()
        : null;
    if (step is! RenderBox || bar is! RenderBox || view is! RenderBox) return false;
    Rect placeOf(RenderBox box) => box.localToGlobal(Offset.zero, ancestor: view) & box.size;
    final place = placeOf(step);
    return place.bottom > math.max(0, placeOf(bar).bottom) && place.top < view.size.height;
  }

  /// Save in the bar closes the step it opened. From far down the sheet it goes back to it instead.
  void _onSave() {
    DoubleTapGuard.ignoreSecondTap(context);
    if (ref.read(ownSoundsViewProvider).isSaving && !_isSaveStepInSight) {
      _goToSaveStep();
    } else {
      ref.read(ownSoundsViewProvider.notifier).toggleSaving();
    }
  }

  void _onAdd() {
    // The sheet jumps to its top.
    DoubleTapGuard.ignoreSecondTap(context);
    final wasOpen = ref.read(ownSoundsViewProvider).isSaving;
    ref.read(ownSoundsViewProvider.notifier).startAdding();
    // Opening it shows it.
    if (wasOpen) _goToSaveStep();
  }

  void _goToSaveStep() {
    _showSaveStep();
    _saveStepKey.currentState?.focusName();
  }

  /// Back and Escape close the open form first.
  void _closeForm() {
    final view = ref.read(ownSoundsViewProvider.notifier);
    if (ref.read(ownSoundsViewProvider).renamingId != null) {
      view.stopRenaming();
    } else {
      view.close();
      _saveButton.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(ownSoundsViewProvider.select((view) => view.isSaving), (_, isSaving) {
      if (isSaving) _showSaveStep();
    });
    final (isSaving, isFormOpen) = ref.watch(
      ownSoundsViewProvider.select((view) => (view.isSaving, view.isSaving || view.isRenaming)),
    );
    final l10n = AppLocalizations.of(context);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > EffectsSheet._largeTextFrom;
    final screen = MediaQuery.sizeOf(context);
    final isLandscape = screen.width > screen.height;
    final head = SheetHead(title: l10n.effectsTitle);
    const equalizer = _EqualizerRow();
    final bar = EffectsBar(
      key: _barKey,
      isLargeText: isLargeText,
      saveFocus: _saveButton,
      onSave: _onSave,
    );
    // A typed name outlives a change of the layout.
    final saveStep = isSaving
        ? SaveStep(key: _saveStepKey, isLargeText: isLargeText, onClosed: _saveButton.requestFocus)
        : const SizedBox.shrink();
    final sounds = [
      SongFileRow(songId: widget.songFileFor),
      YourSounds(
        key: const GlobalObjectKey(YourSounds),
        isWrapped: isLandscape,
        isLargeText: isLargeText,
        onAdd: _onAdd,
      ),
      _ReadyMade(isWrapped: isLandscape, onAdd: _onAdd),
    ];
    final tiles = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EffectsHeading(l10n.effectsBarTitle, bottom: AppSpacing.sm),
        _Tiles(mostColumns: (isLandscape ? 3 : 2) - (isLargeText ? 1 : 0), isMono: widget.isMono),
        EffectsHeading(l10n.speedPitchTitle, bottom: AppSpacing.sm),
        const SpeedPitchSliders(),
        const _HowLongEffectsStay(),
      ],
    );
    return PopScope(
      canPop: !isFormOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeForm();
      },
      child: SheetMessageScope(
        message: widget.message,
        child: SoundSheet(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isLow =
                    constraints.maxHeight <
                    (isLandscape ? EffectsSheet._lowHeightInLandscape : EffectsSheet._lowHeight);
                final isHeadScrolled = isLargeText || isLow;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isHeadScrolled) head,
                    Flexible(
                      child: isLandscape
                          ? _Columns(
                              scroll: _scroll,
                              left: [if (isHeadScrolled) head, equalizer, bar, saveStep, ...sounds],
                              right: tiles,
                            )
                          : _OneColumn(
                              scroll: _scroll,
                              top: [if (isHeadScrolled) head, equalizer],
                              bar: bar,
                              isBarPinned: !isLow,
                              saveStep: saveStep,
                              below: [...sounds, tiles],
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Upright. While something is set, the bar stays at the top as the rest scrolls.
class _OneColumn extends ConsumerWidget {
  const _OneColumn({
    required this.scroll,
    required this.top,
    required this.bar,
    required this.isBarPinned,
    required this.saveStep,
    required this.below,
  });

  final ScrollController scroll;
  final List<Widget> top;
  final Widget bar;

  /// Once something is set.
  final bool isBarPinned;
  final Widget saveStep;
  final List<Widget> below;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSet = ref.watch(effectsSummaryProvider.select((summary) => summary.isAnySet));
    final isPinned = isSet && isBarPinned;
    return FadingScrollEdges(
      // The fade would lie over the bar.
      hasTop: !isPinned,
      hasBottom: false,
      child: CustomScrollView(
        controller: scroll,
        shrinkWrap: true,
        slivers: [
          SliverList.list(children: top),
          if (isPinned) PinnedCardSliver(child: bar) else SliverToBoxAdapter(child: bar),
          ClipUnderPinned(sliver: SteadyBelowSliver(child: saveStep)),
          // Not a lazy list: what is typed into a name field must outlive scrolling away.
          ClipUnderPinned(
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: below),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: SheetLayout.bodyBottom)),
        ],
      ),
    );
  }
}

/// Landscape: each half scrolls by itself.
class _Columns extends StatelessWidget {
  const _Columns({required this.scroll, required this.left, required this.right});

  final ScrollController scroll;
  final List<Widget> left;
  final Widget right;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: EffectsSheet._leftShare,
        child: SingleChildScrollView(
          controller: scroll,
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

class _ReadyMade extends ConsumerWidget {
  const _ReadyMade({required this.isWrapped, required this.onAdd});

  final bool isWrapped;

  /// "Add your own sound" is here until there is one, and then at the end of Your sounds.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasOwnAbove = ref.watch(ownSoundsProvider.select((sounds) => sounds.all.isNotEmpty));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The chips' touch targets reach up into the space below it.
        EffectsHeading(
          AppLocalizations.of(context).effectsReadyMade,
          top: hasOwnAbove ? AppSpacing.sm : AppSpacing.md,
          bottom: 0,
        ),
        DimmedWhileOff(
          child: ReadyMadeChips(isWrapped: isWrapped, onAdd: hasOwnAbove ? null : onAdd),
        ),
      ],
    );
  }
}

/// Reverb in a row of its own, the others side by side (one left alone fills its row), the open
/// settings below their tile's row, and the line for a mono song.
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
          padding: EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            widget.isMono ? AppSpacing.md : AppSpacing.sm,
          ),
          child: LayoutBuilder(
            builder: (_, constraints) =>
                _rows(room, width: constraints.maxWidth, open: open, filterType: filterType),
          ),
        ),
        if (widget.isMono) const _MonoLine(),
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
          DimmedWhileOff(
            child: KeyedSubtree(
              key: row.contains(open) ? _openRowKey : null,
              child: row.first == SoundEffect.reverb
                  ? EffectTile(
                      effect: SoundEffect.reverb,
                      hasAmountBelowName: !room.isReverbOnOneLine(width),
                    )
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

/// The sheet's last line: "Effects stay on for every song…".
class _HowLongEffectsStay extends StatelessWidget {
  const _HowLongEffectsStay();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    child: Text(
      AppLocalizations.of(context).effectsStay,
      textAlign: TextAlign.center,
      style: AppEffectsText.lastLine.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
