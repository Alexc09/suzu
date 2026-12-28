import 'desk_scene.dart';
import 'scenes/calm_scene.dart';
import 'scenes/cassette_scene.dart';
import 'scenes/computer_scene.dart';
import 'scenes/neon_scene.dart';
import 'scenes/radio_scene.dart';
import 'scenes/record_player_scene.dart';

/// Every scene of "Suzu on your desk", in the order of swiping. The first one shows on the first
/// opening, and when the saved one is not known.
const List<DeskScene> deskScenes = [
  recordPlayerScene,
  cassetteScene,
  radioScene,
  computerScene,
  neonScene,
  calmScene,
];
