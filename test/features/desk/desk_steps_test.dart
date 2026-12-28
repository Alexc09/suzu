import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_movement.dart';

void main() {
  testWidgets('takes no step while the app is in the background, and goes on after', (
    tester,
  ) async {
    var steps = 0;
    late double share;
    await tester.pumpWidget(
      DeskSteps(
        isMoving: true,
        period: const Duration(seconds: 10),
        stepsPerSecond: 10,
        builder: (_, listenable) {
          listenable.addListener(() {
            steps++;
            share = listenable.value;
          });
          return const SizedBox();
        },
      ),
    );

    /// Without a frame: in the background there is none either.
    Future<int> stepsInOneSecond() async {
      steps = 0;
      await tester.binding.delayed(const Duration(seconds: 1));
      return steps;
    }

    void goThrough(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    expect(await stepsInOneSecond(), 10);
    goThrough([AppLifecycleState.inactive]);
    expect(await stepsInOneSecond(), 10, reason: 'still in sight, under the notifications');
    goThrough([AppLifecycleState.hidden, AppLifecycleState.paused]);
    expect(await stepsInOneSecond(), 0);
    goThrough([AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
    expect(await stepsInOneSecond(), 10);
    expect(share, closeTo(0.3, 0.001), reason: 'from where it stood');
  });
}
