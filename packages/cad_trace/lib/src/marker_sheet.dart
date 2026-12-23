import 'package:cad_model/cad_model.dart';

import 'solve.dart';

/// One square of a [MarkerSheet].
class SheetMarker {
  const SheetMarker(this.id, this.left, this.bottom, this.size);

  /// Which of the patterns it has.
  final int id;

  /// Millimetres from the sheet's lower left corner.
  final double left, bottom, size;

  /// From the top left, clockwise as printed.
  List<Pt> get corners => [
    (x: left, y: bottom + size),
    (x: left + size, y: bottom + size),
    (x: left + size, y: bottom),
    (x: left, y: bottom),
  ];
}

/// A sheet of paper to photograph parts on. Squares round its edge, each
/// with a pattern of its own, show where the camera was.
enum MarkerSheet {
  a4('A4', 210, 297, 18, 4, 5, 0),
  a3('A3', 297, 420, 18, 5, 7, 14),
  a2('A2', 420, 594, 26, 6, 8, 34),
  a1('A1', 594, 841, 36, 6, 9, 58);

  const MarkerSheet(
    this.label,
    this.width,
    this.height,
    this.markerSize,
    this._across,
    this._down,
    this._first,
  );

  /// The paper's name, the same in every language.
  final String label;

  /// Millimetres, upright.
  final double width, height;
  final double markerSize;
  final int _across, _down, _first;

  /// White round the outside, which printers can't reach all of.
  static const margin = 10.0;

  /// What a ruler should read from the outside of the first square to the
  /// outside of the last, across and down.
  double get checkWidth => width - 2 * margin;
  double get checkHeight => height - 2 * margin;

  /// The space for the part, inside the squares and a little white.
  ({double left, double bottom, double right, double top}) get room {
    final edge = margin + markerSize + 2;
    return (left: edge, bottom: edge, right: width - edge, top: height - edge);
  }

  List<SheetMarker> get markers {
    final out = <SheetMarker>[];
    final stepX = (checkWidth - markerSize) / (_across - 1);
    final stepY = (checkHeight - markerSize) / (_down - 1);
    for (var row = 0; row < _down; row++) {
      for (var column = 0; column < _across; column++) {
        if (row > 0 && row < _down - 1 && column > 0 && column < _across - 1) {
          continue;
        }
        out.add(
          SheetMarker(
            _first + out.length,
            margin + column * stepX,
            margin + row * stepY,
            markerSize,
          ),
        );
      }
    }
    return out;
  }

  /// The sheet that has the marker [id], and the marker.
  static (MarkerSheet, SheetMarker)? withMarker(int id) {
    for (final s in values) {
      for (final m in s.markers) {
        if (m.id == id) return (s, m);
      }
    }
    return null;
  }

  /// The sheet to print, at full size, in millimetres.
  CadDrawing toDrawing() {
    const props = CadEntityProps(layer: '0', color: CadTrueColor(0));
    final cell = markerSize / markerCells;
    final out = <CadEntity>[];
    void box(double x, double y, double w, double h) => out.add(
      CadHatch(
        props,
        solid: true,
        loops: [
          [
            CadPolylineVertex(x, y),
            CadPolylineVertex(x + w, y),
            CadPolylineVertex(x + w, y + h),
            CadPolylineVertex(x, y + h),
          ],
        ],
      ),
    );
    for (final m in markers) {
      for (var row = 0; row < markerCells; row++) {
        // A run of black at a time, so that no white shows between cells.
        for (var from = 0; from < markerCells; from++) {
          if (!markerIsBlack(m.id, row, from)) continue;
          var to = from;
          while (to < markerCells && markerIsBlack(m.id, row, to)) {
            to++;
          }
          final y = m.bottom + markerSize - (row + 1) * cell;
          box(m.left + from * cell, y, (to - from) * cell, cell);
          from = to;
        }
      }
    }
    // Lines to hold a ruler against, in the margin.
    void line(double x1, double y1, double x2, double y2) =>
        out.add(CadLine(props, start: CadVec3(x1, y1), end: CadVec3(x2, y2)));
    const at = margin - 3.5;
    line(margin, at, width - margin, at);
    line(at, margin, at, height - margin);
    for (final x in [margin, width - margin]) {
      line(x, at - 1, x, at + 1);
    }
    for (final y in [margin, height - margin]) {
      line(at - 1, y, at + 1, y);
    }
    out.add(
      CadText(
        props,
        text: '${checkWidth.round()} mm',
        position: CadVec3(width / 2, at + 0.7),
        height: 2,
      ),
    );
    out.add(
      CadText(
        props,
        text: '${checkHeight.round()} mm',
        position: CadVec3(at - 0.7, height / 2),
        height: 2,
        rotation: 1.5707963267948966,
      ),
    );
    return CadDrawing(modelSpace: out, units: CadUnits.millimeters);
  }
}

