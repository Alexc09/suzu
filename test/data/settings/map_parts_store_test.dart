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

  test('what is seen is only added to, and keeps names of other versions', () async {
    final settings = InMemorySettingsStore({
      MapPartsStore.seenKey: ['polkaTown', 'Latin---Salsa'],
    });
    final store = storeOn(settings);
    await store.addSeen([MapKind('Latin---Tango'), MapKind('Latin---Salsa')]);
    await store.save([MapKind('Rock---Punk')], seen: [MapKind('Rock---Punk')]);
    await store.save([]);
    expect(settings.saved[MapPartsStore.seenKey], [
      'polkaTown',
      'Latin---Salsa',
      'Latin---Tango',
      'Rock---Punk',
    ]);
  });

  test('nothing seen is not the same as never saved; a damaged value is never saved', () async {
    for (final (saved, seen) in [
      (null, null),
      ('Rock---Punk', null),
      (<Object?>[], <MapKind>{}),
      (['Rock---Punk', 7], {MapKind('Rock---Punk')}),
    ]) {
      final settings = InMemorySettingsStore({MapPartsStore.seenKey: ?saved});
      expect(await storeOn(settings).readSeen(), seen);
    }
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
