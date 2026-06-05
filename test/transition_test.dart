import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infold/game/dungeon_room.dart';
import 'package:infold/screens/game_screen.dart';

/// Drives a real fold-in (descend) through the widget and pumps the zoom
/// transition frame by frame, asserting nothing throws while mounting it.
void main() {
  testWidgets('descending into a box renders the transition without error',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pump();

    // The root room is deterministic; walk the known route to its first box.
    final room = DungeonRoom.generate(const []);
    final route = _route(room, room.start, room.boxes.first);
    expect(route, isNotEmpty);

    final keys = {
      const Cell(0, -1): LogicalKeyboardKey.arrowUp,
      const Cell(0, 1): LogicalKeyboardKey.arrowDown,
      const Cell(-1, 0): LogicalKeyboardKey.arrowLeft,
      const Cell(1, 0): LogicalKeyboardKey.arrowRight,
    };

    for (final step in route) {
      await tester.sendKeyEvent(keys[step]!);
      await tester.pump(const Duration(milliseconds: 16));
    }

    // Pump through the 340ms zoom transition (do NOT pumpAndSettle — the glow
    // pulse animates forever and would hang it).
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    expect(tester.takeException(), isNull);
    // We should now be one level deeper.
    expect(find.text('1'), findsWidgets);
  });
}

List<Cell> _route(DungeonRoom room, Cell from, Cell to) {
  final prev = <Cell, Cell>{};
  final queue = <Cell>[from];
  final seen = <Cell>{from};
  const dirs = [Cell(0, -1), Cell(0, 1), Cell(-1, 0), Cell(1, 0)];
  while (queue.isNotEmpty) {
    final c = queue.removeAt(0);
    if (c == to) break;
    for (final d in dirs) {
      final n = Cell(c.x + d.x, c.y + d.y);
      if (room.inBounds(n) && room.grid[n.y][n.x] != Tile.wall && seen.add(n)) {
        prev[n] = c;
        queue.add(n);
      }
    }
  }
  final steps = <Cell>[];
  var cur = to;
  while (cur != from) {
    final p = prev[cur]!;
    steps.add(Cell(cur.x - p.x, cur.y - p.y));
    cur = p;
  }
  return steps.reversed.toList();
}
