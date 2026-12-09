import 'effects_service.dart';
import 'last_value_stream.dart';
import 'models.dart';

/// In-memory [EffectsService]. Tests read [saved] and say what plays with [playSong].
class FakeEffectsService implements EffectsService {
  FakeEffectsService({this.effects = const SoundEffects()});

  SoundEffects effects;

  /// Every [save] call, in order.
  final List<SoundEffects> saved = [];
  final _isSongMono = LastValueStream(false);

  @override
  Future<SoundEffects> read() async => effects;

  @override
  Future<void> save(SoundEffects effects) async {
    saved.add(effects);
    this.effects = effects;
  }

  @override
  Stream<bool> get isSongMono => _isSongMono.stream;

  void playSong({required bool isMono}) => _isSongMono.add(isMono);

  void dispose() => _isSongMono.dispose();
}
