import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/song_cover.dart';
import 'tag_draft.dart';
import 'tag_editor_head.dart';
import 'tag_editor_style.dart';
import 'tag_editor_view_model.dart';

/// The cover preview (`.te-cover-prev > .cover`).
const double _previewSize = 88;
const double _previewRadius = 16;

/// The choices card needs this width beside the preview, else it moves below it.
const double _optionsMinWidth = 220 + 2 * OptionList.side;

enum _CoverChoice { keep, newImage, remove }

/// The Cover section (design `coverHTMLs`): the "Cover" heading, an 88 preview and three
/// radio rows: keep, "Choose an image…" (Android's photo picker) and "Remove the cover" (only
/// when a song has a cover).
class TagCoverSection extends ConsumerWidget {
  const TagCoverSection({super.key, required this.request});

  final TagEditorRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(tagEditorViewModelProvider(request));
    final viewModel = ref.read(tagEditorViewModelProvider(request).notifier);
    final logic = state.logic;
    final songs = state.songs;
    if (songs.isEmpty) return const SizedBox.shrink();
    final cover = state.draft.cover;
    final withCover = logic.coverSongCount;
    final isMany = logic.isManySongs;
    final picked = switch (cover) {
      null => _CoverChoice.keep,
      NewCover() => _CoverChoice.newImage,
      RemovedCover() => _CoverChoice.remove,
    };
    void pick(_CoverChoice choice) {
      // An iPhone brings the keyboard back after its picker, over whatever is there then.
      FocusManager.instance.primaryFocus?.unfocus();
      switch (choice) {
        case _CoverChoice.keep:
          viewModel.keepCover();
        case _CoverChoice.newImage:
          viewModel.pickCover();
        case _CoverChoice.remove:
          viewModel.removeCover();
      }
    }

    Widget option(
      _CoverChoice choice, {
      required IconData icon,
      required String title,
      required String body,
    }) => OptionRadioRow<_CoverChoice>(
      value: choice,
      isPicked: choice == picked,
      icon: icon,
      title: title,
      subtitle: body,
      onPicked: pick,
    );
    final options = Semantics(
      label: l10n.tagEditorCoverHeader,
      container: true,
      explicitChildNodes: true,
      child: RadioGroup<_CoverChoice>(
        groupValue: picked,
        onChanged: (choice) => pick(choice!),
        child: OptionList(
          bottom: 0,
          children: [
            option(
              _CoverChoice.keep,
              icon: AppIcons.image,
              title: isMany
                  ? l10n.tagEditorKeepEachCover
                  : withCover > 0
                  ? l10n.tagEditorCoverInFile
                  : l10n.tagEditorNoCoverInFile,
              body: isMany
                  ? l10n.tagEditorCoverCount(withCover, songs.length)
                  : withCover > 0
                  ? l10n.tagEditorCoverInFileBody
                  : l10n.tagEditorNoCoverInFileBody,
            ),
            option(
              _CoverChoice.newImage,
              icon: AppIcons.addPhotoAlternate,
              title: l10n.tagEditorChooseImage,
              body: cover is NewCover ? l10n.tagEditorImagePicked : l10n.tagEditorChooseImageBody,
            ),
            if (withCover > 0)
              option(
                _CoverChoice.remove,
                icon: AppIcons.hideImage,
                title: l10n.tagEditorRemoveCover,
                body: l10n.tagEditorRemoveCoverBody,
              ),
          ],
        ),
      ),
    );
    final preview = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: ExcludeSemantics(
        child: _Preview(cover: cover, state: state),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TagGroupHeading(l10n.tagEditorCoverHeader),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.sm,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              const gap = 14.0;
              final isSideBySide = constraints.maxWidth - _previewSize - gap >= _optionsMinWidth;
              return isSideBySide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        preview,
                        const SizedBox(width: gap),
                        Expanded(child: options),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        preview,
                        const SizedBox(height: gap),
                        options,
                      ],
                    );
            },
          ),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.cover, required this.state});

  final CoverDraft? cover;
  final TagEditorState state;

  @override
  Widget build(BuildContext context) {
    final songs = state.songs;
    final first = songs.first;
    return switch (cover) {
      NewCover(:final image) => ClipRRect(
        borderRadius: BorderRadius.circular(_previewRadius),
        child: Image.memory(
          image.bytes,
          width: _previewSize,
          height: _previewSize,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
      // `.gone`: the default cover with a 2 dp dashed outline 2 dp outside it.
      RemovedCover() => CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: context.colors.outline,
          radius: _previewRadius + 4,
          strokeWidth: 2,
        ),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: SongCover(
            art: CoverArt(seedKey: '${first.songId}', title: first.listTitle),
            size: _previewSize,
            radius: _previewRadius,
          ),
        ),
      ),
      null when songs.length > 1 => TagCoverStack(songs: songs, width: _previewSize),
      null => TagSongCover(first, _previewSize, radius: _previewRadius),
    };
  }
}
