import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'maze.dart';

class MazePainter extends CustomPainter {
  MazePainter(this.maze, this.cellState, Listenable repaint)
      : super(repaint: repaint);
  final Maze maze;
  final Uint8List cellState; // 0 none, 1 explored, 2 path

  static const _wall = Color(0xFF2A3140), _open = Color(0xFF171C25),
      _explored = Color(0xFF1F5B63), _path = Color(0xFFF0A63C),
      _start = Color(0xFF52E07A), _end = Color(0xFFFF5E6C);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = min(size.width / maze.cols, size.height / maze.rows);
    final ox = (size.width - cell * maze.cols) / 2;
    final oy = (size.height - cell * maze.rows) / 2;
    final paint = Paint();
    for (var r = 0; r < maze.rows; r++) {
      for (var c = 0; c < maze.cols; c++) {
        final i = r * maze.cols + c;
        paint.color = i == maze.start ? _start
            : i == maze.end ? _end
            : cellState[i] == 2 ? _path
            : cellState[i] == 1 ? _explored
            : maze.open[i] == 1 ? _open : _wall;
        // +0.5 avoids hairline seams between cells
        canvas.drawRect(
            Rect.fromLTWH(ox + c * cell, oy + r * cell, cell + 0.5, cell + 0.5),
            paint);
      }
    }
  }

  @override
  bool shouldRepaint(MazePainter old) =>
      old.maze != maze || old.cellState != cellState;
}