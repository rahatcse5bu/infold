import 'package:flutter_test/flutter_test.dart';
import 'package:infold/game/dungeon_room.dart';
import 'package:infold/game/game_controller.dart';

/// Every non-wall cell must be reachable from the player start, otherwise
/// boxes or shards could be stranded behind walls.
Set<Cell> _reachable(DungeonRoom room) {
  final seen = <Cell>{room.start};
  final queue = <Cell>[room.start];
  const dirs = [Cell(0, -1), Cell(0, 1), Cell(-1, 0), Cell(1, 0)];
  while (queue.isNotEmpty) {
    final c = queue.removeLast();
    for (final d in dirs) {
      final n = Cell(c.x + d.x, c.y + d.y);
      if (room.isWalkable(n) && seen.add(n)) queue.add(n);
    }
  }
  return seen;
}

void main() {
  test('room generation is deterministic for a given path', () {
    final a = DungeonRoom.generate([1, 0, 2]);
    final b = DungeonRoom.generate([1, 0, 2]);
    expect(a.grid, equals(b.grid));
    expect(a.boxes, equals(b.boxes));
    expect(a.shard, equals(b.shard));
  });

  test('root room has no up-portal; nested rooms always do', () {
    expect(DungeonRoom.generate([]).up, isNull);
    expect(DungeonRoom.generate([0]).up, isNotNull);
    expect(DungeonRoom.generate([3, 1]).up, isNotNull);
  });

  test('every room offers at least one box to fold into', () {
    for (final path in [<int>[], [0], [1, 1], [2, 0, 1]]) {
      expect(DungeonRoom.generate(path).boxes, isNotEmpty,
          reason: 'path $path');
    }
  });

  test('start, boxes, up and shard all sit on reachable cells', () {
    for (final path in [<int>[], [0], [1, 0], [0, 2, 1]]) {
      final room = DungeonRoom.generate(path);
      final reach = _reachable(room);
      expect(reach.contains(room.start), isTrue);
      for (final b in room.boxes) {
        expect(reach.contains(b), isTrue, reason: 'box $b in $path');
      }
      if (room.up != null) expect(reach.contains(room.up), isTrue);
      if (room.shard != null) expect(reach.contains(room.shard), isTrue);
    }
  });

  test('folding into a box then back out returns to the same room', () {
    final c = GameController();
    expect(c.depth, 0);
    final beforeKey = c.room.key;
    final boxCell = c.room.boxes.first;

    // Step the player next to and onto the box.
    _walkTo(c, boxCell);
    expect(c.depth, 1, reason: 'should have folded inward');

    // Walk onto the up-portal to fold back out.
    final up = c.room.up!;
    _walkTo(c, up);
    expect(c.depth, 0);
    expect(c.room.key, beforeKey);
    expect(c.player, c.room.boxes.first); // reappear on the box we entered
  });

  test('the fractal contains at least the goal number of shards', () {
    // Breadth-first sweep of the recursion tree, bounded, counting rooms
    // that hold a shard — proves the game is winnable.
    var found = 0;
    final frontier = <List<int>>[[]];
    var visited = 0;
    while (frontier.isNotEmpty && found < GameController.goal && visited < 400) {
      final path = frontier.removeAt(0);
      visited++;
      final room = DungeonRoom.generate(path);
      if (room.shard != null) found++;
      if (path.length < 4) {
        for (int i = 0; i < room.boxes.length; i++) {
          frontier.add([...path, i]);
        }
      }
    }
    expect(found, greaterThanOrEqualTo(GameController.goal));
  });
}

/// Greedily BFS-walks the controller's player to [target] within the current
/// room, issuing real move() calls (so box/up/shard tiles trigger normally).
void _walkTo(GameController c, Cell target) {
  final room = c.room;
  final prev = <Cell, Cell>{};
  final start = c.player;
  final queue = <Cell>[start];
  final seen = <Cell>{start};
  const dirs = [Cell(0, -1), Cell(0, 1), Cell(-1, 0), Cell(1, 0)];
  while (queue.isNotEmpty) {
    final cur = queue.removeAt(0);
    if (cur == target) break;
    for (final d in dirs) {
      final n = Cell(cur.x + d.x, cur.y + d.y);
      if (room.inBounds(n) &&
          room.grid[n.y][n.x] != Tile.wall &&
          seen.add(n)) {
        prev[n] = cur;
        queue.add(n);
      }
    }
  }
  final steps = <Cell>[];
  var cur = target;
  while (cur != start) {
    steps.add(cur);
    cur = prev[cur]!;
  }
  for (final step in steps.reversed) {
    c.move(step.x - c.player.x, step.y - c.player.y);
    if (c.transition != TransitionKind.none) {
      c.clearTransition(); // simulate the view finishing the zoom
      break;
    }
  }
}
