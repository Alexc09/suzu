import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/config/tuning.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/effects/effects_wording.dart';
import 'form_above_keyboard.dart';
import 'sound_name_rules.dart';

/// [renamingId]'s own name is free for it.
SoundNameRules soundNameRules(WidgetRef ref, AppLocalizations l10n, {String? renamingId}) {
  final tuning = ref.read(tuningProvider).effects;
  final wording = EffectsWording(l10n);
  return SoundNameRules(
    ownNames: [
      for (final sound in ref.read(ownSoundsProvider).all)
        if (sound.id != renamingId) sound.name,
    ],
    readyMadeNames: [for (final sound in tuning.readyMade) wording.readyMadeName(sound.id)],
    mostLength: tuning.mostNameLength,
  );
}

/// The name of one of Your sounds, for saving and renaming. It opens with the keyboard and the whole
/// name selected, so typing replaces it. As the keyboard opens, the buttons of its form come into sight
/// too ([showFormFrom]); after that the user scrolls. A used name shows while typing, an empty one only on
/// [SoundNameFieldState.accept].
class SoundNameField extends ConsumerStatefulWidget {
  const SoundNameField({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.renamingId,
    this.focusAfter = Duration.zero,
  });

  final TextEditingController controller;

  /// The keyboard opens after this, once the form around the field has grown open: both at once
  /// made the opening judder.
  final Duration focusAfter;

  /// Enter.
  final VoidCallback onSubmitted;
  final String? renamingId;

  @override
  ConsumerState<SoundNameField> createState() => SoundNameFieldState();
}

class SoundNameFieldState extends ConsumerState<SoundNameField> with WidgetsBindingObserver {
  final _focus = FocusNode();
  Timer? _focusLater;

  /// The name that was refused, until it is changed.
  String? _refused;

  /// The sheet takes it out of its [MediaQuery], so it is read from the view.
  double _keyboardHeight = 0;

  /// Makes the field 56 high.
  static const EdgeInsets _fieldPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 18);
  static const double _helpTop = 4;
  static const double _helpHeight = 20;

  /// The line under the field stays in sight over the keyboard too.
  static const EdgeInsets _aroundCaret = EdgeInsets.fromLTRB(20, 28, 20, 60);

  @override
  void initState() {
    super.initState();
    final name = widget.controller.text;
    widget.controller.selection = TextSelection(baseOffset: 0, extentOffset: name.length);
    // Both before the text field's own, which then finds its cursor in sight and scrolls no more.
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(_showForm);
    if (widget.focusAfter == Duration.zero) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    } else {
      _focusLater = Timer(widget.focusAfter, () {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardHeight = View.of(context).viewInsets.bottom;
  }

  /// Comes with every frame while the keyboard slides in.
  @override
  void didChangeMetrics() {
    final before = _keyboardHeight;
    _keyboardHeight = View.of(context).viewInsets.bottom;
    if (_keyboardHeight <= before || !_focus.hasFocus) return;
    keepFormAboveKeyboard(context);
    _showForm();
  }

  void _showForm() {
    if (!_focus.hasFocus || _keyboardHeight == 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showFormFrom(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusLater?.cancel();
    _focus.dispose();
    super.dispose();
  }

  /// Also brings a field that has the focus back into sight, with the keyboard if Back closed it: the
  /// field keeps its focus then, and asking for the focus again would not open it.
  void focus() {
    if (!_focus.hasFocus) {
      _focus.requestFocus();
      return;
    }
    _showForm();
    _focus.context!.findAncestorStateOfType<EditableTextState>()!.requestKeyboard();
  }

  SoundNameProblem? get _problem => soundNameRules(
    ref,
    AppLocalizations.of(context),
    renamingId: widget.renamingId,
  ).problemOf(widget.controller.text);

  /// The name as it will be saved, or null after saying why it can't be.
  String? accept() {
    if (_problem == null) return SoundNameRules.tidy(widget.controller.text);
    setState(() => _refused = widget.controller.text);
    focus();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tuning = ref.watch(tuningProvider).effects;
    ref.watch(ownSoundsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: widget.controller,
          focusNode: _focus,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.onSurface),
          inputFormatters: [LengthLimitingTextInputFormatter(tuning.mostNameLength)],
          textInputAction: TextInputAction.done,
          scrollPadding: _aroundCaret,
          // Without it, Enter would close the keyboard also for a name that is refused.
          onEditingComplete: () {},
          onSubmitted: (_) => widget.onSubmitted(),
          decoration: InputDecoration(
            labelText: l10n.effectsSoundName,
            contentPadding: _fieldPadding,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.cover)),
            ),
          ),
        ),
        const SizedBox(height: _helpTop),
        ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => _help(context, l10n, tuning),
        ),
      ],
    );
  }

  Widget _help(BuildContext context, AppLocalizations l10n, EffectsTuning tuning) {
    final colors = context.colors;
    final typed = widget.controller.text;
    final length = SoundNameRules.lengthOf(typed);
    final error = switch (_problem) {
      OwnSoundNameTaken(:final name) => l10n.effectsNameTaken(name),
      ReadyMadeSoundName(:final name) => l10n.effectsNameReadyMade(name),
      EmptySoundName() when typed == _refused => l10n.effectsNameEmpty,
      _ => null,
    };
    final isLongest = length >= tuning.mostNameLength;
    final note = error ?? (isLongest ? l10n.effectsNameLongest(tuning.mostNameLength) : '');
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _helpHeight),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                note,
                style: AppEffectsText.settingsNote.copyWith(
                  color: error == null ? colors.onSurfaceVariant : colors.error,
                ),
              ),
            ),
          ),
          if (length >= tuning.nameCountFrom)
            Text(
              l10n.effectsNameCount(length, tuning.mostNameLength),
              style: AppEffectsText.nameCount.copyWith(color: colors.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
