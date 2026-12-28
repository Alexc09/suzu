// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SongsTable extends Songs with TableInfo<$SongsTable, Song> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _mediaStoreIdMeta = const VerificationMeta(
    'mediaStoreId',
  );
  @override
  late final GeneratedColumn<int> mediaStoreId = GeneratedColumn<int>(
    'media_store_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumMeta = const VerificationMeta('album');
  @override
  late final GeneratedColumn<String> album = GeneratedColumn<String>(
    'album',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumArtistMeta = const VerificationMeta(
    'albumArtist',
  );
  @override
  late final GeneratedColumn<String> albumArtist = GeneratedColumn<String>(
    'album_artist',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _albumIdMeta = const VerificationMeta(
    'albumId',
  );
  @override
  late final GeneratedColumn<int> albumId = GeneratedColumn<int>(
    'album_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trackNumberMeta = const VerificationMeta(
    'trackNumber',
  );
  @override
  late final GeneratedColumn<int> trackNumber = GeneratedColumn<int>(
    'track_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yearMeta = const VerificationMeta('year');
  @override
  late final GeneratedColumn<int> year = GeneratedColumn<int>(
    'year',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  @override
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateAddedSecMeta = const VerificationMeta(
    'dateAddedSec',
  );
  @override
  late final GeneratedColumn<int> dateAddedSec = GeneratedColumn<int>(
    'date_added_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateModifiedSecMeta = const VerificationMeta(
    'dateModifiedSec',
  );
  @override
  late final GeneratedColumn<int> dateModifiedSec = GeneratedColumn<int>(
    'date_modified_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isMissingMeta = const VerificationMeta(
    'isMissing',
  );
  @override
  late final GeneratedColumn<bool> isMissing = GeneratedColumn<bool>(
    'is_missing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_missing" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _guessedDurationMsMeta = const VerificationMeta(
    'guessedDurationMs',
  );
  @override
  late final GeneratedColumn<int> guessedDurationMs = GeneratedColumn<int>(
    'guessed_duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaStoreId,
    path,
    relativePath,
    fileName,
    title,
    artist,
    album,
    albumArtist,
    albumId,
    genre,
    trackNumber,
    year,
    durationMs,
    sizeBytes,
    mimeType,
    dateAddedSec,
    dateModifiedSec,
    isMissing,
    guessedDurationMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Song> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('media_store_id')) {
      context.handle(
        _mediaStoreIdMeta,
        mediaStoreId.isAcceptableOrUnknown(
          data['media_store_id']!,
          _mediaStoreIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mediaStoreIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    } else if (isInserting) {
      context.missing(_artistMeta);
    }
    if (data.containsKey('album')) {
      context.handle(
        _albumMeta,
        album.isAcceptableOrUnknown(data['album']!, _albumMeta),
      );
    } else if (isInserting) {
      context.missing(_albumMeta);
    }
    if (data.containsKey('album_artist')) {
      context.handle(
        _albumArtistMeta,
        albumArtist.isAcceptableOrUnknown(
          data['album_artist']!,
          _albumArtistMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_albumArtistMeta);
    }
    if (data.containsKey('album_id')) {
      context.handle(
        _albumIdMeta,
        albumId.isAcceptableOrUnknown(data['album_id']!, _albumIdMeta),
      );
    } else if (isInserting) {
      context.missing(_albumIdMeta);
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('track_number')) {
      context.handle(
        _trackNumberMeta,
        trackNumber.isAcceptableOrUnknown(
          data['track_number']!,
          _trackNumberMeta,
        ),
      );
    }
    if (data.containsKey('year')) {
      context.handle(
        _yearMeta,
        year.isAcceptableOrUnknown(data['year']!, _yearMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMsMeta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_mimeTypeMeta);
    }
    if (data.containsKey('date_added_sec')) {
      context.handle(
        _dateAddedSecMeta,
        dateAddedSec.isAcceptableOrUnknown(
          data['date_added_sec']!,
          _dateAddedSecMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dateAddedSecMeta);
    }
    if (data.containsKey('date_modified_sec')) {
      context.handle(
        _dateModifiedSecMeta,
        dateModifiedSec.isAcceptableOrUnknown(
          data['date_modified_sec']!,
          _dateModifiedSecMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dateModifiedSecMeta);
    }
    if (data.containsKey('is_missing')) {
      context.handle(
        _isMissingMeta,
        isMissing.isAcceptableOrUnknown(data['is_missing']!, _isMissingMeta),
      );
    }
    if (data.containsKey('guessed_duration_ms')) {
      context.handle(
        _guessedDurationMsMeta,
        guessedDurationMs.isAcceptableOrUnknown(
          data['guessed_duration_ms']!,
          _guessedDurationMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Song map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Song(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      mediaStoreId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}media_store_id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      )!,
      album: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album'],
      )!,
      albumArtist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}album_artist'],
      )!,
      albumId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}album_id'],
      )!,
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      ),
      trackNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}track_number'],
      ),
      year: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}year'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      )!,
      dateAddedSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_added_sec'],
      )!,
      dateModifiedSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_modified_sec'],
      )!,
      isMissing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_missing'],
      )!,
      guessedDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}guessed_duration_ms'],
      ),
    );
  }

  @override
  $SongsTable createAlias(String alias) {
    return $SongsTable(attachedDatabase, alias);
  }
}

class Song extends DataClass implements Insertable<Song> {
  final int id;
  final int mediaStoreId;
  final String path;

  /// From the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final String fileName;
  final String title;
  final String artist;
  final String album;
  final String albumArtist;
  final int albumId;
  final String? genre;

  /// Disc × 1000 + track, as Android gives it (`track_number.dart`).
  final int? trackNumber;
  final int? year;
  final int durationMs;
  final int sizeBytes;
  final String mimeType;
  final int dateAddedSec;
  final int dateModifiedSec;

  /// True when the file was not found by the last scan. The row is kept so
  /// play counts, playlists and fixes come back if the file returns.
  final bool isMissing;

