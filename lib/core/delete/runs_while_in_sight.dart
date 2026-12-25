import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Stops the tickers of [child] while its list has scrolled it out of sight. A list keeps rows a
/// little way past its edges, and drops them further away: without this, a countdown would end
/// unseen just past the edge, and wait further away.
class RunsWhileInSight extends StatefulWidget {
  const RunsWhileInSight({super.key, required this.child});

  final Widget child;

  @override
  State<RunsWhileInSight> createState() => _RunsWhileInSightState();
}

class _RunsWhileInSightState extends State<RunsWhileInSight> {
  ScrollPosition? _position;
  bool _isInSight = true;
  bool _willLook = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_lookAfterLayout);
      _position = position?..addListener(_lookAfterLayout);
    }
    _lookAfterLayout();
  }

  @override
  void dispose() {
    _position?.removeListener(_lookAfterLayout);
    super.dispose();
  }

  /// The position changes before the list lays its rows out in their new places.
  void _lookAfterLayout() {
    if (_position == null || _willLook) return;
    _willLook = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _willLook = false;
      if (!mounted) return;
      final isInSight = _findInSight();
      if (isInSight != _isInSight) setState(() => _isInSight = isInSight);
    });
  }

  bool _findInSight() {
    final row = context.findRenderObject();
    final viewport = RenderAbstractViewport.maybeOf(row);
    if (row is! RenderBox || !row.hasSize || viewport is! RenderBox) return true;
    final list = viewport as RenderBox;
    final place = MatrixUtils.transformRect(row.getTransformTo(list), Offset.zero & row.size);
    return place.overlaps(Offset.zero & list.size);
  }

  @override
  Widget build(BuildContext context) => TickerMode(enabled: _isInSight, child: widget.child);
}
