import '../../platform/tag_editor_service.dart';

/// The tags the editor shows, in screen order (design FIELDS, plus Track number).
enum TagField {
  title(TagKeys.title),
  artist(TagKeys.artist),
  album(TagKeys.album),
  albumArtist(TagKeys.albumArtist),
  genre(TagKeys.genre),
  year(TagKeys.date),
  trackNumber(TagKeys.trackNumber);

  const TagField(this.fileKey);

  /// The tag's name in the file. The year is written back as the whole DATE.
  final String fileKey;

  /// Artist and genre may hold several names, shown as chips.
  bool get canHoldSeveral => this == artist || this == genre;
}
