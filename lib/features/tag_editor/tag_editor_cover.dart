import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/song_cover.dart';
import 'tag_draft.dart';
import 'tag_editor_head.dart';
import 'tag_editor_icons.dart';
import 'tag_editor_style.dart';
import 'tag_editor_view_model.dart';

/// The cover preview (`.te-cover-prev > .cover`).
const double _previewSize = 88;
const double _previewRadius = 16;

/// The choices card needs this width beside the preview, else it moves below it.
const double _optionsMinWidth = 220;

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
    final options = Semantics(
      label: l10n.tagEditorCoverHeader,
      container: true,
      explicitChildNodes: true,
      child: TagRowsCard(
        color: context.colors.surfaceContainer,
        children: [
          _CoverOption(
            icon: TagEditorIcons.image,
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
            isOn: cover == null,
            onTap: viewModel.keepCover,
          ),
          _CoverOption(
            icon: TagEditorIcons.addPhotoAlternate,
            title: l10n.tagEditorChooseImage,
            body: cover is NewCover ? l10n.tagEditorImagePicked : l10n.tagEditorChooseImageBody,
            isOn: cover is NewCover,
            onTap: viewModel.pickCover,
          ),
          if (withCover > 0)
            _CoverOption(
              icon: TagEditorIcons.hideImage,
              title: l10n.tagEditorRemoveCover,
              body: l10n.tagEditorRemoveCoverBody,
              isOn: cover is RemovedCover,
              onTap: viewModel.removeCover,
            ),
        ],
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

/// One radio row of the cover choices (`.te-opt`): icon, title, note, radio.
class _CoverOption extends StatelessWidget {
  const _CoverOption({
    required this.icon,
    required this.title,
    required this.body,
    required this.isOn,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isOn,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Icon(icon, color: colors.onSurfaceVariant),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title, style: TagEditorText.rowTitle.copyWith(color: colors.onSurface)),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: TagEditorText.rowBody.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                _RadioDot(isOn: isOn),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The design's radio (`.xp-radio`): a 20 ring, 2 wide, with a 10 dot when on.
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.isOn});

  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: isOn ? colors.primary : colors.onSurfaceVariant, width: 2),
      ),
      child: AnimatedScale(
        scale: isOn ? 1 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: Curves.easeOutBack,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.primary),
        ),
      ),
    );
  }
}
