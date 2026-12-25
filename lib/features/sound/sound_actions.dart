import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_menu.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/config/tuning.dart';
import '../../data/providers.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'autoeq_sheet.dart';
import 'copy_settings_sheet.dart';
import 'sound_format.dart';
import 'sound_view_model.dart';

/// The Sound page's taps that need a sheet, a menu or a snackbar with Undo. The view model does
/// the work; this only asks and tells.
class SoundActions {
  SoundActions(this._pageContext)
    : context = Navigator.of(_pageContext).context,
      _container = ProviderScope.containerOf(_pageContext, listen: false);

  final BuildContext _pageContext;

  /// The navigator's, which stays when the page closes, as the messages do.
  final BuildContext context;
  final ProviderContainer _container;

  SoundViewModel get _viewModel => _container.read(soundViewModelProvider.notifier);
  SoundPageState get _state => _container.read(soundViewModelProvider);
  AppLocalizations get _l10n => AppLocalizations.of(context);
  SoundFormat get _format => SoundFormat(_l10n);

  void _snack(String message, {SoundUndo? undo}) =>
      showAppSnackBar(context, message: message, onUndo: undo == null ? null : () => _undo(undo));

  /// On the page's state of now: the page can have been closed, or opened again, since the message
  /// came up. Without a page the state lives only until the Undo is saved.
  Future<void> _undo(SoundUndo undo) async {
    final pageState = _container.listen(soundViewModelProvider, (_, _) {});
    try {
      await _viewModel.undo(undo);
    } finally {
      pageState.close();
    }
  }

  /// A short tick when a level lands on 0 (spec "EQ slider": snaps to 0 with a short haptic).
  static void tickIfZero(double before, double after) {
    if (after == 0 && before != 0) HapticFeedback.selectionClick();
  }

  void setEqOn(bool isOn) {
    HapticFeedback.selectionClick();
    _viewModel.setEqOn(isOn);
  }

  /// The points and slider levels the user set by hand can come back; a ready-made preset is only
  /// a tap away.
  void choosePreset(String presetId) {
    final before = _state.selectedOutput?.sound.preset;
    final undo = _viewModel.choosePreset(presetId);
    if (undo == null || before == null || !SoundTuning.isCustom(before)) return;
    showAppSnackBar(
      context,
      message: _l10n.soundPresetReplacedCustom(_format.presetName(presetId)),
      onUndo: () => _undo(undo),
    );
  }

  void addPoint(double hz, double db) {
    if (_viewModel.addPoint(hz, db)) {
      HapticFeedback.selectionClick();
    } else {
      _snack(_l10n.soundMaxPoints(_container.read(tuningProvider).sound.maxPoints));
    }
  }

  void movePoint(int index, double hz, double db) {
    final before = _state.selectedOutput?.sound.points[index].gainDb ?? 0;
    _viewModel.movePoint(index, hz, db);
    final after = _state.selectedOutput?.sound.points[index].gainDb ?? 0;
    tickIfZero(before, after);
  }

  void removePoint(int index) =>
      _snack(_l10n.soundPointRemoved, undo: _viewModel.removePoint(index));

  void lowerPreamp() {
    DoubleTapGuard.ignoreSecondTap(context);
    final undo = _viewModel.lowerPreamp();
    final sound = _state.selectedOutput?.sound;
    if (undo == null || sound == null) return;
    _snack(_l10n.soundPreampLowered(_format.signed(EqMath.preampOf(sound))), undo: undo);
  }

  void removeAutoEq() {
    DoubleTapGuard.ignoreSecondTap(context);
    _snack(_l10n.soundCorrectionRemoved, undo: _viewModel.removeAutoEq());
  }

  Future<void> openAutoEq() async {
    final output = _state.selectedOutput;
    if (output == null) return;
    final model = await showAutoEqSheet(
      context,
      outputName: _format.outputName(output),
      appliedId: output.sound.autoEqId,
    );
    if (model == null || !context.mounted || model.id == output.sound.autoEqId) return;
    final undo = _viewModel.applyAutoEq(model, outputId: output.id);
    // The output was forgotten meanwhile.
    if (undo == null) return;
    _snack(_l10n.soundAutoEqOn(_format.outputName(output), model.name), undo: undo);
  }

  void resetOutput(SoundOutput output) => _snack(
    _l10n.soundResetDone(_format.outputName(output)),
    undo: _viewModel.resetOutput(output.id),
  );

  Future<void> forgetOutput(SoundOutput output) async {
    final name = _format.outputName(output);
    final undo = await _viewModel.forgetOutput(output.id);
    if (!context.mounted) return;
    _snack(undo == null ? _l10n.soundForgetRefused(name) : _l10n.soundForgot(name), undo: undo);
  }

  /// "`device` connected. It starts flat, with its own settings." with Copy settings.
  /// The page's state is kept until the message has gone and its sheet is done, so Copy settings
  /// also works after the page has closed.
  Future<void> announceNewDevice(SoundOutput output) async {
    final pageState = _container.listen(soundViewModelProvider, (_, _) {});
    Future<void>? copying;
    final message = showAppSnackBar(
      context,
      message: _l10n.soundNewDevice(_format.outputName(output)),

      action: (
        label: _l10n.soundCopySettings,
        onPressed: () => copying = openCopySettings(output.id),
      ),
    );
    try {
      await message.closed;
      await copying;
    } finally {
      pageState.close();
    }
  }

  Future<void> openCopySettings(String toId) async {
    final sound = _state.sound;
    final target = sound?.outputById(toId);
    if (sound == null || target == null) return;
    final fromId = await showCopySettingsSheet(
      context,
      sound: sound,
      target: target,
      targets: _container.read(tuningProvider).sound.loudnessTargetsLufs,
    );
    final from = fromId == null ? null : sound.outputById(fromId);
    if (from == null || !context.mounted) return;
    final undo = _viewModel.copySettings(fromId: from.id, toId: toId);
    _snack(_l10n.soundCopied(_format.outputName(from), _format.outputName(target)), undo: undo);
  }

  /// The output menu (page bar ⋮, or press and hold a device chip): Reset, and Forget for a
  /// Bluetooth or other device that does not play now.
  Future<void> showOutputMenu(SoundOutput output, BuildContext anchor) {
    final canForget = !output.isFixed && output.id != _state.sound?.activeOutputId;
    return showAppMenu(anchor, [
      AppMenuItem(
        icon: AppIcons.restartAlt,
        label: _l10n.soundResetOutput,
        onSelected: () {
          if (_pageContext.mounted) resetOutput(output);
        },
      ),
      if (canForget)
        AppMenuItem(
          icon: AppIcons.bluetoothDisabled,
          label: _l10n.soundForgetDevice,
          onSelected: () {
            if (_pageContext.mounted) unawaited(forgetOutput(output));
          },
        ),
    ]);
  }
}
