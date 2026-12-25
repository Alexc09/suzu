import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/page_bar.dart';
import '../../data/providers.dart';
import '../../data/sound/autoeq_loader.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'advanced_eq_pane.dart';
import 'auto_eq_row.dart';
import 'clip_warning_card.dart';
import 'eq_curve_view.dart';
import 'equalizer_card.dart';
import 'simple_eq_pane.dart';
import 'sound_actions.dart';
import 'sound_controls.dart';
import 'sound_levelling.dart';
import 'sound_outputs.dart';
import 'sound_pills.dart';
import 'sound_styles.dart';
import 'sound_view_model.dart';

/// Sound (spec §4.18): the equalizer, headphone correction and loudness levelling, kept per
/// output. Opens on the output that plays now. From Settings › Sound and Now playing.
class SoundPage extends ConsumerStatefulWidget {
  const SoundPage({super.key, this.showLevelling = false});

  /// Scroll to loudness levelling and outline it for a moment (Settings › Loudness levelling).
  final bool showLevelling;

  static Route<void> route({bool showLevelling = false}) =>
      MaterialPageRoute<void>(builder: (_) => SoundPage(showLevelling: showLevelling));

  @override
  ConsumerState<SoundPage> createState() => _SoundPageState();
}

class _SoundPageState extends ConsumerState<SoundPage> {
  /// The design waits for the page to slide in, then scrolls and outlines the group (1400 ms).
  static const Duration _showLevellingAfter = Duration(milliseconds: 380);
  static const Duration _flashLength = Duration(milliseconds: 1400);

