import 'app_language_service.dart';

/// In-memory [AppLanguageService].
class FakeAppLanguageService implements AppLanguageService {
  /// Every tag sent, the last one last.
  final List<String?> sent = [];

  @override
  Future<void> setAppLanguage(String? languageTag) async => sent.add(languageTag);
}
