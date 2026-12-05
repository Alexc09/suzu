import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/key_value_settings.dart';
import '../settings/settings_providers.dart';

/// The user's lyrics switches.
@immutable
class LyricsSettings {
  const LyricsSettings({
    this.isOnlineLookupOn = false,
    this.showsTranslation = true,
    this.isKaraokeWordByWord = true,
  });

  static const LyricsSettings defaults = LyricsSettings();

  /// LRCLIB lookups: the only use of the internet, so off until the user turns it on.
  final bool isOnlineLookupOn;

  /// Show a line's translation under it, when the lyrics have one.
  final bool showsTranslation;

  /// Fill words one by one as they are sung (when the lyrics have word timings); off lights
  /// whole lines.
  final bool isKaraokeWordByWord;

  LyricsSettings copyWith({
    bool? isOnlineLookupOn,
    bool? showsTranslation,
    bool? isKaraokeWordByWord,
  }) => LyricsSettings(
    isOnlineLookupOn: isOnlineLookupOn ?? this.isOnlineLookupOn,
    showsTranslation: showsTranslation ?? this.showsTranslation,
    isKaraokeWordByWord: isKaraokeWordByWord ?? this.isKaraokeWordByWord,
  );

  @override
  bool operator ==(Object other) =>
      other is LyricsSettings &&
      other.isOnlineLookupOn == isOnlineLookupOn &&
      other.showsTranslation == showsTranslation &&
      other.isKaraokeWordByWord == isKaraokeWordByWord;

  @override
  int get hashCode => Object.hash(isOnlineLookupOn, showsTranslation, isKaraokeWordByWord);

  @override
  String toString() =>
      'LyricsSettings(online: $isOnlineLookupOn, translation: $showsTranslation, '
      'karaoke: $isKaraokeWordByWord)';
}

/// Saves [LyricsSettings] in the app's settings file. A missing or wrong-type value reads as its
/// default.
class LyricsSettingsStore {
  LyricsSettingsStore(this._settings);

  final KeyValueSettings _settings;

  static const String onlineLookupKey = 'lyrics.onlineLookup';
  static const String showTranslationKey = 'lyrics.showTranslation';
  static const String karaokeWordByWordKey = 'lyrics.karaokeWordByWord';

  Future<LyricsSettings> read() async {
    const defaults = LyricsSettings.defaults;
    Future<bool> flag(String key, bool fallback) async {
      final value = await _settings.read(key);
      return value is bool ? value : fallback;
    }

    return LyricsSettings(
      isOnlineLookupOn: await flag(onlineLookupKey, defaults.isOnlineLookupOn),
      showsTranslation: await flag(showTranslationKey, defaults.showsTranslation),
      isKaraokeWordByWord: await flag(karaokeWordByWordKey, defaults.isKaraokeWordByWord),
    );
  }

  Future<void> save(LyricsSettings value) => _settings.writeAll({
    onlineLookupKey: value.isOnlineLookupOn,
    showTranslationKey: value.showsTranslation,
    karaokeWordByWordKey: value.isKaraokeWordByWord,
  });
}

final lyricsSettingsStoreProvider = Provider<LyricsSettingsStore>(
  (ref) => LyricsSettingsStore(ref.watch(keyValueSettingsProvider)),
);

/// The lyrics switches, for Now playing (Karaoke and Translation chips) and Settings. The
/// defaults until the saved values are read.
class LyricsSettingsController extends Notifier<LyricsSettings> {
  late Future<void> _restoring;

  @override
  LyricsSettings build() {
    _restoring = _restore();
    return LyricsSettings.defaults;
  }

  Future<void> _restore() async {
    final saved = await ref.read(lyricsSettingsStoreProvider).read();
    if (ref.mounted) state = saved;
  }

  Future<void> setOnlineLookup(bool isOn) => _change((s) => s.copyWith(isOnlineLookupOn: isOn));

  Future<void> setShowTranslation(bool isOn) =>
      _change((s) => s.copyWith(showsTranslation: isOn));

  Future<void> setKaraokeWordByWord(bool isOn) =>
      _change((s) => s.copyWith(isKaraokeWordByWord: isOn));

  /// Waits for the saved values first, so a change made at start never saves the defaults over
  /// the user's other switches.
  Future<void> _change(LyricsSettings Function(LyricsSettings) update) async {
    await _restoring;
    if (!ref.mounted) return;
    final next = update(state);
    state = next;
    await ref.read(lyricsSettingsStoreProvider).save(next);
  }
}

final lyricsSettingsProvider = NotifierProvider<LyricsSettingsController, LyricsSettings>(
  LyricsSettingsController.new,
);
