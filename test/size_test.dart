import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infold/screens/game_screen.dart';

void main() {
  for (final size in [const Size(320, 480), const Size(280, 360), const Size(800, 200)]) {
    testWidgets('renders at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: GameScreen()));
      await tester.pump(const Duration(milliseconds: 50));
      final ex = tester.takeException();
      expect(ex, isNull, reason: 'exception at $size: $ex');
    });
  }
}
