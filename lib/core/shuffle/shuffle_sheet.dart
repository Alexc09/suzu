import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../widgets/bottom_sheet_frame.dart';
import '../widgets/pill_button.dart';
import '../widgets/settings_group.dart';
import 'shuffle_choice.dart';

/// What the Shuffle sheet offers. The app works these out before it opens the sheet.
@immutable
class ShuffleSheetOptions {
  const ShuffleSheetOptions({
    required this.canUseSimilarityInList,
    required this.canUseSimilarityInLibrary,
    this.hasListScope = true,
    this.offersOff = false,
    this.currentKind = ShuffleKind.off,
  });

  /// "This playlist" and "Whole library" are offered. False when the list already is the whole
  /// library (the Library tab).
  final bool hasListScope;

  /// Queue and Now playing offer "Off"; a page's Shuffle button does not.
  final bool offersOff;

  /// The kind that is on now, marked with a tick.
  final ShuffleKind currentKind;

  /// At least one song of the list has AI tags.
  final bool canUseSimilarityInList;

  /// At least one song of the library has AI tags.
  final bool canUseSimilarityInLibrary;
}

/// Opens the Shuffle sheet. Returns the pick, or null when the sheet was closed.
Future<ShuffleChoice?> showShuffleSheet(
  BuildContext context,
  ShuffleSheetOptions options,
) => showAppBottomSheet<ShuffleChoice>(
  context: context,
  builder: (sheetContext) => ShuffleSheet(
    options: options,
    onChosen: (choice) => Navigator.of(sheetContext).pop(choice),
  ),
);

/// The Shuffle sheet (user decision 2026-12-04; built from shared parts until the design agent
/// delivers its own): the scope ("This playlist" or "Whole library") when there is a list, then
/// one row per kind. Tapping a row picks it with the scope shown.
class ShuffleSheet extends StatefulWidget {
  const ShuffleSheet({
    super.key,
    required this.options,
    required this.onChosen,
  });

  final ShuffleSheetOptions options;
  final ValueChanged<ShuffleChoice> onChosen;

  @override
  State<ShuffleSheet> createState() => _ShuffleSheetState();
}

class _ShuffleSheetState extends State<ShuffleSheet> {
  // Only which scope button is selected; nothing is played until a row is tapped.
  late ShuffleScope _scope = widget.options.hasListScope
      ? ShuffleScope.thisList
      : ShuffleScope.wholeLibrary;

  /// Material's opacity for disabled content.
  static const double _disabledOpacity = 0.38;

  bool get _canUseSimilarity => _scope == ShuffleScope.thisList
      ? widget.options.canUseSimilarityInList
      : widget.options.canUseSimilarityInLibrary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = widget.options;
    return BottomSheetFrame(
      title: l10n.shuffleTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (options.hasListScope)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                0,
                AppSpacing.textSide,
                AppSpacing.sm,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _scopeButton(
                    ShuffleScope.thisList,
                    l10n.shuffleScopeThisPlaylist,
                    AppIcons.playlistPlay,
                  ),
                  _scopeButton(
                    ShuffleScope.wholeLibrary,
                    l10n.shuffleScopeWholeLibrary,
                    AppIcons.libraryMusic,
                  ),
                ],
              ),
            ),
          if (options.offersOff)
            _kindRow(
              ShuffleKind.off,
              icon: AppIcons.queueMusic,
              title: l10n.shuffleKindOff,
              subtitle: l10n.shuffleKindOffDetail,
            ),
          _kindRow(
            ShuffleKind.random,
            icon: AppIcons.shuffle,
            title: l10n.shuffleKindRandom,
            subtitle: l10n.shuffleKindRandomDetail,
          ),
          _kindRow(
            ShuffleKind.similarity,
            icon: AppIcons.autoAwesome,
            title: l10n.shuffleKindSimilarity,
            subtitle: _canUseSimilarity
                ? l10n.shuffleKindSimilarityDetail
                : l10n.shuffleSimilarityNeedsTags,
            isEnabled: _canUseSimilarity,
          ),
        ],
      ),
    );
  }

  Widget _scopeButton(ShuffleScope scope, String label, IconData icon) {
    final isSelected = scope == _scope;
    return Semantics(
      selected: isSelected,
      child: PillButton(
        label: label,
        icon: isSelected ? AppIcons.check : icon,
        isSmall: true,
        style: isSelected ? PillButtonStyle.filled : PillButtonStyle.outline,
        onPressed: () => setState(() => _scope = scope),
      ),
    );
  }

  Widget _kindRow(
    ShuffleKind kind, {
    required IconData icon,
    required String title,
    required String subtitle,
    bool isEnabled = true,
  }) {
    final isCurrent = kind == widget.options.currentKind;
    final row = MergeSemantics(
      child: Semantics(
        selected: isCurrent,
        enabled: isEnabled,
        child: SettingsRow(
          icon: icon,
          title: title,
          subtitle: subtitle,
          trailing: isCurrent ? const Icon(AppIcons.check) : null,
          onTap: isEnabled
              ? () => widget.onChosen(ShuffleChoice(kind, _scope))
              : null,
        ),
      ),
    );
    return isEnabled ? row : Opacity(opacity: _disabledOpacity, child: row);
  }
}
