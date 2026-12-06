import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../platform/models.dart';
import 'sound_format.dart';
import 'sound_styles.dart';

/// "Playing on: …", the output chips (one line, scrolls sideways) and the note under them
/// (design `outputsHTML`).
class SoundOutputsSection extends StatefulWidget {
  const SoundOutputsSection({
    super.key,
    required this.sound,
    required this.selectedId,
    required this.onSelect,
    required this.onShowOptions,
  });

  final SoundState sound;
  final String selectedId;
  final ValueChanged<String> onSelect;

  /// Press and hold on a Bluetooth or other device's chip.
  final void Function(SoundOutput output, BuildContext chipContext) onShowOptions;

  @override
  State<SoundOutputsSection> createState() => _SoundOutputsSectionState();
}

class _SoundOutputsSectionState extends State<SoundOutputsSection> {
  final Map<String, GlobalKey> _chipKeys = {};
  final GlobalKey _rowKey = GlobalKey();

  /// The selection pill's place and width under the chosen chip (design `.snd-outs-pill`);
  /// null until the chips are laid out.
  Rect? _pill;

  /// The first placement jumps; later ones spring (design `movePill`).
  bool _isPillPlaced = false;

  static const double _chipHeight = 40;
  static const double _trackPadding = 4;
  static const double _chipGap = 6;

  /// The chip row fades out over 16 at the start and 24 at the end (S.css `.snd-outs` mask).
  static const double _fadeStart = 16;
  static const double _fadeEnd = 24;

  /// The section runs edge to edge so the chips can scroll under the edges; its text keeps the
  /// page's 16 dp side plus the design's 4.
  static const double _textSide = AppSpacing.listSide + 4;

  @override
  void initState() {
    super.initState();
    _scrollToSelected(animate: false);
  }

