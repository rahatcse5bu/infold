import 'package:flutter/foundation.dart';

import 'dungeon_room.dart';

enum TransitionKind { none, descend, ascend }

/// Holds and mutates all game state: where the player is, how deep the
/// recursion has gone, and which shards have been collected.
class GameController extends ChangeNotifier {
  static const int goal = 8;

  late DungeonRoom room;
  late Cell player;
  Cell facing = const Cell(0, 1);
  bool won = false;
  int steps = 0;
  int deepest = 0;

  // Collected shards are remembered by the room they belonged to, so a room
  // never hands out the same shard twice.
  final Set<String> _collected = <String>{};

  // The view reads these to animate the zoom between recursion levels.
  TransitionKind transition = TransitionKind.none;
  Cell? transitionFocus;
  DungeonRoom? previousRoom;

  GameController() {
    newGame();
  }

  int get shardsCollected => _collected.length;
  List<int> get path => room.path;
  int get depth => room.depth;

  /// True when this room still has an uncollected shard.
  bool get hasShardHere =>
      room.shard != null && !_collected.contains(room.key);

  void newGame() {
    _collected.clear();
    won = false;
    steps = 0;
    deepest = 0;
    room = DungeonRoom.generate(const []);
    player = room.start;
    facing = const Cell(0, 1);
    transition = TransitionKind.none;
    transitionFocus = null;
    previousRoom = null;
    notifyListeners();
  }

  void clearTransition() {
    transition = TransitionKind.none;
    transitionFocus = null;
    previousRoom = null;
    notifyListeners();
  }

  /// Attempt to move the player by (dx, dy). Triggers descend / ascend /
  /// collect depending on the destination tile.
  void move(int dx, int dy) {
    if (won || transition != TransitionKind.none) return;
    facing = Cell(dx, dy);
    final target = Cell(player.x + dx, player.y + dy);
    if (!room.isWalkable(target)) {
      notifyListeners(); // still update facing
      return;
    }

    final tile = room.tileAt(target);
    switch (tile) {
      case Tile.box:
        _descend(room.boxIndexAt(target), target);
        return;
      case Tile.up:
        _ascend(target);
        return;
      case Tile.shard:
        if (!_collected.contains(room.key)) {
          _collected.add(room.key);
          if (_collected.length >= goal) won = true;
        }
        player = target;
        steps++;
        notifyListeners();
        return;
      case Tile.floor:
      case Tile.wall:
      case Tile.exit:
        player = target;
        steps++;
        notifyListeners();
        return;
    }
  }

  void _descend(int boxIndex, Cell boxCell) {
    if (boxIndex < 0) return;
    previousRoom = room;
    transitionFocus = boxCell;
    transition = TransitionKind.descend;
    room = DungeonRoom.generate([...room.path, boxIndex]);
    player = room.start;
    steps++;
    if (room.depth > deepest) deepest = room.depth;
    notifyListeners();
  }

  void _ascend(Cell upCell) {
    if (room.path.isEmpty) return;
    final cameFrom = room.path.last;
    previousRoom = room;
    transitionFocus = upCell;
    transition = TransitionKind.ascend;
    final parentPath = room.path.sublist(0, room.path.length - 1);
    room = DungeonRoom.generate(parentPath);
    // Reappear standing on the box we originally entered.
    player = (cameFrom < room.boxes.length)
        ? room.boxes[cameFrom]
        : room.start;
    steps++;
    notifyListeners();
  }
}
