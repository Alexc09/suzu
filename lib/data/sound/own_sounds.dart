import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'effects_controller.dart';

export 'own_sound.dart';

/// Takes back what it came with.
typedef UndoChange = void Function();

/// Save, rename and delete for "Your sounds". Each gives its Undo, which still works after the sheet
/// is closed.
class OwnSoundActions {
  OwnSoundActions(this._ref);

  final Ref _ref;

  EffectsController get _effects => _ref.read(effectsProvider.notifier);
  OwnSounds get _sounds => _ref.read(ownSoundsProvider);

  /// What is set becomes a new sound, which is then the picked one.
  UndoChange saveNew(String name) {
    final before = _effects.snapshot;
    final sound = OwnSound(id: _newId(), name: name, content: _effects.content);
    _effects.useSaved(sound);
    return () => _effects.putBack(before, sounds: _sounds.without(sound.id));
  }

  /// What is set replaces what the sound [id] had.
  UndoChange saveInto(String id) {
    final before = _effects.snapshot;
    final place = _sounds.placeOf(id);
    final old = _sounds.all[place];
    _effects.useSaved(old.withContent(_effects.content));
    return () => _effects.putBack(before, sounds: _sounds.withAt(place, old));
  }

  UndoChange rename(String id, String name) {
    final oldName = _sounds.byId(id)!.name;
    _rename(id, name);
    return () => _rename(id, oldName);
  }

  void _rename(String id, String name) {
    final sounds = _sounds;
    final sound = sounds.byId(id);
    // Gone by the time of an Undo: nothing to name.
    if (sound == null) return;
    _effects.changeOwnSounds(sounds.withAt(sounds.placeOf(id), sound.named(name)));
  }

  /// What plays stays as it is; it is only not saved any more.
  UndoChange delete(String id) {
    final place = _sounds.placeOf(id);
    final sound = _sounds.all[place];
    final wasInUse = _ref.read(effectsProvider).sourceId == id;
    _effects.changeOwnSounds(_sounds.without(id));
    return () {
      _effects.changeOwnSounds(_sounds.withAt(place, sound));
      if (wasInUse) _effects.recognise(id);
    };
  }

  /// From the time, so a deleted sound's id is not used again.
  String _newId() {
    var number = _ref.read(clockProvider)().microsecondsSinceEpoch;
    while (_sounds.byId('${OwnSound.idStart}$number') != null) {
      number++;
    }
    return '${OwnSound.idStart}$number';
  }
}

final ownSoundActionsProvider = Provider<OwnSoundActions>(OwnSoundActions.new);
