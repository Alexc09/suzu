import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/providers.dart';
import '../../platform/song_zip_service.dart';
import 'export_sources.dart';
import 'export_view_model.dart';
import 'm3u8_builder.dart';
import 'playlist_file_exporter.dart';
import 'zip_names.dart';

/// Where Android 9 and older start the folder picker.
const String _downloadRelativePath = 'Download';

/// What goes into the zip. A song that is in the list twice has one file.
@immutable
class ZipContents {
  const ZipContents({
    required this.playlistFileName,
    required this.playlistText,
    required this.songs,
    required this.songBytes,
    required this.leftOutCount,
  });

  factory ZipContents.of(
    ExportList list, {
    required Map<int, int?> sizes,
    required String fallbackName,
  }) {
    final playlistFileName = safeNameInZip(
      exportFileName(list.name, fallbackName: fallbackName),
      fallbackName: fallbackName,
    );
    final readable = [
      for (final song in list.songs)
        if (sizes[song.mediaStoreId] != null) song,
    ];
    final files = {for (final song in readable) song.mediaStoreId: song.absolutePath};
    final names = Map.fromIterables(
      files.keys,
      songNamesInZip(files.values.toList(), taken: playlistFileName, fallbackName: fallbackName),
    );
    return ZipContents(
      playlistFileName: playlistFileName,
      playlistText: buildM3u8InZip(readable, [
        for (final song in readable) names[song.mediaStoreId]!,
      ]),
      songs: [
        for (final MapEntry(:key, :value) in names.entries)
          SongZipEntry(mediaStoreId: key, nameInZip: value),
      ],
      songBytes: files.keys.fold(0, (sum, id) => sum + sizes[id]!),
      leftOutCount: sizes.values.where((size) => size == null).length,
    );
  }

  final String playlistFileName;
  final String playlistText;
  final List<SongZipEntry> songs;
  final int songBytes;

  /// Song files that can't be read now.
  final int leftOutCount;

  String get zipName => zipNameFor(playlistFileName);
  int get fileCount => songs.length + 1;
}

@immutable
class ZipExportState {
  const ZipExportState({
    this.isLoading = true,
    this.loadError,
    this.list,
    this.contents,
    this.pickedFolder,
    this.copiedBytes,
    this.problem,
  });

  final bool isLoading;
  final Object? loadError;
  final ExportList? list;

  /// Null until the song files are measured.
  final ZipContents? contents;

  /// Only on Android 9 and older; newer ones save into Download.
  final ExportFolder? pickedFolder;

  /// Not null while the zip is being written.
  final int? copiedBytes;

  /// Why the last Save failed.
  final SongZipException? problem;

  bool get isSaving => copiedBytes != null;

  ZipExportState _with({
    ZipContents? contents,
    ExportFolder? pickedFolder,
    int? copiedBytes,
    SongZipException? problem,
  }) => ZipExportState(
    isLoading: false,
    list: list,
    contents: contents ?? this.contents,
    pickedFolder: pickedFolder ?? this.pickedFolder,
    copiedBytes: copiedBytes,
    problem: problem,
  );
}

/// "Playlist and its songs": measures the files, then saves the zip. Closing the sheet stops it.
class ZipExportViewModel extends Notifier<ZipExportState> {
  ZipExportViewModel(this.request);

  final ExportRequest request;

  SongZipService get _zips => ref.read(songZipServiceProvider);

  @override
  ZipExportState build() {
    final zips = ref.watch(songZipServiceProvider);
    ref.onDispose(() {
      if (_isWriting) unawaited(zips.cancel());
    });
    unawaited(_load());
    return const ZipExportState();
  }

  bool _isWriting = false;

  Future<void> _load() async {
    try {
      final list = (await loadExportLists(ref, request.selection)).single;
      if (!ref.mounted) return;
      state = ZipExportState(isLoading: false, list: list);
      final ids = {for (final song in list.songs) song.mediaStoreId}.toList();
      final sizes = await _zips.songFileSizes(ids);
      if (!ref.mounted) return;
      state = state._with(
        contents: ZipContents.of(
          list,
          sizes: Map.fromIterables(ids, sizes),
          fallbackName: request.fallbackFileName,
        ),
      );
    } catch (error, stack) {
      debugPrint('Export could not load: $error\n$stack');
      if (ref.mounted) state = ZipExportState(isLoading: false, loadError: error);
    }
  }

  /// The name the zip got, or null when it was not saved: [ZipExportState.problem] says why, or
  /// the user closed the folder picker.
  Future<String?> save() async {
    final contents = state.contents;
    if (contents == null || _isWriting) return null;
    _isWriting = true;
    try {
      final treeUri = await _folder();
      if (!ref.mounted) return null;
      if (treeUri == null && !await _zips.canSaveToDownload()) return null;
      if (!ref.mounted) return null;
      state = state._with(copiedBytes: 0);
      final name = await _zips.save(
        zipName: contents.zipName,
        playlistFileName: contents.playlistFileName,
        playlistText: contents.playlistText,
        songs: contents.songs,
        treeUri: treeUri,
        onProgress: (copied) {
          if (ref.mounted && state.isSaving) state = state._with(copiedBytes: copied);
        },
      );
      if (ref.mounted) state = state._with();
      return name;
    } catch (error, stack) {
      debugPrint('Zip export failed: $error\n$stack');
      if (!ref.mounted) return null;
      state = ZipExportState(
        isLoading: false,
        list: state.list,
        contents: contents,
        // A folder that is gone is asked for again.
        problem: error is SongZipException
            ? error
            : const SongZipException(SongZipFailure.writeFailed),
      );
      return null;
    } finally {
      _isWriting = false;
    }
  }

  Future<String?> _folder() async {
    if (await _zips.canSaveToDownload()) return null;
    final known = state.pickedFolder?.platformUri;
    if (known != null) return known;
    final picked = await ref
        .read(playlistFileExporterProvider)
        .pickFolder(
          initial: const ExportFolder(
            label: _downloadRelativePath,
            relativePath: _downloadRelativePath,
          ),
        );
    if (picked != null && ref.mounted) state = state._with(pickedFolder: picked);
    return picked?.platformUri;
  }

  Future<void> cancel() => _zips.cancel();
}

final zipExportViewModelProvider = NotifierProvider.autoDispose
    .family<ZipExportViewModel, ZipExportState, ExportRequest>(ZipExportViewModel.new);
