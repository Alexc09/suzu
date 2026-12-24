import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Home's "Your library" needs from other features, filled in by the app: where the tiles go
/// (the Favourites list and Library › Folders) and the card of the music map. Features never import each other, so this seam stands
/// in (CODING_STANDARDS §1). Kept apart from [HomeHost] so the app's player adapter stays as is.
abstract interface class HomeLibraryLinks {
  /// Opens the Favourites list.
  void openFavourites(BuildContext context);

  /// Switches to the Library tab and shows its Folders.
  void openFolders(BuildContext context);

  /// The card under the tiles that opens the music map.
  Widget musicMapCard({required bool hasAnalysedSongs});
}

/// Fails loudly until the app wires the real links.
class UnwiredHomeLibraryLinks implements HomeLibraryLinks {
  const UnwiredHomeLibraryLinks();

  static Never _unwired() =>
      throw StateError('homeLibraryLinksProvider is not wired: override it in lib/app.');

  @override
  void openFavourites(BuildContext context) => _unwired();

  @override
  void openFolders(BuildContext context) => _unwired();

  @override
  Widget musicMapCard({required bool hasAnalysedSongs}) => _unwired();
}

final homeLibraryLinksProvider = Provider<HomeLibraryLinks>(
  (ref) => const UnwiredHomeLibraryLinks(),
);
