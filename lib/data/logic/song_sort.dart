import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/format/album_name.dart';
import '../../core/format/artist_name.dart';
import '../queries/library_song.dart';
import 'sort_text.dart';
import 'track_number.dart';

/// What a song list sorts by (spec §4.28 "Sort songs"). The names are saved (settings, database,
/// backups): never rename one.
enum SongSortKey {
  /// The order the user gave a playlist. Only normal playlists have it.
  myOrder,
  title,
  artist,
  album,
  dateAdded,
  year,
  length;

  /// The ways to sort a list without an order of its own.
  static const List<SongSortKey> withoutMyOrder = [title, artist, album, dateAdded, year, length];
}

enum SortDirection { ascending, descending }

/// Which sorts show group headers ("Unknown artist", "July 2019").
enum SongGroupHeaders {
  /// Artist, Album, Date added and Release year (Library › Songs).
  all,

  /// Date added and Release year (playlists).
  datesOnly,
}

extension SongSortKeyDefaults on SongSortKey {
  /// The direction a sort starts in when picked (spec §6.14).
  SortDirection get defaultDirection => switch (this) {
    SongSortKey.dateAdded || SongSortKey.year => SortDirection.descending,
    _ => SortDirection.ascending,
  };

  /// Whether the list gets [headers] for this sort.
  bool hasGroupHeaders(SongGroupHeaders headers) => switch (this) {
    SongSortKey.artist || SongSortKey.album => headers == SongGroupHeaders.all,
    SongSortKey.dateAdded || SongSortKey.year => true,
    SongSortKey.myOrder || SongSortKey.title || SongSortKey.length => false,
  };
}

@immutable
class SongSortChoice {
  const SongSortChoice(this.key, this.direction);

  const SongSortChoice.initial() : key = SongSortKey.title, direction = SortDirection.ascending;

  const SongSortChoice.myOrder() : key = SongSortKey.myOrder, direction = SortDirection.ascending;

  /// The choice as it was saved; null when none was, or by a version that knows other sorts.
  static SongSortChoice? fromSaved(String? keyName, {required bool? isDescending}) {
    final key = SongSortKey.values.asNameMap()[keyName];
    if (key == null || isDescending == null) return null;
    return SongSortChoice(key, isDescending ? SortDirection.descending : SortDirection.ascending);
  }

  final SongSortKey key;
  final SortDirection direction;

  bool get isDescending => direction == SortDirection.descending;

  /// Picking another sort starts in that sort's own direction (spec §6.14).
  SongSortChoice sortedBy(SongSortKey newKey) =>
      newKey == key ? this : SongSortChoice(newKey, newKey.defaultDirection);

  @override
  bool operator ==(Object other) =>
      other is SongSortChoice && other.key == key && other.direction == direction;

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
  bool operator ==(Object other) => other is NamedGroupHeader && other.name == name;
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
  const SongEntry(this.song, this.indexInSongs, this.sourceIndex);
  final LibrarySong song;

  /// Position among the songs only (headers not counted), for the play queue.
  final int indexInSongs;

  /// The song's place in the list that was sorted. A playlist may hold a song twice.
  final int sourceIndex;
}

final class HeaderEntry extends SongListEntry {
  const HeaderEntry(this.header);
  final SongGroupHeader header;
}

