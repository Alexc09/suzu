import 'package:flutter/foundation.dart';

/// Which part started a [ServiceQueueChange].
enum ServiceQueueSource {
  /// The home-screen widget's "Shuffle all".
  widgetShuffleAll('widgetShuffleAll'),

  /// Android Auto's Library › Shuffle all (a row or a voice request).
  carShuffleAll('carShuffleAll');

  const ServiceQueueSource(this.wireName);

  /// The name Kotlin sends (QueueReplacements.WIDGET_SHUFFLE_ALL, CAR_SHUFFLE_ALL).
  final String wireName;

  static ServiceQueueSource? fromWireName(String name) =>
      values.where((source) => source.wireName == name).firstOrNull;
}

/// The playback service replaced the queue by itself with the whole library in random order
/// (the widget's or Android Auto's Shuffle all). [songIds] are in queue order.
@immutable
class ServiceQueueChange {
  const ServiceQueueChange({required this.songIds, required this.source});

  final List<int> songIds;
  final ServiceQueueSource source;

  @override
  bool operator ==(Object other) =>
      other is ServiceQueueChange && other.source == source && listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hash(source, Object.hashAll(songIds));
}
