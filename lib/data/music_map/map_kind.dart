import 'package:flutter/foundation.dart';

import '../logic/labels.dart' show shortStyleName, styleGroupSeparator;

/// A neighbourhood of the music map. It is a tag that the song analysis gives: a style
/// ("Pop---J-pop"), a genre ("Pop"), or [other]. Nothing is chosen beforehand for one kind of
/// library.
@immutable
class MapKind implements Comparable<MapKind> {
  const MapKind(this.tag);

  /// Where a song with the best style [style] belongs when every style has a place of its own.
  factory MapKind.ofStyle(String? style) {
    if (style == null) return other;
    final kind = MapKind(style);
    if (kind.genre == _nonMusic) return other;
    return kind.canBePart ? kind : kind.base;
  }

  /// Songs without a style, and those of the genre "Non-Music", whose name says little.
  static const other = MapKind('Other music');
  static const _nonMusic = 'Non-Music';

  /// The genres that `assets/labels/discogs400_styles.json` has and the map shows.
  static const genres = [
    'Blues',
    'Brass & Military',
    "Children's",
    'Classical',
    'Electronic',
    'Folk, World, & Country',
    'Funk / Soul',
    'Hip Hop',
    'Jazz',
    'Latin',
    'Pop',
    'Reggae',
    'Rock',
    'Stage & Screen',
  ];

  /// The full label of the style, or the genre.
  final String tag;

  /// What the neighbourhood is saved as.
  String get name => tag;

  /// The part of the tag before "---"; for [other] its own tag.
  String get genre => tag.split(styleGroupSeparator).first;

  bool get isStyle => tag.contains(styleGroupSeparator);

  /// Whether it is a style that can have a neighbourhood of its own. One with the same name as its
  /// genre ("Reggae---Reggae") can't: beside the genre nobody could tell the two apart.
  bool get canBePart => isStyle && shortStyleName(tag) != genre;

  /// False for a saved name that means nothing on any map.
  bool get isKnown => this == other || genres.contains(genre);

  /// The neighbourhood of the genre: where the songs of a style are that has no place of its own.
  MapKind get base => isStyle ? MapKind(genre) : this;

  @override
  int compareTo(MapKind other) => tag.compareTo(other.tag);

  @override
  bool operator ==(Object other) => other is MapKind && other.tag == tag;

  @override
  int get hashCode => tag.hashCode;

  @override
  String toString() => tag;
}
