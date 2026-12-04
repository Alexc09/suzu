import '../clock.dart';
import 'key_value_settings.dart';

/// Which sound mixes Home showed on which day, so a mix shown yesterday gets
/// the "shown yesterday" penalty today (docs/architecture.md › Data). Only
/// today and yesterday are kept. Days are local calendar days.
class ShownMixesStore {
  ShownMixesStore(this._settings, this._clock);

  final KeyValueSettings _settings;
  final Clock _clock;

  static const String shownByDayKey = 'home.mixesShownByDay';

  /// Records that Home showed [mixIndexes] today (added to earlier ones).
  Future<void> recordShown(Iterable<int> mixIndexes) async {
    final today = _clock();
    final byDay = await _shownByDay();
    final todayKey = dayKey(today);
    final yesterdayKey = dayKey(_dayBefore(today));
    await _settings.write(shownByDayKey, {
      yesterdayKey: ?byDay[yesterdayKey],
      todayKey: ({...?byDay[todayKey], ...mixIndexes}.toList()..sort()),
    });
  }

  /// Mixes Home showed yesterday.
  Future<Set<int>> shownYesterday() async =>
      (await _shownByDay())[dayKey(_dayBefore(_clock()))]?.toSet() ?? {};

  Future<bool> wasShownYesterday(int mixIndex) async =>
      (await shownYesterday()).contains(mixIndex);

  Future<Map<String, List<int>>> _shownByDay() async {
    final saved = await _settings.read(shownByDayKey);
    if (saved is! Map) return {};
    return {
      for (final MapEntry(:key, :value) in saved.entries)
        if (key is String && value is List)
          key: [for (final index in value) if (index is int) index],
    };
  }
}

/// "2026-12-04" for any time on that local day.
String dayKey(DateTime time) =>
    '${time.year.toString().padLeft(4, '0')}-'
    '${time.month.toString().padLeft(2, '0')}-'
    '${time.day.toString().padLeft(2, '0')}';

/// Calendar arithmetic, so a daylight-saving change never skips a day.
DateTime _dayBefore(DateTime time) =>
    DateTime(time.year, time.month, time.day - 1);
