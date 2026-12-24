import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/map_parts_store.dart';
import 'package:music_player/data/settings/settings_store.dart';

void main() {
  MapPartsStore storeOn(InMemorySettingsStore settings) =>
      MapPartsStore(KeyValueSettings(settings));

  test('the parts are saved by name and survive a restart', () async {
    final settings = InMemorySettingsStore();
    expect(await storeOn(settings).read(), isEmpty);
    await storeOn(settings).save([MapKind('Latin---Salsa'), MapKind('Latin---Tango')]);
    expect(settings.saved, {
      'musicMap.parts': ['Latin---Salsa', 'Latin---Tango'],
    });
    expect(await storeOn(settings).read(), [MapKind('Latin---Salsa'), MapKind('Latin---Tango')]);
  });

  test('unknown names, the nine kinds and a damaged value are left out', () async {
    for (final (saved, parts) in [
      (['polkaTown', 'Rock---Punk', 'Rock', 7], [MapKind('Rock---Punk')]),
      ('Rock---Punk', <MapKind>[]),
    ]) {
      final settings = InMemorySettingsStore({MapPartsStore.partsKey: saved});
      expect(await storeOn(settings).read(), parts);
    }
  });
}
