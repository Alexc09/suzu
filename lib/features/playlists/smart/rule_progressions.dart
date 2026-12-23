import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_rows.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../data/chords/library_progressions_repository.dart'
    show hasProgressionsFailedProvider;
import '../../../data/chords/own_progression.dart';
import '../../../data/chords/own_progressions_repository.dart';
import '../../../data/smart_playlist_providers.dart';
import '../../../shared/song_lists/progression_pages.dart';
import '../../../shared/song_lists/progression_words.dart';
import 'rule_value_row.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';

/// The values of the rule "Chord progression": the user's own ones, each with an edit button, then those
/// that songs have, then "Add your own progression".
class RuleProgressions extends ConsumerStatefulWidget {
  const RuleProgressions({
    super.key,
    required this.library,
    required this.isLoading,
    required this.values,
    required this.wording,
    required this.picked,
    required this.onTap,
  });

  final SmartLibrary library;
  final bool isLoading;

  /// Those that songs have.
  final List<SmartValueCount> values;
  final SmartWording wording;

  /// Always listed, so they can be unticked, also when the user deleted one meanwhile.
  final List<String> picked;
  final ValueChanged<String> onTap;

  @override
  ConsumerState<RuleProgressions> createState() => _RuleProgressionsState();
}

class _RuleProgressionsState extends ConsumerState<RuleProgressions> {
  final ProgressionOrder _order = ProgressionOrder();

  /// The last message under the progressions. Its room stays when it goes: the sheet stands on the bottom
  /// of the screen, so without it all rows would move down.
  String? _lastMessage;

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) return const SizedBox.shrink();
    final l10n = widget.wording.l10n;
    final progressions = widget.library.progressions;
    final songCounts = {for (final value in widget.values) value.value: value.songCount};
    final own = {
      for (final progression
          in ref.watch(ownProgressionsProvider).value ?? const <OwnProgression>[])
        progression.id: progression,
    };
    final shown = _order.withNew(
      [
        // The songs lose a deleted one a moment later.
        for (final id in songCounts.keys)
          if (!isDeletedProgression(id, widget.wording.progressions)) id,
        ...widget.picked,
      ],
      all: widget.wording.progressions,
      songCounts: progressions.songCountsByName,
      lineOf: _labelOf,
    );
    final message = progressions.songsWithChordsCount == 0
        ? l10n.progressionNoChordsRule
        : progressionStateMessage(
            l10n,
            songsWithChordsCount: progressions.songsWithChordsCount,
            hasProgressions: shown.any((id) => !own.containsKey(id)),
            waitingSongCount: progressions.waitingSongIds.length,
            hasFailed: ref.watch(hasProgressionsFailedProvider),
          );
    if (message != null) _lastMessage = message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isNotEmpty)
          OptionList(
            top: AppSpacing.xs,
            bottom: 0,
            children: [
              for (final id in shown)
                _row(
                  l10n,
                  id,
                  isSongCountKnown(id, progressions, widget.wording.progressions)
                      ? songCounts[id] ?? 0
                      : null,
                  own: own[id],
                ),
            ],
          ),
        ActionRows(
          isInSheet: true,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm,
          children: [
            ActionRowButton(
              icon: AppIcons.add,
              title: l10n.progressionAddOwn,
              onTap: () => ref.read(progressionPagesProvider).openEditor(context),
            ),
          ],
        ),
        // Under the rows, as in Filter songs: they stay in place when it goes.
        if (_lastMessage case final lastMessage?)
          Visibility(
            visible: message != null,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: InfoLine(text: lastMessage),
          ),
      ],
    );
  }

  String _labelOf(String id) => widget.wording.valueLabel(SmartField.progression, id);

  /// [songCount]: null while nobody knows it.
  Widget _row(AppLocalizations l10n, String id, int? songCount, {required OwnProgression? own}) {
    final group = own != null
        ? l10n.progressionYours
        : isCommonLoop(id, widget.wording.progressions)
        ? l10n.progressionCommonLoop
        : null;
    final row = RuleValueRow(
      label: _labelOf(id),
      spokenLabel: widget.wording.spoken.valueLabel(SmartField.progression, id),
      sub: switch ((group, songCount)) {
        (final group?, final songCount?) => l10n.smartValueGroupSongs(group, songCount),
        (final group?, null) => group,
        (null, final songCount?) => l10n.smartValueSongs(songCount),
        // Keeps the line's room, so no row moves when the count comes.
        (null, null) => '',
      },
      isPicked: widget.picked.contains(id),
      onTap: () => widget.onTap(id),
    );
    if (own == null) return row;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: row),
          IconButton(
            tooltip: l10n.progressionEditOwn(own.name),
            onPressed: () => ref.read(progressionPagesProvider).openEditor(context, edited: own),
            icon: Icon(AppIcons.edit, color: context.colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