/// Cells along a marker's side: five with the pattern, in a black border.
const markerCells = 7;

/// Whether a cell is black, counting rows from the top.
bool markerIsBlack(int id, int row, int column) {
  if (row == 0 || row == 6 || column == 0 || column == 6) return true;
  return markerCodes[id] >> ((row - 1) * 5 + column - 1) & 1 == 1;
}

/// [code] as it reads with the marker turned a quarter.
int turnedCode(int code) {
  var out = 0;
  for (var row = 0; row < 5; row++) {
    for (var column = 0; column < 5; column++) {
      if (code >> (row * 5 + column) & 1 == 1) {
        out |= 1 << (column * 5 + 4 - row);
      }
    }
  }
  return out;
}

int differingBits(int a, int b) {
  var n = 0;
  for (var d = a ^ b; d != 0; d &= d - 1) {
    n++;
  }
  return n;
}

/// The patterns, a bit for each black cell. Any two differ in at least seven
/// cells however they are turned, and so does each from itself turned.
/// Printed sheets rely on them, so they never change.
const markerCodes = <int>[
  0x09ee0b3,
  0x138213e,
  0x0b328e1,
  0x06d54b7,
  0x010f8e4,
  0x1f56b17,
  0x106d3ba,
  0x14d6626,
  0x130f597,
  0x1289b49,
  0x133c8d9,
  0x0d0c807,
  0x1eb06a7,
  0x150eb10,
  0x1215bf3,
  0x039d104,
  0x00f959e,
  0x09575cb,
  0x0ddbdc2,
  0x13842c5,
  0x1e2cb4d,
  0x06e59fc,
  0x19daec5,
  0x0794efc,
  0x07032be,
  0x03db2db,
  0x057c872,
  0x0325b89,
  0x0665605,
  0x1c81350,
  0x12af07c,
  0x1bcb6ac,
  0x0a36e2f,
  0x0e16ad4,
  0x0cb4997,
  0x0357885,
  0x0a43c26,
  0x0f7393a,
  0x173002b,
  0x003cbd4,
  0x0db1510,
  0x12097e2,
  0x0e3a5b5,
  0x16841b0,
  0x1b230cc,
  0x0859a6d,
  0x07e8313,
  0x09e9715,
  0x1cc3d72,
  0x1fdd703,
  0x078878f,
  0x0dbc70a,
  0x14bf890,
  0x1a3f293,
  0x06015fb,
  0x1c0afb1,
  0x086f052,
  0x0e8f0e0,
  0x148dd56,
  0x1e1f9b6,
  0x13b4310,
  0x05f2a23,
  0x193e8ab,
  0x0d710b9,
  0x14c829c,
  0x0668ad6,
  0x1ed56c5,
  0x102dac3,
  0x1692065,
  0x04e15c7,
  0x0fed287,
  0x0d5894c,
  0x094d5dc,
  0x0eaf31e,
  0x02226f2,
  0x05864e8,
  0x178b188,
  0x09bfe98,
  0x08ceba9,
  0x1728d33,
  0x1056cdd,
  0x05d8761,
  0x01d59c8,
  0x173b7a3,
  0x1c65c0e,
  0x115bf32,
  0x038a1e7,
  0x08a1875,
  0x1e27cb8,
  0x0d1f20b,
  0x1ddc01b,
  0x00caf53,
  0x00a05f4,
  0x0afc962,
  0x153f645,
  0x1a720fd,
];
