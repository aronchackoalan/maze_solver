import 'dart:math';
import 'dart:typed_data';

class Maze {
  Maze(this.rows, this.cols, this.open, this.start, this.end);
  final int rows, cols;
  final Uint8List open; // 1 = open, 0 = wall
  int start, end;       // flat indexes

  int neighbors(int cur, Int32List out) {
    final r = cur ~/ cols, c = cur - r * cols;
    var n = 0;
    if (r > 0 && open[cur - cols] == 1) out[n++] = cur - cols;
    if (r < rows - 1 && open[cur + cols] == 1) out[n++] = cur + cols;
    if (c > 0 && open[cur - 1] == 1) out[n++] = cur - 1;
    if (c < cols - 1 && open[cur + 1] == 1) out[n++] = cur + 1;
    return n;
  }

  static int _odd(int n) => n.clamp(5, 61).toInt() | 1; // clamp, then force odd

  static Maze generate(int rows, int cols, [Random? rng]) {
    rng ??= Random();
    rows = _odd(rows);
    cols = _odd(cols);
    final open = Uint8List(rows * cols);
    int idx(int r, int c) => r * cols + c;

    open[idx(1, 1)] = 1;
    final stack = <int>[idx(1, 1)];
    const dirs = [[-2, 0], [2, 0], [0, -2], [0, 2]];
    while (stack.isNotEmpty) {
      final cur = stack.last;
      final r = cur ~/ cols, c = cur % cols;
      final options = <List<int>>[];
      for (final d in dirs) {
        final nr = r + d[0], nc = c + d[1];
        if (nr > 0 && nr < rows - 1 && nc > 0 && nc < cols - 1 &&
            open[idx(nr, nc)] == 0) {
          options.add([nr, nc, d[0], d[1]]);
        }
      }
      if (options.isEmpty) {
        stack.removeLast(); // dead end: backtrack
        continue;
      }
      final o = options[rng.nextInt(options.length)];
      open[idx(r + o[2] ~/ 2, c + o[3] ~/ 2)] = 1; // knock down wall between
      open[idx(o[0], o[1])] = 1;
      stack.add(idx(o[0], o[1]));
    }

    // a few extra openings so there is more than one route
    for (var i = 0; i < (rows * cols * 0.03).floor(); i++) {
      open[idx(1 + rng.nextInt(rows - 2), 1 + rng.nextInt(cols - 2))] = 1;
    }

    final cells = [for (var i = 0; i < open.length; i++) if (open[i] == 1) i];
    int pick() => cells[rng!.nextInt(cells.length)];
    int dist(int a, int b) =>
        (a ~/ cols - b ~/ cols).abs() + (a % cols - b % cols).abs();
    final s = pick();
    var e = pick();
    final minSep = max(4, (rows + cols) ~/ 4);
    for (var t = 0; t < 30 && dist(s, e) < minSep; t++) {
      e = pick();
    }
    return Maze(rows, cols, open, s, e);
  }
}