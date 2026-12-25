import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/app_languages.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../platform/providers.dart';

/// Tells Android the picked language (null: follow the phone) at the start and at each change, for
/// its notifications, widgets and Android Auto. Watched by the app's root.
final appLanguageSyncProvider = Provider<void>((ref) {
  final picked = ref.watch(appSettingsProvider.select((settings) => settings.appLanguage));
  final language = pickedAppLanguage(picked)?.toLanguageTag();
  unawaited(ref.watch(appLanguageServiceProvider).setAppLanguage(language));
});
