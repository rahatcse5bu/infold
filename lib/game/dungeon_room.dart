import 'dart:math';

/// The kinds of tiles that make up a room grid.
enum Tile { floor, wall, box, up, shard, exit }

/// A single coordinate on the room grid.
class Cell {
  final int x;
  final int y;
  const Cell(this.x, this.y);

  @override
  bool operator ==(Object other) =>
      other is Cell && other.x == x && other.y == y;

  @override
  int get hashCode => x * 73856093 ^ y * 19349663;

  @override
  String toString() => '($x,$y)';
}

/// A procedurally generated dungeon room.
///
/// Every room is fully determined by the recursion [path] that led to it, so a
/// room always looks identical when re-entered. This is what makes the fractal
/// world both infinite and stable.
class DungeonRoom {
  static const int size = 11;

  final List<int> path; // which box was entered at each level of depth
  final List<List<Tile>> grid;
  final Cell start; // where the player appears when entering from above
  final Cell? up; // portal back to the parent room (null only at the root)
  final List<Cell> boxes; // descend points; index == position in this list
  final Cell? shard; // optional collectible for this room

  int get depth => path.length;

  const DungeonRoom._({
    required this.path,
    required this.grid,
    required this.start,
    required this.up,
    required this.boxes,
    required this.shard,
  });

  Tile tileAt(Cell c) => grid[c.y][c.x];

  bool inBounds(Cell c) =>
      c.x >= 0 && c.y >= 0 && c.x < size && c.y < size;

  bool isWalkable(Cell c) => inBounds(c) && grid[c.y][c.x] != Tile.wall;

  /// Index of the box at [c], or -1 if none.
  int boxIndexAt(Cell c) => boxes.indexOf(c);

  /// Derive a stable seed from the recursion path. Kept within 31 bits so the
  /// arithmetic is identical on native and on the web (JS) backend.
  static int _seedFor(List<int> path) {
    int h = 5381 + path.length;
    for (final p in path) {
      h = ((h << 5) + h + (p + 1)) & 0x7FFFFFFF; // h * 33 + c
    }
    return h;
  }

  /// Generate (or regenerate) the room reached by [path].
  factory DungeonRoom.generate(List<int> path) {
    final rng = Random(_seedFor(path));
    final depth = path.length;

    // Start with solid walls; we will carve out a connected cavern.
    final grid = List.generate(
      size,
      (_) => List.filled(size, Tile.wall),
      growable: false,
    );

    // Randomized flood-carve from the centre guarantees a connected space.
    final start = const Cell(size ~/ 2, size ~/ 2);
    final carved = <Cell>{};
    final frontier = <Cell>[start];
    carved.add(start);
    // Open density grows slightly with depth so deeper rooms feel different.
    final openTarget = 42 + rng.nextInt(18) + min(depth, 6);
    const dirs = [Cell(0, -1), Cell(0, 1), Cell(-1, 0), Cell(1, 0)];
    while (frontier.isNotEmpty && carved.length < openTarget) {
      final i = rng.nextInt(frontier.length);
      final c = frontier.removeAt(i);
      for (final d in [...dirs]..shuffle(rng)) {
        final n = Cell(c.x + d.x, c.y + d.y);
        if (n.x <= 0 || n.y <= 0 || n.x >= size - 1 || n.y >= size - 1) {
          continue;
        }
        if (carved.add(n)) frontier.add(n);
      }
    }
    for (final c in carved) {
      grid[c.y][c.x] = Tile.floor;
    }

    final open = carved.toList()..sort((a, b) => _dist(a, start) - _dist(b, start));

    // Up-portal: nearest open cell to the start (skip the root room).
    Cell? up;
    if (depth > 0) {
      up = open.firstWhere((c) => c != start, orElse: () => start);
      grid[up.y][up.x] = Tile.up;
    }

    // Boxes: scatter a few descend points on the cells furthest from start.
    final reserved = <Cell>{start, ?up};
    final far = open.reversed.where((c) => !reserved.contains(c)).toList();
    final boxCount = 2 + rng.nextInt(3); // 2..4 boxes -> infinite branching
    final boxes = <Cell>[];
    for (final c in far) {
      if (boxes.length >= boxCount) break;
      // Keep boxes spaced apart so rooms read clearly.
      if (boxes.every((b) => _dist(b, c) > 2)) {
        boxes.add(c);
        reserved.add(c);
        grid[c.y][c.x] = Tile.box;
      }
    }

    // Shard: many — but not all — rooms hold one collectible.
    Cell? shard;
    if (rng.nextInt(100) < 55) {
      final candidates =
          open.where((c) => !reserved.contains(c)).toList();
      if (candidates.isNotEmpty) {
        shard = candidates[rng.nextInt(candidates.length)];
        grid[shard.y][shard.x] = Tile.shard;
      }
    }

    return DungeonRoom._(
      path: List.unmodifiable(path),
      grid: grid,
      start: start,
      up: up,
      boxes: List.unmodifiable(boxes),
      shard: shard,
    );
  }

  static int _dist(Cell a, Cell b) =>
      (a.x - b.x).abs() + (a.y - b.y).abs();

  /// Stable identifier for a room, used to remember collected shards.
  static String keyFor(List<int> path) => path.join('.');
  String get key => keyFor(path);
}