/// Sorts [songs] by [choice] (spec §6.14): songs with no value go last in
/// either direction; ties sort by title, then by id and place so every sort agrees. The songs of an
/// album are in track order, in either direction.
/// Adds group headers for the sorts that have them. Names that sort alike but are written
/// differently ("ABBA", "Abba") each keep their songs together, under one header.
List<SongListEntry> sortSongs(
  List<LibrarySong> songs,
  SongSortChoice choice, {
  SongGroupHeaders headers = SongGroupHeaders.all,
}) {
  if (choice.key == SongSortKey.myOrder) {
    return [for (final (i, song) in songs.indexed) SongEntry(song, i, i)];
  }
  final keyed = [for (final (i, song) in songs.indexed) _Keyed(song, choice.key, i)];
  final sign = choice.direction == SortDirection.ascending ? 1 : -1;
  final hasHeaders = choice.key.hasGroupHeaders(headers);
  keyed.sort((a, b) {
    if (a.isMissing != b.isMissing) return a.isMissing ? 1 : -1;
    if (!a.isMissing) {
      final byValue = a.compareValue(b) * sign;
      if (byValue != 0) return byValue;
    }
    if (hasHeaders) {
      final byName = a.headerName.compareTo(b.headerName) * sign;
      if (byName != 0) return byName;
    }
    final byTrack = a.albumOrder.compareTo(b.albumOrder);
    if (byTrack != 0) return byTrack;
    final byTitle = compareSortText(a.titleText, b.titleText);
    if (byTitle != 0) return byTitle;
    final byId = a.song.id.compareTo(b.song.id);
    return byId != 0 ? byId : a.sourceIndex.compareTo(b.sourceIndex);
  });

  final entries = <SongListEntry>[];
  SongGroupHeader? lastHeader;
  for (var i = 0; i < keyed.length; i++) {
    final song = keyed[i].song;
    if (hasHeaders) {
      final header = groupHeaderFor(song, choice.key);
      if (header != lastHeader) {
        entries.add(HeaderEntry(header));
        lastHeader = header;
      }
    }
    entries.add(SongEntry(song, i, keyed[i].sourceIndex));
  }
  return entries;
}

/// Lists up to this long sort well within a frame, so they need no background isolate.
const int _maxSongsSortedAtOnce = 300;

/// [sortSongs], for a long list in a background isolate (10,000 songs can take longer than a
/// frame).
FutureOr<List<SongListEntry>> sortSongsOffFrame(
  List<LibrarySong> songs,
  SongSortChoice choice, {
  SongGroupHeaders headers = SongGroupHeaders.all,
}) => songs.length <= _maxSongsSortedAtOnce || choice.key == SongSortKey.myOrder
    ? sortSongs(songs, choice, headers: headers)
    : compute(_sortMessage, (songs, choice, headers));

List<SongListEntry> _sortMessage((List<LibrarySong>, SongSortChoice, SongGroupHeaders) message) =>
    sortSongs(message.$1, message.$2, headers: message.$3);

SongGroupHeader groupHeaderFor(LibrarySong song, SongSortKey key) {
  switch (key) {
    case SongSortKey.artist:
      return isUnknownArtist(song.artist)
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
      return (year == null || year <= 0) ? const NoYearHeader() : YearHeader(year);
    case SongSortKey.myOrder || SongSortKey.title || SongSortKey.length:
      throw ArgumentError.value(key, 'key', 'This sort has no group headers');
  }
}

class _Keyed {
  _Keyed(this.song, SongSortKey key, this.sourceIndex)
    : titleText = sortText(song.title),
      _text = switch (key) {
        SongSortKey.title => sortText(song.title),
        SongSortKey.artist => isUnknownArtist(song.artist) ? '' : sortText(song.artist),
        SongSortKey.album => isUnknownAlbum(song.album) ? '' : sortText(song.album),
        _ => null,
      },
      headerName = switch (key) {
        SongSortKey.artist || SongSortKey.album => switch (groupHeaderFor(song, key)) {
          NamedGroupHeader(:final name) => name,
          _ => '',
        },
        _ => '',
      },
      albumOrder = key == SongSortKey.album && !isUnknownAlbum(song.album)
          ? albumOrderOf(song.trackNumber)
          : 0,
      _number = switch (key) {
        SongSortKey.dateAdded => song.dateAddedSec,
        SongSortKey.year => song.year ?? 0,
        SongSortKey.length => song.durationMs,
        _ => null,
      };

  final LibrarySong song;
  final int sourceIndex;
  final String titleText;

  /// The artist or album name as its header shows it; empty for the other sorts and unknown names.
  final String headerName;

  /// The song's place on its album when sorting by album; 0 for the other sorts and unknown albums.
  final int albumOrder;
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
