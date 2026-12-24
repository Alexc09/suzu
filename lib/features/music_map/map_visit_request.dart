import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks the map that is open to go to a neighbourhood, by its saved name ("Playing from" in Now
/// playing). A map that opens later does not take an old request: it gets the name from its route.
final mapVisitRequestProvider = NotifierProvider<MapVisitRequest, String?>(MapVisitRequest.new);

class MapVisitRequest extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String kindName) => state = kindName;

  /// The same neighbourhood can be asked for again after the user has left it.
  @override
  bool updateShouldNotify(String? previous, String? next) => true;
}
