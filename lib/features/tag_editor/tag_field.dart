import '../../platform/tag_editor_service.dart';

/// The tags the editor shows, in screen order (design FIELDS, plus Track number), then the
/// lyrics, which have their own section below the cover.
enum TagField {
  title(TagKeys.title),
  artist(TagKeys.artist),
  album(TagKeys.album),
  albumArtist(TagKeys.albumArtist),
  genre(TagKeys.genre),
  year(TagKeys.date),
  trackNumber(TagKeys.trackNumber),
  lyrics(TagKeys.lyrics);

  const TagField(this.fileKey);

  /// The tag's name in the file. The year is written back as the whole DATE.
  final String fileKey;

  /// Artist and genre may hold several names, shown as chips.
  bool get canHoldSeveral => this == artist || this == genre;

  /// The fields of the "Tags" group (every one but the lyrics).
  static final List<TagField> tagsGroup = [
    for (final field in values)
      if (field != lyrics) field,
  ];
}
