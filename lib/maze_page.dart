import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:image_picker/image_picker.dart';
import 'image_parser.dart';
import 'maze.dart';
import 'maze_painter.dart';
import 'solver.dart';

class MazePage extends StatefulWidget {
  const MazePage({super.key});
  @override
  State<MazePage> createState() => _MazePageState();
}

class _MazePageState extends State<MazePage>
    with SingleTickerProviderStateMixin {
  late Maze _maze = Maze.generate(21, 31);
  late Uint8List _cellState = Uint8List(_maze.rows * _maze.cols);
  final _repaint = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_onTick);

  Algo _algo = Algo.bfs;
  double _rows = 21, _cols = 31, _speed = 6;
  SearchResult? _result;
  List<int> _path = const [];
  int _i = 0;
  bool _drawingPath = false;
  String _status = '// generate a maze, then hit solve';

  @override
  void dispose() {
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  void _setMaze(Maze m, [String? status]) {
    _ticker.stop();
    setState(() {
      _maze = m;
      _cellState = Uint8List(m.rows * m.cols);
      _status = status ?? '// maze ready, hit solve';
    });
  }

  void _solve() {
    _ticker.stop();
    _cellState.fillRange(0, _cellState.length, 0);
    final r = runSearch(_maze, _algo);
    _result = r;
    _path = r.path();
    _i = 0;
    _drawingPath = false;
    setState(() => _status = '// running ${_algo.name.toUpperCase()}...');
    _ticker.start();
  }

  void _onTick(Duration _) {
    final r = _result!;
    final perFrame = 1 << (_speed.round() - 1); // speed 1..10 -> 1..512 cells/frame
    if (!_drawingPath) {
      final stop = min(_i + perFrame, r.order.length);
      for (; _i < stop; _i++) {
        _cellState[r.order[_i]] = 1;
      }
      if (_i >= r.order.length) {
        _drawingPath = true;
        _i = 0;
      }
    } else {
      final stop = min(_i + perFrame, _path.length);
      for (; _i < stop; _i++) {
        _cellState[_path[_i]] = 2;
      }
      if (_i >= _path.length) {
        _ticker.stop();
        setState(() => _status = r.found
            ? '// solved: ${_path.length} steps, ${r.order.length} cells explored'
            : '// no path exists (${r.order.length} cells explored)');
      }
    }
    _repaint.value++;
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _status = '// parsing image...');
    final maze = await compute(
        parseMazeImage, MazeImageRequest(bytes, style: MazeStyle.blocks));
    if (!mounted) return;
    if (maze == null) {
      setState(() => _status = '// could not read that maze image');
    } else {
      _setMaze(maze, '// loaded ${maze.rows}x${maze.cols} maze from image');
    }
  }

  Widget _slider(String label, double v, double lo, double hi,
          ValueChanged<double> onChanged, {int? divisions}) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Text(label),
        SizedBox(
            width: 140,
            child: Slider(
                value: v, min: lo, max: hi, divisions: divisions,
                onChanged: onChanged)),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MAZE::SOLVER')),
      body: Column(children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CustomPaint(
                size: Size.infinite,
                painter: MazePainter(_maze, _cellState, _repaint)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 12, runSpacing: 4,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DropdownButton<Algo>(
                value: _algo,
                items: [
                  for (final a in Algo.values)
                    DropdownMenuItem(value: a, child: Text(a.name.toUpperCase()))
                ],
                onChanged: (a) => setState(() => _algo = a!),
              ),
              FilledButton(
                  onPressed: () => _setMaze(
                      Maze.generate(_rows.round(), _cols.round())),
                  child: const Text('New maze')),
              FilledButton(onPressed: _solve, child: const Text('Solve')),
              OutlinedButton(
                  onPressed: _pickImage, child: const Text('Upload image')),
              _slider('rows', _rows, 5, 61, (v) => setState(() => _rows = v),
                  divisions: 28), // 5,7,...,61 keeps values odd
              _slider('cols', _cols, 5, 61, (v) => setState(() => _cols = v),
                  divisions: 28),
              _slider('speed', _speed, 1, 10, (v) => setState(() => _speed = v),
                  divisions: 9),
            ],
          ),
        ),
        Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_status,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
      ]),
    );
  }
}