  /// Android's length of the file, where it is only a guess and [durationMs] is the one Suzu
  /// measured (`guessedLengthOf`). A scan compares Android's next length with it. Null in all other
  /// rows: Android's length is [durationMs] then, or the file has none.
  final int? guessedDurationMs;
  const Song({
    required this.id,
    required this.mediaStoreId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumArtist,
    required this.albumId,
    this.genre,
    this.trackNumber,
    this.year,
    required this.durationMs,
    required this.sizeBytes,
    required this.mimeType,
    required this.dateAddedSec,
    required this.dateModifiedSec,
    required this.isMissing,
    this.guessedDurationMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['media_store_id'] = Variable<int>(mediaStoreId);
    map['path'] = Variable<String>(path);
    map['relative_path'] = Variable<String>(relativePath);
    map['file_name'] = Variable<String>(fileName);
    map['title'] = Variable<String>(title);
    map['artist'] = Variable<String>(artist);
    map['album'] = Variable<String>(album);
    map['album_artist'] = Variable<String>(albumArtist);
    map['album_id'] = Variable<int>(albumId);
    if (!nullToAbsent || genre != null) {
      map['genre'] = Variable<String>(genre);
    }
    if (!nullToAbsent || trackNumber != null) {
      map['track_number'] = Variable<int>(trackNumber);
    }
    if (!nullToAbsent || year != null) {
      map['year'] = Variable<int>(year);
    }
    map['duration_ms'] = Variable<int>(durationMs);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['mime_type'] = Variable<String>(mimeType);
    map['date_added_sec'] = Variable<int>(dateAddedSec);
    map['date_modified_sec'] = Variable<int>(dateModifiedSec);
    map['is_missing'] = Variable<bool>(isMissing);
    if (!nullToAbsent || guessedDurationMs != null) {
      map['guessed_duration_ms'] = Variable<int>(guessedDurationMs);
    }
    return map;
  }

  SongsCompanion toCompanion(bool nullToAbsent) {
    return SongsCompanion(
      id: Value(id),
      mediaStoreId: Value(mediaStoreId),
      path: Value(path),
      relativePath: Value(relativePath),
      fileName: Value(fileName),
      title: Value(title),
      artist: Value(artist),
      album: Value(album),
      albumArtist: Value(albumArtist),
      albumId: Value(albumId),
      genre: genre == null && nullToAbsent
          ? const Value.absent()
          : Value(genre),
      trackNumber: trackNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(trackNumber),
      year: year == null && nullToAbsent ? const Value.absent() : Value(year),
      durationMs: Value(durationMs),
      sizeBytes: Value(sizeBytes),
      mimeType: Value(mimeType),
      dateAddedSec: Value(dateAddedSec),
      dateModifiedSec: Value(dateModifiedSec),
      isMissing: Value(isMissing),
      guessedDurationMs: guessedDurationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(guessedDurationMs),
    );
  }

  factory Song.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Song(
      id: serializer.fromJson<int>(json['id']),
      mediaStoreId: serializer.fromJson<int>(json['mediaStoreId']),
      path: serializer.fromJson<String>(json['path']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      fileName: serializer.fromJson<String>(json['fileName']),
      title: serializer.fromJson<String>(json['title']),
      artist: serializer.fromJson<String>(json['artist']),
      album: serializer.fromJson<String>(json['album']),
      albumArtist: serializer.fromJson<String>(json['albumArtist']),
      albumId: serializer.fromJson<int>(json['albumId']),
      genre: serializer.fromJson<String?>(json['genre']),
      trackNumber: serializer.fromJson<int?>(json['trackNumber']),
      year: serializer.fromJson<int?>(json['year']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      sizeBytes: serializer.fromJson<int>(json['sizeBytes']),
      mimeType: serializer.fromJson<String>(json['mimeType']),
      dateAddedSec: serializer.fromJson<int>(json['dateAddedSec']),
      dateModifiedSec: serializer.fromJson<int>(json['dateModifiedSec']),
      isMissing: serializer.fromJson<bool>(json['isMissing']),
      guessedDurationMs: serializer.fromJson<int?>(json['guessedDurationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'mediaStoreId': serializer.toJson<int>(mediaStoreId),
      'path': serializer.toJson<String>(path),
      'relativePath': serializer.toJson<String>(relativePath),
      'fileName': serializer.toJson<String>(fileName),
      'title': serializer.toJson<String>(title),
      'artist': serializer.toJson<String>(artist),
      'album': serializer.toJson<String>(album),
      'albumArtist': serializer.toJson<String>(albumArtist),
      'albumId': serializer.toJson<int>(albumId),
      'genre': serializer.toJson<String?>(genre),
      'trackNumber': serializer.toJson<int?>(trackNumber),
      'year': serializer.toJson<int?>(year),
      'durationMs': serializer.toJson<int>(durationMs),
      'sizeBytes': serializer.toJson<int>(sizeBytes),
      'mimeType': serializer.toJson<String>(mimeType),
      'dateAddedSec': serializer.toJson<int>(dateAddedSec),
      'dateModifiedSec': serializer.toJson<int>(dateModifiedSec),
      'isMissing': serializer.toJson<bool>(isMissing),
      'guessedDurationMs': serializer.toJson<int?>(guessedDurationMs),
    };
  }

  Song copyWith({
    int? id,
    int? mediaStoreId,
    String? path,
    String? relativePath,
    String? fileName,
    String? title,
    String? artist,
    String? album,
    String? albumArtist,
    int? albumId,
    Value<String?> genre = const Value.absent(),
    Value<int?> trackNumber = const Value.absent(),
    Value<int?> year = const Value.absent(),
    int? durationMs,
    int? sizeBytes,
    String? mimeType,
    int? dateAddedSec,
    int? dateModifiedSec,
    bool? isMissing,
    Value<int?> guessedDurationMs = const Value.absent(),
  }) => Song(
    id: id ?? this.id,
    mediaStoreId: mediaStoreId ?? this.mediaStoreId,
    path: path ?? this.path,
    relativePath: relativePath ?? this.relativePath,
    fileName: fileName ?? this.fileName,
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    albumArtist: albumArtist ?? this.albumArtist,
    albumId: albumId ?? this.albumId,
    genre: genre.present ? genre.value : this.genre,
    trackNumber: trackNumber.present ? trackNumber.value : this.trackNumber,
    year: year.present ? year.value : this.year,
    durationMs: durationMs ?? this.durationMs,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    mimeType: mimeType ?? this.mimeType,
    dateAddedSec: dateAddedSec ?? this.dateAddedSec,
    dateModifiedSec: dateModifiedSec ?? this.dateModifiedSec,
    isMissing: isMissing ?? this.isMissing,
    guessedDurationMs: guessedDurationMs.present
        ? guessedDurationMs.value
        : this.guessedDurationMs,
  );
  Song copyWithCompanion(SongsCompanion data) {
    return Song(
      id: data.id.present ? data.id.value : this.id,
      mediaStoreId: data.mediaStoreId.present
          ? data.mediaStoreId.value
          : this.mediaStoreId,
      path: data.path.present ? data.path.value : this.path,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      title: data.title.present ? data.title.value : this.title,
      artist: data.artist.present ? data.artist.value : this.artist,
      album: data.album.present ? data.album.value : this.album,
      albumArtist: data.albumArtist.present
          ? data.albumArtist.value
          : this.albumArtist,
      albumId: data.albumId.present ? data.albumId.value : this.albumId,
      genre: data.genre.present ? data.genre.value : this.genre,
      trackNumber: data.trackNumber.present
          ? data.trackNumber.value
          : this.trackNumber,
      year: data.year.present ? data.year.value : this.year,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      dateAddedSec: data.dateAddedSec.present
          ? data.dateAddedSec.value
          : this.dateAddedSec,
      dateModifiedSec: data.dateModifiedSec.present
          ? data.dateModifiedSec.value
          : this.dateModifiedSec,
      isMissing: data.isMissing.present ? data.isMissing.value : this.isMissing,
      guessedDurationMs: data.guessedDurationMs.present
          ? data.guessedDurationMs.value
          : this.guessedDurationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Song(')
          ..write('id: $id, ')
          ..write('mediaStoreId: $mediaStoreId, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('fileName: $fileName, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('albumId: $albumId, ')
          ..write('genre: $genre, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('year: $year, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateAddedSec: $dateAddedSec, ')
          ..write('dateModifiedSec: $dateModifiedSec, ')
          ..write('isMissing: $isMissing, ')
          ..write('guessedDurationMs: $guessedDurationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaStoreId,
    path,
    relativePath,
    fileName,
    title,
    artist,
    album,
    albumArtist,
    albumId,
    genre,
    trackNumber,
    year,
    durationMs,
    sizeBytes,
    mimeType,
    dateAddedSec,
    dateModifiedSec,
    isMissing,
    guessedDurationMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Song &&
          other.id == this.id &&
          other.mediaStoreId == this.mediaStoreId &&
          other.path == this.path &&
          other.relativePath == this.relativePath &&
          other.fileName == this.fileName &&
          other.title == this.title &&
          other.artist == this.artist &&
          other.album == this.album &&
          other.albumArtist == this.albumArtist &&
          other.albumId == this.albumId &&
          other.genre == this.genre &&
          other.trackNumber == this.trackNumber &&
          other.year == this.year &&
          other.durationMs == this.durationMs &&
          other.sizeBytes == this.sizeBytes &&
          other.mimeType == this.mimeType &&
          other.dateAddedSec == this.dateAddedSec &&
          other.dateModifiedSec == this.dateModifiedSec &&
          other.isMissing == this.isMissing &&
          other.guessedDurationMs == this.guessedDurationMs);
}

class SongsCompanion extends UpdateCompanion<Song> {
  final Value<int> id;
  final Value<int> mediaStoreId;
  final Value<String> path;
  final Value<String> relativePath;
  final Value<String> fileName;
  final Value<String> title;
  final Value<String> artist;
  final Value<String> album;
  final Value<String> albumArtist;
  final Value<int> albumId;
  final Value<String?> genre;
  final Value<int?> trackNumber;
  final Value<int?> year;
  final Value<int> durationMs;
  final Value<int> sizeBytes;
  final Value<String> mimeType;
  final Value<int> dateAddedSec;
  final Value<int> dateModifiedSec;
  final Value<bool> isMissing;
  final Value<int?> guessedDurationMs;
  const SongsCompanion({
    this.id = const Value.absent(),
    this.mediaStoreId = const Value.absent(),
    this.path = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.fileName = const Value.absent(),
    this.title = const Value.absent(),
    this.artist = const Value.absent(),
    this.album = const Value.absent(),
    this.albumArtist = const Value.absent(),
    this.albumId = const Value.absent(),
    this.genre = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.year = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.dateAddedSec = const Value.absent(),
    this.dateModifiedSec = const Value.absent(),
    this.isMissing = const Value.absent(),
    this.guessedDurationMs = const Value.absent(),
  });
  SongsCompanion.insert({
    this.id = const Value.absent(),
    required int mediaStoreId,
    required String path,
    required String relativePath,
    required String fileName,
    required String title,
    required String artist,
    required String album,
    required String albumArtist,
    required int albumId,
    this.genre = const Value.absent(),
    this.trackNumber = const Value.absent(),
    this.year = const Value.absent(),
    required int durationMs,
    required int sizeBytes,
    required String mimeType,
    required int dateAddedSec,
    required int dateModifiedSec,
    this.isMissing = const Value.absent(),
    this.guessedDurationMs = const Value.absent(),
  }) : mediaStoreId = Value(mediaStoreId),
       path = Value(path),
       relativePath = Value(relativePath),
       fileName = Value(fileName),
       title = Value(title),
       artist = Value(artist),
       album = Value(album),
       albumArtist = Value(albumArtist),
       albumId = Value(albumId),
       durationMs = Value(durationMs),
       sizeBytes = Value(sizeBytes),
       mimeType = Value(mimeType),
       dateAddedSec = Value(dateAddedSec),
       dateModifiedSec = Value(dateModifiedSec);
  static Insertable<Song> custom({
    Expression<int>? id,
    Expression<int>? mediaStoreId,
    Expression<String>? path,
    Expression<String>? relativePath,
    Expression<String>? fileName,
    Expression<String>? title,
    Expression<String>? artist,
    Expression<String>? album,
    Expression<String>? albumArtist,
    Expression<int>? albumId,
    Expression<String>? genre,
    Expression<int>? trackNumber,
    Expression<int>? year,
    Expression<int>? durationMs,
    Expression<int>? sizeBytes,
    Expression<String>? mimeType,
    Expression<int>? dateAddedSec,
    Expression<int>? dateModifiedSec,
    Expression<bool>? isMissing,
    Expression<int>? guessedDurationMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaStoreId != null) 'media_store_id': mediaStoreId,
      if (path != null) 'path': path,
      if (relativePath != null) 'relative_path': relativePath,
      if (fileName != null) 'file_name': fileName,
      if (title != null) 'title': title,
      if (artist != null) 'artist': artist,
      if (album != null) 'album': album,
      if (albumArtist != null) 'album_artist': albumArtist,
      if (albumId != null) 'album_id': albumId,
      if (genre != null) 'genre': genre,
      if (trackNumber != null) 'track_number': trackNumber,
      if (year != null) 'year': year,
      if (durationMs != null) 'duration_ms': durationMs,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (mimeType != null) 'mime_type': mimeType,
      if (dateAddedSec != null) 'date_added_sec': dateAddedSec,
      if (dateModifiedSec != null) 'date_modified_sec': dateModifiedSec,
      if (isMissing != null) 'is_missing': isMissing,
      if (guessedDurationMs != null) 'guessed_duration_ms': guessedDurationMs,
    });
  }

  SongsCompanion copyWith({
    Value<int>? id,
    Value<int>? mediaStoreId,
    Value<String>? path,
    Value<String>? relativePath,
    Value<String>? fileName,
    Value<String>? title,
    Value<String>? artist,
    Value<String>? album,
    Value<String>? albumArtist,
    Value<int>? albumId,
    Value<String?>? genre,
    Value<int?>? trackNumber,
    Value<int?>? year,
    Value<int>? durationMs,
    Value<int>? sizeBytes,
    Value<String>? mimeType,
    Value<int>? dateAddedSec,
    Value<int>? dateModifiedSec,
    Value<bool>? isMissing,
    Value<int?>? guessedDurationMs,
  }) {
    return SongsCompanion(
      id: id ?? this.id,
      mediaStoreId: mediaStoreId ?? this.mediaStoreId,
      path: path ?? this.path,
      relativePath: relativePath ?? this.relativePath,
      fileName: fileName ?? this.fileName,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      albumArtist: albumArtist ?? this.albumArtist,
      albumId: albumId ?? this.albumId,
      genre: genre ?? this.genre,
      trackNumber: trackNumber ?? this.trackNumber,
      year: year ?? this.year,
      durationMs: durationMs ?? this.durationMs,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      mimeType: mimeType ?? this.mimeType,
      dateAddedSec: dateAddedSec ?? this.dateAddedSec,
      dateModifiedSec: dateModifiedSec ?? this.dateModifiedSec,
      isMissing: isMissing ?? this.isMissing,
      guessedDurationMs: guessedDurationMs ?? this.guessedDurationMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (mediaStoreId.present) {
      map['media_store_id'] = Variable<int>(mediaStoreId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (album.present) {
      map['album'] = Variable<String>(album.value);
    }
    if (albumArtist.present) {
      map['album_artist'] = Variable<String>(albumArtist.value);
    }
    if (albumId.present) {
      map['album_id'] = Variable<int>(albumId.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (trackNumber.present) {
      map['track_number'] = Variable<int>(trackNumber.value);
    }
    if (year.present) {
      map['year'] = Variable<int>(year.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (dateAddedSec.present) {
      map['date_added_sec'] = Variable<int>(dateAddedSec.value);
    }
    if (dateModifiedSec.present) {
      map['date_modified_sec'] = Variable<int>(dateModifiedSec.value);
    }
    if (isMissing.present) {
      map['is_missing'] = Variable<bool>(isMissing.value);
    }
    if (guessedDurationMs.present) {
      map['guessed_duration_ms'] = Variable<int>(guessedDurationMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongsCompanion(')
          ..write('id: $id, ')
          ..write('mediaStoreId: $mediaStoreId, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('fileName: $fileName, ')
          ..write('title: $title, ')
          ..write('artist: $artist, ')
          ..write('album: $album, ')
          ..write('albumArtist: $albumArtist, ')
          ..write('albumId: $albumId, ')
          ..write('genre: $genre, ')
          ..write('trackNumber: $trackNumber, ')
          ..write('year: $year, ')
          ..write('durationMs: $durationMs, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('mimeType: $mimeType, ')
          ..write('dateAddedSec: $dateAddedSec, ')
          ..write('dateModifiedSec: $dateModifiedSec, ')
          ..write('isMissing: $isMissing, ')
          ..write('guessedDurationMs: $guessedDurationMs')
          ..write(')'))
        .toString();
  }
}

class $MusicFoldersTable extends MusicFolders
    with TableInfo<$MusicFoldersTable, MusicFolder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MusicFoldersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, path, relativePath, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'music_folders';
  @override
  VerificationContext validateIntegrity(
    Insertable<MusicFolder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MusicFolder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MusicFolder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $MusicFoldersTable createAlias(String alias) {
    return $MusicFoldersTable(attachedDatabase, alias);
  }
}

class MusicFolder extends DataClass implements Insertable<MusicFolder> {
  final int id;
  final String path;
  final String relativePath;
  final DateTime addedAt;
  const MusicFolder({
    required this.id,
    required this.path,
    required this.relativePath,
    required this.addedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['path'] = Variable<String>(path);
    map['relative_path'] = Variable<String>(relativePath);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  MusicFoldersCompanion toCompanion(bool nullToAbsent) {
    return MusicFoldersCompanion(
      id: Value(id),
      path: Value(path),
      relativePath: Value(relativePath),
      addedAt: Value(addedAt),
    );
  }

  factory MusicFolder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MusicFolder(
      id: serializer.fromJson<int>(json['id']),
      path: serializer.fromJson<String>(json['path']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'path': serializer.toJson<String>(path),
      'relativePath': serializer.toJson<String>(relativePath),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  MusicFolder copyWith({
    int? id,
    String? path,
    String? relativePath,
    DateTime? addedAt,
  }) => MusicFolder(
    id: id ?? this.id,
    path: path ?? this.path,
    relativePath: relativePath ?? this.relativePath,
    addedAt: addedAt ?? this.addedAt,
  );
  MusicFolder copyWithCompanion(MusicFoldersCompanion data) {
    return MusicFolder(
      id: data.id.present ? data.id.value : this.id,
      path: data.path.present ? data.path.value : this.path,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MusicFolder(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, path, relativePath, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MusicFolder &&
          other.id == this.id &&
          other.path == this.path &&
          other.relativePath == this.relativePath &&
          other.addedAt == this.addedAt);
}

class MusicFoldersCompanion extends UpdateCompanion<MusicFolder> {
  final Value<int> id;
  final Value<String> path;
  final Value<String> relativePath;
  final Value<DateTime> addedAt;
  const MusicFoldersCompanion({
    this.id = const Value.absent(),
    this.path = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  MusicFoldersCompanion.insert({
    this.id = const Value.absent(),
    required String path,
    required String relativePath,
    required DateTime addedAt,
  }) : path = Value(path),
       relativePath = Value(relativePath),
       addedAt = Value(addedAt);
  static Insertable<MusicFolder> custom({
    Expression<int>? id,
    Expression<String>? path,
    Expression<String>? relativePath,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (path != null) 'path': path,
      if (relativePath != null) 'relative_path': relativePath,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  MusicFoldersCompanion copyWith({
    Value<int>? id,
    Value<String>? path,
    Value<String>? relativePath,
    Value<DateTime>? addedAt,
  }) {
    return MusicFoldersCompanion(
      id: id ?? this.id,
      path: path ?? this.path,
      relativePath: relativePath ?? this.relativePath,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MusicFoldersCompanion(')
          ..write('id: $id, ')
          ..write('path: $path, ')
          ..write('relativePath: $relativePath, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

class $SongAnalysisTable extends SongAnalysis
    with TableInfo<$SongAnalysisTable, SongAnalysisRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongAnalysisTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<AnalysisSource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AnalysisSource>($SongAnalysisTable.$convertersource);
  static const VerificationMeta _style1Meta = const VerificationMeta('style1');
  @override
  late final GeneratedColumn<String> style1 = GeneratedColumn<String>(
    'style1',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _style1ScoreMeta = const VerificationMeta(
    'style1Score',
  );
  @override
  late final GeneratedColumn<double> style1Score = GeneratedColumn<double>(
    'style1_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _style2Meta = const VerificationMeta('style2');
  @override
  late final GeneratedColumn<String> style2 = GeneratedColumn<String>(
    'style2',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _style2ScoreMeta = const VerificationMeta(
    'style2Score',
  );
  @override
  late final GeneratedColumn<double> style2Score = GeneratedColumn<double>(
    'style2_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _style3Meta = const VerificationMeta('style3');
  @override
  late final GeneratedColumn<String> style3 = GeneratedColumn<String>(
    'style3',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _style3ScoreMeta = const VerificationMeta(
    'style3Score',
  );
  @override
  late final GeneratedColumn<double> style3Score = GeneratedColumn<double>(
    'style3_score',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hasVocalsMeta = const VerificationMeta(
    'hasVocals',
  );
  @override
  late final GeneratedColumn<bool> hasVocals = GeneratedColumn<bool>(
    'has_vocals',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_vocals" IN (0, 1))',
    ),
  );
  static const VerificationMeta _voiceProbabilityMeta = const VerificationMeta(
    'voiceProbability',
  );
  @override
  late final GeneratedColumn<double> voiceProbability = GeneratedColumn<double>(
    'voice_probability',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageCodeMeta = const VerificationMeta(
    'languageCode',
  );
  @override
  late final GeneratedColumn<String> languageCode = GeneratedColumn<String>(
    'language_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageProbabilityMeta =
      const VerificationMeta('languageProbability');
  @override
  late final GeneratedColumn<double> languageProbability =
      GeneratedColumn<double>(
        'language_probability',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _bpmMeta = const VerificationMeta('bpm');
  @override
  late final GeneratedColumn<double> bpm = GeneratedColumn<double>(
    'bpm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bpmConfidenceMeta = const VerificationMeta(
    'bpmConfidence',
  );
  @override
  late final GeneratedColumn<double> bpmConfidence = GeneratedColumn<double>(
    'bpm_confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _musicalKeyMeta = const VerificationMeta(
    'musicalKey',
  );
  @override
  late final GeneratedColumn<String> musicalKey = GeneratedColumn<String>(
    'musical_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keyStrengthMeta = const VerificationMeta(
    'keyStrength',
  );
  @override
  late final GeneratedColumn<double> keyStrength = GeneratedColumn<double>(
    'key_strength',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageVersionMeta = const VerificationMeta(
    'languageVersion',
  );
  @override
  late final GeneratedColumn<int> languageVersion = GeneratedColumn<int>(
    'language_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _tempoKeyVersionMeta = const VerificationMeta(
    'tempoKeyVersion',
  );
  @override
  late final GeneratedColumn<int> tempoKeyVersion = GeneratedColumn<int>(
    'tempo_key_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _loudnessLufsMeta = const VerificationMeta(
    'loudnessLufs',
  );
  @override
  late final GeneratedColumn<double> loudnessLufs = GeneratedColumn<double>(
    'loudness_lufs',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loudnessVersionMeta = const VerificationMeta(
    'loudnessVersion',
  );
  @override
  late final GeneratedColumn<int> loudnessVersion = GeneratedColumn<int>(
    'loudness_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _danceabilityMeta = const VerificationMeta(
    'danceability',
  );
  @override
  late final GeneratedColumn<double> danceability = GeneratedColumn<double>(
    'danceability',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodHappyMeta = const VerificationMeta(
    'moodHappy',
  );
  @override
  late final GeneratedColumn<double> moodHappy = GeneratedColumn<double>(
    'mood_happy',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodSadMeta = const VerificationMeta(
    'moodSad',
  );
  @override
  late final GeneratedColumn<double> moodSad = GeneratedColumn<double>(
    'mood_sad',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodRelaxedMeta = const VerificationMeta(
    'moodRelaxed',
  );
  @override
  late final GeneratedColumn<double> moodRelaxed = GeneratedColumn<double>(
    'mood_relaxed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _moodAggressiveMeta = const VerificationMeta(
    'moodAggressive',
  );
  @override
  late final GeneratedColumn<double> moodAggressive = GeneratedColumn<double>(
    'mood_aggressive',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _soundPartyMeta = const VerificationMeta(
    'soundParty',
  );
  @override
  late final GeneratedColumn<double> soundParty = GeneratedColumn<double>(
    'sound_party',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _soundAcousticMeta = const VerificationMeta(
    'soundAcoustic',
  );
  @override
  late final GeneratedColumn<double> soundAcoustic = GeneratedColumn<double>(
    'sound_acoustic',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _soundElectronicMeta = const VerificationMeta(
    'soundElectronic',
  );
  @override
  late final GeneratedColumn<double> soundElectronic = GeneratedColumn<double>(
    'sound_electronic',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instrumentScoresJsonMeta =
      const VerificationMeta('instrumentScoresJson');
  @override
  late final GeneratedColumn<String> instrumentScoresJson =
      GeneratedColumn<String>(
        'instrument_scores_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _embeddingMeta = const VerificationMeta(
    'embedding',
  );
  @override
  late final GeneratedColumn<Uint8List> embedding = GeneratedColumn<Uint8List>(
    'embedding',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _analysedAtMeta = const VerificationMeta(
    'analysedAt',
  );
  @override
  late final GeneratedColumn<DateTime> analysedAt = GeneratedColumn<DateTime>(
    'analysed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    songId,
    source,
    style1,
    style1Score,
    style2,
    style2Score,
    style3,
    style3Score,
    hasVocals,
    voiceProbability,
    languageCode,
    languageProbability,
    bpm,
    bpmConfidence,
    musicalKey,
    keyStrength,
    languageVersion,
    tempoKeyVersion,
    loudnessLufs,
    loudnessVersion,
    danceability,
    moodHappy,
    moodSad,
    moodRelaxed,
    moodAggressive,
    soundParty,
    soundAcoustic,
    soundElectronic,
    instrumentScoresJson,
    embedding,
    analysedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_analysis';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongAnalysisRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('style1')) {
      context.handle(
        _style1Meta,
        style1.isAcceptableOrUnknown(data['style1']!, _style1Meta),
      );
    }
    if (data.containsKey('style1_score')) {
      context.handle(
        _style1ScoreMeta,
        style1Score.isAcceptableOrUnknown(
          data['style1_score']!,
          _style1ScoreMeta,
        ),
      );
    }
    if (data.containsKey('style2')) {
      context.handle(
        _style2Meta,
        style2.isAcceptableOrUnknown(data['style2']!, _style2Meta),
      );
    }
    if (data.containsKey('style2_score')) {
      context.handle(
        _style2ScoreMeta,
        style2Score.isAcceptableOrUnknown(
          data['style2_score']!,
          _style2ScoreMeta,
        ),
      );
    }
    if (data.containsKey('style3')) {
      context.handle(
        _style3Meta,
        style3.isAcceptableOrUnknown(data['style3']!, _style3Meta),
      );
    }
    if (data.containsKey('style3_score')) {
      context.handle(
        _style3ScoreMeta,
        style3Score.isAcceptableOrUnknown(
          data['style3_score']!,
          _style3ScoreMeta,
        ),
      );
    }
    if (data.containsKey('has_vocals')) {
      context.handle(
        _hasVocalsMeta,
        hasVocals.isAcceptableOrUnknown(data['has_vocals']!, _hasVocalsMeta),
      );
    } else if (isInserting) {
      context.missing(_hasVocalsMeta);
    }
    if (data.containsKey('voice_probability')) {
      context.handle(
        _voiceProbabilityMeta,
        voiceProbability.isAcceptableOrUnknown(
          data['voice_probability']!,
          _voiceProbabilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_voiceProbabilityMeta);
    }
    if (data.containsKey('language_code')) {
      context.handle(
        _languageCodeMeta,
        languageCode.isAcceptableOrUnknown(
          data['language_code']!,
          _languageCodeMeta,
        ),
      );
    }
    if (data.containsKey('language_probability')) {
      context.handle(
        _languageProbabilityMeta,
        languageProbability.isAcceptableOrUnknown(
          data['language_probability']!,
          _languageProbabilityMeta,
        ),
      );
    }
    if (data.containsKey('bpm')) {
      context.handle(
        _bpmMeta,
        bpm.isAcceptableOrUnknown(data['bpm']!, _bpmMeta),
      );
    }
    if (data.containsKey('bpm_confidence')) {
      context.handle(
        _bpmConfidenceMeta,
        bpmConfidence.isAcceptableOrUnknown(
          data['bpm_confidence']!,
          _bpmConfidenceMeta,
        ),
      );
    }
    if (data.containsKey('musical_key')) {
      context.handle(
        _musicalKeyMeta,
        musicalKey.isAcceptableOrUnknown(data['musical_key']!, _musicalKeyMeta),
      );
    }
    if (data.containsKey('key_strength')) {
      context.handle(
        _keyStrengthMeta,
        keyStrength.isAcceptableOrUnknown(
          data['key_strength']!,
          _keyStrengthMeta,
        ),
      );
    }
    if (data.containsKey('language_version')) {
      context.handle(
        _languageVersionMeta,
        languageVersion.isAcceptableOrUnknown(
          data['language_version']!,
          _languageVersionMeta,
        ),
      );
    }
    if (data.containsKey('tempo_key_version')) {
      context.handle(
        _tempoKeyVersionMeta,
        tempoKeyVersion.isAcceptableOrUnknown(
          data['tempo_key_version']!,
          _tempoKeyVersionMeta,
        ),
      );
    }
    if (data.containsKey('loudness_lufs')) {
      context.handle(
        _loudnessLufsMeta,
        loudnessLufs.isAcceptableOrUnknown(
          data['loudness_lufs']!,
          _loudnessLufsMeta,
        ),
      );
    }
    if (data.containsKey('loudness_version')) {
      context.handle(
        _loudnessVersionMeta,
        loudnessVersion.isAcceptableOrUnknown(
          data['loudness_version']!,
          _loudnessVersionMeta,
        ),
      );
    }
    if (data.containsKey('danceability')) {
      context.handle(
        _danceabilityMeta,
        danceability.isAcceptableOrUnknown(
          data['danceability']!,
          _danceabilityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_danceabilityMeta);
    }
    if (data.containsKey('mood_happy')) {
      context.handle(
        _moodHappyMeta,
        moodHappy.isAcceptableOrUnknown(data['mood_happy']!, _moodHappyMeta),
      );
    } else if (isInserting) {
      context.missing(_moodHappyMeta);
    }
    if (data.containsKey('mood_sad')) {
      context.handle(
        _moodSadMeta,
        moodSad.isAcceptableOrUnknown(data['mood_sad']!, _moodSadMeta),
      );
    } else if (isInserting) {
      context.missing(_moodSadMeta);
    }
    if (data.containsKey('mood_relaxed')) {
      context.handle(
        _moodRelaxedMeta,
        moodRelaxed.isAcceptableOrUnknown(
          data['mood_relaxed']!,
          _moodRelaxedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moodRelaxedMeta);
    }
    if (data.containsKey('mood_aggressive')) {
      context.handle(
        _moodAggressiveMeta,
        moodAggressive.isAcceptableOrUnknown(
          data['mood_aggressive']!,
          _moodAggressiveMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_moodAggressiveMeta);
    }
    if (data.containsKey('sound_party')) {
      context.handle(
        _soundPartyMeta,
        soundParty.isAcceptableOrUnknown(data['sound_party']!, _soundPartyMeta),
      );
    }
    if (data.containsKey('sound_acoustic')) {
      context.handle(
        _soundAcousticMeta,
        soundAcoustic.isAcceptableOrUnknown(
          data['sound_acoustic']!,
          _soundAcousticMeta,
        ),
      );
    }
    if (data.containsKey('sound_electronic')) {
      context.handle(
        _soundElectronicMeta,
        soundElectronic.isAcceptableOrUnknown(
          data['sound_electronic']!,
          _soundElectronicMeta,
        ),
      );
    }
    if (data.containsKey('instrument_scores_json')) {
      context.handle(
        _instrumentScoresJsonMeta,
        instrumentScoresJson.isAcceptableOrUnknown(
          data['instrument_scores_json']!,
          _instrumentScoresJsonMeta,
        ),
      );
    }
    if (data.containsKey('embedding')) {
      context.handle(
        _embeddingMeta,
        embedding.isAcceptableOrUnknown(data['embedding']!, _embeddingMeta),
      );
    } else if (isInserting) {
      context.missing(_embeddingMeta);
    }
    if (data.containsKey('analysed_at')) {
      context.handle(
        _analysedAtMeta,
        analysedAt.isAcceptableOrUnknown(data['analysed_at']!, _analysedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_analysedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongAnalysisRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongAnalysisRow(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      source: $SongAnalysisTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      style1: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}style1'],
      ),
      style1Score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}style1_score'],
      ),
      style2: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}style2'],
      ),
      style2Score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}style2_score'],
      ),
      style3: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}style3'],
      ),
      style3Score: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}style3_score'],
      ),
      hasVocals: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_vocals'],
      )!,
      voiceProbability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}voice_probability'],
      )!,
      languageCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language_code'],
      ),
      languageProbability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}language_probability'],
      ),
      bpm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bpm'],
      ),
      bpmConfidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bpm_confidence'],
      ),
      musicalKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}musical_key'],
      ),
      keyStrength: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}key_strength'],
      ),
      languageVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}language_version'],
      )!,
      tempoKeyVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tempo_key_version'],
      )!,
      loudnessLufs: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}loudness_lufs'],
      ),
      loudnessVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}loudness_version'],
      )!,
      danceability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}danceability'],
      )!,
      moodHappy: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_happy'],
      )!,
      moodSad: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_sad'],
      )!,
      moodRelaxed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_relaxed'],
      )!,
      moodAggressive: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mood_aggressive'],
      )!,
      soundParty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sound_party'],
      ),
      soundAcoustic: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sound_acoustic'],
      ),
      soundElectronic: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sound_electronic'],
      ),
      instrumentScoresJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instrument_scores_json'],
      ),
      embedding: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}embedding'],
      )!,
      analysedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}analysed_at'],
      )!,
    );
  }

  @override
  $SongAnalysisTable createAlias(String alias) {
    return $SongAnalysisTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<AnalysisSource, String, String> $convertersource =
      const EnumNameConverter<AnalysisSource>(AnalysisSource.values);
}

class SongAnalysisRow extends DataClass implements Insertable<SongAnalysisRow> {
  final int songId;
  final AnalysisSource source;
  final String? style1;
  final double? style1Score;
  final String? style2;
  final double? style2Score;
  final String? style3;
  final double? style3Score;
  final bool hasVocals;

  /// Probability that the song has singing (0–1).
  final double voiceProbability;

  /// Whisper language code (`ja`, `ko` …); null for instrumentals.
  final String? languageCode;
  final double? languageProbability;
  final double? bpm;
  final double? bpmConfidence;

  /// For example `Eb major`.
  final String? musicalKey;
  final double? keyStrength;

  /// For `phone` rows: the version of the phone's language detector that worked out the language
  /// (0 = not worked out yet). A newer detector fills it in again without redoing the tags.
  /// Unused for `imported` rows.
  final int languageVersion;

  /// The same for BPM and key.
  final int tempoKeyVersion;

  /// EBU R128 integrated loudness in LUFS, measured on the phone for loudness levelling; null when
  /// not measured yet or silent. Measured for `imported` rows too (the computer's tagger never
  /// measured it).
  final double? loudnessLufs;

  /// The version of the phone's loudness meter that measured [loudnessLufs] (0 = not measured
  /// yet), for both sources. A newer meter measures the songs again.
  final int loudnessVersion;
  final double danceability;
  final double moodHappy;
  final double moodSad;
  final double moodRelaxed;
  final double moodAggressive;

  /// Raw scores (0–1), kept so the rules can be retuned later. Party and Acoustic are moods
  /// (`mood_instrument_tags.dart`); they were "sound" tags before schema v7, hence the names.
  /// Electronic is kept but not shown. Null when the tags file had none.
  final double? soundParty;
  final double? soundAcoustic;
  final double? soundElectronic;

  /// All 40 Jamendo instrument scores as a JSON object
  /// (`{"piano": 0.971, …}`); null when the tags file had none.
  final String? instrumentScoresJson;

  /// 1,280 little-endian float32 values (see `embedding_codec.dart`).
  final Uint8List embedding;
  final DateTime analysedAt;
  const SongAnalysisRow({
    required this.songId,
    required this.source,
    this.style1,
    this.style1Score,
    this.style2,
    this.style2Score,
    this.style3,
    this.style3Score,
    required this.hasVocals,
    required this.voiceProbability,
    this.languageCode,
    this.languageProbability,
    this.bpm,
    this.bpmConfidence,
    this.musicalKey,
    this.keyStrength,
    required this.languageVersion,
    required this.tempoKeyVersion,
    this.loudnessLufs,
    required this.loudnessVersion,
    required this.danceability,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
    this.soundParty,
    this.soundAcoustic,
    this.soundElectronic,
    this.instrumentScoresJson,
    required this.embedding,
    required this.analysedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    {
      map['source'] = Variable<String>(
        $SongAnalysisTable.$convertersource.toSql(source),
      );
    }
    if (!nullToAbsent || style1 != null) {
      map['style1'] = Variable<String>(style1);
    }
    if (!nullToAbsent || style1Score != null) {
      map['style1_score'] = Variable<double>(style1Score);
    }
    if (!nullToAbsent || style2 != null) {
      map['style2'] = Variable<String>(style2);
    }
    if (!nullToAbsent || style2Score != null) {
      map['style2_score'] = Variable<double>(style2Score);
    }
    if (!nullToAbsent || style3 != null) {
      map['style3'] = Variable<String>(style3);
    }
    if (!nullToAbsent || style3Score != null) {
      map['style3_score'] = Variable<double>(style3Score);
    }
    map['has_vocals'] = Variable<bool>(hasVocals);
    map['voice_probability'] = Variable<double>(voiceProbability);
    if (!nullToAbsent || languageCode != null) {
      map['language_code'] = Variable<String>(languageCode);
    }
    if (!nullToAbsent || languageProbability != null) {
      map['language_probability'] = Variable<double>(languageProbability);
    }
    if (!nullToAbsent || bpm != null) {
      map['bpm'] = Variable<double>(bpm);
    }
    if (!nullToAbsent || bpmConfidence != null) {
      map['bpm_confidence'] = Variable<double>(bpmConfidence);
    }
    if (!nullToAbsent || musicalKey != null) {
      map['musical_key'] = Variable<String>(musicalKey);
    }
    if (!nullToAbsent || keyStrength != null) {
      map['key_strength'] = Variable<double>(keyStrength);
    }
    map['language_version'] = Variable<int>(languageVersion);
    map['tempo_key_version'] = Variable<int>(tempoKeyVersion);
    if (!nullToAbsent || loudnessLufs != null) {
      map['loudness_lufs'] = Variable<double>(loudnessLufs);
    }
    map['loudness_version'] = Variable<int>(loudnessVersion);
    map['danceability'] = Variable<double>(danceability);
    map['mood_happy'] = Variable<double>(moodHappy);
    map['mood_sad'] = Variable<double>(moodSad);
    map['mood_relaxed'] = Variable<double>(moodRelaxed);
    map['mood_aggressive'] = Variable<double>(moodAggressive);
    if (!nullToAbsent || soundParty != null) {
      map['sound_party'] = Variable<double>(soundParty);
    }
    if (!nullToAbsent || soundAcoustic != null) {
      map['sound_acoustic'] = Variable<double>(soundAcoustic);
    }
    if (!nullToAbsent || soundElectronic != null) {
      map['sound_electronic'] = Variable<double>(soundElectronic);
    }
    if (!nullToAbsent || instrumentScoresJson != null) {
      map['instrument_scores_json'] = Variable<String>(instrumentScoresJson);
    }
    map['embedding'] = Variable<Uint8List>(embedding);
    map['analysed_at'] = Variable<DateTime>(analysedAt);
    return map;
  }

  SongAnalysisCompanion toCompanion(bool nullToAbsent) {
    return SongAnalysisCompanion(
      songId: Value(songId),
      source: Value(source),
      style1: style1 == null && nullToAbsent
          ? const Value.absent()
          : Value(style1),
      style1Score: style1Score == null && nullToAbsent
          ? const Value.absent()
          : Value(style1Score),
      style2: style2 == null && nullToAbsent
          ? const Value.absent()
          : Value(style2),
      style2Score: style2Score == null && nullToAbsent
          ? const Value.absent()
          : Value(style2Score),
      style3: style3 == null && nullToAbsent
          ? const Value.absent()
          : Value(style3),
      style3Score: style3Score == null && nullToAbsent
          ? const Value.absent()
          : Value(style3Score),
      hasVocals: Value(hasVocals),
      voiceProbability: Value(voiceProbability),
      languageCode: languageCode == null && nullToAbsent
          ? const Value.absent()
          : Value(languageCode),
      languageProbability: languageProbability == null && nullToAbsent
          ? const Value.absent()
          : Value(languageProbability),
      bpm: bpm == null && nullToAbsent ? const Value.absent() : Value(bpm),
      bpmConfidence: bpmConfidence == null && nullToAbsent
          ? const Value.absent()
          : Value(bpmConfidence),
      musicalKey: musicalKey == null && nullToAbsent
          ? const Value.absent()
          : Value(musicalKey),
      keyStrength: keyStrength == null && nullToAbsent
          ? const Value.absent()
          : Value(keyStrength),
      languageVersion: Value(languageVersion),
      tempoKeyVersion: Value(tempoKeyVersion),
      loudnessLufs: loudnessLufs == null && nullToAbsent
          ? const Value.absent()
          : Value(loudnessLufs),
      loudnessVersion: Value(loudnessVersion),
      danceability: Value(danceability),
      moodHappy: Value(moodHappy),
      moodSad: Value(moodSad),
      moodRelaxed: Value(moodRelaxed),
      moodAggressive: Value(moodAggressive),
      soundParty: soundParty == null && nullToAbsent
          ? const Value.absent()
          : Value(soundParty),
      soundAcoustic: soundAcoustic == null && nullToAbsent
          ? const Value.absent()
          : Value(soundAcoustic),
      soundElectronic: soundElectronic == null && nullToAbsent
          ? const Value.absent()
          : Value(soundElectronic),
      instrumentScoresJson: instrumentScoresJson == null && nullToAbsent
          ? const Value.absent()
          : Value(instrumentScoresJson),
      embedding: Value(embedding),
      analysedAt: Value(analysedAt),
    );
  }

  factory SongAnalysisRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongAnalysisRow(
      songId: serializer.fromJson<int>(json['songId']),
      source: $SongAnalysisTable.$convertersource.fromJson(
        serializer.fromJson<String>(json['source']),
      ),
      style1: serializer.fromJson<String?>(json['style1']),
      style1Score: serializer.fromJson<double?>(json['style1Score']),
      style2: serializer.fromJson<String?>(json['style2']),
      style2Score: serializer.fromJson<double?>(json['style2Score']),
      style3: serializer.fromJson<String?>(json['style3']),
      style3Score: serializer.fromJson<double?>(json['style3Score']),
      hasVocals: serializer.fromJson<bool>(json['hasVocals']),
      voiceProbability: serializer.fromJson<double>(json['voiceProbability']),
      languageCode: serializer.fromJson<String?>(json['languageCode']),
      languageProbability: serializer.fromJson<double?>(
        json['languageProbability'],
      ),
      bpm: serializer.fromJson<double?>(json['bpm']),
      bpmConfidence: serializer.fromJson<double?>(json['bpmConfidence']),
      musicalKey: serializer.fromJson<String?>(json['musicalKey']),
      keyStrength: serializer.fromJson<double?>(json['keyStrength']),
      languageVersion: serializer.fromJson<int>(json['languageVersion']),
      tempoKeyVersion: serializer.fromJson<int>(json['tempoKeyVersion']),
      loudnessLufs: serializer.fromJson<double?>(json['loudnessLufs']),
      loudnessVersion: serializer.fromJson<int>(json['loudnessVersion']),
      danceability: serializer.fromJson<double>(json['danceability']),
      moodHappy: serializer.fromJson<double>(json['moodHappy']),
      moodSad: serializer.fromJson<double>(json['moodSad']),
      moodRelaxed: serializer.fromJson<double>(json['moodRelaxed']),
      moodAggressive: serializer.fromJson<double>(json['moodAggressive']),
      soundParty: serializer.fromJson<double?>(json['soundParty']),
      soundAcoustic: serializer.fromJson<double?>(json['soundAcoustic']),
      soundElectronic: serializer.fromJson<double?>(json['soundElectronic']),
      instrumentScoresJson: serializer.fromJson<String?>(
        json['instrumentScoresJson'],
      ),
      embedding: serializer.fromJson<Uint8List>(json['embedding']),
      analysedAt: serializer.fromJson<DateTime>(json['analysedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'source': serializer.toJson<String>(
        $SongAnalysisTable.$convertersource.toJson(source),
      ),
      'style1': serializer.toJson<String?>(style1),
      'style1Score': serializer.toJson<double?>(style1Score),
      'style2': serializer.toJson<String?>(style2),
      'style2Score': serializer.toJson<double?>(style2Score),
      'style3': serializer.toJson<String?>(style3),
      'style3Score': serializer.toJson<double?>(style3Score),
      'hasVocals': serializer.toJson<bool>(hasVocals),
      'voiceProbability': serializer.toJson<double>(voiceProbability),
      'languageCode': serializer.toJson<String?>(languageCode),
      'languageProbability': serializer.toJson<double?>(languageProbability),
      'bpm': serializer.toJson<double?>(bpm),
      'bpmConfidence': serializer.toJson<double?>(bpmConfidence),
      'musicalKey': serializer.toJson<String?>(musicalKey),
      'keyStrength': serializer.toJson<double?>(keyStrength),
      'languageVersion': serializer.toJson<int>(languageVersion),
      'tempoKeyVersion': serializer.toJson<int>(tempoKeyVersion),
      'loudnessLufs': serializer.toJson<double?>(loudnessLufs),
      'loudnessVersion': serializer.toJson<int>(loudnessVersion),
      'danceability': serializer.toJson<double>(danceability),
      'moodHappy': serializer.toJson<double>(moodHappy),
      'moodSad': serializer.toJson<double>(moodSad),
      'moodRelaxed': serializer.toJson<double>(moodRelaxed),
      'moodAggressive': serializer.toJson<double>(moodAggressive),
      'soundParty': serializer.toJson<double?>(soundParty),
      'soundAcoustic': serializer.toJson<double?>(soundAcoustic),
      'soundElectronic': serializer.toJson<double?>(soundElectronic),
      'instrumentScoresJson': serializer.toJson<String?>(instrumentScoresJson),
      'embedding': serializer.toJson<Uint8List>(embedding),
      'analysedAt': serializer.toJson<DateTime>(analysedAt),
    };
  }

  SongAnalysisRow copyWith({
    int? songId,
    AnalysisSource? source,
    Value<String?> style1 = const Value.absent(),
    Value<double?> style1Score = const Value.absent(),
    Value<String?> style2 = const Value.absent(),
    Value<double?> style2Score = const Value.absent(),
    Value<String?> style3 = const Value.absent(),
    Value<double?> style3Score = const Value.absent(),
    bool? hasVocals,
    double? voiceProbability,
    Value<String?> languageCode = const Value.absent(),
    Value<double?> languageProbability = const Value.absent(),
    Value<double?> bpm = const Value.absent(),
    Value<double?> bpmConfidence = const Value.absent(),
    Value<String?> musicalKey = const Value.absent(),
    Value<double?> keyStrength = const Value.absent(),
    int? languageVersion,
    int? tempoKeyVersion,
    Value<double?> loudnessLufs = const Value.absent(),
    int? loudnessVersion,
    double? danceability,
    double? moodHappy,
    double? moodSad,
    double? moodRelaxed,
    double? moodAggressive,
    Value<double?> soundParty = const Value.absent(),
    Value<double?> soundAcoustic = const Value.absent(),
    Value<double?> soundElectronic = const Value.absent(),
    Value<String?> instrumentScoresJson = const Value.absent(),
    Uint8List? embedding,
    DateTime? analysedAt,
  }) => SongAnalysisRow(
    songId: songId ?? this.songId,
    source: source ?? this.source,
    style1: style1.present ? style1.value : this.style1,
    style1Score: style1Score.present ? style1Score.value : this.style1Score,
    style2: style2.present ? style2.value : this.style2,
    style2Score: style2Score.present ? style2Score.value : this.style2Score,
    style3: style3.present ? style3.value : this.style3,
    style3Score: style3Score.present ? style3Score.value : this.style3Score,
    hasVocals: hasVocals ?? this.hasVocals,
    voiceProbability: voiceProbability ?? this.voiceProbability,
    languageCode: languageCode.present ? languageCode.value : this.languageCode,
    languageProbability: languageProbability.present
        ? languageProbability.value
        : this.languageProbability,
    bpm: bpm.present ? bpm.value : this.bpm,
    bpmConfidence: bpmConfidence.present
        ? bpmConfidence.value
        : this.bpmConfidence,
    musicalKey: musicalKey.present ? musicalKey.value : this.musicalKey,
    keyStrength: keyStrength.present ? keyStrength.value : this.keyStrength,
    languageVersion: languageVersion ?? this.languageVersion,
    tempoKeyVersion: tempoKeyVersion ?? this.tempoKeyVersion,
    loudnessLufs: loudnessLufs.present ? loudnessLufs.value : this.loudnessLufs,
    loudnessVersion: loudnessVersion ?? this.loudnessVersion,
    danceability: danceability ?? this.danceability,
    moodHappy: moodHappy ?? this.moodHappy,
    moodSad: moodSad ?? this.moodSad,
    moodRelaxed: moodRelaxed ?? this.moodRelaxed,
    moodAggressive: moodAggressive ?? this.moodAggressive,
    soundParty: soundParty.present ? soundParty.value : this.soundParty,
    soundAcoustic: soundAcoustic.present
        ? soundAcoustic.value
        : this.soundAcoustic,
    soundElectronic: soundElectronic.present
        ? soundElectronic.value
        : this.soundElectronic,
    instrumentScoresJson: instrumentScoresJson.present
        ? instrumentScoresJson.value
        : this.instrumentScoresJson,
    embedding: embedding ?? this.embedding,
    analysedAt: analysedAt ?? this.analysedAt,
  );
  SongAnalysisRow copyWithCompanion(SongAnalysisCompanion data) {
    return SongAnalysisRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      source: data.source.present ? data.source.value : this.source,
      style1: data.style1.present ? data.style1.value : this.style1,
      style1Score: data.style1Score.present
          ? data.style1Score.value
          : this.style1Score,
      style2: data.style2.present ? data.style2.value : this.style2,
      style2Score: data.style2Score.present
          ? data.style2Score.value
          : this.style2Score,
      style3: data.style3.present ? data.style3.value : this.style3,
      style3Score: data.style3Score.present
          ? data.style3Score.value
          : this.style3Score,
      hasVocals: data.hasVocals.present ? data.hasVocals.value : this.hasVocals,
      voiceProbability: data.voiceProbability.present
          ? data.voiceProbability.value
          : this.voiceProbability,
      languageCode: data.languageCode.present
          ? data.languageCode.value
          : this.languageCode,
      languageProbability: data.languageProbability.present
          ? data.languageProbability.value
          : this.languageProbability,
      bpm: data.bpm.present ? data.bpm.value : this.bpm,
      bpmConfidence: data.bpmConfidence.present
          ? data.bpmConfidence.value
          : this.bpmConfidence,
      musicalKey: data.musicalKey.present
          ? data.musicalKey.value
          : this.musicalKey,
      keyStrength: data.keyStrength.present
          ? data.keyStrength.value
          : this.keyStrength,
      languageVersion: data.languageVersion.present
          ? data.languageVersion.value
          : this.languageVersion,
      tempoKeyVersion: data.tempoKeyVersion.present
          ? data.tempoKeyVersion.value
          : this.tempoKeyVersion,
      loudnessLufs: data.loudnessLufs.present
          ? data.loudnessLufs.value
          : this.loudnessLufs,
      loudnessVersion: data.loudnessVersion.present
          ? data.loudnessVersion.value
          : this.loudnessVersion,
      danceability: data.danceability.present
          ? data.danceability.value
          : this.danceability,
      moodHappy: data.moodHappy.present ? data.moodHappy.value : this.moodHappy,
      moodSad: data.moodSad.present ? data.moodSad.value : this.moodSad,
      moodRelaxed: data.moodRelaxed.present
          ? data.moodRelaxed.value
          : this.moodRelaxed,
      moodAggressive: data.moodAggressive.present
          ? data.moodAggressive.value
          : this.moodAggressive,
      soundParty: data.soundParty.present
          ? data.soundParty.value
          : this.soundParty,
      soundAcoustic: data.soundAcoustic.present
          ? data.soundAcoustic.value
          : this.soundAcoustic,
      soundElectronic: data.soundElectronic.present
          ? data.soundElectronic.value
          : this.soundElectronic,
      instrumentScoresJson: data.instrumentScoresJson.present
          ? data.instrumentScoresJson.value
          : this.instrumentScoresJson,
      embedding: data.embedding.present ? data.embedding.value : this.embedding,
      analysedAt: data.analysedAt.present
          ? data.analysedAt.value
          : this.analysedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongAnalysisRow(')
          ..write('songId: $songId, ')
          ..write('source: $source, ')
          ..write('style1: $style1, ')
          ..write('style1Score: $style1Score, ')
          ..write('style2: $style2, ')
          ..write('style2Score: $style2Score, ')
          ..write('style3: $style3, ')
          ..write('style3Score: $style3Score, ')
          ..write('hasVocals: $hasVocals, ')
          ..write('voiceProbability: $voiceProbability, ')
          ..write('languageCode: $languageCode, ')
          ..write('languageProbability: $languageProbability, ')
          ..write('bpm: $bpm, ')
          ..write('bpmConfidence: $bpmConfidence, ')
          ..write('musicalKey: $musicalKey, ')
          ..write('keyStrength: $keyStrength, ')
          ..write('languageVersion: $languageVersion, ')
          ..write('tempoKeyVersion: $tempoKeyVersion, ')
          ..write('loudnessLufs: $loudnessLufs, ')
          ..write('loudnessVersion: $loudnessVersion, ')
          ..write('danceability: $danceability, ')
          ..write('moodHappy: $moodHappy, ')
          ..write('moodSad: $moodSad, ')
          ..write('moodRelaxed: $moodRelaxed, ')
          ..write('moodAggressive: $moodAggressive, ')
          ..write('soundParty: $soundParty, ')
          ..write('soundAcoustic: $soundAcoustic, ')
          ..write('soundElectronic: $soundElectronic, ')
          ..write('instrumentScoresJson: $instrumentScoresJson, ')
          ..write('embedding: $embedding, ')
          ..write('analysedAt: $analysedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    songId,
    source,
    style1,
    style1Score,
    style2,
    style2Score,
    style3,
    style3Score,
    hasVocals,
    voiceProbability,
    languageCode,
    languageProbability,
    bpm,
    bpmConfidence,
    musicalKey,
    keyStrength,
    languageVersion,
    tempoKeyVersion,
    loudnessLufs,
    loudnessVersion,
    danceability,
    moodHappy,
    moodSad,
    moodRelaxed,
    moodAggressive,
    soundParty,
    soundAcoustic,
    soundElectronic,
    instrumentScoresJson,
    $driftBlobEquality.hash(embedding),
    analysedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongAnalysisRow &&
          other.songId == this.songId &&
          other.source == this.source &&
          other.style1 == this.style1 &&
          other.style1Score == this.style1Score &&
          other.style2 == this.style2 &&
          other.style2Score == this.style2Score &&
          other.style3 == this.style3 &&
          other.style3Score == this.style3Score &&
          other.hasVocals == this.hasVocals &&
          other.voiceProbability == this.voiceProbability &&
          other.languageCode == this.languageCode &&
          other.languageProbability == this.languageProbability &&
          other.bpm == this.bpm &&
          other.bpmConfidence == this.bpmConfidence &&
          other.musicalKey == this.musicalKey &&
          other.keyStrength == this.keyStrength &&
          other.languageVersion == this.languageVersion &&
          other.tempoKeyVersion == this.tempoKeyVersion &&
          other.loudnessLufs == this.loudnessLufs &&
          other.loudnessVersion == this.loudnessVersion &&
          other.danceability == this.danceability &&
          other.moodHappy == this.moodHappy &&
          other.moodSad == this.moodSad &&
          other.moodRelaxed == this.moodRelaxed &&
          other.moodAggressive == this.moodAggressive &&
          other.soundParty == this.soundParty &&
          other.soundAcoustic == this.soundAcoustic &&
          other.soundElectronic == this.soundElectronic &&
          other.instrumentScoresJson == this.instrumentScoresJson &&
          $driftBlobEquality.equals(other.embedding, this.embedding) &&
          other.analysedAt == this.analysedAt);
}

class SongAnalysisCompanion extends UpdateCompanion<SongAnalysisRow> {
  final Value<int> songId;
  final Value<AnalysisSource> source;
  final Value<String?> style1;
  final Value<double?> style1Score;
  final Value<String?> style2;
  final Value<double?> style2Score;
  final Value<String?> style3;
  final Value<double?> style3Score;
  final Value<bool> hasVocals;
  final Value<double> voiceProbability;
  final Value<String?> languageCode;
  final Value<double?> languageProbability;
  final Value<double?> bpm;
  final Value<double?> bpmConfidence;
  final Value<String?> musicalKey;
  final Value<double?> keyStrength;
  final Value<int> languageVersion;
  final Value<int> tempoKeyVersion;
  final Value<double?> loudnessLufs;
  final Value<int> loudnessVersion;
  final Value<double> danceability;
  final Value<double> moodHappy;
  final Value<double> moodSad;
  final Value<double> moodRelaxed;
  final Value<double> moodAggressive;
  final Value<double?> soundParty;
  final Value<double?> soundAcoustic;
  final Value<double?> soundElectronic;
  final Value<String?> instrumentScoresJson;
  final Value<Uint8List> embedding;
  final Value<DateTime> analysedAt;
  const SongAnalysisCompanion({
    this.songId = const Value.absent(),
    this.source = const Value.absent(),
    this.style1 = const Value.absent(),
    this.style1Score = const Value.absent(),
    this.style2 = const Value.absent(),
    this.style2Score = const Value.absent(),
    this.style3 = const Value.absent(),
    this.style3Score = const Value.absent(),
    this.hasVocals = const Value.absent(),
    this.voiceProbability = const Value.absent(),
    this.languageCode = const Value.absent(),
    this.languageProbability = const Value.absent(),
    this.bpm = const Value.absent(),
    this.bpmConfidence = const Value.absent(),
    this.musicalKey = const Value.absent(),
    this.keyStrength = const Value.absent(),
    this.languageVersion = const Value.absent(),
    this.tempoKeyVersion = const Value.absent(),
    this.loudnessLufs = const Value.absent(),
    this.loudnessVersion = const Value.absent(),
    this.danceability = const Value.absent(),
    this.moodHappy = const Value.absent(),
    this.moodSad = const Value.absent(),
    this.moodRelaxed = const Value.absent(),
    this.moodAggressive = const Value.absent(),
    this.soundParty = const Value.absent(),
    this.soundAcoustic = const Value.absent(),
    this.soundElectronic = const Value.absent(),
    this.instrumentScoresJson = const Value.absent(),
    this.embedding = const Value.absent(),
    this.analysedAt = const Value.absent(),
  });
  SongAnalysisCompanion.insert({
    this.songId = const Value.absent(),
    required AnalysisSource source,
    this.style1 = const Value.absent(),
    this.style1Score = const Value.absent(),
    this.style2 = const Value.absent(),
    this.style2Score = const Value.absent(),
    this.style3 = const Value.absent(),
    this.style3Score = const Value.absent(),
    required bool hasVocals,
    required double voiceProbability,
    this.languageCode = const Value.absent(),
    this.languageProbability = const Value.absent(),
    this.bpm = const Value.absent(),
    this.bpmConfidence = const Value.absent(),
    this.musicalKey = const Value.absent(),
    this.keyStrength = const Value.absent(),
    this.languageVersion = const Value.absent(),
    this.tempoKeyVersion = const Value.absent(),
    this.loudnessLufs = const Value.absent(),
    this.loudnessVersion = const Value.absent(),
    required double danceability,
    required double moodHappy,
    required double moodSad,
    required double moodRelaxed,
    required double moodAggressive,
    this.soundParty = const Value.absent(),
    this.soundAcoustic = const Value.absent(),
    this.soundElectronic = const Value.absent(),
    this.instrumentScoresJson = const Value.absent(),
    required Uint8List embedding,
    required DateTime analysedAt,
  }) : source = Value(source),
       hasVocals = Value(hasVocals),
       voiceProbability = Value(voiceProbability),
       danceability = Value(danceability),
       moodHappy = Value(moodHappy),
       moodSad = Value(moodSad),
       moodRelaxed = Value(moodRelaxed),
       moodAggressive = Value(moodAggressive),
       embedding = Value(embedding),
       analysedAt = Value(analysedAt);
  static Insertable<SongAnalysisRow> custom({
    Expression<int>? songId,
    Expression<String>? source,
    Expression<String>? style1,
    Expression<double>? style1Score,
    Expression<String>? style2,
    Expression<double>? style2Score,
    Expression<String>? style3,
    Expression<double>? style3Score,
    Expression<bool>? hasVocals,
    Expression<double>? voiceProbability,
    Expression<String>? languageCode,
    Expression<double>? languageProbability,
    Expression<double>? bpm,
    Expression<double>? bpmConfidence,
    Expression<String>? musicalKey,
    Expression<double>? keyStrength,
    Expression<int>? languageVersion,
    Expression<int>? tempoKeyVersion,
    Expression<double>? loudnessLufs,
    Expression<int>? loudnessVersion,
    Expression<double>? danceability,
    Expression<double>? moodHappy,
    Expression<double>? moodSad,
    Expression<double>? moodRelaxed,
    Expression<double>? moodAggressive,
    Expression<double>? soundParty,
    Expression<double>? soundAcoustic,
    Expression<double>? soundElectronic,
    Expression<String>? instrumentScoresJson,
    Expression<Uint8List>? embedding,
    Expression<DateTime>? analysedAt,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (source != null) 'source': source,
      if (style1 != null) 'style1': style1,
      if (style1Score != null) 'style1_score': style1Score,
      if (style2 != null) 'style2': style2,
      if (style2Score != null) 'style2_score': style2Score,
      if (style3 != null) 'style3': style3,
      if (style3Score != null) 'style3_score': style3Score,
      if (hasVocals != null) 'has_vocals': hasVocals,
      if (voiceProbability != null) 'voice_probability': voiceProbability,
      if (languageCode != null) 'language_code': languageCode,
      if (languageProbability != null)
        'language_probability': languageProbability,
      if (bpm != null) 'bpm': bpm,
      if (bpmConfidence != null) 'bpm_confidence': bpmConfidence,
      if (musicalKey != null) 'musical_key': musicalKey,
      if (keyStrength != null) 'key_strength': keyStrength,
      if (languageVersion != null) 'language_version': languageVersion,
      if (tempoKeyVersion != null) 'tempo_key_version': tempoKeyVersion,
      if (loudnessLufs != null) 'loudness_lufs': loudnessLufs,
      if (loudnessVersion != null) 'loudness_version': loudnessVersion,
      if (danceability != null) 'danceability': danceability,
      if (moodHappy != null) 'mood_happy': moodHappy,
      if (moodSad != null) 'mood_sad': moodSad,
      if (moodRelaxed != null) 'mood_relaxed': moodRelaxed,
      if (moodAggressive != null) 'mood_aggressive': moodAggressive,
      if (soundParty != null) 'sound_party': soundParty,
      if (soundAcoustic != null) 'sound_acoustic': soundAcoustic,
      if (soundElectronic != null) 'sound_electronic': soundElectronic,
      if (instrumentScoresJson != null)
        'instrument_scores_json': instrumentScoresJson,
      if (embedding != null) 'embedding': embedding,
      if (analysedAt != null) 'analysed_at': analysedAt,
    });
  }

  SongAnalysisCompanion copyWith({
    Value<int>? songId,
    Value<AnalysisSource>? source,
    Value<String?>? style1,
    Value<double?>? style1Score,
    Value<String?>? style2,
    Value<double?>? style2Score,
    Value<String?>? style3,
    Value<double?>? style3Score,
    Value<bool>? hasVocals,
    Value<double>? voiceProbability,
    Value<String?>? languageCode,
    Value<double?>? languageProbability,
    Value<double?>? bpm,
    Value<double?>? bpmConfidence,
    Value<String?>? musicalKey,
    Value<double?>? keyStrength,
    Value<int>? languageVersion,
    Value<int>? tempoKeyVersion,
    Value<double?>? loudnessLufs,
    Value<int>? loudnessVersion,
    Value<double>? danceability,
    Value<double>? moodHappy,
    Value<double>? moodSad,
    Value<double>? moodRelaxed,
    Value<double>? moodAggressive,
    Value<double?>? soundParty,
    Value<double?>? soundAcoustic,
    Value<double?>? soundElectronic,
    Value<String?>? instrumentScoresJson,
    Value<Uint8List>? embedding,
    Value<DateTime>? analysedAt,
  }) {
    return SongAnalysisCompanion(
      songId: songId ?? this.songId,
      source: source ?? this.source,
      style1: style1 ?? this.style1,
      style1Score: style1Score ?? this.style1Score,
      style2: style2 ?? this.style2,
      style2Score: style2Score ?? this.style2Score,
      style3: style3 ?? this.style3,
      style3Score: style3Score ?? this.style3Score,
      hasVocals: hasVocals ?? this.hasVocals,
      voiceProbability: voiceProbability ?? this.voiceProbability,
      languageCode: languageCode ?? this.languageCode,
      languageProbability: languageProbability ?? this.languageProbability,
      bpm: bpm ?? this.bpm,
      bpmConfidence: bpmConfidence ?? this.bpmConfidence,
      musicalKey: musicalKey ?? this.musicalKey,
      keyStrength: keyStrength ?? this.keyStrength,
      languageVersion: languageVersion ?? this.languageVersion,
      tempoKeyVersion: tempoKeyVersion ?? this.tempoKeyVersion,
      loudnessLufs: loudnessLufs ?? this.loudnessLufs,
      loudnessVersion: loudnessVersion ?? this.loudnessVersion,
      danceability: danceability ?? this.danceability,
      moodHappy: moodHappy ?? this.moodHappy,
      moodSad: moodSad ?? this.moodSad,
      moodRelaxed: moodRelaxed ?? this.moodRelaxed,
      moodAggressive: moodAggressive ?? this.moodAggressive,
      soundParty: soundParty ?? this.soundParty,
      soundAcoustic: soundAcoustic ?? this.soundAcoustic,
      soundElectronic: soundElectronic ?? this.soundElectronic,
      instrumentScoresJson: instrumentScoresJson ?? this.instrumentScoresJson,
      embedding: embedding ?? this.embedding,
      analysedAt: analysedAt ?? this.analysedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $SongAnalysisTable.$convertersource.toSql(source.value),
      );
    }
    if (style1.present) {
      map['style1'] = Variable<String>(style1.value);
    }
    if (style1Score.present) {
      map['style1_score'] = Variable<double>(style1Score.value);
    }
    if (style2.present) {
      map['style2'] = Variable<String>(style2.value);
    }
    if (style2Score.present) {
      map['style2_score'] = Variable<double>(style2Score.value);
    }
    if (style3.present) {
      map['style3'] = Variable<String>(style3.value);
    }
    if (style3Score.present) {
      map['style3_score'] = Variable<double>(style3Score.value);
    }
    if (hasVocals.present) {
      map['has_vocals'] = Variable<bool>(hasVocals.value);
    }
    if (voiceProbability.present) {
      map['voice_probability'] = Variable<double>(voiceProbability.value);
    }
    if (languageCode.present) {
      map['language_code'] = Variable<String>(languageCode.value);
    }
    if (languageProbability.present) {
      map['language_probability'] = Variable<double>(languageProbability.value);
    }
    if (bpm.present) {
      map['bpm'] = Variable<double>(bpm.value);
    }
    if (bpmConfidence.present) {
      map['bpm_confidence'] = Variable<double>(bpmConfidence.value);
    }
    if (musicalKey.present) {
      map['musical_key'] = Variable<String>(musicalKey.value);
    }
    if (keyStrength.present) {
      map['key_strength'] = Variable<double>(keyStrength.value);
    }
    if (languageVersion.present) {
      map['language_version'] = Variable<int>(languageVersion.value);
    }
    if (tempoKeyVersion.present) {
      map['tempo_key_version'] = Variable<int>(tempoKeyVersion.value);
    }
    if (loudnessLufs.present) {
      map['loudness_lufs'] = Variable<double>(loudnessLufs.value);
    }
    if (loudnessVersion.present) {
      map['loudness_version'] = Variable<int>(loudnessVersion.value);
    }
    if (danceability.present) {
      map['danceability'] = Variable<double>(danceability.value);
    }
    if (moodHappy.present) {
      map['mood_happy'] = Variable<double>(moodHappy.value);
    }
    if (moodSad.present) {
      map['mood_sad'] = Variable<double>(moodSad.value);
    }
    if (moodRelaxed.present) {
      map['mood_relaxed'] = Variable<double>(moodRelaxed.value);
    }
    if (moodAggressive.present) {
      map['mood_aggressive'] = Variable<double>(moodAggressive.value);
    }
    if (soundParty.present) {
      map['sound_party'] = Variable<double>(soundParty.value);
    }
    if (soundAcoustic.present) {
      map['sound_acoustic'] = Variable<double>(soundAcoustic.value);
    }
    if (soundElectronic.present) {
      map['sound_electronic'] = Variable<double>(soundElectronic.value);
    }
    if (instrumentScoresJson.present) {
      map['instrument_scores_json'] = Variable<String>(
        instrumentScoresJson.value,
      );
    }
    if (embedding.present) {
      map['embedding'] = Variable<Uint8List>(embedding.value);
    }
    if (analysedAt.present) {
      map['analysed_at'] = Variable<DateTime>(analysedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongAnalysisCompanion(')
          ..write('songId: $songId, ')
          ..write('source: $source, ')
          ..write('style1: $style1, ')
          ..write('style1Score: $style1Score, ')
          ..write('style2: $style2, ')
          ..write('style2Score: $style2Score, ')
          ..write('style3: $style3, ')
          ..write('style3Score: $style3Score, ')
          ..write('hasVocals: $hasVocals, ')
          ..write('voiceProbability: $voiceProbability, ')
          ..write('languageCode: $languageCode, ')
          ..write('languageProbability: $languageProbability, ')
          ..write('bpm: $bpm, ')
          ..write('bpmConfidence: $bpmConfidence, ')
          ..write('musicalKey: $musicalKey, ')
          ..write('keyStrength: $keyStrength, ')
          ..write('languageVersion: $languageVersion, ')
          ..write('tempoKeyVersion: $tempoKeyVersion, ')
          ..write('loudnessLufs: $loudnessLufs, ')
          ..write('loudnessVersion: $loudnessVersion, ')
          ..write('danceability: $danceability, ')
          ..write('moodHappy: $moodHappy, ')
          ..write('moodSad: $moodSad, ')
          ..write('moodRelaxed: $moodRelaxed, ')
          ..write('moodAggressive: $moodAggressive, ')
          ..write('soundParty: $soundParty, ')
          ..write('soundAcoustic: $soundAcoustic, ')
          ..write('soundElectronic: $soundElectronic, ')
          ..write('instrumentScoresJson: $instrumentScoresJson, ')
          ..write('embedding: $embedding, ')
          ..write('analysedAt: $analysedAt')
          ..write(')'))
        .toString();
  }
}

class $LabelFixesTable extends LabelFixes
    with TableInfo<$LabelFixesTable, LabelFix> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LabelFixesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LabelField, String> field =
      GeneratedColumn<String>(
        'field',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LabelField>($LabelFixesTable.$converterfield);
  @override
  late final GeneratedColumnWithTypeConverter<LabelFixAction, String> action =
      GeneratedColumn<String>(
        'action',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LabelFixAction>($LabelFixesTable.$converteraction);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    field,
    action,
    value,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'label_fixes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LabelFix> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LabelFix map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LabelFix(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      ),
      field: $LabelFixesTable.$converterfield.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}field'],
        )!,
      ),
      action: $LabelFixesTable.$converteraction.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}action'],
        )!,
      ),
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LabelFixesTable createAlias(String alias) {
    return $LabelFixesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LabelField, String, String> $converterfield =
      const EnumNameConverter<LabelField>(LabelField.values);
  static JsonTypeConverter2<LabelFixAction, String, String> $converteraction =
      const EnumNameConverter<LabelFixAction>(LabelFixAction.values);
}

class LabelFix extends DataClass implements Insertable<LabelFix> {
  final int id;
  final int? songId;
  final LabelField field;
  final LabelFixAction action;

  /// The label the fix is about ("Pop---K-pop", "ko", "instrumental" …).
  /// Null only for `LabelFixAction.clear`.
  final String? value;
  final DateTime createdAt;
  const LabelFix({
    required this.id,
    this.songId,
    required this.field,
    required this.action,
    this.value,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || songId != null) {
      map['song_id'] = Variable<int>(songId);
    }
    {
      map['field'] = Variable<String>(
        $LabelFixesTable.$converterfield.toSql(field),
      );
    }
    {
      map['action'] = Variable<String>(
        $LabelFixesTable.$converteraction.toSql(action),
      );
    }
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LabelFixesCompanion toCompanion(bool nullToAbsent) {
    return LabelFixesCompanion(
      id: Value(id),
      songId: songId == null && nullToAbsent
          ? const Value.absent()
          : Value(songId),
      field: Value(field),
      action: Value(action),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      createdAt: Value(createdAt),
    );
  }

  factory LabelFix.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LabelFix(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int?>(json['songId']),
      field: $LabelFixesTable.$converterfield.fromJson(
        serializer.fromJson<String>(json['field']),
      ),
      action: $LabelFixesTable.$converteraction.fromJson(
        serializer.fromJson<String>(json['action']),
      ),
      value: serializer.fromJson<String?>(json['value']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int?>(songId),
      'field': serializer.toJson<String>(
        $LabelFixesTable.$converterfield.toJson(field),
      ),
      'action': serializer.toJson<String>(
        $LabelFixesTable.$converteraction.toJson(action),
      ),
      'value': serializer.toJson<String?>(value),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LabelFix copyWith({
    int? id,
    Value<int?> songId = const Value.absent(),
    LabelField? field,
    LabelFixAction? action,
    Value<String?> value = const Value.absent(),
    DateTime? createdAt,
  }) => LabelFix(
    id: id ?? this.id,
    songId: songId.present ? songId.value : this.songId,
    field: field ?? this.field,
    action: action ?? this.action,
    value: value.present ? value.value : this.value,
    createdAt: createdAt ?? this.createdAt,
  );
  LabelFix copyWithCompanion(LabelFixesCompanion data) {
    return LabelFix(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      field: data.field.present ? data.field.value : this.field,
      action: data.action.present ? data.action.value : this.action,
      value: data.value.present ? data.value.value : this.value,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LabelFix(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('field: $field, ')
          ..write('action: $action, ')
          ..write('value: $value, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songId, field, action, value, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LabelFix &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.field == this.field &&
          other.action == this.action &&
          other.value == this.value &&
          other.createdAt == this.createdAt);
}

class LabelFixesCompanion extends UpdateCompanion<LabelFix> {
  final Value<int> id;
  final Value<int?> songId;
  final Value<LabelField> field;
  final Value<LabelFixAction> action;
  final Value<String?> value;
  final Value<DateTime> createdAt;
  const LabelFixesCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.field = const Value.absent(),
    this.action = const Value.absent(),
    this.value = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LabelFixesCompanion.insert({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    required LabelField field,
    required LabelFixAction action,
    this.value = const Value.absent(),
    required DateTime createdAt,
  }) : field = Value(field),
       action = Value(action),
       createdAt = Value(createdAt);
  static Insertable<LabelFix> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<String>? field,
    Expression<String>? action,
    Expression<String>? value,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (field != null) 'field': field,
      if (action != null) 'action': action,
      if (value != null) 'value': value,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LabelFixesCompanion copyWith({
    Value<int>? id,
    Value<int?>? songId,
    Value<LabelField>? field,
    Value<LabelFixAction>? action,
    Value<String?>? value,
    Value<DateTime>? createdAt,
  }) {
    return LabelFixesCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      field: field ?? this.field,
      action: action ?? this.action,
      value: value ?? this.value,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (field.present) {
      map['field'] = Variable<String>(
        $LabelFixesTable.$converterfield.toSql(field.value),
      );
    }
    if (action.present) {
      map['action'] = Variable<String>(
        $LabelFixesTable.$converteraction.toSql(action.value),
      );
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LabelFixesCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('field: $field, ')
          ..write('action: $action, ')
          ..write('value: $value, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $TagFamilyFixesTable extends TagFamilyFixes
    with TableInfo<$TagFamilyFixesTable, TagFamilyFixRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagFamilyFixesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TagFamily, String> family =
      GeneratedColumn<String>(
        'family',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TagFamily>($TagFamilyFixesTable.$converterfamily);
  @override
  late final GeneratedColumnWithTypeConverter<LabelFixAction, String> action =
      GeneratedColumn<String>(
        'action',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LabelFixAction>($TagFamilyFixesTable.$converteraction);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    family,
    action,
    value,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tag_family_fixes';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagFamilyFixRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagFamilyFixRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagFamilyFixRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      ),
      family: $TagFamilyFixesTable.$converterfamily.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}family'],
        )!,
      ),
      action: $TagFamilyFixesTable.$converteraction.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}action'],
        )!,
      ),
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $TagFamilyFixesTable createAlias(String alias) {
    return $TagFamilyFixesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TagFamily, String, String> $converterfamily =
      const EnumNameConverter<TagFamily>(TagFamily.values);
  static JsonTypeConverter2<LabelFixAction, String, String> $converteraction =
      const EnumNameConverter<LabelFixAction>(LabelFixAction.values);
}

class TagFamilyFixRow extends DataClass implements Insertable<TagFamilyFixRow> {
  final int id;
  final int? songId;
  final TagFamily family;
  final LabelFixAction action;

  /// The tag's name (`party`, `violin` …). For `LabelFixAction.clear` it is null, or the part of
  /// the moods to clear (`MoodPart`).
  final String? value;
  final DateTime createdAt;
  const TagFamilyFixRow({
    required this.id,
    this.songId,
    required this.family,
    required this.action,
    this.value,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || songId != null) {
      map['song_id'] = Variable<int>(songId);
    }
    {
      map['family'] = Variable<String>(
        $TagFamilyFixesTable.$converterfamily.toSql(family),
      );
    }
    {
      map['action'] = Variable<String>(
        $TagFamilyFixesTable.$converteraction.toSql(action),
      );
    }
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(value);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  TagFamilyFixesCompanion toCompanion(bool nullToAbsent) {
    return TagFamilyFixesCompanion(
      id: Value(id),
      songId: songId == null && nullToAbsent
          ? const Value.absent()
          : Value(songId),
      family: Value(family),
      action: Value(action),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      createdAt: Value(createdAt),
    );
  }

  factory TagFamilyFixRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagFamilyFixRow(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int?>(json['songId']),
      family: $TagFamilyFixesTable.$converterfamily.fromJson(
        serializer.fromJson<String>(json['family']),
      ),
      action: $TagFamilyFixesTable.$converteraction.fromJson(
        serializer.fromJson<String>(json['action']),
      ),
      value: serializer.fromJson<String?>(json['value']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int?>(songId),
      'family': serializer.toJson<String>(
        $TagFamilyFixesTable.$converterfamily.toJson(family),
      ),
      'action': serializer.toJson<String>(
        $TagFamilyFixesTable.$converteraction.toJson(action),
      ),
      'value': serializer.toJson<String?>(value),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  TagFamilyFixRow copyWith({
    int? id,
    Value<int?> songId = const Value.absent(),
    TagFamily? family,
    LabelFixAction? action,
    Value<String?> value = const Value.absent(),
    DateTime? createdAt,
  }) => TagFamilyFixRow(
    id: id ?? this.id,
    songId: songId.present ? songId.value : this.songId,
    family: family ?? this.family,
    action: action ?? this.action,
    value: value.present ? value.value : this.value,
    createdAt: createdAt ?? this.createdAt,
  );
  TagFamilyFixRow copyWithCompanion(TagFamilyFixesCompanion data) {
    return TagFamilyFixRow(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      family: data.family.present ? data.family.value : this.family,
      action: data.action.present ? data.action.value : this.action,
      value: data.value.present ? data.value.value : this.value,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagFamilyFixRow(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('family: $family, ')
          ..write('action: $action, ')
          ..write('value: $value, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, songId, family, action, value, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagFamilyFixRow &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.family == this.family &&
          other.action == this.action &&
          other.value == this.value &&
          other.createdAt == this.createdAt);
}

class TagFamilyFixesCompanion extends UpdateCompanion<TagFamilyFixRow> {
  final Value<int> id;
  final Value<int?> songId;
  final Value<TagFamily> family;
  final Value<LabelFixAction> action;
  final Value<String?> value;
  final Value<DateTime> createdAt;
  const TagFamilyFixesCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.family = const Value.absent(),
    this.action = const Value.absent(),
    this.value = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  TagFamilyFixesCompanion.insert({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    required TagFamily family,
    required LabelFixAction action,
    this.value = const Value.absent(),
    required DateTime createdAt,
  }) : family = Value(family),
       action = Value(action),
       createdAt = Value(createdAt);
  static Insertable<TagFamilyFixRow> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<String>? family,
    Expression<String>? action,
    Expression<String>? value,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (family != null) 'family': family,
      if (action != null) 'action': action,
      if (value != null) 'value': value,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  TagFamilyFixesCompanion copyWith({
    Value<int>? id,
    Value<int?>? songId,
    Value<TagFamily>? family,
    Value<LabelFixAction>? action,
    Value<String?>? value,
    Value<DateTime>? createdAt,
  }) {
    return TagFamilyFixesCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      family: family ?? this.family,
      action: action ?? this.action,
      value: value ?? this.value,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (family.present) {
      map['family'] = Variable<String>(
        $TagFamilyFixesTable.$converterfamily.toSql(family.value),
      );
    }
    if (action.present) {
      map['action'] = Variable<String>(
        $TagFamilyFixesTable.$converteraction.toSql(action.value),
      );
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagFamilyFixesCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('family: $family, ')
          ..write('action: $action, ')
          ..write('value: $value, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PlaylistsTable extends Playlists
    with TableInfo<$PlaylistsTable, Playlist> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortKeyMeta = const VerificationMeta(
    'sortKey',
  );
  @override
  late final GeneratedColumn<String> sortKey = GeneratedColumn<String>(
    'sort_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSortDescendingMeta = const VerificationMeta(
    'isSortDescending',
  );
  @override
  late final GeneratedColumn<bool> isSortDescending = GeneratedColumn<bool>(
    'is_sort_descending',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_sort_descending" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    createdAt,
    updatedAt,
    sortKey,
    isSortDescending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<Playlist> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sort_key')) {
      context.handle(
        _sortKeyMeta,
        sortKey.isAcceptableOrUnknown(data['sort_key']!, _sortKeyMeta),
      );
    }
    if (data.containsKey('is_sort_descending')) {
      context.handle(
        _isSortDescendingMeta,
        isSortDescending.isAcceptableOrUnknown(
          data['is_sort_descending']!,
          _isSortDescendingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Playlist map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Playlist(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      sortKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sort_key'],
      ),
      isSortDescending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_sort_descending'],
      ),
    );
  }

  @override
  $PlaylistsTable createAlias(String alias) {
    return $PlaylistsTable(attachedDatabase, alias);
  }
}

class Playlist extends DataClass implements Insertable<Playlist> {
  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// How its page is sorted (`SongSortKey.name`) and which way; null until the user picks one.
  final String? sortKey;
  final bool? isSortDescending;
  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.sortKey,
    this.isSortDescending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || sortKey != null) {
      map['sort_key'] = Variable<String>(sortKey);
    }
    if (!nullToAbsent || isSortDescending != null) {
      map['is_sort_descending'] = Variable<bool>(isSortDescending);
    }
    return map;
  }

  PlaylistsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      sortKey: sortKey == null && nullToAbsent
          ? const Value.absent()
          : Value(sortKey),
      isSortDescending: isSortDescending == null && nullToAbsent
          ? const Value.absent()
          : Value(isSortDescending),
    );
  }

  factory Playlist.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Playlist(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      sortKey: serializer.fromJson<String?>(json['sortKey']),
      isSortDescending: serializer.fromJson<bool?>(json['isSortDescending']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'sortKey': serializer.toJson<String?>(sortKey),
      'isSortDescending': serializer.toJson<bool?>(isSortDescending),
    };
  }

  Playlist copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> sortKey = const Value.absent(),
    Value<bool?> isSortDescending = const Value.absent(),
  }) => Playlist(
    id: id ?? this.id,
    name: name ?? this.name,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    sortKey: sortKey.present ? sortKey.value : this.sortKey,
    isSortDescending: isSortDescending.present
        ? isSortDescending.value
        : this.isSortDescending,
  );
  Playlist copyWithCompanion(PlaylistsCompanion data) {
    return Playlist(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      sortKey: data.sortKey.present ? data.sortKey.value : this.sortKey,
      isSortDescending: data.isSortDescending.present
          ? data.isSortDescending.value
          : this.isSortDescending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Playlist(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sortKey: $sortKey, ')
          ..write('isSortDescending: $isSortDescending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, createdAt, updatedAt, sortKey, isSortDescending);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Playlist &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.sortKey == this.sortKey &&
          other.isSortDescending == this.isSortDescending);
}

class PlaylistsCompanion extends UpdateCompanion<Playlist> {
  final Value<int> id;
  final Value<String> name;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> sortKey;
  final Value<bool?> isSortDescending;
  const PlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.sortKey = const Value.absent(),
    this.isSortDescending = const Value.absent(),
  });
  PlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.sortKey = const Value.absent(),
    this.isSortDescending = const Value.absent(),
  }) : name = Value(name),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Playlist> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? sortKey,
    Expression<bool>? isSortDescending,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (sortKey != null) 'sort_key': sortKey,
      if (isSortDescending != null) 'is_sort_descending': isSortDescending,
    });
  }

  PlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? sortKey,
    Value<bool?>? isSortDescending,
  }) {
    return PlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sortKey: sortKey ?? this.sortKey,
      isSortDescending: isSortDescending ?? this.isSortDescending,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (sortKey.present) {
      map['sort_key'] = Variable<String>(sortKey.value);
    }
    if (isSortDescending.present) {
      map['is_sort_descending'] = Variable<bool>(isSortDescending.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sortKey: $sortKey, ')
          ..write('isSortDescending: $isSortDescending')
          ..write(')'))
        .toString();
  }
}

class $PlaylistSongsTable extends PlaylistSongs
    with TableInfo<$PlaylistSongsTable, PlaylistSong> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaylistSongsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _playlistIdMeta = const VerificationMeta(
    'playlistId',
  );
  @override
  late final GeneratedColumn<int> playlistId = GeneratedColumn<int>(
    'playlist_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES playlists (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, playlistId, songId, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'playlist_songs';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaylistSong> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('playlist_id')) {
      context.handle(
        _playlistIdMeta,
        playlistId.isAcceptableOrUnknown(data['playlist_id']!, _playlistIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playlistIdMeta);
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaylistSong map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaylistSong(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      playlistId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}playlist_id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PlaylistSongsTable createAlias(String alias) {
    return $PlaylistSongsTable(attachedDatabase, alias);
  }
}

class PlaylistSong extends DataClass implements Insertable<PlaylistSong> {
  final int id;
  final int playlistId;
  final int songId;
  final int position;
  const PlaylistSong({
    required this.id,
    required this.playlistId,
    required this.songId,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['playlist_id'] = Variable<int>(playlistId);
    map['song_id'] = Variable<int>(songId);
    map['position'] = Variable<int>(position);
    return map;
  }

  PlaylistSongsCompanion toCompanion(bool nullToAbsent) {
    return PlaylistSongsCompanion(
      id: Value(id),
      playlistId: Value(playlistId),
      songId: Value(songId),
      position: Value(position),
    );
  }

  factory PlaylistSong.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaylistSong(
      id: serializer.fromJson<int>(json['id']),
      playlistId: serializer.fromJson<int>(json['playlistId']),
      songId: serializer.fromJson<int>(json['songId']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'playlistId': serializer.toJson<int>(playlistId),
      'songId': serializer.toJson<int>(songId),
      'position': serializer.toJson<int>(position),
    };
  }

  PlaylistSong copyWith({
    int? id,
    int? playlistId,
    int? songId,
    int? position,
  }) => PlaylistSong(
    id: id ?? this.id,
    playlistId: playlistId ?? this.playlistId,
    songId: songId ?? this.songId,
    position: position ?? this.position,
  );
  PlaylistSong copyWithCompanion(PlaylistSongsCompanion data) {
    return PlaylistSong(
      id: data.id.present ? data.id.value : this.id,
      playlistId: data.playlistId.present
          ? data.playlistId.value
          : this.playlistId,
      songId: data.songId.present ? data.songId.value : this.songId,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSong(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('songId: $songId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, playlistId, songId, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaylistSong &&
          other.id == this.id &&
          other.playlistId == this.playlistId &&
          other.songId == this.songId &&
          other.position == this.position);
}

class PlaylistSongsCompanion extends UpdateCompanion<PlaylistSong> {
  final Value<int> id;
  final Value<int> playlistId;
  final Value<int> songId;
  final Value<int> position;
  const PlaylistSongsCompanion({
    this.id = const Value.absent(),
    this.playlistId = const Value.absent(),
    this.songId = const Value.absent(),
    this.position = const Value.absent(),
  });
  PlaylistSongsCompanion.insert({
    this.id = const Value.absent(),
    required int playlistId,
    required int songId,
    required int position,
  }) : playlistId = Value(playlistId),
       songId = Value(songId),
       position = Value(position);
  static Insertable<PlaylistSong> custom({
    Expression<int>? id,
    Expression<int>? playlistId,
    Expression<int>? songId,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (playlistId != null) 'playlist_id': playlistId,
      if (songId != null) 'song_id': songId,
      if (position != null) 'position': position,
    });
  }

  PlaylistSongsCompanion copyWith({
    Value<int>? id,
    Value<int>? playlistId,
    Value<int>? songId,
    Value<int>? position,
  }) {
    return PlaylistSongsCompanion(
      id: id ?? this.id,
      playlistId: playlistId ?? this.playlistId,
      songId: songId ?? this.songId,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (playlistId.present) {
      map['playlist_id'] = Variable<int>(playlistId.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaylistSongsCompanion(')
          ..write('id: $id, ')
          ..write('playlistId: $playlistId, ')
          ..write('songId: $songId, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $PlayEventsTable extends PlayEvents
    with TableInfo<$PlayEventsTable, PlayEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playedMsMeta = const VerificationMeta(
    'playedMs',
  );
  @override
  late final GeneratedColumn<int> playedMs = GeneratedColumn<int>(
    'played_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PlayOutcome, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlayOutcome>($PlayEventsTable.$converteroutcome);
  static const VerificationMeta _playKeyMeta = const VerificationMeta(
    'playKey',
  );
  @override
  late final GeneratedColumn<String> playKey = GeneratedColumn<String>(
    'play_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    songId,
    startedAt,
    playedMs,
    outcome,
    playKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'play_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('played_ms')) {
      context.handle(
        _playedMsMeta,
        playedMs.isAcceptableOrUnknown(data['played_ms']!, _playedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_playedMsMeta);
    }
    if (data.containsKey('play_key')) {
      context.handle(
        _playKeyMeta,
        playKey.isAcceptableOrUnknown(data['play_key']!, _playKeyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlayEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      playedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}played_ms'],
      )!,
      outcome: $PlayEventsTable.$converteroutcome.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        )!,
      ),
      playKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}play_key'],
      ),
    );
  }

  @override
  $PlayEventsTable createAlias(String alias) {
    return $PlayEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PlayOutcome, String, String> $converteroutcome =
      const EnumNameConverter<PlayOutcome>(PlayOutcome.values);
}

class PlayEvent extends DataClass implements Insertable<PlayEvent> {
  final int id;
  final int songId;
  final DateTime startedAt;
  final int playedMs;
  final PlayOutcome outcome;

  /// The playback service's key for this play (schema v4), so a play taken twice from its
  /// inbox is saved once. Null for rows from before v4.
  final String? playKey;
  const PlayEvent({
    required this.id,
    required this.songId,
    required this.startedAt,
    required this.playedMs,
    required this.outcome,
    this.playKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['song_id'] = Variable<int>(songId);
    map['started_at'] = Variable<DateTime>(startedAt);
    map['played_ms'] = Variable<int>(playedMs);
    {
      map['outcome'] = Variable<String>(
        $PlayEventsTable.$converteroutcome.toSql(outcome),
      );
    }
    if (!nullToAbsent || playKey != null) {
      map['play_key'] = Variable<String>(playKey);
    }
    return map;
  }

  PlayEventsCompanion toCompanion(bool nullToAbsent) {
    return PlayEventsCompanion(
      id: Value(id),
      songId: Value(songId),
      startedAt: Value(startedAt),
      playedMs: Value(playedMs),
      outcome: Value(outcome),
      playKey: playKey == null && nullToAbsent
          ? const Value.absent()
          : Value(playKey),
    );
  }

  factory PlayEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayEvent(
      id: serializer.fromJson<int>(json['id']),
      songId: serializer.fromJson<int>(json['songId']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      playedMs: serializer.fromJson<int>(json['playedMs']),
      outcome: $PlayEventsTable.$converteroutcome.fromJson(
        serializer.fromJson<String>(json['outcome']),
      ),
      playKey: serializer.fromJson<String?>(json['playKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'songId': serializer.toJson<int>(songId),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'playedMs': serializer.toJson<int>(playedMs),
      'outcome': serializer.toJson<String>(
        $PlayEventsTable.$converteroutcome.toJson(outcome),
      ),
      'playKey': serializer.toJson<String?>(playKey),
    };
  }

  PlayEvent copyWith({
    int? id,
    int? songId,
    DateTime? startedAt,
    int? playedMs,
    PlayOutcome? outcome,
    Value<String?> playKey = const Value.absent(),
  }) => PlayEvent(
    id: id ?? this.id,
    songId: songId ?? this.songId,
    startedAt: startedAt ?? this.startedAt,
    playedMs: playedMs ?? this.playedMs,
    outcome: outcome ?? this.outcome,
    playKey: playKey.present ? playKey.value : this.playKey,
  );
  PlayEvent copyWithCompanion(PlayEventsCompanion data) {
    return PlayEvent(
      id: data.id.present ? data.id.value : this.id,
      songId: data.songId.present ? data.songId.value : this.songId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      playedMs: data.playedMs.present ? data.playedMs.value : this.playedMs,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      playKey: data.playKey.present ? data.playKey.value : this.playKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayEvent(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('startedAt: $startedAt, ')
          ..write('playedMs: $playedMs, ')
          ..write('outcome: $outcome, ')
          ..write('playKey: $playKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, songId, startedAt, playedMs, outcome, playKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayEvent &&
          other.id == this.id &&
          other.songId == this.songId &&
          other.startedAt == this.startedAt &&
          other.playedMs == this.playedMs &&
          other.outcome == this.outcome &&
          other.playKey == this.playKey);
}

class PlayEventsCompanion extends UpdateCompanion<PlayEvent> {
  final Value<int> id;
  final Value<int> songId;
  final Value<DateTime> startedAt;
  final Value<int> playedMs;
  final Value<PlayOutcome> outcome;
  final Value<String?> playKey;
  const PlayEventsCompanion({
    this.id = const Value.absent(),
    this.songId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.playedMs = const Value.absent(),
    this.outcome = const Value.absent(),
    this.playKey = const Value.absent(),
  });
  PlayEventsCompanion.insert({
    this.id = const Value.absent(),
    required int songId,
    required DateTime startedAt,
    required int playedMs,
    required PlayOutcome outcome,
    this.playKey = const Value.absent(),
  }) : songId = Value(songId),
       startedAt = Value(startedAt),
       playedMs = Value(playedMs),
       outcome = Value(outcome);
  static Insertable<PlayEvent> custom({
    Expression<int>? id,
    Expression<int>? songId,
    Expression<DateTime>? startedAt,
    Expression<int>? playedMs,
    Expression<String>? outcome,
    Expression<String>? playKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (songId != null) 'song_id': songId,
      if (startedAt != null) 'started_at': startedAt,
      if (playedMs != null) 'played_ms': playedMs,
      if (outcome != null) 'outcome': outcome,
      if (playKey != null) 'play_key': playKey,
    });
  }

  PlayEventsCompanion copyWith({
    Value<int>? id,
    Value<int>? songId,
    Value<DateTime>? startedAt,
    Value<int>? playedMs,
    Value<PlayOutcome>? outcome,
    Value<String?>? playKey,
  }) {
    return PlayEventsCompanion(
      id: id ?? this.id,
      songId: songId ?? this.songId,
      startedAt: startedAt ?? this.startedAt,
      playedMs: playedMs ?? this.playedMs,
      outcome: outcome ?? this.outcome,
      playKey: playKey ?? this.playKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (playedMs.present) {
      map['played_ms'] = Variable<int>(playedMs.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $PlayEventsTable.$converteroutcome.toSql(outcome.value),
      );
    }
    if (playKey.present) {
      map['play_key'] = Variable<String>(playKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayEventsCompanion(')
          ..write('id: $id, ')
          ..write('songId: $songId, ')
          ..write('startedAt: $startedAt, ')
          ..write('playedMs: $playedMs, ')
          ..write('outcome: $outcome, ')
          ..write('playKey: $playKey')
          ..write(')'))
        .toString();
  }
}

class $FavouritesTable extends Favourites
    with TableInfo<$FavouritesTable, Favourite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavouritesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [songId, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favourites';
  @override
  VerificationContext validateIntegrity(
    Insertable<Favourite> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  Favourite map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Favourite(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
    );
  }

  @override
  $FavouritesTable createAlias(String alias) {
    return $FavouritesTable(attachedDatabase, alias);
  }
}

class Favourite extends DataClass implements Insertable<Favourite> {
  final int songId;
  final DateTime addedAt;
  const Favourite({required this.songId, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    map['added_at'] = Variable<DateTime>(addedAt);
    return map;
  }

  FavouritesCompanion toCompanion(bool nullToAbsent) {
    return FavouritesCompanion(songId: Value(songId), addedAt: Value(addedAt));
  }

  factory Favourite.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Favourite(
      songId: serializer.fromJson<int>(json['songId']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'addedAt': serializer.toJson<DateTime>(addedAt),
    };
  }

  Favourite copyWith({int? songId, DateTime? addedAt}) => Favourite(
    songId: songId ?? this.songId,
    addedAt: addedAt ?? this.addedAt,
  );
  Favourite copyWithCompanion(FavouritesCompanion data) {
    return Favourite(
      songId: data.songId.present ? data.songId.value : this.songId,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Favourite(')
          ..write('songId: $songId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Favourite &&
          other.songId == this.songId &&
          other.addedAt == this.addedAt);
}

class FavouritesCompanion extends UpdateCompanion<Favourite> {
  final Value<int> songId;
  final Value<DateTime> addedAt;
  const FavouritesCompanion({
    this.songId = const Value.absent(),
    this.addedAt = const Value.absent(),
  });
  FavouritesCompanion.insert({
    this.songId = const Value.absent(),
    required DateTime addedAt,
  }) : addedAt = Value(addedAt);
  static Insertable<Favourite> custom({
    Expression<int>? songId,
    Expression<DateTime>? addedAt,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (addedAt != null) 'added_at': addedAt,
    });
  }

  FavouritesCompanion copyWith({Value<int>? songId, Value<DateTime>? addedAt}) {
    return FavouritesCompanion(
      songId: songId ?? this.songId,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavouritesCompanion(')
          ..write('songId: $songId, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }
}

class $RatingsTable extends Ratings with TableInfo<$RatingsTable, Rating> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RatingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _starsMeta = const VerificationMeta('stars');
  @override
  late final GeneratedColumn<int> stars = GeneratedColumn<int>(
    'stars',
    aliasedName,
    false,
    check: () => ComparableExpr(stars).isBetweenValues(1, 5),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratedAtMeta = const VerificationMeta(
    'ratedAt',
  );
  @override
  late final GeneratedColumn<DateTime> ratedAt = GeneratedColumn<DateTime>(
    'rated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [songId, stars, ratedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'ratings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Rating> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('stars')) {
      context.handle(
        _starsMeta,
        stars.isAcceptableOrUnknown(data['stars']!, _starsMeta),
      );
    } else if (isInserting) {
      context.missing(_starsMeta);
    }
    if (data.containsKey('rated_at')) {
      context.handle(
        _ratedAtMeta,
        ratedAt.isAcceptableOrUnknown(data['rated_at']!, _ratedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_ratedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  Rating map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Rating(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      stars: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stars'],
      )!,
      ratedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}rated_at'],
      )!,
    );
  }

  @override
  $RatingsTable createAlias(String alias) {
    return $RatingsTable(attachedDatabase, alias);
  }
}

class Rating extends DataClass implements Insertable<Rating> {
  final int songId;

  /// 1–5 stars. (drift's documented check pattern refers to the column.)
  final int stars;
  final DateTime ratedAt;
  const Rating({
    required this.songId,
    required this.stars,
    required this.ratedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    map['stars'] = Variable<int>(stars);
    map['rated_at'] = Variable<DateTime>(ratedAt);
    return map;
  }

  RatingsCompanion toCompanion(bool nullToAbsent) {
    return RatingsCompanion(
      songId: Value(songId),
      stars: Value(stars),
      ratedAt: Value(ratedAt),
    );
  }

  factory Rating.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Rating(
      songId: serializer.fromJson<int>(json['songId']),
      stars: serializer.fromJson<int>(json['stars']),
      ratedAt: serializer.fromJson<DateTime>(json['ratedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'stars': serializer.toJson<int>(stars),
      'ratedAt': serializer.toJson<DateTime>(ratedAt),
    };
  }

  Rating copyWith({int? songId, int? stars, DateTime? ratedAt}) => Rating(
    songId: songId ?? this.songId,
    stars: stars ?? this.stars,
    ratedAt: ratedAt ?? this.ratedAt,
  );
  Rating copyWithCompanion(RatingsCompanion data) {
    return Rating(
      songId: data.songId.present ? data.songId.value : this.songId,
      stars: data.stars.present ? data.stars.value : this.stars,
      ratedAt: data.ratedAt.present ? data.ratedAt.value : this.ratedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Rating(')
          ..write('songId: $songId, ')
          ..write('stars: $stars, ')
          ..write('ratedAt: $ratedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, stars, ratedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Rating &&
          other.songId == this.songId &&
          other.stars == this.stars &&
          other.ratedAt == this.ratedAt);
}

class RatingsCompanion extends UpdateCompanion<Rating> {
  final Value<int> songId;
  final Value<int> stars;
  final Value<DateTime> ratedAt;
  const RatingsCompanion({
    this.songId = const Value.absent(),
    this.stars = const Value.absent(),
    this.ratedAt = const Value.absent(),
  });
  RatingsCompanion.insert({
    this.songId = const Value.absent(),
    required int stars,
    required DateTime ratedAt,
  }) : stars = Value(stars),
       ratedAt = Value(ratedAt);
  static Insertable<Rating> custom({
    Expression<int>? songId,
    Expression<int>? stars,
    Expression<DateTime>? ratedAt,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (stars != null) 'stars': stars,
      if (ratedAt != null) 'rated_at': ratedAt,
    });
  }

  RatingsCompanion copyWith({
    Value<int>? songId,
    Value<int>? stars,
    Value<DateTime>? ratedAt,
  }) {
    return RatingsCompanion(
      songId: songId ?? this.songId,
      stars: stars ?? this.stars,
      ratedAt: ratedAt ?? this.ratedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (stars.present) {
      map['stars'] = Variable<int>(stars.value);
    }
    if (ratedAt.present) {
      map['rated_at'] = Variable<DateTime>(ratedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RatingsCompanion(')
          ..write('songId: $songId, ')
          ..write('stars: $stars, ')
          ..write('ratedAt: $ratedAt')
          ..write(')'))
        .toString();
  }
}

class $PinnedLabelsTable extends PinnedLabels
    with TableInfo<$PinnedLabelsTable, PinnedLabel> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PinnedLabelsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LabelKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LabelKind>($PinnedLabelsTable.$converterkind);
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, label, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pinned_labels';
  @override
  VerificationContext validateIntegrity(
    Insertable<PinnedLabel> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {kind, label},
  ];
  @override
  PinnedLabel map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PinnedLabel(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: $PinnedLabelsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $PinnedLabelsTable createAlias(String alias) {
    return $PinnedLabelsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<LabelKind, String, String> $converterkind =
      const EnumNameConverter<LabelKind>(LabelKind.values);
}

class PinnedLabel extends DataClass implements Insertable<PinnedLabel> {
  final int id;
  final LabelKind kind;
  final String label;
  final int position;
  const PinnedLabel({
    required this.id,
    required this.kind,
    required this.label,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['kind'] = Variable<String>(
        $PinnedLabelsTable.$converterkind.toSql(kind),
      );
    }
    map['label'] = Variable<String>(label);
    map['position'] = Variable<int>(position);
    return map;
  }

  PinnedLabelsCompanion toCompanion(bool nullToAbsent) {
    return PinnedLabelsCompanion(
      id: Value(id),
      kind: Value(kind),
      label: Value(label),
      position: Value(position),
    );
  }

  factory PinnedLabel.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PinnedLabel(
      id: serializer.fromJson<int>(json['id']),
      kind: $PinnedLabelsTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      label: serializer.fromJson<String>(json['label']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(
        $PinnedLabelsTable.$converterkind.toJson(kind),
      ),
      'label': serializer.toJson<String>(label),
      'position': serializer.toJson<int>(position),
    };
  }

  PinnedLabel copyWith({
    int? id,
    LabelKind? kind,
    String? label,
    int? position,
  }) => PinnedLabel(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    label: label ?? this.label,
    position: position ?? this.position,
  );
  PinnedLabel copyWithCompanion(PinnedLabelsCompanion data) {
    return PinnedLabel(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      label: data.label.present ? data.label.value : this.label,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PinnedLabel(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, label, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PinnedLabel &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.label == this.label &&
          other.position == this.position);
}

class PinnedLabelsCompanion extends UpdateCompanion<PinnedLabel> {
  final Value<int> id;
  final Value<LabelKind> kind;
  final Value<String> label;
  final Value<int> position;
  const PinnedLabelsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.label = const Value.absent(),
    this.position = const Value.absent(),
  });
  PinnedLabelsCompanion.insert({
    this.id = const Value.absent(),
    required LabelKind kind,
    required String label,
    required int position,
  }) : kind = Value(kind),
       label = Value(label),
       position = Value(position);
  static Insertable<PinnedLabel> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? label,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (label != null) 'label': label,
      if (position != null) 'position': position,
    });
  }

  PinnedLabelsCompanion copyWith({
    Value<int>? id,
    Value<LabelKind>? kind,
    Value<String>? label,
    Value<int>? position,
  }) {
    return PinnedLabelsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $PinnedLabelsTable.$converterkind.toSql(kind.value),
      );
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PinnedLabelsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $SmartPlaylistsTable extends SmartPlaylists
    with TableInfo<$SmartPlaylistsTable, SmartPlaylistRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SmartPlaylistsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rulesJsonMeta = const VerificationMeta(
    'rulesJson',
  );
  @override
  late final GeneratedColumn<String> rulesJson = GeneratedColumn<String>(
    'rules_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortKeyMeta = const VerificationMeta(
    'sortKey',
  );
  @override
  late final GeneratedColumn<String> sortKey = GeneratedColumn<String>(
    'sort_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSortDescendingMeta = const VerificationMeta(
    'isSortDescending',
  );
  @override
  late final GeneratedColumn<bool> isSortDescending = GeneratedColumn<bool>(
    'is_sort_descending',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_sort_descending" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    rulesJson,
    createdAt,
    updatedAt,
    sortKey,
    isSortDescending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'smart_playlists';
  @override
  VerificationContext validateIntegrity(
    Insertable<SmartPlaylistRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('rules_json')) {
      context.handle(
        _rulesJsonMeta,
        rulesJson.isAcceptableOrUnknown(data['rules_json']!, _rulesJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rulesJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('sort_key')) {
      context.handle(
        _sortKeyMeta,
        sortKey.isAcceptableOrUnknown(data['sort_key']!, _sortKeyMeta),
      );
    }
    if (data.containsKey('is_sort_descending')) {
      context.handle(
        _isSortDescendingMeta,
        isSortDescending.isAcceptableOrUnknown(
          data['is_sort_descending']!,
          _isSortDescendingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SmartPlaylistRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SmartPlaylistRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rulesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rules_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      sortKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sort_key'],
      ),
      isSortDescending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_sort_descending'],
      ),
    );
  }

  @override
  $SmartPlaylistsTable createAlias(String alias) {
    return $SmartPlaylistsTable(attachedDatabase, alias);
  }
}

class SmartPlaylistRow extends DataClass
    implements Insertable<SmartPlaylistRow> {
  final int id;
  final String name;
  final String rulesJson;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// How its page is sorted (`SongSortKey.name`) and which way; null until the user picks one.
  final String? sortKey;
  final bool? isSortDescending;
  const SmartPlaylistRow({
    required this.id,
    required this.name,
    required this.rulesJson,
    required this.createdAt,
    required this.updatedAt,
    this.sortKey,
    this.isSortDescending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['rules_json'] = Variable<String>(rulesJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || sortKey != null) {
      map['sort_key'] = Variable<String>(sortKey);
    }
    if (!nullToAbsent || isSortDescending != null) {
      map['is_sort_descending'] = Variable<bool>(isSortDescending);
    }
    return map;
  }

  SmartPlaylistsCompanion toCompanion(bool nullToAbsent) {
    return SmartPlaylistsCompanion(
      id: Value(id),
      name: Value(name),
      rulesJson: Value(rulesJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      sortKey: sortKey == null && nullToAbsent
          ? const Value.absent()
          : Value(sortKey),
      isSortDescending: isSortDescending == null && nullToAbsent
          ? const Value.absent()
          : Value(isSortDescending),
    );
  }

  factory SmartPlaylistRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SmartPlaylistRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      rulesJson: serializer.fromJson<String>(json['rulesJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      sortKey: serializer.fromJson<String?>(json['sortKey']),
      isSortDescending: serializer.fromJson<bool?>(json['isSortDescending']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'rulesJson': serializer.toJson<String>(rulesJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'sortKey': serializer.toJson<String?>(sortKey),
      'isSortDescending': serializer.toJson<bool?>(isSortDescending),
    };
  }

  SmartPlaylistRow copyWith({
    int? id,
    String? name,
    String? rulesJson,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<String?> sortKey = const Value.absent(),
    Value<bool?> isSortDescending = const Value.absent(),
  }) => SmartPlaylistRow(
    id: id ?? this.id,
    name: name ?? this.name,
    rulesJson: rulesJson ?? this.rulesJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    sortKey: sortKey.present ? sortKey.value : this.sortKey,
    isSortDescending: isSortDescending.present
        ? isSortDescending.value
        : this.isSortDescending,
  );
  SmartPlaylistRow copyWithCompanion(SmartPlaylistsCompanion data) {
    return SmartPlaylistRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      rulesJson: data.rulesJson.present ? data.rulesJson.value : this.rulesJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      sortKey: data.sortKey.present ? data.sortKey.value : this.sortKey,
      isSortDescending: data.isSortDescending.present
          ? data.isSortDescending.value
          : this.isSortDescending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SmartPlaylistRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rulesJson: $rulesJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sortKey: $sortKey, ')
          ..write('isSortDescending: $isSortDescending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    rulesJson,
    createdAt,
    updatedAt,
    sortKey,
    isSortDescending,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SmartPlaylistRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.rulesJson == this.rulesJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.sortKey == this.sortKey &&
          other.isSortDescending == this.isSortDescending);
}

class SmartPlaylistsCompanion extends UpdateCompanion<SmartPlaylistRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> rulesJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String?> sortKey;
  final Value<bool?> isSortDescending;
  const SmartPlaylistsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rulesJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.sortKey = const Value.absent(),
    this.isSortDescending = const Value.absent(),
  });
  SmartPlaylistsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String rulesJson,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.sortKey = const Value.absent(),
    this.isSortDescending = const Value.absent(),
  }) : name = Value(name),
       rulesJson = Value(rulesJson),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SmartPlaylistRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? rulesJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? sortKey,
    Expression<bool>? isSortDescending,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rulesJson != null) 'rules_json': rulesJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (sortKey != null) 'sort_key': sortKey,
      if (isSortDescending != null) 'is_sort_descending': isSortDescending,
    });
  }

  SmartPlaylistsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? rulesJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String?>? sortKey,
    Value<bool?>? isSortDescending,
  }) {
    return SmartPlaylistsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rulesJson: rulesJson ?? this.rulesJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sortKey: sortKey ?? this.sortKey,
      isSortDescending: isSortDescending ?? this.isSortDescending,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rulesJson.present) {
      map['rules_json'] = Variable<String>(rulesJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (sortKey.present) {
      map['sort_key'] = Variable<String>(sortKey.value);
    }
    if (isSortDescending.present) {
      map['is_sort_descending'] = Variable<bool>(isSortDescending.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SmartPlaylistsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rulesJson: $rulesJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sortKey: $sortKey, ')
          ..write('isSortDescending: $isSortDescending')
          ..write(')'))
        .toString();
  }
}

class $SongChordResultsTable extends SongChordResults
    with TableInfo<$SongChordResultsTable, SongChordsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongChordResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordModel, String> model =
      GeneratedColumn<String>(
        'model',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChordModel>($SongChordResultsTable.$convertermodel);
  static const VerificationMeta _modelVersionMeta = const VerificationMeta(
    'modelVersion',
  );
  @override
  late final GeneratedColumn<int> modelVersion = GeneratedColumn<int>(
    'model_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _songDurationMsMeta = const VerificationMeta(
    'songDurationMs',
  );
  @override
  late final GeneratedColumn<int> songDurationMs = GeneratedColumn<int>(
    'song_duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chordsJsonMeta = const VerificationMeta(
    'chordsJson',
  );
  @override
  late final GeneratedColumn<String> chordsJson = GeneratedColumn<String>(
    'chords_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _analysedAtMeta = const VerificationMeta(
    'analysedAt',
  );
  @override
  late final GeneratedColumn<DateTime> analysedAt = GeneratedColumn<DateTime>(
    'analysed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    songId,
    model,
    modelVersion,
    songDurationMs,
    chordsJson,
    analysedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_chord_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongChordsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('model_version')) {
      context.handle(
        _modelVersionMeta,
        modelVersion.isAcceptableOrUnknown(
          data['model_version']!,
          _modelVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_modelVersionMeta);
    }
    if (data.containsKey('song_duration_ms')) {
      context.handle(
        _songDurationMsMeta,
        songDurationMs.isAcceptableOrUnknown(
          data['song_duration_ms']!,
          _songDurationMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_songDurationMsMeta);
    }
    if (data.containsKey('chords_json')) {
      context.handle(
        _chordsJsonMeta,
        chordsJson.isAcceptableOrUnknown(data['chords_json']!, _chordsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_chordsJsonMeta);
    }
    if (data.containsKey('analysed_at')) {
      context.handle(
        _analysedAtMeta,
        analysedAt.isAcceptableOrUnknown(data['analysed_at']!, _analysedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_analysedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId, model};
  @override
  SongChordsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongChordsRow(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      model: $SongChordResultsTable.$convertermodel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}model'],
        )!,
      ),
      modelVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}model_version'],
      )!,
      songDurationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_duration_ms'],
      )!,
      chordsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chords_json'],
      )!,
      analysedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}analysed_at'],
      )!,
    );
  }

  @override
  $SongChordResultsTable createAlias(String alias) {
    return $SongChordResultsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChordModel, String, String> $convertermodel =
      const EnumNameConverter<ChordModel>(ChordModel.values);
}

class SongChordsRow extends DataClass implements Insertable<SongChordsRow> {
  final int songId;
  final ChordModel model;

  /// Which version of the model made it (`chordModelVersions`): a better one analyses again.
  final int modelVersion;

  /// How long the song was then. A trimmed song has another length, so its chords no longer fit.
  final int songDurationMs;

  /// Always read and written whole (`songChordsToJsonText`).
  final String chordsJson;
  final DateTime analysedAt;
  const SongChordsRow({
    required this.songId,
    required this.model,
    required this.modelVersion,
    required this.songDurationMs,
    required this.chordsJson,
    required this.analysedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    {
      map['model'] = Variable<String>(
        $SongChordResultsTable.$convertermodel.toSql(model),
      );
    }
    map['model_version'] = Variable<int>(modelVersion);
    map['song_duration_ms'] = Variable<int>(songDurationMs);
    map['chords_json'] = Variable<String>(chordsJson);
    map['analysed_at'] = Variable<DateTime>(analysedAt);
    return map;
  }

  SongChordResultsCompanion toCompanion(bool nullToAbsent) {
    return SongChordResultsCompanion(
      songId: Value(songId),
      model: Value(model),
      modelVersion: Value(modelVersion),
      songDurationMs: Value(songDurationMs),
      chordsJson: Value(chordsJson),
      analysedAt: Value(analysedAt),
    );
  }

  factory SongChordsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongChordsRow(
      songId: serializer.fromJson<int>(json['songId']),
      model: $SongChordResultsTable.$convertermodel.fromJson(
        serializer.fromJson<String>(json['model']),
      ),
      modelVersion: serializer.fromJson<int>(json['modelVersion']),
      songDurationMs: serializer.fromJson<int>(json['songDurationMs']),
      chordsJson: serializer.fromJson<String>(json['chordsJson']),
      analysedAt: serializer.fromJson<DateTime>(json['analysedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'model': serializer.toJson<String>(
        $SongChordResultsTable.$convertermodel.toJson(model),
      ),
      'modelVersion': serializer.toJson<int>(modelVersion),
      'songDurationMs': serializer.toJson<int>(songDurationMs),
      'chordsJson': serializer.toJson<String>(chordsJson),
      'analysedAt': serializer.toJson<DateTime>(analysedAt),
    };
  }

  SongChordsRow copyWith({
    int? songId,
    ChordModel? model,
    int? modelVersion,
    int? songDurationMs,
    String? chordsJson,
    DateTime? analysedAt,
  }) => SongChordsRow(
    songId: songId ?? this.songId,
    model: model ?? this.model,
    modelVersion: modelVersion ?? this.modelVersion,
    songDurationMs: songDurationMs ?? this.songDurationMs,
    chordsJson: chordsJson ?? this.chordsJson,
    analysedAt: analysedAt ?? this.analysedAt,
  );
  SongChordsRow copyWithCompanion(SongChordResultsCompanion data) {
    return SongChordsRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      model: data.model.present ? data.model.value : this.model,
      modelVersion: data.modelVersion.present
          ? data.modelVersion.value
          : this.modelVersion,
      songDurationMs: data.songDurationMs.present
          ? data.songDurationMs.value
          : this.songDurationMs,
      chordsJson: data.chordsJson.present
          ? data.chordsJson.value
          : this.chordsJson,
      analysedAt: data.analysedAt.present
          ? data.analysedAt.value
          : this.analysedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongChordsRow(')
          ..write('songId: $songId, ')
          ..write('model: $model, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('songDurationMs: $songDurationMs, ')
          ..write('chordsJson: $chordsJson, ')
          ..write('analysedAt: $analysedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    songId,
    model,
    modelVersion,
    songDurationMs,
    chordsJson,
    analysedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongChordsRow &&
          other.songId == this.songId &&
          other.model == this.model &&
          other.modelVersion == this.modelVersion &&
          other.songDurationMs == this.songDurationMs &&
          other.chordsJson == this.chordsJson &&
          other.analysedAt == this.analysedAt);
}

class SongChordResultsCompanion extends UpdateCompanion<SongChordsRow> {
  final Value<int> songId;
  final Value<ChordModel> model;
  final Value<int> modelVersion;
  final Value<int> songDurationMs;
  final Value<String> chordsJson;
  final Value<DateTime> analysedAt;
  final Value<int> rowid;
  const SongChordResultsCompanion({
    this.songId = const Value.absent(),
    this.model = const Value.absent(),
    this.modelVersion = const Value.absent(),
    this.songDurationMs = const Value.absent(),
    this.chordsJson = const Value.absent(),
    this.analysedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongChordResultsCompanion.insert({
    required int songId,
    required ChordModel model,
    required int modelVersion,
    required int songDurationMs,
    required String chordsJson,
    required DateTime analysedAt,
    this.rowid = const Value.absent(),
  }) : songId = Value(songId),
       model = Value(model),
       modelVersion = Value(modelVersion),
       songDurationMs = Value(songDurationMs),
       chordsJson = Value(chordsJson),
       analysedAt = Value(analysedAt);
  static Insertable<SongChordsRow> custom({
    Expression<int>? songId,
    Expression<String>? model,
    Expression<int>? modelVersion,
    Expression<int>? songDurationMs,
    Expression<String>? chordsJson,
    Expression<DateTime>? analysedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (model != null) 'model': model,
      if (modelVersion != null) 'model_version': modelVersion,
      if (songDurationMs != null) 'song_duration_ms': songDurationMs,
      if (chordsJson != null) 'chords_json': chordsJson,
      if (analysedAt != null) 'analysed_at': analysedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongChordResultsCompanion copyWith({
    Value<int>? songId,
    Value<ChordModel>? model,
    Value<int>? modelVersion,
    Value<int>? songDurationMs,
    Value<String>? chordsJson,
    Value<DateTime>? analysedAt,
    Value<int>? rowid,
  }) {
    return SongChordResultsCompanion(
      songId: songId ?? this.songId,
      model: model ?? this.model,
      modelVersion: modelVersion ?? this.modelVersion,
      songDurationMs: songDurationMs ?? this.songDurationMs,
      chordsJson: chordsJson ?? this.chordsJson,
      analysedAt: analysedAt ?? this.analysedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(
        $SongChordResultsTable.$convertermodel.toSql(model.value),
      );
    }
    if (modelVersion.present) {
      map['model_version'] = Variable<int>(modelVersion.value);
    }
    if (songDurationMs.present) {
      map['song_duration_ms'] = Variable<int>(songDurationMs.value);
    }
    if (chordsJson.present) {
      map['chords_json'] = Variable<String>(chordsJson.value);
    }
    if (analysedAt.present) {
      map['analysed_at'] = Variable<DateTime>(analysedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongChordResultsCompanion(')
          ..write('songId: $songId, ')
          ..write('model: $model, ')
          ..write('modelVersion: $modelVersion, ')
          ..write('songDurationMs: $songDurationMs, ')
          ..write('chordsJson: $chordsJson, ')
          ..write('analysedAt: $analysedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongChordPicksTable extends SongChordPicks
    with TableInfo<$SongChordPicksTable, SongChordPickRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongChordPicksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordModel, String> model =
      GeneratedColumn<String>(
        'model',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChordModel>($SongChordPicksTable.$convertermodel);
  @override
  List<GeneratedColumn> get $columns => [songId, model];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_chord_picks';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongChordPickRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongChordPickRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongChordPickRow(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      model: $SongChordPicksTable.$convertermodel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}model'],
        )!,
      ),
    );
  }

  @override
  $SongChordPicksTable createAlias(String alias) {
    return $SongChordPicksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChordModel, String, String> $convertermodel =
      const EnumNameConverter<ChordModel>(ChordModel.values);
}

class SongChordPickRow extends DataClass
    implements Insertable<SongChordPickRow> {
  final int songId;
  final ChordModel model;
  const SongChordPickRow({required this.songId, required this.model});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    {
      map['model'] = Variable<String>(
        $SongChordPicksTable.$convertermodel.toSql(model),
      );
    }
    return map;
  }

  SongChordPicksCompanion toCompanion(bool nullToAbsent) {
    return SongChordPicksCompanion(songId: Value(songId), model: Value(model));
  }

  factory SongChordPickRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongChordPickRow(
      songId: serializer.fromJson<int>(json['songId']),
      model: $SongChordPicksTable.$convertermodel.fromJson(
        serializer.fromJson<String>(json['model']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'model': serializer.toJson<String>(
        $SongChordPicksTable.$convertermodel.toJson(model),
      ),
    };
  }

  SongChordPickRow copyWith({int? songId, ChordModel? model}) =>
      SongChordPickRow(
        songId: songId ?? this.songId,
        model: model ?? this.model,
      );
  SongChordPickRow copyWithCompanion(SongChordPicksCompanion data) {
    return SongChordPickRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      model: data.model.present ? data.model.value : this.model,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongChordPickRow(')
          ..write('songId: $songId, ')
          ..write('model: $model')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, model);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongChordPickRow &&
          other.songId == this.songId &&
          other.model == this.model);
}

class SongChordPicksCompanion extends UpdateCompanion<SongChordPickRow> {
  final Value<int> songId;
  final Value<ChordModel> model;
  const SongChordPicksCompanion({
    this.songId = const Value.absent(),
    this.model = const Value.absent(),
  });
  SongChordPicksCompanion.insert({
    this.songId = const Value.absent(),
    required ChordModel model,
  }) : model = Value(model);
  static Insertable<SongChordPickRow> custom({
    Expression<int>? songId,
    Expression<String>? model,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (model != null) 'model': model,
    });
  }

  SongChordPicksCompanion copyWith({
    Value<int>? songId,
    Value<ChordModel>? model,
  }) {
    return SongChordPicksCompanion(
      songId: songId ?? this.songId,
      model: model ?? this.model,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(
        $SongChordPicksTable.$convertermodel.toSql(model.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongChordPicksCompanion(')
          ..write('songId: $songId, ')
          ..write('model: $model')
          ..write(')'))
        .toString();
  }
}

class $SongProgressionResultsTable extends SongProgressionResults
    with TableInfo<$SongProgressionResultsTable, SongProgressionsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongProgressionResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ChordModel, String> model =
      GeneratedColumn<String>(
        'model',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ChordModel>($SongProgressionResultsTable.$convertermodel);
  static const VerificationMeta _rulesKeyMeta = const VerificationMeta(
    'rulesKey',
  );
  @override
  late final GeneratedColumn<String> rulesKey = GeneratedColumn<String>(
    'rules_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _namesJsonMeta = const VerificationMeta(
    'namesJson',
  );
  @override
  late final GeneratedColumn<String> namesJson = GeneratedColumn<String>(
    'names_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [songId, model, rulesKey, namesJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_progression_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongProgressionsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('rules_key')) {
      context.handle(
        _rulesKeyMeta,
        rulesKey.isAcceptableOrUnknown(data['rules_key']!, _rulesKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_rulesKeyMeta);
    }
    if (data.containsKey('names_json')) {
      context.handle(
        _namesJsonMeta,
        namesJson.isAcceptableOrUnknown(data['names_json']!, _namesJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId, model};
  @override
  SongProgressionsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongProgressionsRow(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      model: $SongProgressionResultsTable.$convertermodel.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}model'],
        )!,
      ),
      rulesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rules_key'],
      )!,
      namesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}names_json'],
      ),
    );
  }

  @override
  $SongProgressionResultsTable createAlias(String alias) {
    return $SongProgressionResultsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ChordModel, String, String> $convertermodel =
      const EnumNameConverter<ChordModel>(ChordModel.values);
}

class SongProgressionsRow extends DataClass
    implements Insertable<SongProgressionsRow> {
  final int songId;
  final ChordModel model;

  /// What the names were worked out with (`progressionRulesKey`). Another key: work them out again.
  final String rulesKey;

  /// The names' ids as a JSON list; null when no chords were detected in the song or
  /// they can't be worked through.
  final String? namesJson;
  const SongProgressionsRow({
    required this.songId,
    required this.model,
    required this.rulesKey,
    this.namesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    {
      map['model'] = Variable<String>(
        $SongProgressionResultsTable.$convertermodel.toSql(model),
      );
    }
    map['rules_key'] = Variable<String>(rulesKey);
    if (!nullToAbsent || namesJson != null) {
      map['names_json'] = Variable<String>(namesJson);
    }
    return map;
  }

  SongProgressionResultsCompanion toCompanion(bool nullToAbsent) {
    return SongProgressionResultsCompanion(
      songId: Value(songId),
      model: Value(model),
      rulesKey: Value(rulesKey),
      namesJson: namesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(namesJson),
    );
  }

  factory SongProgressionsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongProgressionsRow(
      songId: serializer.fromJson<int>(json['songId']),
      model: $SongProgressionResultsTable.$convertermodel.fromJson(
        serializer.fromJson<String>(json['model']),
      ),
      rulesKey: serializer.fromJson<String>(json['rulesKey']),
      namesJson: serializer.fromJson<String?>(json['namesJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'model': serializer.toJson<String>(
        $SongProgressionResultsTable.$convertermodel.toJson(model),
      ),
      'rulesKey': serializer.toJson<String>(rulesKey),
      'namesJson': serializer.toJson<String?>(namesJson),
    };
  }

  SongProgressionsRow copyWith({
    int? songId,
    ChordModel? model,
    String? rulesKey,
    Value<String?> namesJson = const Value.absent(),
  }) => SongProgressionsRow(
    songId: songId ?? this.songId,
    model: model ?? this.model,
    rulesKey: rulesKey ?? this.rulesKey,
    namesJson: namesJson.present ? namesJson.value : this.namesJson,
  );
  SongProgressionsRow copyWithCompanion(SongProgressionResultsCompanion data) {
    return SongProgressionsRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      model: data.model.present ? data.model.value : this.model,
      rulesKey: data.rulesKey.present ? data.rulesKey.value : this.rulesKey,
      namesJson: data.namesJson.present ? data.namesJson.value : this.namesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongProgressionsRow(')
          ..write('songId: $songId, ')
          ..write('model: $model, ')
          ..write('rulesKey: $rulesKey, ')
          ..write('namesJson: $namesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, model, rulesKey, namesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongProgressionsRow &&
          other.songId == this.songId &&
          other.model == this.model &&
          other.rulesKey == this.rulesKey &&
          other.namesJson == this.namesJson);
}

class SongProgressionResultsCompanion
    extends UpdateCompanion<SongProgressionsRow> {
  final Value<int> songId;
  final Value<ChordModel> model;
  final Value<String> rulesKey;
  final Value<String?> namesJson;
  final Value<int> rowid;
  const SongProgressionResultsCompanion({
    this.songId = const Value.absent(),
    this.model = const Value.absent(),
    this.rulesKey = const Value.absent(),
    this.namesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongProgressionResultsCompanion.insert({
    required int songId,
    required ChordModel model,
    required String rulesKey,
    this.namesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : songId = Value(songId),
       model = Value(model),
       rulesKey = Value(rulesKey);
  static Insertable<SongProgressionsRow> custom({
    Expression<int>? songId,
    Expression<String>? model,
    Expression<String>? rulesKey,
    Expression<String>? namesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (model != null) 'model': model,
      if (rulesKey != null) 'rules_key': rulesKey,
      if (namesJson != null) 'names_json': namesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongProgressionResultsCompanion copyWith({
    Value<int>? songId,
    Value<ChordModel>? model,
    Value<String>? rulesKey,
    Value<String?>? namesJson,
    Value<int>? rowid,
  }) {
    return SongProgressionResultsCompanion(
      songId: songId ?? this.songId,
      model: model ?? this.model,
      rulesKey: rulesKey ?? this.rulesKey,
      namesJson: namesJson ?? this.namesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(
        $SongProgressionResultsTable.$convertermodel.toSql(model.value),
      );
    }
    if (rulesKey.present) {
      map['rules_key'] = Variable<String>(rulesKey.value);
    }
    if (namesJson.present) {
      map['names_json'] = Variable<String>(namesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongProgressionResultsCompanion(')
          ..write('songId: $songId, ')
          ..write('model: $model, ')
          ..write('rulesKey: $rulesKey, ')
          ..write('namesJson: $namesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OwnProgressionsTable extends OwnProgressions
    with TableInfo<$OwnProgressionsTable, OwnProgressionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OwnProgressionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepsJsonMeta = const VerificationMeta(
    'stepsJson',
  );
  @override
  late final GeneratedColumn<String> stepsJson = GeneratedColumn<String>(
    'steps_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, stepsJson, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'own_progressions';
  @override
  VerificationContext validateIntegrity(
    Insertable<OwnProgressionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('steps_json')) {
      context.handle(
        _stepsJsonMeta,
        stepsJson.isAcceptableOrUnknown(data['steps_json']!, _stepsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_stepsJsonMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  OwnProgressionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OwnProgressionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      stepsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}steps_json'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $OwnProgressionsTable createAlias(String alias) {
    return $OwnProgressionsTable(attachedDatabase, alias);
  }
}

class OwnProgressionRow extends DataClass
    implements Insertable<OwnProgressionRow> {
  /// "own-…": rules, filters and [SongProgressionResults] hold it.
  final String id;
  final String name;

  /// Always read and written whole (`ownStepsToJsonText`).
  final String stepsJson;
  final DateTime createdAt;
  const OwnProgressionRow({
    required this.id,
    required this.name,
    required this.stepsJson,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['steps_json'] = Variable<String>(stepsJson);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  OwnProgressionsCompanion toCompanion(bool nullToAbsent) {
    return OwnProgressionsCompanion(
      id: Value(id),
      name: Value(name),
      stepsJson: Value(stepsJson),
      createdAt: Value(createdAt),
    );
  }

  factory OwnProgressionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OwnProgressionRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      stepsJson: serializer.fromJson<String>(json['stepsJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'stepsJson': serializer.toJson<String>(stepsJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  OwnProgressionRow copyWith({
    String? id,
    String? name,
    String? stepsJson,
    DateTime? createdAt,
  }) => OwnProgressionRow(
    id: id ?? this.id,
    name: name ?? this.name,
    stepsJson: stepsJson ?? this.stepsJson,
    createdAt: createdAt ?? this.createdAt,
  );
  OwnProgressionRow copyWithCompanion(OwnProgressionsCompanion data) {
    return OwnProgressionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      stepsJson: data.stepsJson.present ? data.stepsJson.value : this.stepsJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OwnProgressionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('stepsJson: $stepsJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, stepsJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OwnProgressionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.stepsJson == this.stepsJson &&
          other.createdAt == this.createdAt);
}

class OwnProgressionsCompanion extends UpdateCompanion<OwnProgressionRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> stepsJson;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const OwnProgressionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.stepsJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OwnProgressionsCompanion.insert({
    required String id,
    required String name,
    required String stepsJson,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       stepsJson = Value(stepsJson),
       createdAt = Value(createdAt);
  static Insertable<OwnProgressionRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? stepsJson,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (stepsJson != null) 'steps_json': stepsJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OwnProgressionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? stepsJson,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return OwnProgressionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      stepsJson: stepsJson ?? this.stepsJson,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (stepsJson.present) {
      map['steps_json'] = Variable<String>(stepsJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OwnProgressionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('stepsJson: $stepsJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongLyricShiftsTable extends SongLyricShifts
    with TableInfo<$SongLyricShiftsTable, SongLyricShiftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongLyricShiftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _timesKeyMeta = const VerificationMeta(
    'timesKey',
  );
  @override
  late final GeneratedColumn<String> timesKey = GeneratedColumn<String>(
    'times_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shiftMsMeta = const VerificationMeta(
    'shiftMs',
  );
  @override
  late final GeneratedColumn<int> shiftMs = GeneratedColumn<int>(
    'shift_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [songId, timesKey, shiftMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_lyric_shifts';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongLyricShiftRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('times_key')) {
      context.handle(
        _timesKeyMeta,
        timesKey.isAcceptableOrUnknown(data['times_key']!, _timesKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_timesKeyMeta);
    }
    if (data.containsKey('shift_ms')) {
      context.handle(
        _shiftMsMeta,
        shiftMs.isAcceptableOrUnknown(data['shift_ms']!, _shiftMsMeta),
      );
    } else if (isInserting) {
      context.missing(_shiftMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId, timesKey};
  @override
  SongLyricShiftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongLyricShiftRow(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      timesKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}times_key'],
      )!,
      shiftMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shift_ms'],
      )!,
    );
  }

  @override
  $SongLyricShiftsTable createAlias(String alias) {
    return $SongLyricShiftsTable(attachedDatabase, alias);
  }
}

class SongLyricShiftRow extends DataClass
    implements Insertable<SongLyricShiftRow> {
  final int songId;

  /// The lyrics it is for, by their times (`lyricTimesKey`): other lyrics are not moved.
  final String timesKey;
  final int shiftMs;
  const SongLyricShiftRow({
    required this.songId,
    required this.timesKey,
    required this.shiftMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    map['times_key'] = Variable<String>(timesKey);
    map['shift_ms'] = Variable<int>(shiftMs);
    return map;
  }

  SongLyricShiftsCompanion toCompanion(bool nullToAbsent) {
    return SongLyricShiftsCompanion(
      songId: Value(songId),
      timesKey: Value(timesKey),
      shiftMs: Value(shiftMs),
    );
  }

  factory SongLyricShiftRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongLyricShiftRow(
      songId: serializer.fromJson<int>(json['songId']),
      timesKey: serializer.fromJson<String>(json['timesKey']),
      shiftMs: serializer.fromJson<int>(json['shiftMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'timesKey': serializer.toJson<String>(timesKey),
      'shiftMs': serializer.toJson<int>(shiftMs),
    };
  }

  SongLyricShiftRow copyWith({int? songId, String? timesKey, int? shiftMs}) =>
      SongLyricShiftRow(
        songId: songId ?? this.songId,
        timesKey: timesKey ?? this.timesKey,
        shiftMs: shiftMs ?? this.shiftMs,
      );
  SongLyricShiftRow copyWithCompanion(SongLyricShiftsCompanion data) {
    return SongLyricShiftRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      timesKey: data.timesKey.present ? data.timesKey.value : this.timesKey,
      shiftMs: data.shiftMs.present ? data.shiftMs.value : this.shiftMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongLyricShiftRow(')
          ..write('songId: $songId, ')
          ..write('timesKey: $timesKey, ')
          ..write('shiftMs: $shiftMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, timesKey, shiftMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongLyricShiftRow &&
          other.songId == this.songId &&
          other.timesKey == this.timesKey &&
          other.shiftMs == this.shiftMs);
}

class SongLyricShiftsCompanion extends UpdateCompanion<SongLyricShiftRow> {
  final Value<int> songId;
  final Value<String> timesKey;
  final Value<int> shiftMs;
  final Value<int> rowid;
  const SongLyricShiftsCompanion({
    this.songId = const Value.absent(),
    this.timesKey = const Value.absent(),
    this.shiftMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongLyricShiftsCompanion.insert({
    required int songId,
    required String timesKey,
    required int shiftMs,
    this.rowid = const Value.absent(),
  }) : songId = Value(songId),
       timesKey = Value(timesKey),
       shiftMs = Value(shiftMs);
  static Insertable<SongLyricShiftRow> custom({
    Expression<int>? songId,
    Expression<String>? timesKey,
    Expression<int>? shiftMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (timesKey != null) 'times_key': timesKey,
      if (shiftMs != null) 'shift_ms': shiftMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongLyricShiftsCompanion copyWith({
    Value<int>? songId,
    Value<String>? timesKey,
    Value<int>? shiftMs,
    Value<int>? rowid,
  }) {
    return SongLyricShiftsCompanion(
      songId: songId ?? this.songId,
      timesKey: timesKey ?? this.timesKey,
      shiftMs: shiftMs ?? this.shiftMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (timesKey.present) {
      map['times_key'] = Variable<String>(timesKey.value);
    }
    if (shiftMs.present) {
      map['shift_ms'] = Variable<int>(shiftMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongLyricShiftsCompanion(')
          ..write('songId: $songId, ')
          ..write('timesKey: $timesKey, ')
          ..write('shiftMs: $shiftMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SongNotesTable extends SongNotes
    with TableInfo<$SongNotesTable, SongNote> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<int> songId = GeneratedColumn<int>(
    'song_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES songs (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _wordsMeta = const VerificationMeta('words');
  @override
  late final GeneratedColumn<String> words = GeneratedColumn<String>(
    'words',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _writtenAtMeta = const VerificationMeta(
    'writtenAt',
  );
  @override
  late final GeneratedColumn<DateTime> writtenAt = GeneratedColumn<DateTime>(
    'written_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [songId, words, writtenAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_notes';
  @override
  VerificationContext validateIntegrity(
    Insertable<SongNote> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(
        _songIdMeta,
        songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta),
      );
    }
    if (data.containsKey('words')) {
      context.handle(
        _wordsMeta,
        words.isAcceptableOrUnknown(data['words']!, _wordsMeta),
      );
    } else if (isInserting) {
      context.missing(_wordsMeta);
    }
    if (data.containsKey('written_at')) {
      context.handle(
        _writtenAtMeta,
        writtenAt.isAcceptableOrUnknown(data['written_at']!, _writtenAtMeta),
      );
    } else if (isInserting) {
      context.missing(_writtenAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongNote map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongNote(
      songId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}song_id'],
      )!,
      words: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}words'],
      )!,
      writtenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}written_at'],
      )!,
    );
  }

  @override
  $SongNotesTable createAlias(String alias) {
    return $SongNotesTable(attachedDatabase, alias);
  }
}

class SongNote extends DataClass implements Insertable<SongNote> {
  final int songId;

  /// At most `maxNoteLength` characters (`song_notes_repository.dart`).
  final String words;

  /// When the note was first written; a change keeps it.
  final DateTime writtenAt;
  const SongNote({
    required this.songId,
    required this.words,
    required this.writtenAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<int>(songId);
    map['words'] = Variable<String>(words);
    map['written_at'] = Variable<DateTime>(writtenAt);
    return map;
  }

  SongNotesCompanion toCompanion(bool nullToAbsent) {
    return SongNotesCompanion(
      songId: Value(songId),
      words: Value(words),
      writtenAt: Value(writtenAt),
    );
  }

  factory SongNote.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongNote(
      songId: serializer.fromJson<int>(json['songId']),
      words: serializer.fromJson<String>(json['words']),
      writtenAt: serializer.fromJson<DateTime>(json['writtenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<int>(songId),
      'words': serializer.toJson<String>(words),
      'writtenAt': serializer.toJson<DateTime>(writtenAt),
    };
  }

  SongNote copyWith({int? songId, String? words, DateTime? writtenAt}) =>
      SongNote(
        songId: songId ?? this.songId,
        words: words ?? this.words,
        writtenAt: writtenAt ?? this.writtenAt,
      );
  SongNote copyWithCompanion(SongNotesCompanion data) {
    return SongNote(
      songId: data.songId.present ? data.songId.value : this.songId,
      words: data.words.present ? data.words.value : this.words,
      writtenAt: data.writtenAt.present ? data.writtenAt.value : this.writtenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongNote(')
          ..write('songId: $songId, ')
          ..write('words: $words, ')
          ..write('writtenAt: $writtenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(songId, words, writtenAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongNote &&
          other.songId == this.songId &&
          other.words == this.words &&
          other.writtenAt == this.writtenAt);
}

class SongNotesCompanion extends UpdateCompanion<SongNote> {
  final Value<int> songId;
  final Value<String> words;
  final Value<DateTime> writtenAt;
  const SongNotesCompanion({
    this.songId = const Value.absent(),
    this.words = const Value.absent(),
    this.writtenAt = const Value.absent(),
  });
  SongNotesCompanion.insert({
    this.songId = const Value.absent(),
    required String words,
    required DateTime writtenAt,
  }) : words = Value(words),
       writtenAt = Value(writtenAt);
  static Insertable<SongNote> custom({
    Expression<int>? songId,
    Expression<String>? words,
    Expression<DateTime>? writtenAt,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (words != null) 'words': words,
      if (writtenAt != null) 'written_at': writtenAt,
    });
  }

  SongNotesCompanion copyWith({
    Value<int>? songId,
    Value<String>? words,
    Value<DateTime>? writtenAt,
  }) {
    return SongNotesCompanion(
      songId: songId ?? this.songId,
      words: words ?? this.words,
      writtenAt: writtenAt ?? this.writtenAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<int>(songId.value);
    }
    if (words.present) {
      map['words'] = Variable<String>(words.value);
    }
    if (writtenAt.present) {
      map['written_at'] = Variable<DateTime>(writtenAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongNotesCompanion(')
          ..write('songId: $songId, ')
          ..write('words: $words, ')
          ..write('writtenAt: $writtenAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SongsTable songs = $SongsTable(this);
  late final $MusicFoldersTable musicFolders = $MusicFoldersTable(this);
  late final $SongAnalysisTable songAnalysis = $SongAnalysisTable(this);
  late final $LabelFixesTable labelFixes = $LabelFixesTable(this);
  late final $TagFamilyFixesTable tagFamilyFixes = $TagFamilyFixesTable(this);
  late final $PlaylistsTable playlists = $PlaylistsTable(this);
  late final $PlaylistSongsTable playlistSongs = $PlaylistSongsTable(this);
  late final $PlayEventsTable playEvents = $PlayEventsTable(this);
  late final $FavouritesTable favourites = $FavouritesTable(this);
  late final $RatingsTable ratings = $RatingsTable(this);
  late final $PinnedLabelsTable pinnedLabels = $PinnedLabelsTable(this);
  late final $SmartPlaylistsTable smartPlaylists = $SmartPlaylistsTable(this);
  late final $SongChordResultsTable songChordResults = $SongChordResultsTable(
    this,
  );
  late final $SongChordPicksTable songChordPicks = $SongChordPicksTable(this);
  late final $SongProgressionResultsTable songProgressionResults =
      $SongProgressionResultsTable(this);
  late final $OwnProgressionsTable ownProgressions = $OwnProgressionsTable(
    this,
  );
  late final $SongLyricShiftsTable songLyricShifts = $SongLyricShiftsTable(
    this,
  );
  late final $SongNotesTable songNotes = $SongNotesTable(this);
  late final Index songsMediaStoreId = Index(
    'songs_media_store_id',
    'CREATE INDEX songs_media_store_id ON songs (media_store_id)',
  );
  late final Index songsFileName = Index(
    'songs_file_name',
    'CREATE INDEX songs_file_name ON songs (file_name)',
  );
  late final Index labelFixesSong = Index(
    'label_fixes_song',
    'CREATE INDEX label_fixes_song ON label_fixes (song_id)',
  );
  late final Index tagFamilyFixesSong = Index(
    'tag_family_fixes_song',
    'CREATE INDEX tag_family_fixes_song ON tag_family_fixes (song_id)',
  );
  late final Index playlistSongsOrder = Index(
    'playlist_songs_order',
    'CREATE INDEX playlist_songs_order ON playlist_songs (playlist_id, position)',
  );
  late final Index playEventsStarted = Index(
    'play_events_started',
    'CREATE INDEX play_events_started ON play_events (started_at)',
  );
  late final Index playEventsSong = Index(
    'play_events_song',
    'CREATE INDEX play_events_song ON play_events (song_id)',
  );
  late final Index playEventsPlayKey = Index(
    'play_events_play_key',
    'CREATE UNIQUE INDEX play_events_play_key ON play_events (play_key)',
  );
  late final SongQueries songQueries = SongQueries(this as AppDatabase);
  late final AnalysisQueries analysisQueries = AnalysisQueries(
    this as AppDatabase,
  );
  late final PlaylistQueries playlistQueries = PlaylistQueries(
    this as AppDatabase,
  );
  late final PlayEventQueries playEventQueries = PlayEventQueries(
    this as AppDatabase,
  );
  late final FavouriteQueries favouriteQueries = FavouriteQueries(
    this as AppDatabase,
  );
  late final LabelQueries labelQueries = LabelQueries(this as AppDatabase);
  late final TagFamilyFixQueries tagFamilyFixQueries = TagFamilyFixQueries(
    this as AppDatabase,
  );
  late final SmartPlaylistQueries smartPlaylistQueries = SmartPlaylistQueries(
    this as AppDatabase,
  );
  late final ChordQueries chordQueries = ChordQueries(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    songs,
    musicFolders,
    songAnalysis,
    labelFixes,
    tagFamilyFixes,
    playlists,
    playlistSongs,
    playEvents,
    favourites,
    ratings,
    pinnedLabels,
    smartPlaylists,
    songChordResults,
    songChordPicks,
    songProgressionResults,
    ownProgressions,
    songLyricShifts,
    songNotes,
    songsMediaStoreId,
    songsFileName,
    labelFixesSong,
    tagFamilyFixesSong,
    playlistSongsOrder,
    playEventsStarted,
    playEventsSong,
    playEventsPlayKey,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_analysis', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('label_fixes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('tag_family_fixes', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'playlists',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playlist_songs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('playlist_songs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('play_events', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('favourites', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('ratings', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_chord_results', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_chord_picks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_lyric_shifts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'songs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('song_notes', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$SongsTableCreateCompanionBuilder =
    SongsCompanion Function({
      Value<int> id,
      required int mediaStoreId,
      required String path,
      required String relativePath,
      required String fileName,
      required String title,
      required String artist,
      required String album,
      required String albumArtist,
      required int albumId,
      Value<String?> genre,
      Value<int?> trackNumber,
      Value<int?> year,
      required int durationMs,
      required int sizeBytes,
      required String mimeType,
      required int dateAddedSec,
      required int dateModifiedSec,
      Value<bool> isMissing,
      Value<int?> guessedDurationMs,
    });
typedef $$SongsTableUpdateCompanionBuilder =
    SongsCompanion Function({
      Value<int> id,
      Value<int> mediaStoreId,
      Value<String> path,
      Value<String> relativePath,
      Value<String> fileName,
      Value<String> title,
      Value<String> artist,
      Value<String> album,
      Value<String> albumArtist,
      Value<int> albumId,
      Value<String?> genre,
      Value<int?> trackNumber,
      Value<int?> year,
      Value<int> durationMs,
      Value<int> sizeBytes,
      Value<String> mimeType,
      Value<int> dateAddedSec,
      Value<int> dateModifiedSec,
      Value<bool> isMissing,
      Value<int?> guessedDurationMs,
    });

final class $$SongsTableReferences
    extends BaseReferences<_$AppDatabase, $SongsTable, Song> {
  $$SongsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SongAnalysisTable, List<SongAnalysisRow>>
  _songAnalysisRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.songAnalysis,
    aliasName: 'songs__id__song_analysis__song_id',
  );

  $$SongAnalysisTableProcessedTableManager get songAnalysisRefs {
    final manager = $$SongAnalysisTableTableManager(
      $_db,
      $_db.songAnalysis,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songAnalysisRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LabelFixesTable, List<LabelFix>>
  _labelFixesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.labelFixes,
    aliasName: 'songs__id__label_fixes__song_id',
  );

  $$LabelFixesTableProcessedTableManager get labelFixesRefs {
    final manager = $$LabelFixesTableTableManager(
      $_db,
      $_db.labelFixes,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_labelFixesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$TagFamilyFixesTable, List<TagFamilyFixRow>>
  _tagFamilyFixesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.tagFamilyFixes,
    aliasName: 'songs__id__tag_family_fixes__song_id',
  );

  $$TagFamilyFixesTableProcessedTableManager get tagFamilyFixesRefs {
    final manager = $$TagFamilyFixesTableTableManager(
      $_db,
      $_db.tagFamilyFixes,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_tagFamilyFixesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlaylistSongsTable, List<PlaylistSong>>
  _playlistSongsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playlistSongs,
    aliasName: 'songs__id__playlist_songs__song_id',
  );

  $$PlaylistSongsTableProcessedTableManager get playlistSongsRefs {
    final manager = $$PlaylistSongsTableTableManager(
      $_db,
      $_db.playlistSongs,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistSongsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PlayEventsTable, List<PlayEvent>>
  _playEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playEvents,
    aliasName: 'songs__id__play_events__song_id',
  );

  $$PlayEventsTableProcessedTableManager get playEventsRefs {
    final manager = $$PlayEventsTableTableManager(
      $_db,
      $_db.playEvents,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FavouritesTable, List<Favourite>>
  _favouritesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.favourites,
    aliasName: 'songs__id__favourites__song_id',
  );

  $$FavouritesTableProcessedTableManager get favouritesRefs {
    final manager = $$FavouritesTableTableManager(
      $_db,
      $_db.favourites,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_favouritesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RatingsTable, List<Rating>> _ratingsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.ratings,
    aliasName: 'songs__id__ratings__song_id',
  );

  $$RatingsTableProcessedTableManager get ratingsRefs {
    final manager = $$RatingsTableTableManager(
      $_db,
      $_db.ratings,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_ratingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongChordResultsTable, List<SongChordsRow>>
  _songChordResultsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.songChordResults,
    aliasName: 'songs__id__song_chord_results__song_id',
  );

  $$SongChordResultsTableProcessedTableManager get songChordResultsRefs {
    final manager = $$SongChordResultsTableTableManager(
      $_db,
      $_db.songChordResults,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _songChordResultsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongChordPicksTable, List<SongChordPickRow>>
  _songChordPicksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.songChordPicks,
    aliasName: 'songs__id__song_chord_picks__song_id',
  );

  $$SongChordPicksTableProcessedTableManager get songChordPicksRefs {
    final manager = $$SongChordPicksTableTableManager(
      $_db,
      $_db.songChordPicks,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songChordPicksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongLyricShiftsTable, List<SongLyricShiftRow>>
  _songLyricShiftsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.songLyricShifts,
    aliasName: 'songs__id__song_lyric_shifts__song_id',
  );

  $$SongLyricShiftsTableProcessedTableManager get songLyricShiftsRefs {
    final manager = $$SongLyricShiftsTableTableManager(
      $_db,
      $_db.songLyricShifts,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _songLyricShiftsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SongNotesTable, List<SongNote>>
  _songNotesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.songNotes,
    aliasName: 'songs__id__song_notes__song_id',
  );

  $$SongNotesTableProcessedTableManager get songNotesRefs {
    final manager = $$SongNotesTableTableManager(
      $_db,
      $_db.songNotes,
    ).filter((f) => f.songId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_songNotesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SongsTableFilterComposer extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateAddedSec => $composableBuilder(
    column: $table.dateAddedSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateModifiedSec => $composableBuilder(
    column: $table.dateModifiedSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get guessedDurationMs => $composableBuilder(
    column: $table.guessedDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> songAnalysisRefs(
    Expression<bool> Function($$SongAnalysisTableFilterComposer f) f,
  ) {
    final $$SongAnalysisTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songAnalysis,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongAnalysisTableFilterComposer(
            $db: $db,
            $table: $db.songAnalysis,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> labelFixesRefs(
    Expression<bool> Function($$LabelFixesTableFilterComposer f) f,
  ) {
    final $$LabelFixesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.labelFixes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LabelFixesTableFilterComposer(
            $db: $db,
            $table: $db.labelFixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> tagFamilyFixesRefs(
    Expression<bool> Function($$TagFamilyFixesTableFilterComposer f) f,
  ) {
    final $$TagFamilyFixesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tagFamilyFixes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagFamilyFixesTableFilterComposer(
            $db: $db,
            $table: $db.tagFamilyFixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playlistSongsRefs(
    Expression<bool> Function($$PlaylistSongsTableFilterComposer f) f,
  ) {
    final $$PlaylistSongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSongs,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongsTableFilterComposer(
            $db: $db,
            $table: $db.playlistSongs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> playEventsRefs(
    Expression<bool> Function($$PlayEventsTableFilterComposer f) f,
  ) {
    final $$PlayEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playEvents,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayEventsTableFilterComposer(
            $db: $db,
            $table: $db.playEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> favouritesRefs(
    Expression<bool> Function($$FavouritesTableFilterComposer f) f,
  ) {
    final $$FavouritesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favourites,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FavouritesTableFilterComposer(
            $db: $db,
            $table: $db.favourites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> ratingsRefs(
    Expression<bool> Function($$RatingsTableFilterComposer f) f,
  ) {
    final $$RatingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ratings,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RatingsTableFilterComposer(
            $db: $db,
            $table: $db.ratings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songChordResultsRefs(
    Expression<bool> Function($$SongChordResultsTableFilterComposer f) f,
  ) {
    final $$SongChordResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songChordResults,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongChordResultsTableFilterComposer(
            $db: $db,
            $table: $db.songChordResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songChordPicksRefs(
    Expression<bool> Function($$SongChordPicksTableFilterComposer f) f,
  ) {
    final $$SongChordPicksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songChordPicks,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongChordPicksTableFilterComposer(
            $db: $db,
            $table: $db.songChordPicks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songLyricShiftsRefs(
    Expression<bool> Function($$SongLyricShiftsTableFilterComposer f) f,
  ) {
    final $$SongLyricShiftsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songLyricShifts,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongLyricShiftsTableFilterComposer(
            $db: $db,
            $table: $db.songLyricShifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> songNotesRefs(
    Expression<bool> Function($$SongNotesTableFilterComposer f) f,
  ) {
    final $$SongNotesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songNotes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongNotesTableFilterComposer(
            $db: $db,
            $table: $db.songNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get album => $composableBuilder(
    column: $table.album,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get albumId => $composableBuilder(
    column: $table.albumId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get year => $composableBuilder(
    column: $table.year,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateAddedSec => $composableBuilder(
    column: $table.dateAddedSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateModifiedSec => $composableBuilder(
    column: $table.dateModifiedSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get guessedDurationMs => $composableBuilder(
    column: $table.guessedDurationMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongsTable> {
  $$SongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get mediaStoreId => $composableBuilder(
    column: $table.mediaStoreId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);

  GeneratedColumn<String> get album =>
      $composableBuilder(column: $table.album, builder: (column) => column);

  GeneratedColumn<String> get albumArtist => $composableBuilder(
    column: $table.albumArtist,
    builder: (column) => column,
  );

  GeneratedColumn<int> get albumId =>
      $composableBuilder(column: $table.albumId, builder: (column) => column);

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<int> get trackNumber => $composableBuilder(
    column: $table.trackNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get year =>
      $composableBuilder(column: $table.year, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get dateAddedSec => $composableBuilder(
    column: $table.dateAddedSec,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dateModifiedSec => $composableBuilder(
    column: $table.dateModifiedSec,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMissing =>
      $composableBuilder(column: $table.isMissing, builder: (column) => column);

  GeneratedColumn<int> get guessedDurationMs => $composableBuilder(
    column: $table.guessedDurationMs,
    builder: (column) => column,
  );

  Expression<T> songAnalysisRefs<T extends Object>(
    Expression<T> Function($$SongAnalysisTableAnnotationComposer a) f,
  ) {
    final $$SongAnalysisTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songAnalysis,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongAnalysisTableAnnotationComposer(
            $db: $db,
            $table: $db.songAnalysis,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> labelFixesRefs<T extends Object>(
    Expression<T> Function($$LabelFixesTableAnnotationComposer a) f,
  ) {
    final $$LabelFixesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.labelFixes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LabelFixesTableAnnotationComposer(
            $db: $db,
            $table: $db.labelFixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> tagFamilyFixesRefs<T extends Object>(
    Expression<T> Function($$TagFamilyFixesTableAnnotationComposer a) f,
  ) {
    final $$TagFamilyFixesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.tagFamilyFixes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$TagFamilyFixesTableAnnotationComposer(
            $db: $db,
            $table: $db.tagFamilyFixes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playlistSongsRefs<T extends Object>(
    Expression<T> Function($$PlaylistSongsTableAnnotationComposer a) f,
  ) {
    final $$PlaylistSongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSongs,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistSongs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> playEventsRefs<T extends Object>(
    Expression<T> Function($$PlayEventsTableAnnotationComposer a) f,
  ) {
    final $$PlayEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playEvents,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.playEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> favouritesRefs<T extends Object>(
    Expression<T> Function($$FavouritesTableAnnotationComposer a) f,
  ) {
    final $$FavouritesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.favourites,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FavouritesTableAnnotationComposer(
            $db: $db,
            $table: $db.favourites,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> ratingsRefs<T extends Object>(
    Expression<T> Function($$RatingsTableAnnotationComposer a) f,
  ) {
    final $$RatingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.ratings,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RatingsTableAnnotationComposer(
            $db: $db,
            $table: $db.ratings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songChordResultsRefs<T extends Object>(
    Expression<T> Function($$SongChordResultsTableAnnotationComposer a) f,
  ) {
    final $$SongChordResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songChordResults,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongChordResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.songChordResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songChordPicksRefs<T extends Object>(
    Expression<T> Function($$SongChordPicksTableAnnotationComposer a) f,
  ) {
    final $$SongChordPicksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songChordPicks,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongChordPicksTableAnnotationComposer(
            $db: $db,
            $table: $db.songChordPicks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songLyricShiftsRefs<T extends Object>(
    Expression<T> Function($$SongLyricShiftsTableAnnotationComposer a) f,
  ) {
    final $$SongLyricShiftsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songLyricShifts,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongLyricShiftsTableAnnotationComposer(
            $db: $db,
            $table: $db.songLyricShifts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> songNotesRefs<T extends Object>(
    Expression<T> Function($$SongNotesTableAnnotationComposer a) f,
  ) {
    final $$SongNotesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.songNotes,
      getReferencedColumn: (t) => t.songId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongNotesTableAnnotationComposer(
            $db: $db,
            $table: $db.songNotes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SongsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongsTable,
          Song,
          $$SongsTableFilterComposer,
          $$SongsTableOrderingComposer,
          $$SongsTableAnnotationComposer,
          $$SongsTableCreateCompanionBuilder,
          $$SongsTableUpdateCompanionBuilder,
          (Song, $$SongsTableReferences),
          Song,
          PrefetchHooks Function({
            bool songAnalysisRefs,
            bool labelFixesRefs,
            bool tagFamilyFixesRefs,
            bool playlistSongsRefs,
            bool playEventsRefs,
            bool favouritesRefs,
            bool ratingsRefs,
            bool songChordResultsRefs,
            bool songChordPicksRefs,
            bool songLyricShiftsRefs,
            bool songNotesRefs,
          })
        > {
  $$SongsTableTableManager(_$AppDatabase db, $SongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> mediaStoreId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> artist = const Value.absent(),
                Value<String> album = const Value.absent(),
                Value<String> albumArtist = const Value.absent(),
                Value<int> albumId = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<int?> trackNumber = const Value.absent(),
                Value<int?> year = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<String> mimeType = const Value.absent(),
                Value<int> dateAddedSec = const Value.absent(),
                Value<int> dateModifiedSec = const Value.absent(),
                Value<bool> isMissing = const Value.absent(),
                Value<int?> guessedDurationMs = const Value.absent(),
              }) => SongsCompanion(
                id: id,
                mediaStoreId: mediaStoreId,
                path: path,
                relativePath: relativePath,
                fileName: fileName,
                title: title,
                artist: artist,
                album: album,
                albumArtist: albumArtist,
                albumId: albumId,
                genre: genre,
                trackNumber: trackNumber,
                year: year,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                dateAddedSec: dateAddedSec,
                dateModifiedSec: dateModifiedSec,
                isMissing: isMissing,
                guessedDurationMs: guessedDurationMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int mediaStoreId,
                required String path,
                required String relativePath,
                required String fileName,
                required String title,
                required String artist,
                required String album,
                required String albumArtist,
                required int albumId,
                Value<String?> genre = const Value.absent(),
                Value<int?> trackNumber = const Value.absent(),
                Value<int?> year = const Value.absent(),
                required int durationMs,
                required int sizeBytes,
                required String mimeType,
                required int dateAddedSec,
                required int dateModifiedSec,
                Value<bool> isMissing = const Value.absent(),
                Value<int?> guessedDurationMs = const Value.absent(),
              }) => SongsCompanion.insert(
                id: id,
                mediaStoreId: mediaStoreId,
                path: path,
                relativePath: relativePath,
                fileName: fileName,
                title: title,
                artist: artist,
                album: album,
                albumArtist: albumArtist,
                albumId: albumId,
                genre: genre,
                trackNumber: trackNumber,
                year: year,
                durationMs: durationMs,
                sizeBytes: sizeBytes,
                mimeType: mimeType,
                dateAddedSec: dateAddedSec,
                dateModifiedSec: dateModifiedSec,
                isMissing: isMissing,
                guessedDurationMs: guessedDurationMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongsTable, Song>(table),
                  $$SongsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                songAnalysisRefs = false,
                labelFixesRefs = false,
                tagFamilyFixesRefs = false,
                playlistSongsRefs = false,
                playEventsRefs = false,
                favouritesRefs = false,
                ratingsRefs = false,
                songChordResultsRefs = false,
                songChordPicksRefs = false,
                songLyricShiftsRefs = false,
                songNotesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (songAnalysisRefs) db.songAnalysis,
                    if (labelFixesRefs) db.labelFixes,
                    if (tagFamilyFixesRefs) db.tagFamilyFixes,
                    if (playlistSongsRefs) db.playlistSongs,
                    if (playEventsRefs) db.playEvents,
                    if (favouritesRefs) db.favourites,
                    if (ratingsRefs) db.ratings,
                    if (songChordResultsRefs) db.songChordResults,
                    if (songChordPicksRefs) db.songChordPicks,
                    if (songLyricShiftsRefs) db.songLyricShifts,
                    if (songNotesRefs) db.songNotes,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (songAnalysisRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          SongAnalysisRow,
                          $SongAnalysisTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._songAnalysisRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songAnalysisRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (labelFixesRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          LabelFix,
                          $LabelFixesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._labelFixesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).labelFixesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (tagFamilyFixesRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          TagFamilyFixRow,
                          $TagFamilyFixesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._tagFamilyFixesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).tagFamilyFixesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (playlistSongsRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          PlaylistSong,
                          $PlaylistSongsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._playlistSongsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).playlistSongsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (playEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          PlayEvent,
                          $PlayEventsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._playEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).playEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (favouritesRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          Favourite,
                          $FavouritesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._favouritesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).favouritesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (ratingsRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          Rating,
                          $RatingsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._ratingsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(db, table, p0).ratingsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (songChordResultsRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          SongChordsRow,
                          $SongChordResultsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._songChordResultsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songChordResultsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (songChordPicksRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          SongChordPickRow,
                          $SongChordPicksTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._songChordPicksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songChordPicksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (songLyricShiftsRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          SongLyricShiftRow,
                          $SongLyricShiftsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._songLyricShiftsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songLyricShiftsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                      if (songNotesRefs)
                        await $_getPrefetchedDataByColumns<
                          Song,
                          $SongsTable,
                          SongNote,
                          $SongNotesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SongsTableReferences
                              ._songNotesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SongsTableReferences(
                                db,
                                table,
                                p0,
                              ).songNotesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'song_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SongsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongsTable,
      Song,
      $$SongsTableFilterComposer,
      $$SongsTableOrderingComposer,
      $$SongsTableAnnotationComposer,
      $$SongsTableCreateCompanionBuilder,
      $$SongsTableUpdateCompanionBuilder,
      (Song, $$SongsTableReferences),
      Song,
      PrefetchHooks Function({
        bool songAnalysisRefs,
        bool labelFixesRefs,
        bool tagFamilyFixesRefs,
        bool playlistSongsRefs,
        bool playEventsRefs,
        bool favouritesRefs,
        bool ratingsRefs,
        bool songChordResultsRefs,
        bool songChordPicksRefs,
        bool songLyricShiftsRefs,
        bool songNotesRefs,
      })
    >;
typedef $$MusicFoldersTableCreateCompanionBuilder =
    MusicFoldersCompanion Function({
      Value<int> id,
      required String path,
      required String relativePath,
      required DateTime addedAt,
    });
typedef $$MusicFoldersTableUpdateCompanionBuilder =
    MusicFoldersCompanion Function({
      Value<int> id,
      Value<String> path,
      Value<String> relativePath,
      Value<DateTime> addedAt,
    });

class $$MusicFoldersTableFilterComposer
    extends Composer<_$AppDatabase, $MusicFoldersTable> {
  $$MusicFoldersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MusicFoldersTableOrderingComposer
    extends Composer<_$AppDatabase, $MusicFoldersTable> {
  $$MusicFoldersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MusicFoldersTableAnnotationComposer
    extends Composer<_$AppDatabase, $MusicFoldersTable> {
  $$MusicFoldersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);
}

class $$MusicFoldersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MusicFoldersTable,
          MusicFolder,
          $$MusicFoldersTableFilterComposer,
          $$MusicFoldersTableOrderingComposer,
          $$MusicFoldersTableAnnotationComposer,
          $$MusicFoldersTableCreateCompanionBuilder,
          $$MusicFoldersTableUpdateCompanionBuilder,
          (
            MusicFolder,
            BaseReferences<_$AppDatabase, $MusicFoldersTable, MusicFolder>,
          ),
          MusicFolder,
          PrefetchHooks Function()
        > {
  $$MusicFoldersTableTableManager(_$AppDatabase db, $MusicFoldersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MusicFoldersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MusicFoldersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MusicFoldersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => MusicFoldersCompanion(
                id: id,
                path: path,
                relativePath: relativePath,
                addedAt: addedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String path,
                required String relativePath,
                required DateTime addedAt,
              }) => MusicFoldersCompanion.insert(
                id: id,
                path: path,
                relativePath: relativePath,
                addedAt: addedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MusicFoldersTable, MusicFolder>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $MusicFoldersTable,
                    MusicFolder
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MusicFoldersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MusicFoldersTable,
      MusicFolder,
      $$MusicFoldersTableFilterComposer,
      $$MusicFoldersTableOrderingComposer,
      $$MusicFoldersTableAnnotationComposer,
      $$MusicFoldersTableCreateCompanionBuilder,
      $$MusicFoldersTableUpdateCompanionBuilder,
      (
        MusicFolder,
        BaseReferences<_$AppDatabase, $MusicFoldersTable, MusicFolder>,
      ),
      MusicFolder,
      PrefetchHooks Function()
    >;
typedef $$SongAnalysisTableCreateCompanionBuilder =
    SongAnalysisCompanion Function({
      Value<int> songId,
      required AnalysisSource source,
      Value<String?> style1,
      Value<double?> style1Score,
      Value<String?> style2,
      Value<double?> style2Score,
      Value<String?> style3,
      Value<double?> style3Score,
      required bool hasVocals,
      required double voiceProbability,
      Value<String?> languageCode,
      Value<double?> languageProbability,
      Value<double?> bpm,
      Value<double?> bpmConfidence,
      Value<String?> musicalKey,
      Value<double?> keyStrength,
      Value<int> languageVersion,
      Value<int> tempoKeyVersion,
      Value<double?> loudnessLufs,
      Value<int> loudnessVersion,
      required double danceability,
      required double moodHappy,
      required double moodSad,
      required double moodRelaxed,
      required double moodAggressive,
      Value<double?> soundParty,
      Value<double?> soundAcoustic,
      Value<double?> soundElectronic,
      Value<String?> instrumentScoresJson,
      required Uint8List embedding,
      required DateTime analysedAt,
    });
typedef $$SongAnalysisTableUpdateCompanionBuilder =
    SongAnalysisCompanion Function({
      Value<int> songId,
      Value<AnalysisSource> source,
      Value<String?> style1,
      Value<double?> style1Score,
      Value<String?> style2,
      Value<double?> style2Score,
      Value<String?> style3,
      Value<double?> style3Score,
      Value<bool> hasVocals,
      Value<double> voiceProbability,
      Value<String?> languageCode,
      Value<double?> languageProbability,
      Value<double?> bpm,
      Value<double?> bpmConfidence,
      Value<String?> musicalKey,
      Value<double?> keyStrength,
      Value<int> languageVersion,
      Value<int> tempoKeyVersion,
      Value<double?> loudnessLufs,
      Value<int> loudnessVersion,
      Value<double> danceability,
      Value<double> moodHappy,
      Value<double> moodSad,
      Value<double> moodRelaxed,
      Value<double> moodAggressive,
      Value<double?> soundParty,
      Value<double?> soundAcoustic,
      Value<double?> soundElectronic,
      Value<String?> instrumentScoresJson,
      Value<Uint8List> embedding,
      Value<DateTime> analysedAt,
    });

final class $$SongAnalysisTableReferences
    extends BaseReferences<_$AppDatabase, $SongAnalysisTable, SongAnalysisRow> {
  $$SongAnalysisTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('song_analysis__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongAnalysisTableFilterComposer
    extends Composer<_$AppDatabase, $SongAnalysisTable> {
  $$SongAnalysisTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<AnalysisSource, AnalysisSource, String>
  get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get style1 => $composableBuilder(
    column: $table.style1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get style1Score => $composableBuilder(
    column: $table.style1Score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get style2 => $composableBuilder(
    column: $table.style2,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get style2Score => $composableBuilder(
    column: $table.style2Score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get style3 => $composableBuilder(
    column: $table.style3,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get style3Score => $composableBuilder(
    column: $table.style3Score,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasVocals => $composableBuilder(
    column: $table.hasVocals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get voiceProbability => $composableBuilder(
    column: $table.voiceProbability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get languageProbability => $composableBuilder(
    column: $table.languageProbability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bpmConfidence => $composableBuilder(
    column: $table.bpmConfidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get musicalKey => $composableBuilder(
    column: $table.musicalKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get keyStrength => $composableBuilder(
    column: $table.keyStrength,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get languageVersion => $composableBuilder(
    column: $table.languageVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tempoKeyVersion => $composableBuilder(
    column: $table.tempoKeyVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get loudnessLufs => $composableBuilder(
    column: $table.loudnessLufs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get loudnessVersion => $composableBuilder(
    column: $table.loudnessVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get danceability => $composableBuilder(
    column: $table.danceability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodHappy => $composableBuilder(
    column: $table.moodHappy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodSad => $composableBuilder(
    column: $table.moodSad,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodRelaxed => $composableBuilder(
    column: $table.moodRelaxed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get moodAggressive => $composableBuilder(
    column: $table.moodAggressive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get soundParty => $composableBuilder(
    column: $table.soundParty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get soundAcoustic => $composableBuilder(
    column: $table.soundAcoustic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get soundElectronic => $composableBuilder(
    column: $table.soundElectronic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instrumentScoresJson => $composableBuilder(
    column: $table.instrumentScoresJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongAnalysisTableOrderingComposer
    extends Composer<_$AppDatabase, $SongAnalysisTable> {
  $$SongAnalysisTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get style1 => $composableBuilder(
    column: $table.style1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get style1Score => $composableBuilder(
    column: $table.style1Score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get style2 => $composableBuilder(
    column: $table.style2,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get style2Score => $composableBuilder(
    column: $table.style2Score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get style3 => $composableBuilder(
    column: $table.style3,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get style3Score => $composableBuilder(
    column: $table.style3Score,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasVocals => $composableBuilder(
    column: $table.hasVocals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get voiceProbability => $composableBuilder(
    column: $table.voiceProbability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get languageProbability => $composableBuilder(
    column: $table.languageProbability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bpmConfidence => $composableBuilder(
    column: $table.bpmConfidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get musicalKey => $composableBuilder(
    column: $table.musicalKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get keyStrength => $composableBuilder(
    column: $table.keyStrength,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get languageVersion => $composableBuilder(
    column: $table.languageVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tempoKeyVersion => $composableBuilder(
    column: $table.tempoKeyVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get loudnessLufs => $composableBuilder(
    column: $table.loudnessLufs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get loudnessVersion => $composableBuilder(
    column: $table.loudnessVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get danceability => $composableBuilder(
    column: $table.danceability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodHappy => $composableBuilder(
    column: $table.moodHappy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodSad => $composableBuilder(
    column: $table.moodSad,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodRelaxed => $composableBuilder(
    column: $table.moodRelaxed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get moodAggressive => $composableBuilder(
    column: $table.moodAggressive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get soundParty => $composableBuilder(
    column: $table.soundParty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get soundAcoustic => $composableBuilder(
    column: $table.soundAcoustic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get soundElectronic => $composableBuilder(
    column: $table.soundElectronic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instrumentScoresJson => $composableBuilder(
    column: $table.instrumentScoresJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get embedding => $composableBuilder(
    column: $table.embedding,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongAnalysisTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongAnalysisTable> {
  $$SongAnalysisTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<AnalysisSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get style1 =>
      $composableBuilder(column: $table.style1, builder: (column) => column);

  GeneratedColumn<double> get style1Score => $composableBuilder(
    column: $table.style1Score,
    builder: (column) => column,
  );

  GeneratedColumn<String> get style2 =>
      $composableBuilder(column: $table.style2, builder: (column) => column);

  GeneratedColumn<double> get style2Score => $composableBuilder(
    column: $table.style2Score,
    builder: (column) => column,
  );

  GeneratedColumn<String> get style3 =>
      $composableBuilder(column: $table.style3, builder: (column) => column);

  GeneratedColumn<double> get style3Score => $composableBuilder(
    column: $table.style3Score,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasVocals =>
      $composableBuilder(column: $table.hasVocals, builder: (column) => column);

  GeneratedColumn<double> get voiceProbability => $composableBuilder(
    column: $table.voiceProbability,
    builder: (column) => column,
  );

  GeneratedColumn<String> get languageCode => $composableBuilder(
    column: $table.languageCode,
    builder: (column) => column,
  );

  GeneratedColumn<double> get languageProbability => $composableBuilder(
    column: $table.languageProbability,
    builder: (column) => column,
  );

  GeneratedColumn<double> get bpm =>
      $composableBuilder(column: $table.bpm, builder: (column) => column);

  GeneratedColumn<double> get bpmConfidence => $composableBuilder(
    column: $table.bpmConfidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get musicalKey => $composableBuilder(
    column: $table.musicalKey,
    builder: (column) => column,
  );

  GeneratedColumn<double> get keyStrength => $composableBuilder(
    column: $table.keyStrength,
    builder: (column) => column,
  );

  GeneratedColumn<int> get languageVersion => $composableBuilder(
    column: $table.languageVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tempoKeyVersion => $composableBuilder(
    column: $table.tempoKeyVersion,
    builder: (column) => column,
  );

  GeneratedColumn<double> get loudnessLufs => $composableBuilder(
    column: $table.loudnessLufs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get loudnessVersion => $composableBuilder(
    column: $table.loudnessVersion,
    builder: (column) => column,
  );

  GeneratedColumn<double> get danceability => $composableBuilder(
    column: $table.danceability,
    builder: (column) => column,
  );

  GeneratedColumn<double> get moodHappy =>
      $composableBuilder(column: $table.moodHappy, builder: (column) => column);

  GeneratedColumn<double> get moodSad =>
      $composableBuilder(column: $table.moodSad, builder: (column) => column);

  GeneratedColumn<double> get moodRelaxed => $composableBuilder(
    column: $table.moodRelaxed,
    builder: (column) => column,
  );

  GeneratedColumn<double> get moodAggressive => $composableBuilder(
    column: $table.moodAggressive,
    builder: (column) => column,
  );

  GeneratedColumn<double> get soundParty => $composableBuilder(
    column: $table.soundParty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get soundAcoustic => $composableBuilder(
    column: $table.soundAcoustic,
    builder: (column) => column,
  );

  GeneratedColumn<double> get soundElectronic => $composableBuilder(
    column: $table.soundElectronic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get instrumentScoresJson => $composableBuilder(
    column: $table.instrumentScoresJson,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get embedding =>
      $composableBuilder(column: $table.embedding, builder: (column) => column);

  GeneratedColumn<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => column,
  );

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongAnalysisTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongAnalysisTable,
          SongAnalysisRow,
          $$SongAnalysisTableFilterComposer,
          $$SongAnalysisTableOrderingComposer,
          $$SongAnalysisTableAnnotationComposer,
          $$SongAnalysisTableCreateCompanionBuilder,
          $$SongAnalysisTableUpdateCompanionBuilder,
          (SongAnalysisRow, $$SongAnalysisTableReferences),
          SongAnalysisRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongAnalysisTableTableManager(_$AppDatabase db, $SongAnalysisTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongAnalysisTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongAnalysisTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongAnalysisTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<AnalysisSource> source = const Value.absent(),
                Value<String?> style1 = const Value.absent(),
                Value<double?> style1Score = const Value.absent(),
                Value<String?> style2 = const Value.absent(),
                Value<double?> style2Score = const Value.absent(),
                Value<String?> style3 = const Value.absent(),
                Value<double?> style3Score = const Value.absent(),
                Value<bool> hasVocals = const Value.absent(),
                Value<double> voiceProbability = const Value.absent(),
                Value<String?> languageCode = const Value.absent(),
                Value<double?> languageProbability = const Value.absent(),
                Value<double?> bpm = const Value.absent(),
                Value<double?> bpmConfidence = const Value.absent(),
                Value<String?> musicalKey = const Value.absent(),
                Value<double?> keyStrength = const Value.absent(),
                Value<int> languageVersion = const Value.absent(),
                Value<int> tempoKeyVersion = const Value.absent(),
                Value<double?> loudnessLufs = const Value.absent(),
                Value<int> loudnessVersion = const Value.absent(),
                Value<double> danceability = const Value.absent(),
                Value<double> moodHappy = const Value.absent(),
                Value<double> moodSad = const Value.absent(),
                Value<double> moodRelaxed = const Value.absent(),
                Value<double> moodAggressive = const Value.absent(),
                Value<double?> soundParty = const Value.absent(),
                Value<double?> soundAcoustic = const Value.absent(),
                Value<double?> soundElectronic = const Value.absent(),
                Value<String?> instrumentScoresJson = const Value.absent(),
                Value<Uint8List> embedding = const Value.absent(),
                Value<DateTime> analysedAt = const Value.absent(),
              }) => SongAnalysisCompanion(
                songId: songId,
                source: source,
                style1: style1,
                style1Score: style1Score,
                style2: style2,
                style2Score: style2Score,
                style3: style3,
                style3Score: style3Score,
                hasVocals: hasVocals,
                voiceProbability: voiceProbability,
                languageCode: languageCode,
                languageProbability: languageProbability,
                bpm: bpm,
                bpmConfidence: bpmConfidence,
                musicalKey: musicalKey,
                keyStrength: keyStrength,
                languageVersion: languageVersion,
                tempoKeyVersion: tempoKeyVersion,
                loudnessLufs: loudnessLufs,
                loudnessVersion: loudnessVersion,
                danceability: danceability,
                moodHappy: moodHappy,
                moodSad: moodSad,
                moodRelaxed: moodRelaxed,
                moodAggressive: moodAggressive,
                soundParty: soundParty,
                soundAcoustic: soundAcoustic,
                soundElectronic: soundElectronic,
                instrumentScoresJson: instrumentScoresJson,
                embedding: embedding,
                analysedAt: analysedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                required AnalysisSource source,
                Value<String?> style1 = const Value.absent(),
                Value<double?> style1Score = const Value.absent(),
                Value<String?> style2 = const Value.absent(),
                Value<double?> style2Score = const Value.absent(),
                Value<String?> style3 = const Value.absent(),
                Value<double?> style3Score = const Value.absent(),
                required bool hasVocals,
                required double voiceProbability,
                Value<String?> languageCode = const Value.absent(),
                Value<double?> languageProbability = const Value.absent(),
                Value<double?> bpm = const Value.absent(),
                Value<double?> bpmConfidence = const Value.absent(),
                Value<String?> musicalKey = const Value.absent(),
                Value<double?> keyStrength = const Value.absent(),
                Value<int> languageVersion = const Value.absent(),
                Value<int> tempoKeyVersion = const Value.absent(),
                Value<double?> loudnessLufs = const Value.absent(),
                Value<int> loudnessVersion = const Value.absent(),
                required double danceability,
                required double moodHappy,
                required double moodSad,
                required double moodRelaxed,
                required double moodAggressive,
                Value<double?> soundParty = const Value.absent(),
                Value<double?> soundAcoustic = const Value.absent(),
                Value<double?> soundElectronic = const Value.absent(),
                Value<String?> instrumentScoresJson = const Value.absent(),
                required Uint8List embedding,
                required DateTime analysedAt,
              }) => SongAnalysisCompanion.insert(
                songId: songId,
                source: source,
                style1: style1,
                style1Score: style1Score,
                style2: style2,
                style2Score: style2Score,
                style3: style3,
                style3Score: style3Score,
                hasVocals: hasVocals,
                voiceProbability: voiceProbability,
                languageCode: languageCode,
                languageProbability: languageProbability,
                bpm: bpm,
                bpmConfidence: bpmConfidence,
                musicalKey: musicalKey,
                keyStrength: keyStrength,
                languageVersion: languageVersion,
                tempoKeyVersion: tempoKeyVersion,
                loudnessLufs: loudnessLufs,
                loudnessVersion: loudnessVersion,
                danceability: danceability,
                moodHappy: moodHappy,
                moodSad: moodSad,
                moodRelaxed: moodRelaxed,
                moodAggressive: moodAggressive,
                soundParty: soundParty,
                soundAcoustic: soundAcoustic,
                soundElectronic: soundElectronic,
                instrumentScoresJson: instrumentScoresJson,
                embedding: embedding,
                analysedAt: analysedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongAnalysisTable, SongAnalysisRow>(table),
                  $$SongAnalysisTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$SongAnalysisTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$SongAnalysisTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongAnalysisTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongAnalysisTable,
      SongAnalysisRow,
      $$SongAnalysisTableFilterComposer,
      $$SongAnalysisTableOrderingComposer,
      $$SongAnalysisTableAnnotationComposer,
      $$SongAnalysisTableCreateCompanionBuilder,
      $$SongAnalysisTableUpdateCompanionBuilder,
      (SongAnalysisRow, $$SongAnalysisTableReferences),
      SongAnalysisRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$LabelFixesTableCreateCompanionBuilder =
    LabelFixesCompanion Function({
      Value<int> id,
      Value<int?> songId,
      required LabelField field,
      required LabelFixAction action,
      Value<String?> value,
      required DateTime createdAt,
    });
typedef $$LabelFixesTableUpdateCompanionBuilder =
    LabelFixesCompanion Function({
      Value<int> id,
      Value<int?> songId,
      Value<LabelField> field,
      Value<LabelFixAction> action,
      Value<String?> value,
      Value<DateTime> createdAt,
    });

final class $$LabelFixesTableReferences
    extends BaseReferences<_$AppDatabase, $LabelFixesTable, LabelFix> {
  $$LabelFixesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('label_fixes__song_id__songs__id');

  $$SongsTableProcessedTableManager? get songId {
    final $_column = $_itemColumn<int>('song_id');
    if ($_column == null) return null;
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LabelFixesTableFilterComposer
    extends Composer<_$AppDatabase, $LabelFixesTable> {
  $$LabelFixesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LabelField, LabelField, String> get field =>
      $composableBuilder(
        column: $table.field,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<LabelFixAction, LabelFixAction, String>
  get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabelFixesTableOrderingComposer
    extends Composer<_$AppDatabase, $LabelFixesTable> {
  $$LabelFixesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get field => $composableBuilder(
    column: $table.field,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabelFixesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LabelFixesTable> {
  $$LabelFixesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LabelField, String> get field =>
      $composableBuilder(column: $table.field, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LabelFixAction, String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LabelFixesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LabelFixesTable,
          LabelFix,
          $$LabelFixesTableFilterComposer,
          $$LabelFixesTableOrderingComposer,
          $$LabelFixesTableAnnotationComposer,
          $$LabelFixesTableCreateCompanionBuilder,
          $$LabelFixesTableUpdateCompanionBuilder,
          (LabelFix, $$LabelFixesTableReferences),
          LabelFix,
          PrefetchHooks Function({bool songId})
        > {
  $$LabelFixesTableTableManager(_$AppDatabase db, $LabelFixesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LabelFixesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LabelFixesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LabelFixesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> songId = const Value.absent(),
                Value<LabelField> field = const Value.absent(),
                Value<LabelFixAction> action = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LabelFixesCompanion(
                id: id,
                songId: songId,
                field: field,
                action: action,
                value: value,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> songId = const Value.absent(),
                required LabelField field,
                required LabelFixAction action,
                Value<String?> value = const Value.absent(),
                required DateTime createdAt,
              }) => LabelFixesCompanion.insert(
                id: id,
                songId: songId,
                field: field,
                action: action,
                value: value,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LabelFixesTable, LabelFix>(table),
                  $$LabelFixesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$LabelFixesTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$LabelFixesTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LabelFixesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LabelFixesTable,
      LabelFix,
      $$LabelFixesTableFilterComposer,
      $$LabelFixesTableOrderingComposer,
      $$LabelFixesTableAnnotationComposer,
      $$LabelFixesTableCreateCompanionBuilder,
      $$LabelFixesTableUpdateCompanionBuilder,
      (LabelFix, $$LabelFixesTableReferences),
      LabelFix,
      PrefetchHooks Function({bool songId})
    >;
typedef $$TagFamilyFixesTableCreateCompanionBuilder =
    TagFamilyFixesCompanion Function({
      Value<int> id,
      Value<int?> songId,
      required TagFamily family,
      required LabelFixAction action,
      Value<String?> value,
      required DateTime createdAt,
    });
typedef $$TagFamilyFixesTableUpdateCompanionBuilder =
    TagFamilyFixesCompanion Function({
      Value<int> id,
      Value<int?> songId,
      Value<TagFamily> family,
      Value<LabelFixAction> action,
      Value<String?> value,
      Value<DateTime> createdAt,
    });

final class $$TagFamilyFixesTableReferences
    extends
        BaseReferences<_$AppDatabase, $TagFamilyFixesTable, TagFamilyFixRow> {
  $$TagFamilyFixesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('tag_family_fixes__song_id__songs__id');

  $$SongsTableProcessedTableManager? get songId {
    final $_column = $_itemColumn<int>('song_id');
    if ($_column == null) return null;
    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$TagFamilyFixesTableFilterComposer
    extends Composer<_$AppDatabase, $TagFamilyFixesTable> {
  $$TagFamilyFixesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TagFamily, TagFamily, String> get family =>
      $composableBuilder(
        column: $table.family,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<LabelFixAction, LabelFixAction, String>
  get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagFamilyFixesTableOrderingComposer
    extends Composer<_$AppDatabase, $TagFamilyFixesTable> {
  $$TagFamilyFixesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get family => $composableBuilder(
    column: $table.family,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagFamilyFixesTableAnnotationComposer
    extends Composer<_$AppDatabase, $TagFamilyFixesTable> {
  $$TagFamilyFixesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TagFamily, String> get family =>
      $composableBuilder(column: $table.family, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LabelFixAction, String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$TagFamilyFixesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TagFamilyFixesTable,
          TagFamilyFixRow,
          $$TagFamilyFixesTableFilterComposer,
          $$TagFamilyFixesTableOrderingComposer,
          $$TagFamilyFixesTableAnnotationComposer,
          $$TagFamilyFixesTableCreateCompanionBuilder,
          $$TagFamilyFixesTableUpdateCompanionBuilder,
          (TagFamilyFixRow, $$TagFamilyFixesTableReferences),
          TagFamilyFixRow,
          PrefetchHooks Function({bool songId})
        > {
  $$TagFamilyFixesTableTableManager(
    _$AppDatabase db,
    $TagFamilyFixesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TagFamilyFixesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TagFamilyFixesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TagFamilyFixesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> songId = const Value.absent(),
                Value<TagFamily> family = const Value.absent(),
                Value<LabelFixAction> action = const Value.absent(),
                Value<String?> value = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => TagFamilyFixesCompanion(
                id: id,
                songId: songId,
                family: family,
                action: action,
                value: value,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> songId = const Value.absent(),
                required TagFamily family,
                required LabelFixAction action,
                Value<String?> value = const Value.absent(),
                required DateTime createdAt,
              }) => TagFamilyFixesCompanion.insert(
                id: id,
                songId: songId,
                family: family,
                action: action,
                value: value,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TagFamilyFixesTable, TagFamilyFixRow>(table),
                  $$TagFamilyFixesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$TagFamilyFixesTableReferences
                                    ._songIdTable(db),
                                referencedColumn:
                                    $$TagFamilyFixesTableReferences
                                        ._songIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$TagFamilyFixesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TagFamilyFixesTable,
      TagFamilyFixRow,
      $$TagFamilyFixesTableFilterComposer,
      $$TagFamilyFixesTableOrderingComposer,
      $$TagFamilyFixesTableAnnotationComposer,
      $$TagFamilyFixesTableCreateCompanionBuilder,
      $$TagFamilyFixesTableUpdateCompanionBuilder,
      (TagFamilyFixRow, $$TagFamilyFixesTableReferences),
      TagFamilyFixRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$PlaylistsTableCreateCompanionBuilder =
    PlaylistsCompanion Function({
      Value<int> id,
      required String name,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String?> sortKey,
      Value<bool?> isSortDescending,
    });
typedef $$PlaylistsTableUpdateCompanionBuilder =
    PlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> sortKey,
      Value<bool?> isSortDescending,
    });

final class $$PlaylistsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistsTable, Playlist> {
  $$PlaylistsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlaylistSongsTable, List<PlaylistSong>>
  _playlistSongsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.playlistSongs,
    aliasName: 'playlists__id__playlist_songs__playlist_id',
  );

  $$PlaylistSongsTableProcessedTableManager get playlistSongsRefs {
    final manager = $$PlaylistSongsTableTableManager(
      $_db,
      $_db.playlistSongs,
    ).filter((f) => f.playlistId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playlistSongsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> playlistSongsRefs(
    Expression<bool> Function($$PlaylistSongsTableFilterComposer f) f,
  ) {
    final $$PlaylistSongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSongs,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongsTableFilterComposer(
            $db: $db,
            $table: $db.playlistSongs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistsTable> {
  $$PlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get sortKey =>
      $composableBuilder(column: $table.sortKey, builder: (column) => column);

  GeneratedColumn<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => column,
  );

  Expression<T> playlistSongsRefs<T extends Object>(
    Expression<T> Function($$PlaylistSongsTableAnnotationComposer a) f,
  ) {
    final $$PlaylistSongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playlistSongs,
      getReferencedColumn: (t) => t.playlistId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistSongsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlistSongs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistsTable,
          Playlist,
          $$PlaylistsTableFilterComposer,
          $$PlaylistsTableOrderingComposer,
          $$PlaylistsTableAnnotationComposer,
          $$PlaylistsTableCreateCompanionBuilder,
          $$PlaylistsTableUpdateCompanionBuilder,
          (Playlist, $$PlaylistsTableReferences),
          Playlist,
          PrefetchHooks Function({bool playlistSongsRefs})
        > {
  $$PlaylistsTableTableManager(_$AppDatabase db, $PlaylistsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> sortKey = const Value.absent(),
                Value<bool?> isSortDescending = const Value.absent(),
              }) => PlaylistsCompanion(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sortKey: sortKey,
                isSortDescending: isSortDescending,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String?> sortKey = const Value.absent(),
                Value<bool?> isSortDescending = const Value.absent(),
              }) => PlaylistsCompanion.insert(
                id: id,
                name: name,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sortKey: sortKey,
                isSortDescending: isSortDescending,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaylistsTable, Playlist>(table),
                  $$PlaylistsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistSongsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (playlistSongsRefs) db.playlistSongs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playlistSongsRefs)
                    await $_getPrefetchedDataByColumns<
                      Playlist,
                      $PlaylistsTable,
                      PlaylistSong,
                      $PlaylistSongsTable
                    >(
                      currentTable: table,
                      referencedTable: $$PlaylistsTableReferences
                          ._playlistSongsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PlaylistsTableReferences(
                            db,
                            table,
                            p0,
                          ).playlistSongsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'playlist_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistsTable,
      Playlist,
      $$PlaylistsTableFilterComposer,
      $$PlaylistsTableOrderingComposer,
      $$PlaylistsTableAnnotationComposer,
      $$PlaylistsTableCreateCompanionBuilder,
      $$PlaylistsTableUpdateCompanionBuilder,
      (Playlist, $$PlaylistsTableReferences),
      Playlist,
      PrefetchHooks Function({bool playlistSongsRefs})
    >;
typedef $$PlaylistSongsTableCreateCompanionBuilder =
    PlaylistSongsCompanion Function({
      Value<int> id,
      required int playlistId,
      required int songId,
      required int position,
    });
typedef $$PlaylistSongsTableUpdateCompanionBuilder =
    PlaylistSongsCompanion Function({
      Value<int> id,
      Value<int> playlistId,
      Value<int> songId,
      Value<int> position,
    });

final class $$PlaylistSongsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaylistSongsTable, PlaylistSong> {
  $$PlaylistSongsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $PlaylistsTable _playlistIdTable(_$AppDatabase db) =>
      db.playlists.createAlias('playlist_songs__playlist_id__playlists__id');

  $$PlaylistsTableProcessedTableManager get playlistId {
    final $_column = $_itemColumn<int>('playlist_id')!;

    final manager = $$PlaylistsTableTableManager(
      $_db,
      $_db.playlists,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playlistIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('playlist_songs__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlaylistSongsTableFilterComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  $$PlaylistsTableFilterComposer get playlistId {
    final $$PlaylistsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableFilterComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  $$PlaylistsTableOrderingComposer get playlistId {
    final $$PlaylistsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableOrderingComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlaylistSongsTable> {
  $$PlaylistSongsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  $$PlaylistsTableAnnotationComposer get playlistId {
    final $$PlaylistsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playlistId,
      referencedTable: $db.playlists,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlaylistsTableAnnotationComposer(
            $db: $db,
            $table: $db.playlists,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlaylistSongsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaylistSongsTable,
          PlaylistSong,
          $$PlaylistSongsTableFilterComposer,
          $$PlaylistSongsTableOrderingComposer,
          $$PlaylistSongsTableAnnotationComposer,
          $$PlaylistSongsTableCreateCompanionBuilder,
          $$PlaylistSongsTableUpdateCompanionBuilder,
          (PlaylistSong, $$PlaylistSongsTableReferences),
          PlaylistSong,
          PrefetchHooks Function({bool playlistId, bool songId})
        > {
  $$PlaylistSongsTableTableManager(_$AppDatabase db, $PlaylistSongsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlaylistSongsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlaylistSongsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaylistSongsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> playlistId = const Value.absent(),
                Value<int> songId = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => PlaylistSongsCompanion(
                id: id,
                playlistId: playlistId,
                songId: songId,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int playlistId,
                required int songId,
                required int position,
              }) => PlaylistSongsCompanion.insert(
                id: id,
                playlistId: playlistId,
                songId: songId,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaylistSongsTable, PlaylistSong>(table),
                  $$PlaylistSongsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playlistId = false, songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (playlistId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playlistId,
                                referencedTable: $$PlaylistSongsTableReferences
                                    ._playlistIdTable(db),
                                referencedColumn: $$PlaylistSongsTableReferences
                                    ._playlistIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$PlaylistSongsTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$PlaylistSongsTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlaylistSongsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaylistSongsTable,
      PlaylistSong,
      $$PlaylistSongsTableFilterComposer,
      $$PlaylistSongsTableOrderingComposer,
      $$PlaylistSongsTableAnnotationComposer,
      $$PlaylistSongsTableCreateCompanionBuilder,
      $$PlaylistSongsTableUpdateCompanionBuilder,
      (PlaylistSong, $$PlaylistSongsTableReferences),
      PlaylistSong,
      PrefetchHooks Function({bool playlistId, bool songId})
    >;
typedef $$PlayEventsTableCreateCompanionBuilder =
    PlayEventsCompanion Function({
      Value<int> id,
      required int songId,
      required DateTime startedAt,
      required int playedMs,
      required PlayOutcome outcome,
      Value<String?> playKey,
    });
typedef $$PlayEventsTableUpdateCompanionBuilder =
    PlayEventsCompanion Function({
      Value<int> id,
      Value<int> songId,
      Value<DateTime> startedAt,
      Value<int> playedMs,
      Value<PlayOutcome> outcome,
      Value<String?> playKey,
    });

final class $$PlayEventsTableReferences
    extends BaseReferences<_$AppDatabase, $PlayEventsTable, PlayEvent> {
  $$PlayEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('play_events__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PlayEventsTableFilterComposer
    extends Composer<_$AppDatabase, $PlayEventsTable> {
  $$PlayEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playedMs => $composableBuilder(
    column: $table.playedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PlayOutcome, PlayOutcome, String>
  get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get playKey => $composableBuilder(
    column: $table.playKey,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $PlayEventsTable> {
  $$PlayEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playedMs => $composableBuilder(
    column: $table.playedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playKey => $composableBuilder(
    column: $table.playKey,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlayEventsTable> {
  $$PlayEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get playedMs =>
      $composableBuilder(column: $table.playedMs, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PlayOutcome, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<String> get playKey =>
      $composableBuilder(column: $table.playKey, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayEventsTable,
          PlayEvent,
          $$PlayEventsTableFilterComposer,
          $$PlayEventsTableOrderingComposer,
          $$PlayEventsTableAnnotationComposer,
          $$PlayEventsTableCreateCompanionBuilder,
          $$PlayEventsTableUpdateCompanionBuilder,
          (PlayEvent, $$PlayEventsTableReferences),
          PlayEvent,
          PrefetchHooks Function({bool songId})
        > {
  $$PlayEventsTableTableManager(_$AppDatabase db, $PlayEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlayEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlayEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> songId = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<int> playedMs = const Value.absent(),
                Value<PlayOutcome> outcome = const Value.absent(),
                Value<String?> playKey = const Value.absent(),
              }) => PlayEventsCompanion(
                id: id,
                songId: songId,
                startedAt: startedAt,
                playedMs: playedMs,
                outcome: outcome,
                playKey: playKey,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int songId,
                required DateTime startedAt,
                required int playedMs,
                required PlayOutcome outcome,
                Value<String?> playKey = const Value.absent(),
              }) => PlayEventsCompanion.insert(
                id: id,
                songId: songId,
                startedAt: startedAt,
                playedMs: playedMs,
                outcome: outcome,
                playKey: playKey,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlayEventsTable, PlayEvent>(table),
                  $$PlayEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$PlayEventsTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$PlayEventsTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlayEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayEventsTable,
      PlayEvent,
      $$PlayEventsTableFilterComposer,
      $$PlayEventsTableOrderingComposer,
      $$PlayEventsTableAnnotationComposer,
      $$PlayEventsTableCreateCompanionBuilder,
      $$PlayEventsTableUpdateCompanionBuilder,
      (PlayEvent, $$PlayEventsTableReferences),
      PlayEvent,
      PrefetchHooks Function({bool songId})
    >;
typedef $$FavouritesTableCreateCompanionBuilder =
    FavouritesCompanion Function({
      Value<int> songId,
      required DateTime addedAt,
    });
typedef $$FavouritesTableUpdateCompanionBuilder =
    FavouritesCompanion Function({Value<int> songId, Value<DateTime> addedAt});

final class $$FavouritesTableReferences
    extends BaseReferences<_$AppDatabase, $FavouritesTable, Favourite> {
  $$FavouritesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('favourites__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FavouritesTableFilterComposer
    extends Composer<_$AppDatabase, $FavouritesTable> {
  $$FavouritesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavouritesTableOrderingComposer
    extends Composer<_$AppDatabase, $FavouritesTable> {
  $$FavouritesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavouritesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavouritesTable> {
  $$FavouritesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FavouritesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavouritesTable,
          Favourite,
          $$FavouritesTableFilterComposer,
          $$FavouritesTableOrderingComposer,
          $$FavouritesTableAnnotationComposer,
          $$FavouritesTableCreateCompanionBuilder,
          $$FavouritesTableUpdateCompanionBuilder,
          (Favourite, $$FavouritesTableReferences),
          Favourite,
          PrefetchHooks Function({bool songId})
        > {
  $$FavouritesTableTableManager(_$AppDatabase db, $FavouritesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavouritesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavouritesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavouritesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
              }) => FavouritesCompanion(songId: songId, addedAt: addedAt),
          createCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                required DateTime addedAt,
              }) =>
                  FavouritesCompanion.insert(songId: songId, addedAt: addedAt),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavouritesTable, Favourite>(table),
                  $$FavouritesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$FavouritesTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$FavouritesTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$FavouritesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavouritesTable,
      Favourite,
      $$FavouritesTableFilterComposer,
      $$FavouritesTableOrderingComposer,
      $$FavouritesTableAnnotationComposer,
      $$FavouritesTableCreateCompanionBuilder,
      $$FavouritesTableUpdateCompanionBuilder,
      (Favourite, $$FavouritesTableReferences),
      Favourite,
      PrefetchHooks Function({bool songId})
    >;
typedef $$RatingsTableCreateCompanionBuilder =
    RatingsCompanion Function({
      Value<int> songId,
      required int stars,
      required DateTime ratedAt,
    });
typedef $$RatingsTableUpdateCompanionBuilder =
    RatingsCompanion Function({
      Value<int> songId,
      Value<int> stars,
      Value<DateTime> ratedAt,
    });

final class $$RatingsTableReferences
    extends BaseReferences<_$AppDatabase, $RatingsTable, Rating> {
  $$RatingsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('ratings__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$RatingsTableFilterComposer
    extends Composer<_$AppDatabase, $RatingsTable> {
  $$RatingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get stars => $composableBuilder(
    column: $table.stars,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ratedAt => $composableBuilder(
    column: $table.ratedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RatingsTableOrderingComposer
    extends Composer<_$AppDatabase, $RatingsTable> {
  $$RatingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get stars => $composableBuilder(
    column: $table.stars,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ratedAt => $composableBuilder(
    column: $table.ratedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RatingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RatingsTable> {
  $$RatingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get stars =>
      $composableBuilder(column: $table.stars, builder: (column) => column);

  GeneratedColumn<DateTime> get ratedAt =>
      $composableBuilder(column: $table.ratedAt, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RatingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RatingsTable,
          Rating,
          $$RatingsTableFilterComposer,
          $$RatingsTableOrderingComposer,
          $$RatingsTableAnnotationComposer,
          $$RatingsTableCreateCompanionBuilder,
          $$RatingsTableUpdateCompanionBuilder,
          (Rating, $$RatingsTableReferences),
          Rating,
          PrefetchHooks Function({bool songId})
        > {
  $$RatingsTableTableManager(_$AppDatabase db, $RatingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RatingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RatingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RatingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<int> stars = const Value.absent(),
                Value<DateTime> ratedAt = const Value.absent(),
              }) => RatingsCompanion(
                songId: songId,
                stars: stars,
                ratedAt: ratedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                required int stars,
                required DateTime ratedAt,
              }) => RatingsCompanion.insert(
                songId: songId,
                stars: stars,
                ratedAt: ratedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RatingsTable, Rating>(table),
                  $$RatingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$RatingsTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$RatingsTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$RatingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RatingsTable,
      Rating,
      $$RatingsTableFilterComposer,
      $$RatingsTableOrderingComposer,
      $$RatingsTableAnnotationComposer,
      $$RatingsTableCreateCompanionBuilder,
      $$RatingsTableUpdateCompanionBuilder,
      (Rating, $$RatingsTableReferences),
      Rating,
      PrefetchHooks Function({bool songId})
    >;
typedef $$PinnedLabelsTableCreateCompanionBuilder =
    PinnedLabelsCompanion Function({
      Value<int> id,
      required LabelKind kind,
      required String label,
      required int position,
    });
typedef $$PinnedLabelsTableUpdateCompanionBuilder =
    PinnedLabelsCompanion Function({
      Value<int> id,
      Value<LabelKind> kind,
      Value<String> label,
      Value<int> position,
    });

class $$PinnedLabelsTableFilterComposer
    extends Composer<_$AppDatabase, $PinnedLabelsTable> {
  $$PinnedLabelsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<LabelKind, LabelKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PinnedLabelsTableOrderingComposer
    extends Composer<_$AppDatabase, $PinnedLabelsTable> {
  $$PinnedLabelsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PinnedLabelsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PinnedLabelsTable> {
  $$PinnedLabelsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<LabelKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$PinnedLabelsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PinnedLabelsTable,
          PinnedLabel,
          $$PinnedLabelsTableFilterComposer,
          $$PinnedLabelsTableOrderingComposer,
          $$PinnedLabelsTableAnnotationComposer,
          $$PinnedLabelsTableCreateCompanionBuilder,
          $$PinnedLabelsTableUpdateCompanionBuilder,
          (
            PinnedLabel,
            BaseReferences<_$AppDatabase, $PinnedLabelsTable, PinnedLabel>,
          ),
          PinnedLabel,
          PrefetchHooks Function()
        > {
  $$PinnedLabelsTableTableManager(_$AppDatabase db, $PinnedLabelsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PinnedLabelsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PinnedLabelsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PinnedLabelsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<LabelKind> kind = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> position = const Value.absent(),
              }) => PinnedLabelsCompanion(
                id: id,
                kind: kind,
                label: label,
                position: position,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required LabelKind kind,
                required String label,
                required int position,
              }) => PinnedLabelsCompanion.insert(
                id: id,
                kind: kind,
                label: label,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PinnedLabelsTable, PinnedLabel>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PinnedLabelsTable,
                    PinnedLabel
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PinnedLabelsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PinnedLabelsTable,
      PinnedLabel,
      $$PinnedLabelsTableFilterComposer,
      $$PinnedLabelsTableOrderingComposer,
      $$PinnedLabelsTableAnnotationComposer,
      $$PinnedLabelsTableCreateCompanionBuilder,
      $$PinnedLabelsTableUpdateCompanionBuilder,
      (
        PinnedLabel,
        BaseReferences<_$AppDatabase, $PinnedLabelsTable, PinnedLabel>,
      ),
      PinnedLabel,
      PrefetchHooks Function()
    >;
typedef $$SmartPlaylistsTableCreateCompanionBuilder =
    SmartPlaylistsCompanion Function({
      Value<int> id,
      required String name,
      required String rulesJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String?> sortKey,
      Value<bool?> isSortDescending,
    });
typedef $$SmartPlaylistsTableUpdateCompanionBuilder =
    SmartPlaylistsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> rulesJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String?> sortKey,
      Value<bool?> isSortDescending,
    });

class $$SmartPlaylistsTableFilterComposer
    extends Composer<_$AppDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SmartPlaylistsTableOrderingComposer
    extends Composer<_$AppDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesJson => $composableBuilder(
    column: $table.rulesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sortKey => $composableBuilder(
    column: $table.sortKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SmartPlaylistsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SmartPlaylistsTable> {
  $$SmartPlaylistsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rulesJson =>
      $composableBuilder(column: $table.rulesJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get sortKey =>
      $composableBuilder(column: $table.sortKey, builder: (column) => column);

  GeneratedColumn<bool> get isSortDescending => $composableBuilder(
    column: $table.isSortDescending,
    builder: (column) => column,
  );
}

class $$SmartPlaylistsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SmartPlaylistsTable,
          SmartPlaylistRow,
          $$SmartPlaylistsTableFilterComposer,
          $$SmartPlaylistsTableOrderingComposer,
          $$SmartPlaylistsTableAnnotationComposer,
          $$SmartPlaylistsTableCreateCompanionBuilder,
          $$SmartPlaylistsTableUpdateCompanionBuilder,
          (
            SmartPlaylistRow,
            BaseReferences<
              _$AppDatabase,
              $SmartPlaylistsTable,
              SmartPlaylistRow
            >,
          ),
          SmartPlaylistRow,
          PrefetchHooks Function()
        > {
  $$SmartPlaylistsTableTableManager(
    _$AppDatabase db,
    $SmartPlaylistsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SmartPlaylistsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SmartPlaylistsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SmartPlaylistsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rulesJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> sortKey = const Value.absent(),
                Value<bool?> isSortDescending = const Value.absent(),
              }) => SmartPlaylistsCompanion(
                id: id,
                name: name,
                rulesJson: rulesJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sortKey: sortKey,
                isSortDescending: isSortDescending,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String rulesJson,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String?> sortKey = const Value.absent(),
                Value<bool?> isSortDescending = const Value.absent(),
              }) => SmartPlaylistsCompanion.insert(
                id: id,
                name: name,
                rulesJson: rulesJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sortKey: sortKey,
                isSortDescending: isSortDescending,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SmartPlaylistsTable, SmartPlaylistRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SmartPlaylistsTable,
                    SmartPlaylistRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SmartPlaylistsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SmartPlaylistsTable,
      SmartPlaylistRow,
      $$SmartPlaylistsTableFilterComposer,
      $$SmartPlaylistsTableOrderingComposer,
      $$SmartPlaylistsTableAnnotationComposer,
      $$SmartPlaylistsTableCreateCompanionBuilder,
      $$SmartPlaylistsTableUpdateCompanionBuilder,
      (
        SmartPlaylistRow,
        BaseReferences<_$AppDatabase, $SmartPlaylistsTable, SmartPlaylistRow>,
      ),
      SmartPlaylistRow,
      PrefetchHooks Function()
    >;
typedef $$SongChordResultsTableCreateCompanionBuilder =
    SongChordResultsCompanion Function({
      required int songId,
      required ChordModel model,
      required int modelVersion,
      required int songDurationMs,
      required String chordsJson,
      required DateTime analysedAt,
      Value<int> rowid,
    });
typedef $$SongChordResultsTableUpdateCompanionBuilder =
    SongChordResultsCompanion Function({
      Value<int> songId,
      Value<ChordModel> model,
      Value<int> modelVersion,
      Value<int> songDurationMs,
      Value<String> chordsJson,
      Value<DateTime> analysedAt,
      Value<int> rowid,
    });

final class $$SongChordResultsTableReferences
    extends
        BaseReferences<_$AppDatabase, $SongChordResultsTable, SongChordsRow> {
  $$SongChordResultsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('song_chord_results__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongChordResultsTableFilterComposer
    extends Composer<_$AppDatabase, $SongChordResultsTable> {
  $$SongChordResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<ChordModel, ChordModel, String> get model =>
      $composableBuilder(
        column: $table.model,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get songDurationMs => $composableBuilder(
    column: $table.songDurationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chordsJson => $composableBuilder(
    column: $table.chordsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongChordResultsTable> {
  $$SongChordResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get songDurationMs => $composableBuilder(
    column: $table.songDurationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chordsJson => $composableBuilder(
    column: $table.chordsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongChordResultsTable> {
  $$SongChordResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<ChordModel, String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<int> get modelVersion => $composableBuilder(
    column: $table.modelVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get songDurationMs => $composableBuilder(
    column: $table.songDurationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chordsJson => $composableBuilder(
    column: $table.chordsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get analysedAt => $composableBuilder(
    column: $table.analysedAt,
    builder: (column) => column,
  );

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongChordResultsTable,
          SongChordsRow,
          $$SongChordResultsTableFilterComposer,
          $$SongChordResultsTableOrderingComposer,
          $$SongChordResultsTableAnnotationComposer,
          $$SongChordResultsTableCreateCompanionBuilder,
          $$SongChordResultsTableUpdateCompanionBuilder,
          (SongChordsRow, $$SongChordResultsTableReferences),
          SongChordsRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongChordResultsTableTableManager(
    _$AppDatabase db,
    $SongChordResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongChordResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongChordResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongChordResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<ChordModel> model = const Value.absent(),
                Value<int> modelVersion = const Value.absent(),
                Value<int> songDurationMs = const Value.absent(),
                Value<String> chordsJson = const Value.absent(),
                Value<DateTime> analysedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongChordResultsCompanion(
                songId: songId,
                model: model,
                modelVersion: modelVersion,
                songDurationMs: songDurationMs,
                chordsJson: chordsJson,
                analysedAt: analysedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int songId,
                required ChordModel model,
                required int modelVersion,
                required int songDurationMs,
                required String chordsJson,
                required DateTime analysedAt,
                Value<int> rowid = const Value.absent(),
              }) => SongChordResultsCompanion.insert(
                songId: songId,
                model: model,
                modelVersion: modelVersion,
                songDurationMs: songDurationMs,
                chordsJson: chordsJson,
                analysedAt: analysedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongChordResultsTable, SongChordsRow>(table),
                  $$SongChordResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable:
                                    $$SongChordResultsTableReferences
                                        ._songIdTable(db),
                                referencedColumn:
                                    $$SongChordResultsTableReferences
                                        ._songIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongChordResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongChordResultsTable,
      SongChordsRow,
      $$SongChordResultsTableFilterComposer,
      $$SongChordResultsTableOrderingComposer,
      $$SongChordResultsTableAnnotationComposer,
      $$SongChordResultsTableCreateCompanionBuilder,
      $$SongChordResultsTableUpdateCompanionBuilder,
      (SongChordsRow, $$SongChordResultsTableReferences),
      SongChordsRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SongChordPicksTableCreateCompanionBuilder =
    SongChordPicksCompanion Function({
      Value<int> songId,
      required ChordModel model,
    });
typedef $$SongChordPicksTableUpdateCompanionBuilder =
    SongChordPicksCompanion Function({
      Value<int> songId,
      Value<ChordModel> model,
    });

final class $$SongChordPicksTableReferences
    extends
        BaseReferences<_$AppDatabase, $SongChordPicksTable, SongChordPickRow> {
  $$SongChordPicksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('song_chord_picks__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongChordPicksTableFilterComposer
    extends Composer<_$AppDatabase, $SongChordPicksTable> {
  $$SongChordPicksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnWithTypeConverterFilters<ChordModel, ChordModel, String> get model =>
      $composableBuilder(
        column: $table.model,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordPicksTableOrderingComposer
    extends Composer<_$AppDatabase, $SongChordPicksTable> {
  $$SongChordPicksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordPicksTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongChordPicksTable> {
  $$SongChordPicksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumnWithTypeConverter<ChordModel, String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongChordPicksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongChordPicksTable,
          SongChordPickRow,
          $$SongChordPicksTableFilterComposer,
          $$SongChordPicksTableOrderingComposer,
          $$SongChordPicksTableAnnotationComposer,
          $$SongChordPicksTableCreateCompanionBuilder,
          $$SongChordPicksTableUpdateCompanionBuilder,
          (SongChordPickRow, $$SongChordPicksTableReferences),
          SongChordPickRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongChordPicksTableTableManager(
    _$AppDatabase db,
    $SongChordPicksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongChordPicksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongChordPicksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongChordPicksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<ChordModel> model = const Value.absent(),
              }) => SongChordPicksCompanion(songId: songId, model: model),
          createCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                required ChordModel model,
              }) =>
                  SongChordPicksCompanion.insert(songId: songId, model: model),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongChordPicksTable, SongChordPickRow>(table),
                  $$SongChordPicksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$SongChordPicksTableReferences
                                    ._songIdTable(db),
                                referencedColumn:
                                    $$SongChordPicksTableReferences
                                        ._songIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongChordPicksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongChordPicksTable,
      SongChordPickRow,
      $$SongChordPicksTableFilterComposer,
      $$SongChordPicksTableOrderingComposer,
      $$SongChordPicksTableAnnotationComposer,
      $$SongChordPicksTableCreateCompanionBuilder,
      $$SongChordPicksTableUpdateCompanionBuilder,
      (SongChordPickRow, $$SongChordPicksTableReferences),
      SongChordPickRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SongProgressionResultsTableCreateCompanionBuilder =
    SongProgressionResultsCompanion Function({
      required int songId,
      required ChordModel model,
      required String rulesKey,
      Value<String?> namesJson,
      Value<int> rowid,
    });
typedef $$SongProgressionResultsTableUpdateCompanionBuilder =
    SongProgressionResultsCompanion Function({
      Value<int> songId,
      Value<ChordModel> model,
      Value<String> rulesKey,
      Value<String?> namesJson,
      Value<int> rowid,
    });

class $$SongProgressionResultsTableFilterComposer
    extends Composer<_$AppDatabase, $SongProgressionResultsTable> {
  $$SongProgressionResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ChordModel, ChordModel, String> get model =>
      $composableBuilder(
        column: $table.model,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get rulesKey => $composableBuilder(
    column: $table.rulesKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namesJson => $composableBuilder(
    column: $table.namesJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SongProgressionResultsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongProgressionResultsTable> {
  $$SongProgressionResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get songId => $composableBuilder(
    column: $table.songId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rulesKey => $composableBuilder(
    column: $table.rulesKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namesJson => $composableBuilder(
    column: $table.namesJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SongProgressionResultsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongProgressionResultsTable> {
  $$SongProgressionResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ChordModel, String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  GeneratedColumn<String> get rulesKey =>
      $composableBuilder(column: $table.rulesKey, builder: (column) => column);

  GeneratedColumn<String> get namesJson =>
      $composableBuilder(column: $table.namesJson, builder: (column) => column);
}

class $$SongProgressionResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongProgressionResultsTable,
          SongProgressionsRow,
          $$SongProgressionResultsTableFilterComposer,
          $$SongProgressionResultsTableOrderingComposer,
          $$SongProgressionResultsTableAnnotationComposer,
          $$SongProgressionResultsTableCreateCompanionBuilder,
          $$SongProgressionResultsTableUpdateCompanionBuilder,
          (
            SongProgressionsRow,
            BaseReferences<
              _$AppDatabase,
              $SongProgressionResultsTable,
              SongProgressionsRow
            >,
          ),
          SongProgressionsRow,
          PrefetchHooks Function()
        > {
  $$SongProgressionResultsTableTableManager(
    _$AppDatabase db,
    $SongProgressionResultsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongProgressionResultsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$SongProgressionResultsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SongProgressionResultsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<ChordModel> model = const Value.absent(),
                Value<String> rulesKey = const Value.absent(),
                Value<String?> namesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongProgressionResultsCompanion(
                songId: songId,
                model: model,
                rulesKey: rulesKey,
                namesJson: namesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int songId,
                required ChordModel model,
                required String rulesKey,
                Value<String?> namesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongProgressionResultsCompanion.insert(
                songId: songId,
                model: model,
                rulesKey: rulesKey,
                namesJson: namesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $SongProgressionResultsTable,
                    SongProgressionsRow
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SongProgressionResultsTable,
                    SongProgressionsRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SongProgressionResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongProgressionResultsTable,
      SongProgressionsRow,
      $$SongProgressionResultsTableFilterComposer,
      $$SongProgressionResultsTableOrderingComposer,
      $$SongProgressionResultsTableAnnotationComposer,
      $$SongProgressionResultsTableCreateCompanionBuilder,
      $$SongProgressionResultsTableUpdateCompanionBuilder,
      (
        SongProgressionsRow,
        BaseReferences<
          _$AppDatabase,
          $SongProgressionResultsTable,
          SongProgressionsRow
        >,
      ),
      SongProgressionsRow,
      PrefetchHooks Function()
    >;
typedef $$OwnProgressionsTableCreateCompanionBuilder =
    OwnProgressionsCompanion Function({
      required String id,
      required String name,
      required String stepsJson,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$OwnProgressionsTableUpdateCompanionBuilder =
    OwnProgressionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> stepsJson,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$OwnProgressionsTableFilterComposer
    extends Composer<_$AppDatabase, $OwnProgressionsTable> {
  $$OwnProgressionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stepsJson => $composableBuilder(
    column: $table.stepsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OwnProgressionsTableOrderingComposer
    extends Composer<_$AppDatabase, $OwnProgressionsTable> {
  $$OwnProgressionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stepsJson => $composableBuilder(
    column: $table.stepsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OwnProgressionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $OwnProgressionsTable> {
  $$OwnProgressionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get stepsJson =>
      $composableBuilder(column: $table.stepsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$OwnProgressionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OwnProgressionsTable,
          OwnProgressionRow,
          $$OwnProgressionsTableFilterComposer,
          $$OwnProgressionsTableOrderingComposer,
          $$OwnProgressionsTableAnnotationComposer,
          $$OwnProgressionsTableCreateCompanionBuilder,
          $$OwnProgressionsTableUpdateCompanionBuilder,
          (
            OwnProgressionRow,
            BaseReferences<
              _$AppDatabase,
              $OwnProgressionsTable,
              OwnProgressionRow
            >,
          ),
          OwnProgressionRow,
          PrefetchHooks Function()
        > {
  $$OwnProgressionsTableTableManager(
    _$AppDatabase db,
    $OwnProgressionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OwnProgressionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OwnProgressionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OwnProgressionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> stepsJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OwnProgressionsCompanion(
                id: id,
                name: name,
                stepsJson: stepsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String stepsJson,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => OwnProgressionsCompanion.insert(
                id: id,
                name: name,
                stepsJson: stepsJson,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OwnProgressionsTable, OwnProgressionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $OwnProgressionsTable,
                    OwnProgressionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OwnProgressionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OwnProgressionsTable,
      OwnProgressionRow,
      $$OwnProgressionsTableFilterComposer,
      $$OwnProgressionsTableOrderingComposer,
      $$OwnProgressionsTableAnnotationComposer,
      $$OwnProgressionsTableCreateCompanionBuilder,
      $$OwnProgressionsTableUpdateCompanionBuilder,
      (
        OwnProgressionRow,
        BaseReferences<_$AppDatabase, $OwnProgressionsTable, OwnProgressionRow>,
      ),
      OwnProgressionRow,
      PrefetchHooks Function()
    >;
typedef $$SongLyricShiftsTableCreateCompanionBuilder =
    SongLyricShiftsCompanion Function({
      required int songId,
      required String timesKey,
      required int shiftMs,
      Value<int> rowid,
    });
typedef $$SongLyricShiftsTableUpdateCompanionBuilder =
    SongLyricShiftsCompanion Function({
      Value<int> songId,
      Value<String> timesKey,
      Value<int> shiftMs,
      Value<int> rowid,
    });

final class $$SongLyricShiftsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SongLyricShiftsTable,
          SongLyricShiftRow
        > {
  $$SongLyricShiftsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('song_lyric_shifts__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongLyricShiftsTableFilterComposer
    extends Composer<_$AppDatabase, $SongLyricShiftsTable> {
  $$SongLyricShiftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get timesKey => $composableBuilder(
    column: $table.timesKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shiftMs => $composableBuilder(
    column: $table.shiftMs,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongLyricShiftsTableOrderingComposer
    extends Composer<_$AppDatabase, $SongLyricShiftsTable> {
  $$SongLyricShiftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get timesKey => $composableBuilder(
    column: $table.timesKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shiftMs => $composableBuilder(
    column: $table.shiftMs,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongLyricShiftsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongLyricShiftsTable> {
  $$SongLyricShiftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get timesKey =>
      $composableBuilder(column: $table.timesKey, builder: (column) => column);

  GeneratedColumn<int> get shiftMs =>
      $composableBuilder(column: $table.shiftMs, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongLyricShiftsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongLyricShiftsTable,
          SongLyricShiftRow,
          $$SongLyricShiftsTableFilterComposer,
          $$SongLyricShiftsTableOrderingComposer,
          $$SongLyricShiftsTableAnnotationComposer,
          $$SongLyricShiftsTableCreateCompanionBuilder,
          $$SongLyricShiftsTableUpdateCompanionBuilder,
          (SongLyricShiftRow, $$SongLyricShiftsTableReferences),
          SongLyricShiftRow,
          PrefetchHooks Function({bool songId})
        > {
  $$SongLyricShiftsTableTableManager(
    _$AppDatabase db,
    $SongLyricShiftsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongLyricShiftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongLyricShiftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongLyricShiftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<String> timesKey = const Value.absent(),
                Value<int> shiftMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SongLyricShiftsCompanion(
                songId: songId,
                timesKey: timesKey,
                shiftMs: shiftMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int songId,
                required String timesKey,
                required int shiftMs,
                Value<int> rowid = const Value.absent(),
              }) => SongLyricShiftsCompanion.insert(
                songId: songId,
                timesKey: timesKey,
                shiftMs: shiftMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongLyricShiftsTable, SongLyricShiftRow>(table),
                  $$SongLyricShiftsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable:
                                    $$SongLyricShiftsTableReferences
                                        ._songIdTable(db),
                                referencedColumn:
                                    $$SongLyricShiftsTableReferences
                                        ._songIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongLyricShiftsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongLyricShiftsTable,
      SongLyricShiftRow,
      $$SongLyricShiftsTableFilterComposer,
      $$SongLyricShiftsTableOrderingComposer,
      $$SongLyricShiftsTableAnnotationComposer,
      $$SongLyricShiftsTableCreateCompanionBuilder,
      $$SongLyricShiftsTableUpdateCompanionBuilder,
      (SongLyricShiftRow, $$SongLyricShiftsTableReferences),
      SongLyricShiftRow,
      PrefetchHooks Function({bool songId})
    >;
typedef $$SongNotesTableCreateCompanionBuilder =
    SongNotesCompanion Function({
      Value<int> songId,
      required String words,
      required DateTime writtenAt,
    });
typedef $$SongNotesTableUpdateCompanionBuilder =
    SongNotesCompanion Function({
      Value<int> songId,
      Value<String> words,
      Value<DateTime> writtenAt,
    });

final class $$SongNotesTableReferences
    extends BaseReferences<_$AppDatabase, $SongNotesTable, SongNote> {
  $$SongNotesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SongsTable _songIdTable(_$AppDatabase db) =>
      db.songs.createAlias('song_notes__song_id__songs__id');

  $$SongsTableProcessedTableManager get songId {
    final $_column = $_itemColumn<int>('song_id')!;

    final manager = $$SongsTableTableManager(
      $_db,
      $_db.songs,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_songIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SongNotesTableFilterComposer
    extends Composer<_$AppDatabase, $SongNotesTable> {
  $$SongNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get words => $composableBuilder(
    column: $table.words,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get writtenAt => $composableBuilder(
    column: $table.writtenAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SongsTableFilterComposer get songId {
    final $$SongsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableFilterComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongNotesTableOrderingComposer
    extends Composer<_$AppDatabase, $SongNotesTable> {
  $$SongNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get words => $composableBuilder(
    column: $table.words,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get writtenAt => $composableBuilder(
    column: $table.writtenAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SongsTableOrderingComposer get songId {
    final $$SongsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableOrderingComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongNotesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SongNotesTable> {
  $$SongNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get words =>
      $composableBuilder(column: $table.words, builder: (column) => column);

  GeneratedColumn<DateTime> get writtenAt =>
      $composableBuilder(column: $table.writtenAt, builder: (column) => column);

  $$SongsTableAnnotationComposer get songId {
    final $$SongsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.songId,
      referencedTable: $db.songs,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SongsTableAnnotationComposer(
            $db: $db,
            $table: $db.songs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SongNotesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SongNotesTable,
          SongNote,
          $$SongNotesTableFilterComposer,
          $$SongNotesTableOrderingComposer,
          $$SongNotesTableAnnotationComposer,
          $$SongNotesTableCreateCompanionBuilder,
          $$SongNotesTableUpdateCompanionBuilder,
          (SongNote, $$SongNotesTableReferences),
          SongNote,
          PrefetchHooks Function({bool songId})
        > {
  $$SongNotesTableTableManager(_$AppDatabase db, $SongNotesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                Value<String> words = const Value.absent(),
                Value<DateTime> writtenAt = const Value.absent(),
              }) => SongNotesCompanion(
                songId: songId,
                words: words,
                writtenAt: writtenAt,
              ),
          createCompanionCallback:
              ({
                Value<int> songId = const Value.absent(),
                required String words,
                required DateTime writtenAt,
              }) => SongNotesCompanion.insert(
                songId: songId,
                words: words,
                writtenAt: writtenAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SongNotesTable, SongNote>(table),
                  $$SongNotesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({songId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (songId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.songId,
                                referencedTable: $$SongNotesTableReferences
                                    ._songIdTable(db),
                                referencedColumn: $$SongNotesTableReferences
                                    ._songIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SongNotesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SongNotesTable,
      SongNote,
      $$SongNotesTableFilterComposer,
      $$SongNotesTableOrderingComposer,
      $$SongNotesTableAnnotationComposer,
      $$SongNotesTableCreateCompanionBuilder,
      $$SongNotesTableUpdateCompanionBuilder,
      (SongNote, $$SongNotesTableReferences),
      SongNote,
      PrefetchHooks Function({bool songId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SongsTableTableManager get songs =>
      $$SongsTableTableManager(_db, _db.songs);
  $$MusicFoldersTableTableManager get musicFolders =>
      $$MusicFoldersTableTableManager(_db, _db.musicFolders);
  $$SongAnalysisTableTableManager get songAnalysis =>
      $$SongAnalysisTableTableManager(_db, _db.songAnalysis);
  $$LabelFixesTableTableManager get labelFixes =>
      $$LabelFixesTableTableManager(_db, _db.labelFixes);
  $$TagFamilyFixesTableTableManager get tagFamilyFixes =>
      $$TagFamilyFixesTableTableManager(_db, _db.tagFamilyFixes);
  $$PlaylistsTableTableManager get playlists =>
      $$PlaylistsTableTableManager(_db, _db.playlists);
  $$PlaylistSongsTableTableManager get playlistSongs =>
      $$PlaylistSongsTableTableManager(_db, _db.playlistSongs);
  $$PlayEventsTableTableManager get playEvents =>
      $$PlayEventsTableTableManager(_db, _db.playEvents);
  $$FavouritesTableTableManager get favourites =>
      $$FavouritesTableTableManager(_db, _db.favourites);
  $$RatingsTableTableManager get ratings =>
      $$RatingsTableTableManager(_db, _db.ratings);
  $$PinnedLabelsTableTableManager get pinnedLabels =>
      $$PinnedLabelsTableTableManager(_db, _db.pinnedLabels);
  $$SmartPlaylistsTableTableManager get smartPlaylists =>
      $$SmartPlaylistsTableTableManager(_db, _db.smartPlaylists);
  $$SongChordResultsTableTableManager get songChordResults =>
      $$SongChordResultsTableTableManager(_db, _db.songChordResults);
  $$SongChordPicksTableTableManager get songChordPicks =>
      $$SongChordPicksTableTableManager(_db, _db.songChordPicks);
  $$SongProgressionResultsTableTableManager get songProgressionResults =>
      $$SongProgressionResultsTableTableManager(
        _db,
        _db.songProgressionResults,
      );
  $$OwnProgressionsTableTableManager get ownProgressions =>
      $$OwnProgressionsTableTableManager(_db, _db.ownProgressions);
  $$SongLyricShiftsTableTableManager get songLyricShifts =>
      $$SongLyricShiftsTableTableManager(_db, _db.songLyricShifts);
  $$SongNotesTableTableManager get songNotes =>
      $$SongNotesTableTableManager(_db, _db.songNotes);
}
