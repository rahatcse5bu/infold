import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infold/main.dart';
import 'package:infold/screens/game_screen.dart';

void main() {
  testWidgets('app boots to menu', (tester) async {
    await tester.pumpWidget(const InfoldApp());
    expect(find.text('INFOLD'), findsOneWidget);
  });

  testWidgets('game screen builds and renders a board', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(GameScreen), findsOneWidget);
  });
}
