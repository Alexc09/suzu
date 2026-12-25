/// The language of the texts Android shows for the app: notifications, widgets and Android Auto.
abstract interface class AppLanguageService {
  /// [languageTag]: the one picked in the app ("de"); null follows the phone.
  Future<void> setAppLanguage(String? languageTag);
}
