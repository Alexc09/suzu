import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import 'song_file_name.dart';

/// "File name", with the ending fixed beside it (design tonal-bounce.css `.bn-field`). It grows to
/// three lines, so that "(Edited)" can be seen, and opens with the cursor at the end.
class SongFileNameBox extends StatefulWidget {
  const SongFileNameBox({
    super.key,
    required this.name,
    required this.extension,
    required this.problem,
    required this.freeName,
    required this.onChanged,
    required this.onSubmitted,
    required this.onUseFreeName,
  });

  final String name;

  /// Without its dot; null until the song was looked at.
  final String? extension;

  /// What is wrong with the name, in words.
  final String? problem;

  /// A free name to use in place of one that is taken.
  final String? freeName;
  final ValueChanged<String> onChanged;

  /// Enter.
  final VoidCallback onSubmitted;
  final VoidCallback onUseFreeName;

  @override
  State<SongFileNameBox> createState() => _SongFileNameBoxState();
}

class _SongFileNameBoxState extends State<SongFileNameBox> {
  late final TextEditingController _name = TextEditingController.fromValue(_atEnd(widget.name));

  static const int _mostLines = 3;

  /// Some more than the longest name, so that a too long one is explained and not cut off.
  static const int _mostTyped = songFileNameMaxCharacters + 20;

  /// Makes a box with one line 56 high.
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 18);
  static const double _helpTop = 4;
  static const double _helpHeight = 20;

  /// The line under the box stays in sight over the keyboard too.
  static const EdgeInsets _aroundCursor = EdgeInsets.fromLTRB(20, 28, 20, 60);

  static TextEditingValue _atEnd(String text) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  @override
  void didUpdateWidget(SongFileNameBox old) {
    super.didUpdateWidget(old);
    // The app filled in another name.
    if (widget.name != _name.text) _name.value = _atEnd(widget.name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurface);
    final extension = widget.extension;
    final freeName = widget.freeName;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            style: style,
            minLines: 1,
            maxLines: _mostLines,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              TextInputFormatter.withFunction(
                // As long as before, so the cursor stays where it is.
                (_, typed) => typed.copyWith(text: SongFileNameRules.onOneLine(typed.text)),
              ),
              LengthLimitingTextInputFormatter(_mostTyped),
            ],
            scrollPadding: _aroundCursor,
            // Without it, Enter would close the keyboard also for a name that is refused.
            onEditingComplete: () {},
            onSubmitted: (_) => widget.onSubmitted(),
            onChanged: widget.onChanged,
            decoration: InputDecoration(
              labelText: l10n.songFileName,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              contentPadding: _padding,
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
              ),
              suffix: extension == null
                  ? null
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
                      child: Text(
                        '.$extension',
                        style: style?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: _helpTop),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _helpHeight),
            child: Semantics(
              liveRegion: true,
              child: Text(
                widget.problem ?? '',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ),
          ),
          if (freeName != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: widget.onUseFreeName,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                ),
                child: Text(l10n.songFileUseName(freeName)),
              ),
            ),
        ],
      ),
    );
  }
}
