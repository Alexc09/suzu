import 'package:flutter/widgets.dart';

import 'long_sliver_list.dart';

/// A [SliverReorderableList] that can be jumped through as a [LongSliverList] can. Its rows have
/// their own heights: the parameters that set one height for all are left out.
class LongReorderableSliverList extends SliverReorderableList {
  const LongReorderableSliverList({
    super.key,
    required super.itemBuilder,
    required super.itemCount,
    super.onReorderItem,
    super.onReorderStart,
    super.proxyDecorator,
  });

  @override
  SliverReorderableListState createState() => _LongReorderableSliverListState();
}

class _LongReorderableSliverListState extends SliverReorderableListState {
  @override
  Widget build(BuildContext context) =>
      LongSliverList(delegate: (super.build(context) as SliverList).delegate);
}
