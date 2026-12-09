import 'package:flutter/widgets.dart';

/// Builds when [valueOf] gives something new, not each time [listenable] speaks: the song's place
/// moves on every frame.
class BuildOnChange<T> extends StatefulWidget {
  const BuildOnChange({
    super.key,
    required this.listenable,
    required this.valueOf,
    required this.builder,
  });

  final Listenable listenable;
  final ValueGetter<T> valueOf;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<BuildOnChange<T>> createState() => _BuildOnChangeState<T>();
}

class _BuildOnChangeState<T> extends State<BuildOnChange<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = widget.valueOf();
    widget.listenable.addListener(_check);
  }

  @override
  void didUpdateWidget(BuildOnChange<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_check);
      widget.listenable.addListener(_check);
    }
    _value = widget.valueOf();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final value = widget.valueOf();
    if (value != _value) setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
