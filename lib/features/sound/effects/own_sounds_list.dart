import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/double_tap_guard.dart';
import '../../../core/widgets/even_button_row.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/sound/own_sounds.dart';
import '../../../shared/effects/effects_wording.dart';
import 'form_box.dart';
import 'own_sound_message.dart';
import 'own_sounds_view.dart';
import 'quiet_button.dart';
import 'sound_name_field.dart';
import 'tile_ground.dart';

/// All of Your sounds below each other, each with Rename and Delete.
class OwnSoundsList extends StatelessWidget {
  const OwnSoundsList({
    super.key,
    required this.sounds,
    required this.renamingId,
    required this.isLargeText,
  });

  final List<OwnSound> sounds;

  /// This one's row is a name field.
  final String? renamingId;
  final bool isLargeText;

  static const double _gap = 4;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.sm),
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: AppLocalizations.of(context).effectsYourSounds,
      child: Column(
        spacing: _gap,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final sound in sounds)
            if (sound.id == renamingId)
              _Renaming(key: ValueKey(sound.id), sound: sound, isLargeText: isLargeText)
            else
              _SoundRow(key: ValueKey(sound.id), sound: sound),
        ],
      ),
    ),
  );
}

class _SoundRow extends ConsumerWidget {
  const _SoundRow({super.key, required this.sound});

  final OwnSound sound;

  static const double _minHeight = 64;
  static const double _iconSize = 22;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(16, 6, 4, 6);

  /// At once, with Undo in place of a question.
  void _delete(BuildContext context, WidgetRef ref) {
    DoubleTapGuard.ignoreSecondTap(context);
    final undo = ref.read(ownSoundActionsProvider).delete(sound.id);
    final message = AppLocalizations.of(context).effectsSoundDeleted(sound.name);
    unawaited(showOwnSoundMessage(context, ref, message: message, undo: undo));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: _padding,
      decoration: BoxDecoration(
        color: TileGround.emptyColor(context),
        borderRadius: BorderRadius.circular(TileGround.radius),
      ),
      child: Row(
        children: [
          Icon(AppIcons.bookmark, size: _iconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sound.name,
                    style: AppEffectsText.tileName.copyWith(color: colors.onSurface),
                  ),
                  WholeWords(
                    child: Text(
                      EffectsWording(l10n).shortLine(sound.content),
                      style: AppEffectsText.barLine.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          _RowButton(
            icon: AppIcons.edit,
            label: l10n.effectsRenameLabel(sound.name),
            onTap: () => ref.read(ownSoundsViewProvider.notifier).rename(sound.id),
          ),
          const SizedBox(width: AppSpacing.xs),
          _RowButton(
            icon: AppIcons.delete,
            label: l10n.effectsDeleteLabel(sound.name),
            onTap: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}

class _RowButton extends StatelessWidget {
  const _RowButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  static const double _hoverOpacity = 0.08;

  @override
  Widget build(BuildContext context) {
    final ink = context.colors.onSurface;
    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
        overlay: focusOnlyOverlay(context, hover: ink.withValues(alpha: _hoverOpacity)),
        child: SizedBox.square(
          dimension: AppSizes.iconButton,
          child: Icon(icon, size: _SoundRow._iconSize, color: ink),
        ),
      ),
    );
  }
}

/// A row while its sound gets another name.
class _Renaming extends ConsumerStatefulWidget {
  const _Renaming({super.key, required this.sound, required this.isLargeText});

  final OwnSound sound;
  final bool isLargeText;

  @override
  ConsumerState<_Renaming> createState() => _RenamingState();
}

class _RenamingState extends ConsumerState<_Renaming> {
  late final _name = TextEditingController(text: widget.sound.name);
  final _field = GlobalKey<SoundNameFieldState>();

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(12, 24, 12, 4);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _close() {
    DoubleTapGuard.ignoreSecondTap(context);
    ref.read(ownSoundsViewProvider.notifier).stopRenaming();
  }

  void _rename() {
    final name = _field.currentState?.accept();
    if (name == null) return;
    _close();
    if (name == widget.sound.name) return;
    final undo = ref.read(ownSoundActionsProvider).rename(widget.sound.id, name);
    final message = AppLocalizations.of(context).effectsSoundRenamed(name);
    unawaited(showOwnSoundMessage(context, ref, message: message, undo: undo));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final buttons = [
      QuietButton.tonal(label: l10n.effectsCancel, isSmall: true, onTap: _close),
      QuietButton.filled(label: l10n.effectsRename, isSmall: true, onTap: _rename),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.effectsRenameLabel(widget.sound.name),
      child: FormBox(
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SoundNameField(
                key: _field,
                controller: _name,
                renamingId: widget.sound.id,
                onSubmitted: _rename,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (widget.isLargeText)
                EvenButtonRow(gap: AppSpacing.sm, children: buttons)
              else
                Wrap(alignment: WrapAlignment.end, spacing: AppSpacing.sm, children: buttons),
            ],
          ),
        ),
      ),
    );
  }
}
