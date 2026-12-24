import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../platform/models.dart' show ChordModel;
import '../now_playing_view_model.dart';
import 'chord_colors.dart';
import 'chords_view_model.dart';
import 'song_chord_choice.dart';

/// The line under the chords, in every style: that AI made them, and how the other chords of the song
/// stand. One line in every state, so nothing jumps.
class ChordsNote extends ConsumerWidget {
  const ChordsNote({super.key});

  /// From here up the chords view has its layout for large text.
  static const double _largeTextScale = 1.5;

  static bool isLargeText(BuildContext context) {
    const size = 14.0;
    return MediaQuery.textScalerOf(context).scale(size) >= size * _largeTextScale;
  }

  static const double _gap = 8;

  /// Above the line, to make the button's tap area 48 high.
  static const double _tapAbove = 30;
  static const double _bottom = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final songId = ref.watch(nowPlayingSongIdProvider);
    final choice = songId == null ? null : ref.watch(songChordChoiceProvider(songId));
    final fast = choice?.shownWorkOf(ChordModel.fast);
    final detailed = choice?.shownWorkOf(ChordModel.detailed);
    void getDetailed() => ref.read(songChordActionsProvider).pick(songId!, ChordModel.detailed);
    Widget stop() => _NoteButton(
      label: l10n.chordsStop,
      onTap: () => ref.read(songChordActionsProvider).stop(songId!),
    );
    return _TapAbove(
      reach: _tapAbove,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, _bottom),
        child: DefaultTextStyle.merge(
          style: AppChordsText.note.copyWith(color: context.colors.onSurfaceVariant),
          textAlign: TextAlign.center,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: _gap,
            children: switch ((fast?.stage, detailed?.stage)) {
              (ChordWorkStage.running, _) => [
                Text(l10n.chordsFastWorking(chordPercent(fast!))),
                _WorkBar(fast.progress),
                stop(),
              ],
              (_, ChordWorkStage.running) => [
                Text(l10n.chordsDetailedWorking(chordPercent(detailed!))),
                _WorkBar(detailed.progress),
                stop(),
              ],
              (_, ChordWorkStage.waiting) => [Text(l10n.chordsDetailedWaiting), stop()],
              (_, ChordWorkStage.failed) => [
                Text(l10n.chordsDetailedFailed),
                _NoteButton(label: l10n.lyricsTryAgain, onTap: getDetailed),
              ],
              (_, ChordWorkStage.missing || ChordWorkStage.stopped) => [
                Text(l10n.chordsAiNoteShort),
                _NoteButton(label: l10n.chordsGetDetailed, onTap: getDetailed),
              ],
              _ => [Text(l10n.chordsAiNote)],
            },
          ),
        ),
      ),
    );
  }
}

class _WorkBar extends StatelessWidget {
  const _WorkBar(this.progress);

  final double progress;

  static const double _width = 80;
  static const double _largeTextWidth = 200;
  static const double _height = 3;
  static const double _largeTextMargin = 4;

  @override
  Widget build(BuildContext context) {
    final isLargeText = ChordsNote.isLargeText(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: isLargeText ? _largeTextMargin : 0),
      child: SizedBox(
        width: isLargeText ? _largeTextWidth : _width,
        // The words beside it say the same.
        child: ExcludeSemantics(
          child: LinearProgressIndicator(
            value: progress,
            minHeight: _height,
            borderRadius: AppRadii.pillRadius,
            backgroundColor: ChordColors.of(context).progressTrack,
            color: context.colors.primary,
          ),
        ),
      ),
    );
  }
}

class _NoteButton extends StatelessWidget {
  const _NoteButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _ButtonSemantics(
    label: label,
    onTap: onTap,
    textDirection: Directionality.of(context),
    child: ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Text(
          label,
          style: TextStyle(
            color: ChordColors.of(context).accent,
            fontWeight: AppFontWeights.semiBoldPlus,
          ),
        ),
      ),
    ),
  );
}

/// Tells the screen reader the button's whole tap area, which [_TapAbove] makes larger than its words.
class _ButtonSemantics extends SingleChildRenderObjectWidget {
  const _ButtonSemantics({
    required this.label,
    required this.onTap,
    required this.textDirection,
    required super.child,
  });

  final String label;
  final VoidCallback onTap;
  final TextDirection textDirection;

  @override
  _RenderButtonSemantics createRenderObject(BuildContext context) => _RenderButtonSemantics(this);

  @override
  void updateRenderObject(BuildContext context, _RenderButtonSemantics renderObject) =>
      renderObject.button = this;
}

class _RenderButtonSemantics extends RenderProxyBox {
  _RenderButtonSemantics(this._button);

  _ButtonSemantics _button;
  set button(_ButtonSemantics value) {
    _button = value;
    markNeedsSemanticsUpdate();
  }

  @override
  Rect get semanticBounds =>
      Rect.fromLTRB(0, -ChordsNote._tapAbove, size.width, size.height + ChordsNote._bottom);

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isButton = true
      ..textDirection = _button.textDirection
      ..label = _button.label
      ..onTap = _button.onTap;
  }
}

/// Taps up to [reach] above [child] count as taps on it. What is there still gets drags.
class _TapAbove extends SingleChildRenderObjectWidget {
  const _TapAbove({required this.reach, required super.child});

  final double reach;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapAbove(reach);
}

class _RenderTapAbove extends RenderProxyBox {
  _RenderTapAbove(this._reach);

  final double _reach;

  /// The button is in the last line, also where the words need two.
  static const double _intoLastLine = 4;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (position.dy < -_reach || position.dy >= size.height) return false;
    final isHit = super.hitTest(result, position: Offset(position.dx, size.height - _intoLastLine));
    return isHit && position.dy >= 0;
  }
}
