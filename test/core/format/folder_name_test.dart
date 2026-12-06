import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/format/folder_name.dart';

void main() {
  test('folderName drops the music root', () {
    expect(folderName('Music/Anime/OST/'), 'Anime/OST');
    expect(folderName('Music/'), '');
    expect(folderName('Music/K-Pop/'), 'K-Pop');
  });
}
