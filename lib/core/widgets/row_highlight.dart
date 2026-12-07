import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// The pressed and pointed-at colour of every song and playlist row, also in the Queue.
Color rowHighlightOf(BuildContext context) => context.colors.onSurface.withValues(alpha: 0.05);

/// A row whose ⋮ highlights the whole row while pressed, as its words do. The row's own ink well
/// does the rest.
class RowWithMore extends StatefulWidget {
  const RowWithMore({super.key, required this.builder});

  /// Gets what the row's [RowMoreButton] needs.
  final Widget Function(BuildContext context, WidgetStatesController moreStates) builder;

  @override
  State<RowWithMore> createState() => _RowWithMoreState();
}

class _RowWithMoreState extends State<RowWithMore> {
  final WidgetStatesController _moreStates = WidgetStatesController();

  @override
  void dispose() {
    _moreStates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _moreStates,
    builder: (context, states, row) => ColoredBox(
      color: states.contains(WidgetState.pressed) ? rowHighlightOf(context) : Colors.transparent,
      child: row,
    ),
    child: widget.builder(context, _moreStates),
  );
}

/// The ⋮ of a [RowWithMore]. Pressed or pointed at, it shows nothing of its own.
class RowMoreButton extends StatelessWidget {
  const RowMoreButton({
    super.key,
    required this.states,
    required this.tooltip,
    required this.onPressed,
  });

  final WidgetStatesController states;
  final String tooltip;
  final VoidCallback? onPressed;

  static final ButtonStyle _style = ButtonStyle(
    splashFactory: NoSplash.splashFactory,
    overlayColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.focused) ? null : Colors.transparent,
    ),
  );

  @override
  Widget build(BuildContext context) => IconButton(
    statesController: states,
    style: _style,
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(AppIcons.moreVert, color: context.colors.onSurfaceVariant),
  );
}