  final GlobalKey _levellingKey = GlobalKey();
  bool _isFlashing = false;
  bool _hasShownLevelling = false;
  Timer? _flashTimer;

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _showLevellingOnce() {
    if (!widget.showLevelling || _hasShownLevelling) return;
    _hasShownLevelling = true;
    final isReduced = AppMotion.isReduced(context);
    _flashTimer = Timer(isReduced ? Duration.zero : _showLevellingAfter, () {
      final groupContext = _levellingKey.currentContext;
      if (!mounted || groupContext == null) return;
      unawaited(
        Scrollable.ensureVisible(
          groupContext,
          alignment: 0.3,
          duration: isReduced ? Duration.zero : AppMotion.standard.settleDuration,
        ),
      );
      setState(() => _isFlashing = true);
      _flashTimer = Timer(_flashLength, () {
        if (mounted) setState(() => _isFlashing = false);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = SoundActions(context);
    final page = ref.watch(soundViewModelProvider);
    ref.listen(soundViewModelProvider.select((s) => s.newDeviceNoticeId), (_, id) {
      final output = id == null ? null : ref.read(soundViewModelProvider).sound?.outputById(id);
      if (output == null) return;
      ref.read(soundViewModelProvider.notifier).noticeShown();
      unawaited(actions.announceNewDevice(output));
    });
    final sound = page.sound;
    final selected = page.selectedOutput;
    if (sound != null && selected != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showLevellingOnce();
      });
    }
    return PageScaffold(
      title: l10n.soundTitle,
      actions: [
        if (selected != null)
          Builder(
            builder: (anchor) => IconButton(
              tooltip: l10n.moreOptions,
              icon: const Icon(AppIcons.moreVert),
              onPressed: () => actions.showOutputMenu(selected, anchor),
            ),
          ),
      ],
      body: sound == null || selected == null
          ? const Center(child: CircularProgressIndicator())
          : _SoundBody(
              page: page,
              sound: sound,
              selected: selected,
              actions: actions,
              levellingKey: _levellingKey,
              isFlashing: _isFlashing,
            ),
    );
  }
}

class _SoundBody extends ConsumerWidget {
  const _SoundBody({
    required this.page,
    required this.sound,
    required this.selected,
    required this.actions,
    required this.levellingKey,
    required this.isFlashing,
  });

  final SoundPageState page;
  final SoundState sound;
  final SoundOutput selected;
  final SoundActions actions;
  final GlobalKey levellingKey;
  final bool isFlashing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final tuning = ref.watch(tuningProvider).sound;
    final viewModel = ref.read(soundViewModelProvider.notifier);
    final edits = viewModel.edits;
    final settings = selected.sound;
    final isAdvanced = page.view == SoundView.advanced;
    final clip = EqMath.clipInfoOf(settings);
    final autoEqName = _autoEqName(ref, l10n, settings);
    final isReduced = AppMotion.isReduced(context);

    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: child,
    );

    final pane = isAdvanced
        ? AdvancedEqPane(
            key: const ValueKey(SoundView.advanced),
            sound: settings,
            tuning: tuning,
            selectedPoint: page.selectedPointIndex,
            qPosition: page.selectedPoint == null ? 0 : edits.positionOfQ(page.selectedPoint!.q),
            onQPosition: (position) {
              final index = page.selectedPointIndex;
              if (index != null) viewModel.setPointQ(index, edits.qFromPosition(position));
            },
            onDeletePoint: () {
              final index = page.selectedPointIndex;
              if (index != null) actions.removePoint(index);
            },
            onPreamp: (db) {
              final before = EqMath.preampOf(settings);
              viewModel.setPreamp(db);
              SoundActions.tickIfZero(before, edits.snapSliderDb(db, min: tuning.preampMinDb));
            },
            onPreampAuto: viewModel.togglePreampAuto,
          )
        : SimpleEqPane(
            key: const ValueKey(SoundView.simple),
            sound: settings,
            tuning: tuning,
            onPreset: actions.choosePreset,
            onBass: (db) {
              SoundActions.tickIfZero(settings.bassDb, edits.snapSliderDb(db));
              viewModel.setBass(db);
            },
            onTreble: (db) {
              SoundActions.tickIfZero(settings.trebleDb, edits.snapSliderDb(db));
              viewModel.setTreble(db);
            },
          );

    // One short, fixed column, not a lazy list: when levelling turns off near the end, a lazy
    // list lost its place and jumped to the top (review R1-C11).
    final body = SingleChildScrollView(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top,
        bottom: SoundSizes.pageEnd + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SoundOutputsSection(
            sound: sound,
            selectedId: selected.id,
            onSelect: viewModel.selectOutput,
            onShowOptions: actions.showOutputMenu,
          ),
          const SizedBox(height: SoundSizes.gap),
          padded(SoundViewSwitch(view: page.view, onChanged: viewModel.setView)),
          const SizedBox(height: SoundSizes.gap),
          padded(EqualizerCard(sound: settings, onChanged: actions.setEqOn)),
          const SizedBox(height: SoundSizes.gap),
          padded(
            SoundCard(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CurveSourceLine(
                    sound: settings,
                    isAdvanced: isAdvanced,
                    maxPoints: tuning.maxPoints,
                    autoEqName: autoEqName,
                    onRemoveAutoEq: actions.removeAutoEq,
                  ),
                  EqCurveView(
                    key: ValueKey(selected.id),
                    sound: settings,
                    isAdvanced: isAdvanced,
                    selectedPoint: page.selectedPointIndex,
                    gestures: EqCurveGestures(
                      onTapEmpty: actions.addPoint,
                      onSelectPoint: viewModel.selectPoint,
                      onMovePoint: actions.movePoint,
                      onRemovePoint: actions.removePoint,
                      onPointQ: viewModel.setPointQ,
                      onPointGainStep: (index, steps) {
                        final point = settings.points[index];
                        actions.movePoint(
                          index,
                          point.frequencyHz,
                          point.gainDb + steps * tuning.gainStepDb,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: SoundSizes.gap),
          padded(
            AnimatedOpacity(
              opacity: settings.isEqOn ? 1 : 0.55,
              duration: isReduced ? Duration.zero : const Duration(milliseconds: 260),
              child: AnimatedSwitcher(
                duration: isReduced ? Duration.zero : AppMotion.standard.settleDuration,
                transitionBuilder: _fade,
                child: pane,
              ),
            ),
          ),
          if (clip != null) ...[
            const SizedBox(height: SoundSizes.gap),
            padded(ClipWarningCard(lowerByDb: clip.lowerByDb, onLowerPreamp: actions.lowerPreamp)),
          ],
          const SizedBox(height: SoundSizes.gap),
          padded(
            Opacity(
              opacity: settings.isEqOn ? 1 : 0.55,
              child: AutoEqRow(
                appliedName: autoEqName,
                onTap: actions.openAutoEq,
                // Headphone correction curves make no sense on the phone's own speaker (R1-C07).
                unavailableReason: selected.kind == SoundOutputKind.phoneSpeaker
                    ? l10n.soundAutoEqSpeakerNote
                    : null,
              ),
            ),
          ),
          const SizedBox(height: SoundSizes.gap),
          padded(
            LevellingGroup(
              key: levellingKey,
              sound: settings,
              targets: tuning.loudnessTargetsLufs,
              isFlashing: isFlashing,
              onLevelling: viewModel.setLevelling,
              onTarget: viewModel.setTarget,
              onSoftening: viewModel.setSoftening,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              AppSpacing.lg,
              AppSpacing.listSide,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.soundFooter,
              textAlign: TextAlign.center,
              style: context.appText.caption.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
    return SoundAccentAnimator(
      hueOffset: SoundAccent.hueOffsetOf(selected),
      isReduced: isReduced,
      child: body,
    );
  }

  /// Without a key, unlike Flutter's own: it takes the child's, and after quick taps two panes of one
  /// kind are still fading out, which broke the whole app.
  static Widget _fade(Widget pane, Animation<double> animation) =>
      FadeTransition(opacity: animation, child: pane);

  /// "AutoEq · Sennheiser HD 600 (oratory1990)". The database loads only for an output that
  /// has a correction; until then (or if the model left the database) the saved id shows.
  static String? _autoEqName(WidgetRef ref, AppLocalizations l10n, OutputSound settings) {
    final id = settings.autoEqId;
    if (id == null) return null;
    final model = ref.watch(autoEqIndexProvider).value?.byId(id);
    return model == null ? null : l10n.soundAutoEqChip(model.name, model.source);
  }
}
