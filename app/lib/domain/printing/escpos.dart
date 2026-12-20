/// ESC/POS raster encoding (F15). Receipts are drawn as an image inside the
/// app, because Arabic shaping in printer fonts is unreliable, and sent as
/// black-and-white raster graphics that every thermal printer understands.
library;

import 'dart:typed_data';

/// Paper widths in printer dots at 203 dpi.
enum PaperWidth {
  mm58(384),
  mm80(576);

  const PaperWidth(this.dots);
  final int dots;

  static PaperWidth fromCode(String? code) =>
      code == 'mm58' ? PaperWidth.mm58 : PaperWidth.mm80;
}

/// Rows sent per raster command. Small blocks keep cheap printers from
/// overflowing their buffer.
const _rowsPerBlock = 128;

/// Converts an RGBA image ([width] × [height], 4 bytes a pixel) into the
/// bytes for an ESC/POS printer: reset, the image as `GS v 0` blocks, feed and
/// cut. A pixel prints black when its luminance is below [threshold];
/// transparent pixels count as white.
Uint8List escPosRaster(
  Uint8List rgba,
  int width,
  int height, {
  int threshold = 160,
  bool cut = true,
}) {
  if (width <= 0 || height <= 0) {
    throw ArgumentError('Image is empty ($width × $height)');
  }
  if (rgba.length != width * height * 4) {
    throw ArgumentError(
      'Expected ${width * height * 4} bytes, got ${rgba.length}',
    );
  }
  final bytesPerRow = (width + 7) ~/ 8;
  final out = BytesBuilder()..add(const [0x1B, 0x40]); // ESC @: reset
  for (var top = 0; top < height; top += _rowsPerBlock) {
    final rows = (height - top) < _rowsPerBlock ? height - top : _rowsPerBlock;
    out.add([
      0x1D, 0x76, 0x30, 0x00, // GS v 0, normal density
      bytesPerRow & 0xFF, bytesPerRow >> 8,
      rows & 0xFF, rows >> 8,
    ]);
    final block = Uint8List(bytesPerRow * rows);
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < width; x++) {
        final i = ((top + y) * width + x) * 4;
        if (_isDark(rgba, i, threshold)) {
          block[y * bytesPerRow + (x >> 3)] |= 0x80 >> (x & 7);
        }
      }
    }
    out.add(block);
  }
  out.add(const [0x1B, 0x64, 0x04]); // ESC d 4: feed four lines
  if (cut) out.add(const [0x1D, 0x56, 0x42, 0x00]); // GS V B: feed and cut
  return out.toBytes();
}

bool _isDark(Uint8List rgba, int i, int threshold) {
  final a = rgba[i + 3];
  if (a < 128) return false;
  // ITU-R BT.601 luma, integer maths.
  final luma = (299 * rgba[i] + 587 * rgba[i + 1] + 114 * rgba[i + 2]) ~/ 1000;
  return luma < threshold;
}
