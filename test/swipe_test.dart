import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infold/screens/game_screen.dart';

void main() {
  testWidgets('swiping across the board moves the player without error',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    final board = find.byType(CustomPaint).first;

    // A long horizontal drag should issue several grid steps.
    await tester.drag(board, const Offset(160, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);

    // And a vertical drag, to exercise the other axis.
    await tester.drag(board, const Offset(0, 160));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);

    expect(find.byType(GameScreen), findsOneWidget);
  });
}
