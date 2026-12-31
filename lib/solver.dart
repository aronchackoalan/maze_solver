import 'dart:typed_data';
import 'package:collection/collection.dart';
import 'maze.dart';

enum Algo { bfs, dfs, astar }

class SearchResult {
  SearchResult(this.order, this.parent, this.found, this.end);
  final List<int> order;  // cells in the order they were expanded
  final Int32List parent; // -1 = never reached, start points to itself
  final bool found;
  final int end;

  List<int> path() {
    if (!found) return const [];
    final p = <int>[];
    for (var c = end;; c = parent[c]) {
      p.add(c);
      if (parent[c] == c) break;
    }
    return p.reversed.toList();
  }
}

SearchResult runSearch(Maze m, Algo a) => switch (a) {
      Algo.bfs => _bfs(m),
      Algo.dfs => _dfs(m),
      Algo.astar => _astar(m),
    };

Int32List _newParent(int n) => Int32List(n)..fillRange(0, n, -1);

SearchResult _bfs(Maze m) {
  final n = m.rows * m.cols;
  final parent = _newParent(n), queue = Int32List(n), nb = Int32List(4);
  final order = <int>[];
  var head = 0, tail = 0, found = false;
  parent[m.start] = m.start;
  queue[tail++] = m.start;
  while (head < tail) {
    final cur = queue[head++];
    order.add(cur);
    if (cur == m.end) { found = true; break; }
    final k = m.neighbors(cur, nb);
    for (var i = 0; i < k; i++) {
      if (parent[nb[i]] < 0) { parent[nb[i]] = cur; queue[tail++] = nb[i]; }
    }
  }
  return SearchResult(order, parent, found, m.end);
}

SearchResult _dfs(Maze m) {
  final n = m.rows * m.cols;
  final parent = _newParent(n), nb = Int32List(4);
  final order = <int>[], stack = <int>[m.start];
  var found = false;
  parent[m.start] = m.start;
  while (stack.isNotEmpty) {
    final cur = stack.removeLast();
    order.add(cur);
    if (cur == m.end) { found = true; break; }
    final k = m.neighbors(cur, nb);
    for (var i = 0; i < k; i++) {
      if (parent[nb[i]] < 0) { parent[nb[i]] = cur; stack.add(nb[i]); }
    }
  }
  return SearchResult(order, parent, found, m.end);
}

SearchResult _astar(Maze m) {
  final n = m.rows * m.cols;
  final parent = _newParent(n), nb = Int32List(4);
  final g = Int32List(n)..fillRange(0, n, 1 << 30);
  final closed = Uint8List(n);
  final order = <int>[];
  int h(int c) =>
      (c ~/ m.cols - m.end ~/ m.cols).abs() + (c % m.cols - m.end % m.cols).abs();

  // entries are (f, g, cell); ties prefer larger g
  final heap = HeapPriorityQueue<(int, int, int)>((a, b) {
    final c = a.$1.compareTo(b.$1);
    return c != 0 ? c : b.$2.compareTo(a.$2);
  });
  g[m.start] = 0;
  parent[m.start] = m.start;
  heap.add((h(m.start), 0, m.start));
  var found = false;
  while (heap.isNotEmpty) {
    final (_, gc, cur) = heap.removeFirst();
    if (closed[cur] == 1) continue; // stale entry
    closed[cur] = 1;
    order.add(cur);
    if (cur == m.end) { found = true; break; }
    final k = m.neighbors(cur, nb);
    for (var i = 0; i < k; i++) {
      final nx = nb[i], ng = gc + 1;
      if (ng < g[nx]) {
        g[nx] = ng;
        parent[nx] = cur;
        heap.add((ng + h(nx), ng, nx));
      }
    }
  }
  return SearchResult(order, parent, found, m.end);
}