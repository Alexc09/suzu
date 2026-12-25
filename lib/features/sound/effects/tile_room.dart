import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/config/tuning.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../shared/effects/effects_wording.dart';
import 'effect_settings_control.dart';

/// Filter's type, one of `FilterCutoff`'s: its tile's words depend on it.
int filterTypeOf(SoundEffects effects, EffectsTuning tuning) =>
    (effects.settings[EffectSetting.filterType] ??
            tuning.settingOf(EffectSetting.filterType).standard)
        .round();

/// How the small tiles lie: how many in a row, and how far their amounts keep from the settings
/// icon.
typedef TilePlan = ({int columns, double clearance});

/// Whether the words of the small tiles fit. An amount is never cut, shrunk or broken inside a
/// word, so tiles too narrow for their longest words get fewer in a row. It goes by the longest
/// amount a tile can show, not the one it shows now: no tile moves while a finger drags.
class TileRoom {
  TileRoom(BuildContext context, this._tuning)
    : _wording = EffectsWording(AppLocalizations.of(context)),
      _scaler = MediaQuery.textScalerOf(context),
      _direction = Directionality.of(context),
      _base = DefaultTextStyle.of(context).style,
      _isBold = MediaQuery.boldTextOf(context);

  static const double sidePadding = 14;
  static const double iconSize = 22;

  /// Between the icon and the amount.
  static const double gap = 8;

  /// Between Filter's name and its amount beside it, at the least.
  static const double leastFilterGap = 4;

  final EffectsTuning _tuning;
  final EffectsWording _wording;
  final TextScaler _scaler;
  final TextDirection _direction;
  final TextStyle _base;
  final bool _isBold;

  /// At most [most] in a row of [width], [tileGap] apart.
  TilePlan planFor(
    List<SoundEffect> effects, {
    required double width,
    required double tileGap,
    required int most,
  }) {
    for (var columns = most; columns > 1; columns--) {
      final tileWidth = (width - (columns - 1) * tileGap) / columns;
      // One left alone in the last row fills it.
      final sharing = effects.length % columns == 1 ? effects.take(effects.length - 1) : effects;
      for (final clearance in const [
        EffectSettingsControl.clearance,
        EffectSettingsControl.leastClearance,
      ]) {
        if (sharing.every((effect) => _fits(effect, tileWidth, clearance))) {
          return (columns: columns, clearance: clearance);
        }
      }
    }
    return (columns: 1, clearance: EffectSettingsControl.clearance);
  }

  /// Filter's longest amount of [filterType] fits beside its name, on one line.
  bool isFilterOnOneLine(double tileWidth, int filterType) {
    final amounts = [
      for (var amount = 0; amount <= _mostPercent; amount += _tuning.step)
        _wording.amount(SoundEffect.filter, amount, filterType: filterType),
    ];
    final name = _widest([_wording.nameOf(SoundEffect.filter)], AppEffectsText.tileName);
    return name + leastFilterGap + _widest(amounts, AppEffectsText.tileAmountOn) <=
        tileWidth - 2 * sidePadding;
  }

  /// Reverb's name stands whole beside its icon and its longest amount, in a tile of [tileWidth].
  bool isReverbOnOneLine(double tileWidth) {
    final range = _tuning.rangeOf(SoundEffect.reverb);
    final amounts = [
      for (final amount in {range.min, 0, range.max}) _wording.amount(SoundEffect.reverb, amount),
    ];
    final words = _wording.nameOf(SoundEffect.reverb).split(_space);
    return sidePadding +
            iconSize +
            gap +
            _widest(words, AppEffectsText.tileName) +
            gap +
            _widest(amounts, AppEffectsText.tileAmountOn) +
            EffectSettingsControl.faceEnd <=
        tileWidth;
  }

  static const int _mostPercent = 100;
  static final RegExp _space = RegExp(r'\s+');

  bool _fits(SoundEffect effect, double tileWidth, double clearance) {
    final nameWords = _wording.nameOf(effect).split(_space);
    if (_widest(nameWords, AppEffectsText.tileName) > tileWidth - 2 * sidePadding) return false;
    // Its amount is not in the icon's row.
    if (effect == SoundEffect.filter) return true;
    final range = _tuning.rangeOf(effect);
    final amountWords = [
      for (final amount in {range.min, 0, range.max})
        ..._wording.amount(effect, amount).split(_space),
    ];
    final room =
        tileWidth - sidePadding - iconSize - gap - EffectSettingsControl.faceEndWith(clearance);
    return _widest(amountWords, AppEffectsText.tileAmountOn) <= room;
  }

  double _widest(Iterable<String> texts, TextStyle style) {
    final merged = _base.merge(style).copyWith(fontWeight: _isBold ? FontWeight.bold : null);
    var widest = 0.0;
    for (final text in texts) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: merged),
        textDirection: _direction,
        textScaler: _scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return widest;
  }
}
