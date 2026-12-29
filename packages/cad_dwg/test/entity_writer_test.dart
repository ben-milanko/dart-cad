import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dwg/src/bit_reader.dart';
import 'package:cad_dwg/src/dwg_file.dart';
import 'package:cad_dwg/src/entity_writer.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'support/dwg_writer.dart';
import 'support/fixtures.dart';

const _p = CadEntityProps();
const _o = CadVec3.zero;
const _a = CadVec3(1.125, -3, 2.5);
const _b = CadVec3(1.125, 5, -2);
const _c = CadVec3(3, 5);
const _normal = CadVec3(1, 0);

void main() {
  test('unit circle has the expected R2000 field bits before padding', () {
    final g = encodeDwgGeometry(const CadCircle(_p, center: _o, radius: 1));
    // Zero coordinates (10 each), unit radius (01), then default thickness
    // and extrusion (1 each).
    expect(g.data.length, 10);
    expect(g.data.toBytes(), [0xa9, 0xc0]);
  });

  test('append and patch across byte boundaries and buffer growth', () {
    for (var start = 0; start < 8; start++) {
      final w = BitWriter()
        ..bits(255, start)
        ..rl(-1);
      final tail = BitWriter()
        ..bytes(List.filled(513, 0xa3))
        ..bits(5, 3);
      w
        ..append(tail)
        ..patchRl(start, 0x5c0012ab);
      final r = BitReader(w.toBytes(), bitLimit: w.length);
      expect(r.readBits(start), (1 << start) - 1);
      expect(r.readRL(), 0x5c0012ab);
      expect(r.readBytes(513), everyElement(0xa3));
      expect(r.readBits(3), 5);
      expect(r.bitsRemaining, 0);
      expect(() => w.patchRl(w.length - 31, 0), throwsRangeError);
    }
  });

  test('folded faces and flat cuts survive a synthetic R2000 container', () {
    const shapes = <CadEntity>[
      CadFace(_p, corners: [_a, _b, _c, _c], hiddenEdges: 5),
      CadFace(_p, corners: [_o, _a, _b, _c]),
      CadLine(_p, start: _a, end: _b),
      CadLine(_p, start: _o, end: _c),
      CadCircle(_p, center: _a, radius: 4, normal: _normal),
      CadArc(_p, center: _c, radius: 1, startAngle: 5.6, endAngle: 0.13),
    ];
    final b = DwgBuild(DwgVersion.r2000)..standardTables();
    for (final (i, e) in shapes.indexed) {
      final g = encodeDwgGeometry(e);
      b.add(b.entity(g.type, 0x60 + i)..d.append(g.data));
    }
    final d = readDwg(b.toR15Bytes());
    expect(d.modelSpace, hasLength(shapes.length));
    for (final (i, e) in shapes.indexed) {
      final saved = d.modelSpace[i];
      expect(saved.runtimeType, e.runtimeType);
      switch (saved) {
        case CadFace():
          expect(saved.corners, (e as CadFace).corners);
          expect(saved.hiddenEdges, e.hiddenEdges);
        case CadLine():
          expect((saved.start, saved.end), ((e as CadLine).start, e.end));
        case CadCircle():
          expect((saved.center, saved.radius, saved.normal), (_a, 4, _normal));
        case CadArc():
          expect(
            (
              saved.center,
              saved.radius,
              saved.normal,
              saved.startAngle,
              saved.endAngle,
            ),
            (_c, 1, CadVec3.unitZ, 5.6, 0.13),
          );
        default:
          fail('Unexpected geometry');
      }
    }
  });

  test('refuses unsupported and malformed geometry', () {
    expect(
      () => encodeDwgGeometry(const CadPoint(_p, position: _a)),
      throwsUnsupportedError,
    );
    for (final e in const <CadEntity>[
      CadFace(_p, corners: [_a, _b, _c]),
      CadFace(_p, corners: [_a, _b, _c, _c], hiddenEdges: 16),
      CadLine(_p, start: _a, end: CadVec3(double.nan, 0)),
      CadCircle(_p, center: _o, radius: 0),
      CadCircle(_p, center: _o, radius: 1, normal: _o),
      CadArc(
        _p,
        center: _o,
        radius: 1,
        startAngle: double.infinity,
        endAngle: 0,
      ),
    ]) {
      expect(() => encodeDwgGeometry(e), throwsArgumentError);
    }
  });
}