  @override
  void didUpdateWidget(SoundOutputsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId) _scrollToSelected(animate: true);
  }

  /// Moves the pill under the chosen chip after layout (text size or names may change widths).
  void _placePill() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final row = _rowKey.currentContext?.findRenderObject() as RenderBox?;
      final chip = _chipKeys[widget.selectedId]?.currentContext?.findRenderObject() as RenderBox?;
      if (row == null || chip == null || !row.hasSize || !chip.hasSize) return;
      final rect = chip.localToGlobal(Offset.zero, ancestor: row) & chip.size;
      if (rect == _pill) return;
      setState(() {
        _isPillPlaced = _pill != null;
        _pill = rect;
      });
    });
  }

  /// The chosen chip is scrolled to the middle (design `movePill`).
  void _scrollToSelected({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chipContext = _chipKeys[widget.selectedId]?.currentContext;
      if (!mounted || chipContext == null) return;
      final isReduced = AppMotion.isReduced(context);
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: animate && !isReduced ? AppMotion.bouncy.settleDuration : Duration.zero,
        curve: AppMotion.standard.curve,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    final noteStyle = SoundText.caption(context).copyWith(color: colors.onSurfaceVariant);
    final boldStyle = TextStyle(color: colors.onSurface, fontWeight: FontWeight.w600);
    final pill = _pill;
    _placePill();
    final active = widget.sound.activeOutput;
    final selected = widget.sound.outputById(widget.selectedId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(_textSide, 4, _textSide, 0),
          child: Row(
            children: [
              const _LiveDot(size: 8),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: spansWithBold(
                      l10n.soundPlayingOn,
                      active == null ? '' : format.outputName(active),
                      boldStyle: boldStyle.copyWith(fontWeight: AppFontWeights.semiBoldPlus),
                    ),
                  ),
                  style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          label: l10n.soundOutputsLabel,
          container: true,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => LinearGradient(
              colors: const [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
              stops: [0, _fadeStart / bounds.width, 1 - _fadeEnd / bounds.width, 1],
            ).createShader(bounds),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
              clipBehavior: Clip.none,
              child: Container(
                padding: const EdgeInsets.all(_trackPadding),
                decoration: BoxDecoration(
                  color: colors.surfaceContainer,
                  borderRadius: AppRadii.pillRadius,
                ),
                child: Stack(
                  children: [
                    if (pill != null)
                      AnimatedPositioned(
                        left: pill.left,
                        top: pill.top,
                        width: pill.width,
                        height: pill.height,
                        duration: _isPillPlaced && !isReduced
                            ? AppMotion.bouncy.settleDuration
                            : Duration.zero,
                        curve: AppMotion.bouncy.curve,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: AppRadii.pillRadius,
                          ),
                        ),
                      ),
                    Row(
                      key: _rowKey,
                      children: [
                        for (final (index, output) in widget.sound.outputs.indexed) ...[
                          if (index > 0) const SizedBox(width: _chipGap),
                          _OutputChip(
                            key: _chipKeys.putIfAbsent(output.id, GlobalKey.new),
                            name: format.outputName(output),
                            icon: SoundFormat.outputIcon(output.kind),
                            isSelected: output.id == widget.selectedId,
                            isPlaying: output.id == widget.sound.activeOutputId,
                            height: _chipHeight,
                            onTap: () => widget.onSelect(output.id),
                            onLongPress: output.isFixed
                                ? null
                                : (chipContext) => widget.onShowOptions(output, chipContext),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (selected != null)
          Container(
            constraints: BoxConstraints(minHeight: noteStyle.fontSize! * noteStyle.height!),
            padding: const EdgeInsets.symmetric(horizontal: _textSide),
            child: Text.rich(
              TextSpan(
                children: spansWithBold(
                  _noteFor(l10n, selected),
                  format.outputName(selected),
                  boldStyle: boldStyle,
                ),
              ),
              style: noteStyle,
            ),
          ),
      ],
    );
  }

  String Function(String) _noteFor(AppLocalizations l10n, SoundOutput selected) {
    if (selected.id == widget.sound.activeOutputId) {
      return selected.isNew ? l10n.soundNoteNewDevice : (_) => l10n.soundNoteApplies;
    }
    return selected.kind == SoundOutputKind.bluetooth
        ? l10n.soundNoteNotConnectedBluetooth
        : l10n.soundNoteNotConnected;
  }
}

class _OutputChip extends StatelessWidget {
  const _OutputChip({
    super.key,
    required this.name,
    required this.icon,
    required this.isSelected,
    required this.isPlaying,
    required this.height,
    required this.onTap,
    required this.onLongPress,
  });

  final String name;
  final IconData icon;
  final bool isSelected;
  final bool isPlaying;
  final double height;
  final VoidCallback onTap;
  final void Function(BuildContext chipContext)? onLongPress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final foreground = isSelected ? colors.onSecondaryContainer : colors.onSurfaceVariant;
    final longPress = onLongPress;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      hint: isPlaying ? l10n.soundChipPlayingNow : l10n.soundChipNotPlaying,
      onLongPressHint: longPress == null ? null : l10n.soundChipOptions,
      // The picked chip's fill is the section's sliding pill, drawn under the chips.
      child: SizedBox(
        height: height,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadii.pillRadius,
            onTap: onTap,
            onLongPress: longPress == null ? null : () => longPress(context),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 10, end: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: foreground),
                  const SizedBox(width: 6),
                  Text(
                    name,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight: isSelected ? AppFontWeights.semiBoldPlus : FontWeight.w500,
                    ),
                  ),
                  if (isPlaying) ...[const SizedBox(width: 8), const _LiveDot(size: 6)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A `primary` dot with a ring that pulses outwards (design `sndPulse`, 1800 ms); still under
/// reduced motion.
class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.size});

  final double size;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1800);
  static const double _maxScale = 2.6;
  static const double _startOpacity = 0.55;

  late final AnimationController _pulse = AnimationController(vsync: this, duration: _period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    final dot = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final t = Curves.easeOut.transform(_pulse.value);
                return Opacity(
                  opacity: AppMotion.isReduced(context) ? 0 : _startOpacity * (1 - t),
                  child: Transform.scale(scale: 1 + (_maxScale - 1) * t, child: child),
                );
              },
              child: dot,
            ),
            dot,
          ],
        ),
      ),
    );
  }
}
