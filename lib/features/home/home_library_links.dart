import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where Home's "Your library" tiles go in other features, filled in by the app: the Favourites
/// list (Playlists) and Library › Folders. Features never import each other, so this seam stands
/// in (CODING_STANDARDS §1). Kept apart from [HomeHost] so the app's player adapter stays as is.
abstract interface class HomeLibraryLinks {
  /// Opens the Favourites list.
  void openFavourites(BuildContext context);

  /// Switches to the Library tab and shows its Folders.
  void openFolders(BuildContext context);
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
}

final homeLibraryLinksProvider = Provider<HomeLibraryLinks>(
  (ref) => const UnwiredHomeLibraryLinks(),
);
