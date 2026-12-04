import 'package:flutter/foundation.dart';
import 'package:music_player/data/logic/text_fold.dart';

import 'library_groups.dart';
import 'package:music_player/data/queries/library_song.dart';

/// What the Songs tab sorts by (spec §4.28 "Sort songs").
enum SongSortKey { title, artist, album, dateAdded, year, length }

enum SortDirection { ascending, descending }

extension SongSortKeyDefaults on SongSortKey {
  /// The direction a sort starts in when picked (spec §6.14).
  SortDirection get defaultDirection => switch (this) {
    SongSortKey.dateAdded || SongSortKey.year => SortDirection.descending,
    _ => SortDirection.ascending,
  };

  /// Sorts that show group headers ("Unknown artist", "July 2019").
  bool get hasGroupHeaders => switch (this) {
    SongSortKey.artist ||
    SongSortKey.album ||
    SongSortKey.dateAdded ||
    SongSortKey.year => true,
    SongSortKey.title || SongSortKey.length => false,
  };
}

@immutable
class SongSortChoice {
  const SongSortChoice(this.key, this.direction);

  const SongSortChoice.initial()
    : key = SongSortKey.title,
      direction = SortDirection.ascending;

  final SongSortKey key;
  final SortDirection direction;

  @override
  bool operator ==(Object other) =>
      other is SongSortChoice &&
      other.key == key &&
      other.direction == direction;

  @override
  int get hashCode => Object.hash(key, direction);
}

/// What a group header says. The page turns it into words, so the logic
/// stays free of wording.
@immutable
sealed class SongGroupHeader {
  const SongGroupHeader();
}

/// An artist or album name.
final class NamedGroupHeader extends SongGroupHeader {
  const NamedGroupHeader(this.name);
  final String name;
  @override
  bool operator ==(Object other) =>
      other is NamedGroupHeader && other.name == name;
  @override
  int get hashCode => name.hashCode;
}

final class UnknownArtistHeader extends SongGroupHeader {
  const UnknownArtistHeader();
}

final class UnknownAlbumHeader extends SongGroupHeader {
  const UnknownAlbumHeader();
}

final class NoYearHeader extends SongGroupHeader {
  const NoYearHeader();
}

final class YearHeader extends SongGroupHeader {
  const YearHeader(this.year);
  final int year;
  @override
  bool operator ==(Object other) => other is YearHeader && other.year == year;
  @override
  int get hashCode => year.hashCode;
}

/// A month of the date added ("July 2019").
final class MonthHeader extends SongGroupHeader {
  const MonthHeader(this.year, this.month);
  final int year;
  final int month;
  @override
  bool operator ==(Object other) =>
      other is MonthHeader && other.year == year && other.month == month;
  @override
  int get hashCode => Object.hash(year, month);
}

/// One entry of the sorted list: a header or a song.
@immutable
sealed class SongListEntry {
  const SongListEntry();
}

final class SongEntry extends SongListEntry {
  const SongEntry(this.song, this.indexInSongs);
  final LibrarySong song;

  /// Position among the songs only (headers not counted), for the play queue.
  final int indexInSongs;
}

final class HeaderEntry extends SongListEntry {
  const HeaderEntry(this.header);
  final SongGroupHeader header;
}

final RegExp _leadingNonWord = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);
final RegExp _digitRun = RegExp(r'\d+|\D+');

/// The text a song sorts by: accents and case folded, leading quotes and
/// brackets ignored ("'Ave Maria'" sorts under A).
String sortText(String text) {
  final folded = foldForSearch(text.trim());
  final bare = folded.replaceFirst(_leadingNonWord, '');
  return bare.isEmpty ? folded : bare;
}

