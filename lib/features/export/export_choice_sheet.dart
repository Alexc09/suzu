import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/option_rows.dart';
import 'export_parts.dart';
import 'export_sheet.dart';
import 'export_sources.dart';
import 'export_view_model.dart';
import 'file_size_words.dart';
import 'zip_export_sheet.dart';
import 'zip_export_view_model.dart';

/// ⋮ › Export: one list asks what to save first; "Export all playlists" saves only playlist files.
/// [context] is the page's context: the snackbars after saving show there.
Future<void> showExportSheet(BuildContext context, ExportSelection selection) {
  final request = ExportRequest(
    selection: selection,
    fallbackFileName: AppLocalizations.of(context).exportFallbackFileName,
  );
  if (selection is ExportAllPlaylists) return openPlaylistFileSheet(context, request);
  return showAppBottomSheet<void>(
    context: context,
    builder: (_) => ExportChoiceSheet(request: request, pageContext: context),
  );
}

/// "Playlist file only" or "Playlist and its songs" (design tonal-plmenu.js `openExportChoice`).
class ExportChoiceSheet extends ConsumerWidget {
  const ExportChoiceSheet({super.key, required this.request, required this.pageContext});

  final ExportRequest request;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(zipExportViewModelProvider(request));
    final list = state.list;
    final contents = state.contents;
    if (list == null || list.songs.isEmpty) {
      return BottomSheetFrame(
        title: list == null ? l10n.exportPlaylistTitle : l10n.exportChoiceTitle(list.name),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: state.isLoading
              ? Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
              : Text(exportEmptyText(l10n, state.loadError)),
        ),
      );
    }
    final count = list.songs.length;
    final chevron = Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant);
    return BottomSheetFrame(
      title: l10n.exportChoiceTitle(list.name),
      subtitle: l10n.exportChoiceSubtitle(count),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionList(
            children: [
              OptionRow(
                icon: AppIcons.description,
                title: l10n.exportChoiceFile,
                subtitle: l10n.exportChoiceFileHint,
                trailing: chevron,
                onTap: () => _open(context, () => openPlaylistFileSheet(pageContext, request)),
              ),
              OptionRow(
                icon: AppIcons.folderZip,
                title: l10n.exportChoiceZip,
                subtitle: contents == null
                    ? l10n.exportChoiceZipHint(count)
                    : l10n.exportChoiceZipHintSize(
                        contents.songs.length,
                        fileSizeWords(l10n, contents.songBytes),
                      ),
                trailing: chevron,
                onTap: () => _open(
                  context,
                  () => showAppBottomSheet<void>(
                    context: pageContext,
                    builder: (_) => ZipExportSheet(request: request, pageContext: pageContext),
                  ),
                ),
              ),
            ],
          ),
          if (list.isSnapshot) ExportSnapshotNote(l10n.exportChoiceSnapshot(count)),
        ],
      ),
    );
  }

  /// The next sheet takes this one's place.
  void _open(BuildContext context, VoidCallback openNext) {
    Navigator.of(context).pop();
    if (pageContext.mounted) openNext();
  }
}
