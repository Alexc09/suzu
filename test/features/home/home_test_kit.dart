import 'package:flutter/widgets.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_library_links.dart';

/// One `playSongs` call as the fake host saw it.
typedef HomePlayCall = ({List<int> songIds, String listName, int startIndex});

/// Records what Home asks of the app, and names mixes `Short <title>` so tests can tell the
/// host's names from raw titles.
class FakeHomeHost implements HomeHost {
  final List<HomePlayCall> playCalls = [];
  final List<int> openedMixIndexes = [];
  final List<List<String>> namedTitles = [];
  int openAllMixesCount = 0;
  int chooseFolderCount = 0;
  int scanAgainCount = 0;
  int shuffleAllCount = 0;

  static String shortName(String title) => 'Short $title';

  @override
  Future<void> playSongs(List<int> songIds, {required String listName, int startIndex = 0}) async =>
      playCalls.add((songIds: songIds, listName: listName, startIndex: startIndex));

  @override
  List<String> mixExampleNames(List<String> exampleTitles) {
    namedTitles.add(exampleTitles);
    return [for (final title in exampleTitles) shortName(title)];
  }

  @override
  void openSoundMix(BuildContext context, int mixIndex) => openedMixIndexes.add(mixIndex);

  @override
  void openAllSoundMixes(BuildContext context) => openAllMixesCount++;

  @override
  void chooseMusicFolder(BuildContext context) => chooseFolderCount++;

  @override
  Future<void> scanAgain() async => scanAgainCount++;

  @override
  Future<void> shuffleWholeLibrary(BuildContext context) async => shuffleAllCount++;
}

/// Records which "Your library" tile opened what.
class FakeHomeLibraryLinks implements HomeLibraryLinks {
  int openFavouritesCount = 0;
  int openFoldersCount = 0;

  @override
  void openFavourites(BuildContext context) => openFavouritesCount++;

  @override
  void openFolders(BuildContext context) => openFoldersCount++;
}
