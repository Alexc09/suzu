import 'package:flutter/foundation.dart';

import '../../core/shuffle/list_source.dart';

/// Which part started a [ServiceQueueChange].
enum ServiceQueueSource {
  /// The home-screen widget's "Shuffle all".
  widgetShuffleAll('widgetShuffleAll'),

  /// Android Auto's Library › Shuffle all (a row or a voice request).
  carShuffleAll('carShuffleAll'),

  /// A list or a song started from Android Auto; [ServiceQueueChange.list] says which.
  carList('carList');

  const ServiceQueueSource(this.wireName);

  /// The name Kotlin sends (QueueReplacements.WIDGET_SHUFFLE_ALL, CAR_SHUFFLE_ALL, CAR_LIST).
  final String wireName;

  static ServiceQueueSource? fromWireName(String name) =>
      values.where((source) => source.wireName == name).firstOrNull;
}

/// The list a queue from Android Auto came from. [id] says which playlist, smart playlist or mix.
/// [name] is null or empty when only the app has a word for it (Favourites, an unknown artist).
typedef ServiceQueueList = ({ListSource source, int? id, String? name});

/// The playback service replaced the queue by itself with [list], or, when that is null, with the
/// whole library in random order (the widget's or Android Auto's Shuffle all). [songIds] are in
/// queue order.
@immutable
class ServiceQueueChange {
  const ServiceQueueChange({required this.songIds, required this.source, this.list});

  final List<int> songIds;
  final ServiceQueueSource source;
  final ServiceQueueList? list;

  @override
  bool operator ==(Object other) =>
      other is ServiceQueueChange &&
      other.source == source &&
      other.list == list &&
      listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hash(source, list, Object.hashAll(songIds));
}
