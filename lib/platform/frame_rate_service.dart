/// How often the phone draws the app. Android lowers it while little moves, and a page that slides
/// then starts at the low rate unless a finger is on the screen.
abstract interface class FrameRateService {
  /// Asks for the display's highest rate, until [giveRateBack] or for 2 seconds at most; asking
  /// again starts the 2 seconds again.
  Future<void> wishHighRate();

  /// Leaves the rate to Android again.
  Future<void> giveRateBack();
}
