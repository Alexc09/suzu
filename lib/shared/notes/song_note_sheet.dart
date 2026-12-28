import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/song_note_providers.dart' show maxNoteLength;

/// What the user chose in [SongNoteSheet].
sealed class SongNoteAnswer {
  const SongNoteAnswer();
}

class SaveSongNote extends SongNoteAnswer {
  const SaveSongNote(this.words);

  final String words;
}

class DeleteSongNote extends SongNoteAnswer {
  const DeleteSongNote();
}

/// "Add a note", or "Change note" for a song with one (design tonal-memories.js `openNote`). Closes
/// with a [SongNoteAnswer]; with null after Cancel, or Save without a change.
class SongNoteSheet extends StatefulWidget {
  const SongNoteSheet({super.key, required this.songLine, this.words, this.writtenAt});

  /// The song's title and artist.
  final String songLine;

  /// The note to change, and when it was written. Null for a new one.
  final String? words;
  final DateTime? writtenAt;

  @override
  State<SongNoteSheet> createState() => _SongNoteSheetState();
}

class _SongNoteSheetState extends State<SongNoteSheet> {
  // The cursor stands after the last word.
  late final TextEditingController _words = TextEditingController.fromValue(
    TextEditingValue(
      text: widget.words ?? '',
      selection: TextSelection.collapsed(offset: widget.words?.length ?? 0),
    ),
  );
  bool _showEmpty = false;

  static const int _fewestLines = 3;
  static const int _mostLines = 6;

  /// The lines under the box stay in sight over the keyboard too.
  static const EdgeInsets _aroundCursor = EdgeInsets.fromLTRB(20, 28, 20, 60);
  static const EdgeInsets _boxPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 14);
  static const EdgeInsets _helpPadding = EdgeInsets.fromLTRB(AppSpacing.xl, 6, AppSpacing.xl, 0);

  /// `.pl-err`: its room is there before it shows, so nothing moves.
  static const EdgeInsets _errorPadding = EdgeInsets.fromLTRB(AppSpacing.xl, 4, AppSpacing.xl, 0);
  static const double _errorHeight = 20;

  static final RegExp _spaces = RegExp(r'\s+');
  static final RegExp _lineBreak = RegExp(r'[\r\n]');

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _save() {
    final typed = _words.text.replaceAll(_spaces, ' ').trim();
    if (typed.isEmpty) {
      setState(() => _showEmpty = true);
      return;
    }
    if (typed == widget.words) return closeOwnRoute(context);
    // The iPhone's keyboard may go over the limit while it puts a word together.
    closeOwnRoute<SongNoteAnswer>(
      context,
      SaveSongNote(typed.characters.take(maxNoteLength).toString().trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNew = widget.words == null;
    return BottomSheetFrame(
      title: isNew ? l10n.songNoteAdd : l10n.songNoteChange,
      subtitle: widget.songLine,
      keepsEndInView: true,
      footer: SheetActions(
        children: [
          if (!isNew) _deleteButton(l10n),
          PillButton(
            label: l10n.songNoteCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => closeOwnRoute(context),
          ),
          PillButton(label: l10n.songNoteSave, onPressed: _save),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
            child: _box(l10n),
          ),
          Padding(padding: _helpPadding, child: _helpAndCount(l10n)),
          Padding(padding: _errorPadding, child: _error(l10n)),
        ],
      ),
    );
  }

  Widget _box(AppLocalizations l10n) => TextField(
    controller: _words,
    autofocus: true,
    minLines: _fewestLines,
    maxLines: _mostLines,
    // Enter saves; a note is one paragraph, also when it is pasted.
    keyboardType: TextInputType.text,
    textInputAction: TextInputAction.done,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [
      // As long as before, so the cursor stays where it is.
      TextInputFormatter.withFunction(
        (_, typed) => typed.copyWith(text: typed.text.replaceAll(_lineBreak, ' ')),
      ),
    ],
    maxLength: maxNoteLength,
    buildCounter: (_, {required currentLength, required isFocused, required maxLength}) => null,
    scrollPadding: _aroundCursor,
    // Without it, Enter would close the keyboard also for an empty note.
    onEditingComplete: () {},
    onSubmitted: (_) => _save(),
    onChanged: (_) => setState(() => _showEmpty = false),
    decoration: InputDecoration(
      labelText: l10n.songNoteField,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintText: l10n.songNoteHint,
      hintMaxLines: _fewestLines,
      contentPadding: _boxPadding,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
      ),
    ),
  );

  Widget _helpAndCount(AppLocalizations l10n) {
    final writtenAt = widget.writtenAt;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    final typed = _words.text.characters.length;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: Text(
            writtenAt == null
                ? l10n.songNoteHelp
                : l10n.songNoteHelpWritten(DateFormat.yMMMMd(locale).format(writtenAt)),
            style: style,
          ),
        ),
        Text(
          l10n.songNoteCount(typed, maxNoteLength),
          style: style?.copyWith(fontFeatures: AppFonts.tabularFigures),
          semanticsLabel: MaterialLocalizations.of(
            context,
          ).remainingTextFieldCharacterCount((maxNoteLength - typed).clamp(0, maxNoteLength)),
        ),
      ],
    );
  }

  Widget _error(AppLocalizations l10n) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _errorHeight),
    child: Semantics(
      liveRegion: true,
      child: Text(
        _showEmpty ? l10n.songNoteEmpty : '',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.colors.error),
      ),
    ),
  );

  Widget _deleteButton(AppLocalizations l10n) => TextButton(
    onPressed: () => closeOwnRoute<SongNoteAnswer>(context, const DeleteSongNote()),
    style: TextButton.styleFrom(
      foregroundColor: context.colors.error,
      minimumSize: const Size(0, AppSizes.pillButtonHeight),
    ),
    child: Text(l10n.songNoteDelete, textAlign: TextAlign.center),
  );
}
