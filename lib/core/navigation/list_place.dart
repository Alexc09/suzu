import 'package:flutter/foundation.dart';

import '../shuffle/list_source.dart';

/// Which album, artist, folder, label or sound mix page a route shows ([key]: the name, the
/// label's stored name or the mix's index). Its routes carry it, so "Playing from" in Now playing
/// can see that the page is open under the player already.
@immutable
class ListPlace {
  const ListPlace(this.source, this.key);

  final ListSource source;
  final Object key;

  @override
  bool operator ==(Object other) =>
      other is ListPlace && other.source == source && other.key == key;

  @override
  int get hashCode => Object.hash(source, key);

  @override
  String toString() => 'ListPlace(${source.name}, $key)';
}
