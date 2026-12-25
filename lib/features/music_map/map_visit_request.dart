import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks the map that is open to go to a neighbourhood or a walk, by the key of the list that is
/// playing ("Playing from" in Now playing). A map that opens later does not take an old request: it
/// gets the key from its route.
final mapVisitRequestProvider = NotifierProvider<MapVisitRequest, String?>(MapVisitRequest.new);

class MapVisitRequest extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String listKey) => state = listKey;

  /// The same place can be asked for again after the user has left it.
  @override
  bool updateShouldNotify(String? previous, String? next) => true;
}