/// Compares sort texts with numbers in number order ("Track 2" before
/// "Track 10").
int compareSortText(String a, String b) {
  final partsA = _digitRun.allMatches(a).map((m) => m[0]!).toList();
  final partsB = _digitRun.allMatches(b).map((m) => m[0]!).toList();
  for (var i = 0; i < partsA.length && i < partsB.length; i++) {
    final pa = partsA[i];
    final pb = partsB[i];
    final na = int.tryParse(pa);
    final nb = int.tryParse(pb);
    final byPart = (na != null && nb != null)
        ? na.compareTo(nb)
        : pa.compareTo(pb);
    if (byPart != 0) return byPart;
  }
  return partsA.length.compareTo(partsB.length);
}

/// Sorts [songs] by [choice] (spec §6.14): songs with no value go last in
/// either direction; ties sort by title, then by id so every sort agrees.
/// Adds group headers for the sorts that have them.
List<SongListEntry> sortSongs(List<LibrarySong> songs, SongSortChoice choice) {
  final keyed = [for (final song in songs) _Keyed(song, choice.key)];
  final sign = choice.direction == SortDirection.ascending ? 1 : -1;
  keyed.sort((a, b) {
    if (a.isMissing != b.isMissing) return a.isMissing ? 1 : -1;
    if (!a.isMissing) {
      final byValue = a.compareValue(b) * sign;
      if (byValue != 0) return byValue;
    }
    final byTitle = compareSortText(a.titleText, b.titleText);
    return byTitle != 0 ? byTitle : a.song.id.compareTo(b.song.id);
  });

  final entries = <SongListEntry>[];
  SongGroupHeader? lastHeader;
  for (var i = 0; i < keyed.length; i++) {
    final song = keyed[i].song;
    if (choice.key.hasGroupHeaders) {
      final header = groupHeaderFor(song, choice.key);
      if (header != lastHeader) {
        entries.add(HeaderEntry(header));
        lastHeader = header;
      }
    }
    entries.add(SongEntry(song, i));
  }
  return entries;
}

/// Runs [sortSongs] in a background isolate (10,000 songs can take longer
/// than a frame).
Future<List<SongListEntry>> sortSongsInBackground(
  List<LibrarySong> songs,
  SongSortChoice choice,
) => compute(_sortMessage, (songs, choice));

List<SongListEntry> _sortMessage((List<LibrarySong>, SongSortChoice) message) =>
    sortSongs(message.$1, message.$2);

SongGroupHeader groupHeaderFor(LibrarySong song, SongSortKey key) {
  switch (key) {
    case SongSortKey.artist:
      return song.artist.trim().isEmpty
          ? const UnknownArtistHeader()
          : NamedGroupHeader(song.artist.trim());
    case SongSortKey.album:
      return isUnknownAlbum(song.album)
          ? const UnknownAlbumHeader()
          : NamedGroupHeader(song.album.trim());
    case SongSortKey.dateAdded:
      final date = DateTime.fromMillisecondsSinceEpoch(
        song.dateAddedSec * Duration.millisecondsPerSecond,
      );
      return MonthHeader(date.year, date.month);
    case SongSortKey.year:
      final year = song.year;
      return (year == null || year <= 0)
          ? const NoYearHeader()
          : YearHeader(year);
    case SongSortKey.title || SongSortKey.length:
      throw ArgumentError.value(key, 'key', 'This sort has no group headers');
  }
}

class _Keyed {
  _Keyed(this.song, SongSortKey key)
    : titleText = sortText(song.title),
      _text = switch (key) {
        SongSortKey.title => sortText(song.title),
        SongSortKey.artist => sortText(song.artist),
        SongSortKey.album =>
          isUnknownAlbum(song.album) ? '' : sortText(song.album),
        _ => null,
      },
      _number = switch (key) {
        SongSortKey.dateAdded => song.dateAddedSec,
        SongSortKey.year => song.year ?? 0,
        SongSortKey.length => song.durationMs,
        _ => null,
      };

  final LibrarySong song;
  final String titleText;
  final String? _text;
  final int? _number;

  bool get isMissing {
    final text = _text;
    if (text != null) return text.isEmpty;
    return (_number ?? 0) <= 0;
  }

  int compareValue(_Keyed other) {
    final text = _text;
    if (text != null) return compareSortText(text, other._text!);
    return _number!.compareTo(other._number!);
  }
}
