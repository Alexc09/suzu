import 'package:flutter/services.dart';

import 'app_language_service.dart';
import 'bridge/bridge.g.dart' as pg;

/// [AppLanguageService] backed by the Kotlin AppLanguageBridge.
class PigeonAppLanguageService implements AppLanguageService {
  PigeonAppLanguageService({pg.AppLanguageHostApi? hostApi})
    : _hostApi = hostApi ?? pg.AppLanguageHostApi();

  final pg.AppLanguageHostApi _hostApi;

  @override
  Future<void> setAppLanguage(String? languageTag) async {
    try {
      await _hostApi.setAppLanguage(languageTag);
    } on PlatformException {
      // Nothing answers on iOS, where no text is shown without Flutter, or while the screen closes;
      // the next start sends it again.
    }
  }
}
