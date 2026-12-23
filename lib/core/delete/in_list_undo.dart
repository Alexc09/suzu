import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/double_tap_guard.dart';
import 'undo_countdown.dart';

/// The Undo of a single deleted song, shown as a strip where its row was (design style 4
/// "In list"). The list the row was in draws it (see [inListUndoIndex] and [InListUndoStrip]).
@immutable
class InListUndo {
  const InListUndo({
    required this.listKey,
    required this.songIdsBefore,
    required this.songId,
    required this.title,
    required this.onUndo,
  });

  final Object listKey;

  /// The list's songs before the delete, to find where the row was.
  final List<int> songIdsBefore;
  final int songId;
  final String title;
  final VoidCallback onUndo;
}

class InListUndoNotifier extends Notifier<InListUndo?> {
  @override
  InListUndo? build() => null;

  void show(InListUndo undo) => state = undo;

  /// Hides the strip; with [only], only if that strip is still the one showing.
  void hide({InListUndo? only}) {
    if (only == null || identical(state, only)) state = null;
  }
}

final inListUndoProvider = NotifierProvider<InListUndoNotifier, InListUndo?>(
  InListUndoNotifier.new,
);

/// Where the strip goes in [songIds] (the list [listKey] as shown now): the index of the row it
/// sits before (songIds.length = after the last row), or null when the strip is not for this
/// list. It goes right after the nearest song above the deleted one that is still shown. While
/// the deleted row itself is still shown (the list has not reloaded yet) there is no strip, so
/// the row and its strip never show together.
int? inListUndoIndex(InListUndo? undo, Object listKey, List<int> songIds) {
  if (undo == null || undo.listKey != listKey) return null;
  if (songIds.contains(undo.songId)) return null;
  final before = undo.songIdsBefore;
  final deletedAt = before.indexOf(undo.songId);
  if (deletedAt < 0) return null;
  for (var i = deletedAt - 1; i >= 0; i--) {
    // A playlist may hold a song twice: follow the same copy (the n-th one) as before.
    final copy = _countOf(before[i], before, end: i);
    final shownAt = _indexOfCopy(songIds, before[i], copy);
    if (shownAt >= 0) return shownAt + 1;
  }
  return 0;
}

int _countOf(int songId, List<int> songIds, {required int end}) {
  var count = 0;
  for (var i = 0; i < end; i++) {
    if (songIds[i] == songId) count++;
  }
  return count;
}

/// The index of copy number [copy] (0 = the first) of [songId] in [songIds], or -1.
int _indexOfCopy(List<int> songIds, int songId, int copy) {
  var seen = 0;
  for (var i = 0; i < songIds.length; i++) {
    if (songIds[i] != songId) continue;
    if (seen == copy) return i;
    seen++;
  }
  return -1;
}

/// A list's rows with the In-list Undo strip put in: maps a list item index to a song index.
@immutable
class SongListWithStrip {
  const SongListWithStrip._(this.stripIndex, this.songCount);

  /// Reads [inListUndoProvider] for the list [listKey] showing [songIds].
  factory SongListWithStrip.of(WidgetRef ref, Object listKey, List<int> songIds) =>
      SongListWithStrip.from(ref.watch(inListUndoProvider), listKey, songIds);

  /// The list [listKey] showing [songIds] with [undo] (the strip showing now, if any).
  factory SongListWithStrip.from(InListUndo? undo, Object listKey, List<int> songIds) =>
      SongListWithStrip._(inListUndoIndex(undo, listKey, songIds), songIds.length);

  final int? stripIndex;
  final int songCount;

  int get itemCount => songCount + (stripIndex == null ? 0 : 1);

  bool isStrip(int itemIndex) => itemIndex == stripIndex;

  /// The song index of list item [itemIndex] (not the strip).
  int songIndex(int itemIndex) {
    final strip = stripIndex;
    return strip != null && itemIndex > strip ? itemIndex - 1 : itemIndex;
  }
}

/// The strip: "Deleted “Title”" · Undo, 10 s, waits while touched or focused. It grows from
/// the row's height (unless animations are off in Android's settings).
class InListUndoStrip extends ConsumerWidget {
  const InListUndoStrip({super.key, required this.undo});

  final InListUndo undo;

  static const double _height = 52;
  static const double _radius = 14;
  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    final strip = UndoCountdown(
      duration: AppMotion.deleteUndoInList,
      onTimeout: () => ref.read(inListUndoProvider.notifier).hide(only: undo),
      builder: (context, _) => Container(
        margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 2),
        padding: const EdgeInsetsDirectional.only(start: 14, end: AppSpacing.xs),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(_radius),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Icon(AppIcons.delete, size: _iconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text.rich(
                _stripSpan(l10n.deleteUndoStrip(undo.title), undo.title, colors),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            TextButton(
              onPressed: () {
                DoubleTapGuard.ignoreSecondTap(context);
                ref.read(inListUndoProvider.notifier).hide(only: undo);
                undo.onUndo();
              },
              child: Text(l10n.undo, semanticsLabel: l10n.deleteUndoButtonLabel(undo.title)),
            ),
          ],
        ),
      ),
    );
    return TweenAnimationBuilder<double>(
      key: ObjectKey(undo),
      tween: Tween(begin: isReduced ? _height : AppSizes.songRowMinHeight, end: _height),
      duration: isReduced ? Duration.zero : AppMotion.standard.settleDuration,
      curve: AppMotion.standard.curve,
      builder: (context, height, child) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: child,
      ),
      child: strip,
    );
  }
}

/// "Deleted “Title”" with the title in the normal text colour at weight 500 (design `.ut-strip b`).
TextSpan _stripSpan(String full, String title, ColorScheme colors) {
  final start = full.indexOf(title);
  if (start < 0) return TextSpan(text: full);
  return TextSpan(
    children: [
      TextSpan(text: full.substring(0, start)),
      TextSpan(
        text: title,
        style: TextStyle(fontWeight: FontWeight.w500, color: colors.onSurface),
      ),
      TextSpan(text: full.substring(start + title.length)),
    ],
  );
}
