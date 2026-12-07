import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('a mix with no singing reads "no singing", not "0 with singing" (R1-D12)', () {
    expect(l10n.mixMeta(5, 0), '5 songs · no singing');
    expect(l10n.mixesPageMeta(5, 0), '5 songs · no singing · picked by sound');
  });

  test('a mix with singing shows the count', () {
    expect(l10n.mixMeta(5, 1), '5 songs · 1 with singing');
    expect(l10n.mixesPageMeta(5, 1), '5 songs · 1 with singing · picked by sound');
  });
}
