import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'maze.dart';

enum MazeStyle { blocks, lines }

class MazeImageRequest {
  MazeImageRequest(this.bytes,
      {this.style = MazeStyle.blocks, this.invert = false,
       this.threshold = 128, this.autoGrid = true, this.rows = 21, this.cols = 31});
  final Uint8List bytes;
  final MazeStyle style;
  final bool invert, autoGrid;
  final int threshold, rows, cols;
}

Maze? parseMazeImage(MazeImageRequest req) {
  var src = img.decodeImage(req.bytes);
  if (src == null) return null;
  if (src.width > 1400 || src.height > 1400) {
    src = img.copyResize(src,
        width: src.width >= src.height ? 1400 : null,
        height: src.height > src.width ? 1400 : null,
        interpolation: img.Interpolation.average);
  }
  final w = src.width, h = src.height;

  // per-channel arrays (needed for the wall mask and green/red markers)
  final rr = Uint8List(w * h), gg = Uint8List(w * h), bb = Uint8List(w * h);
  final mask = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = src.getPixel(x, y);
      final i = y * w + x;
      rr[i] = p.r.toInt(); gg[i] = p.g.toInt(); bb[i] = p.b.toInt();
      final gray = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
      mask[i] = (req.invert ? gray > req.threshold : gray < req.threshold) ? 1 : 0;
    }
  }
  // ...bounding box, grid size, then _linesMaze(...) or _blocksMaze(...)
}

class Integral {
  Integral(Uint8List mask, this.w, this.h) : s = Int32List((w + 1) * (h + 1)) {
    for (var y = 0; y < h; y++) {
      var row = 0;
      for (var x = 0; x < w; x++) {
        row += mask[y * w + x];
        s[(y + 1) * (w + 1) + x + 1] = s[y * (w + 1) + x + 1] + row;
      }
    }
  }
  final int w, h;
  final Int32List s;

  /// Mean of the mask over [x0,x1) x [y0,y1), clamped to the image.
  double mean(int x0, int y0, int x1, int y1) {
    x0 = x0.clamp(0, w).toInt(); x1 = x1.clamp(0, w).toInt();
    y0 = y0.clamp(0, h).toInt(); y1 = y1.clamp(0, h).toInt();
    final area = (x1 - x0) * (y1 - y0);
    if (area <= 0) return 0;
    final sum = s[y1 * (w + 1) + x1] - s[y0 * (w + 1) + x1]
              - s[y1 * (w + 1) + x0] + s[y0 * (w + 1) + x0];
    return sum / area;
  }
}

Float64List cellMeans(Uint8List ch, int w, int top, int left, int bh, int bw,
    int rows, int cols) {
  final out = Float64List(rows * cols);
  for (var r = 0; r < rows; r++) {
    final y0 = top + (r * bh / rows).floor();
    final y1 = max(y0 + 1, top + ((r + 1) * bh / rows).floor());
    for (var c = 0; c < cols; c++) {
      final x0 = left + (c * bw / cols).floor();
      final x1 = max(x0 + 1, left + ((c + 1) * bw / cols).floor());
      var sum = 0;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) { sum += ch[y * w + x]; }
      }
      out[r * cols + c] = sum / ((y1 - y0) * (x1 - x0));
    }
  }
  return out;
}