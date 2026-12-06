import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/undo_snackbar.dart';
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
  SoundActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  SoundViewModel get _viewModel => ref.read(soundViewModelProvider.notifier);
  SoundPageState get _state => ref.read(soundViewModelProvider);
  AppLocalizations get _l10n => AppLocalizations.of(context);
  SoundFormat get _format => SoundFormat(_l10n);

  void _snack(String message, {SoundUndo? undo}) {
    final viewModel = _viewModel;
    showAppSnackBar(
      context,
      message: message,
      onUndo: undo == null ? null : () => viewModel.undo(undo),
    );
  }

  /// A short tick when a level lands on 0 (spec "EQ slider": snaps to 0 with a short haptic).
  static void tickIfZero(double before, double after) {
    if (after == 0 && before != 0) HapticFeedback.selectionClick();
  }

  void setEqOn(bool isOn) {
    HapticFeedback.selectionClick();
    _viewModel.setEqOn(isOn);
  }

  void addPoint(double hz, double db) {
    if (_viewModel.addPoint(hz, db)) {
      HapticFeedback.selectionClick();
    } else {
      _snack(_l10n.soundMaxPoints(ref.read(tuningProvider).sound.maxPoints));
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
    final undo = _viewModel.lowerPreamp();
    final sound = _state.selectedOutput?.sound;
    if (undo == null || sound == null) return;
    _snack(_l10n.soundPreampLowered(_format.signed(EqMath.preampOf(sound))), undo: undo);
  }

  void removeAutoEq() => _snack(_l10n.soundCorrectionRemoved, undo: _viewModel.removeAutoEq());

  Future<void> openAutoEq() async {
    final output = _state.selectedOutput;
    if (output == null) return;
    final model = await showAutoEqSheet(
      context,
      outputName: _format.outputName(output),
      appliedId: output.sound.autoEqId,
    );
    if (model == null || !context.mounted || model.id == output.sound.autoEqId) return;
    final undo = _viewModel.applyAutoEq(model);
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
  void announceNewDevice(SoundOutput output) {
    showAppSnackBar(
      context,
      message: _l10n.soundNewDevice(_format.outputName(output)),
      actionLabel: _l10n.soundCopySettings,
      onUndo: () => openCopySettings(output.id),
    );
  }

  Future<void> openCopySettings(String toId) async {
    final sound = _state.sound;
    final target = sound?.outputById(toId);
    if (sound == null || target == null) return;
    final fromId = await showCopySettingsSheet(
      context,
      sound: sound,
      target: target,
      targets: ref.read(tuningProvider).sound.loudnessTargetsLufs,
    );
    final from = fromId == null ? null : sound.outputById(fromId);
    if (from == null || !context.mounted) return;
    final undo = _viewModel.copySettings(fromId: from.id, toId: toId);
    _snack(_l10n.soundCopied(_format.outputName(from), _format.outputName(target)), undo: undo);
  }

  /// The output menu (page bar ⋮, or press and hold a device chip): Reset, and Forget for a
  /// Bluetooth or other device that does not play now.
  Future<void> showOutputMenu(SoundOutput output, BuildContext anchor) async {
    final box = anchor.findRenderObject()! as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero, ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );
    final canForget = !output.isFixed && output.id != _state.sound?.activeOutputId;
    final picked = await showMenu<_OutputMenuItem>(
      context: context,
      position: position,
      items: [
        _menuItem(_OutputMenuItem.reset, AppIcons.restartAlt, _l10n.soundResetOutput),
        if (canForget)
          _menuItem(_OutputMenuItem.forget, AppIcons.bluetoothDisabled, _l10n.soundForgetDevice),
      ],
    );
    if (!context.mounted) return;
    switch (picked) {
      case _OutputMenuItem.reset:
        resetOutput(output);
      case _OutputMenuItem.forget:
        await forgetOutput(output);
      case null:
        break;
    }
  }

  PopupMenuItem<_OutputMenuItem> _menuItem(_OutputMenuItem item, IconData icon, String label) =>
      PopupMenuItem(
        value: item,
        child: Row(children: [Icon(icon), const SizedBox(width: 12), Text(label)]),
      );
}

enum _OutputMenuItem { reset, forget }
