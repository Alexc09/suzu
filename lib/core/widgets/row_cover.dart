import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'list_scrollbar.dart';
import 'song_cover.dart';

/// A song row's cover, which waits for its picture by itself. A row that rushes by under the
/// scrollbar does not ask for it: the rows where the finger stops would wait behind hundreds of
/// others.
class RowCover extends ConsumerStatefulWidget {
  const RowCover({
    super.key,
    required this.art,
    required this.artwork,
    required this.size,
    required this.radius,
  });

  final CoverArt art;
  final ProviderListenable<AsyncValue<Uint8List?>>? artwork;
  final double size;
  final double radius;

  @override
  ConsumerState<RowCover> createState() => _RowCoverState();
}

class _RowCoverState extends ConsumerState<RowCover> {
  bool _hasAsked = false;

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    final artwork = widget.artwork;
    _hasAsked = _hasAsked || !ListScrollbar.isRushing(context);
    return SongCover(
      art: artwork == null || !_hasAsked
          ? art
          : CoverArt(
              seedKey: art.seedKey,
              title: art.title,
              artworkBytes: ref.watch(artwork).value,
            ),
      size: widget.size,
      radius: widget.radius,
    );
  }
}
