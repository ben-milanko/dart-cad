import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _box = CadPolyline(
  _p,
  vertices: [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(40, 0),
    CadPolylineVertex(40, 20),
    CadPolylineVertex(0, 20),
  ],
  closed: true,
);
const _island = CadPolyline(
  _p,
  vertices: [
    CadPolylineVertex(5, 5, z: 1),
    CadPolylineVertex(9, 5, z: 1),
    CadPolylineVertex(9, 9, z: 1),
  ],
  closed: true,
  is3d: true,
);
const _far = CadCircle(_p, center: CadVec3(90, 0), radius: 1);

CadHatch _hatch({
  List<CadEntity> boundary = const [_box, _far, _island],
  List<List<int>> loopSources = const [
    [0],
    [2],
  ],
  CadVec3? seed = const CadVec3(30, 10),
}) => CadHatch(
  _p,
  loops: [
    _box.vertices,
    const [
      CadPolylineVertex(5, 5),
      CadPolylineVertex(9, 5),
      CadPolylineVertex(9, 9),
    ],
  ],
  solid: true,
  pattern: 'SOLID',
  boundary: boundary,
  loopSources: loopSources,
  seed: seed,
);

void main() {
  CadDrawing trip(List<CadEntity> es, {List<CadEntity> block = const []}) =>
      readDxf(
        encodeDxf(
          CadDrawing(
            modelSpace: es,
            blocks: {'B': CadBlock('B', entities: block)},
          ),
        ),
      );

  test('a hatch is saved with the objects it follows', () {
    // Before the hatch, after it, and in a block.
    final es = [_box, _hatch(), _hatch(), _island, _far];
    final d = trip(es, block: es);
    for (final list in [d.modelSpace, d.block('B')!.entities]) {
      expect(list, hasLength(5));
      for (final h in list.whereType<CadHatch>()) {
        expect(h.boundary, [same(list[0]), same(list[3])]);
        expect(h.loopSources, [
          [0],
          [1],
        ]);
        expect(h.seed, const CadVec3(30, 10));
        expect(h.loops, hasLength(2));
      }
    }
    expect(d.simplified, isEmpty);
  });

  test('no handle is used twice, and objects name the hatch back', () {
    final text = encodeDxf(
      CadDrawing(modelSpace: [_box, _hatch(), _island, _far]),
    );
    final lines = String.fromCharCodes(text).split(RegExp(r'\r?\n'));
    final handles = <String>[];
    final reactors = <String>[];
    String? hatch;
    for (var i = 0; i + 1 < lines.length; i += 2) {
      final (code, value) = (lines[i].trim(), lines[i + 1]);
      if (code == '5' && value != '') handles.add(value);
      if (code == '0' && value == 'HATCH') hatch = lines[i + 3];
      if (value == '{ACAD_REACTORS') reactors.add(lines[i + 3]);
    }
    expect(handles.toSet(), hasLength(handles.length));
    expect(reactors.where((r) => r == hatch), hasLength(2));
  });

  test('a file without a point inside still links its hatch', () {
    final d = trip([_box, _hatch(seed: null), _island, _far]);
    final h = d.modelSpace.whereType<CadHatch>().single;
    expect(h.seed, isNull);
    expect(h.boundary, hasLength(2));
  });

  test('one that follows nothing here is a plain hatch', () {
    for (final h in [
      _hatch(boundary: const [_box, _far, _far]),
      _hatch(loopSources: const []),
      _hatch(boundary: const [], loopSources: const []),
    ]) {
      final d = trip([_box, h]);
      expect((d.modelSpace[1] as CadHatch).boundary, isEmpty);
      expect(d.simplified, isEmpty);
    }
  });

  test('a file whose objects are missing gives a plain hatch', () {
    final text = String.fromCharCodes(
      encodeDxf(CadDrawing(modelSpace: [_box, _hatch(), _island, _far])),
    );
    final d = readDxf(
      Uint8List.fromList(text.replaceFirst('LWPOLYLINE', 'NONSENSE').codeUnits),
    );
    expect(d.modelSpace.whereType<CadHatch>().single.boundary, isEmpty);
    expect(d.simplified, {'HATCH': 1});
  });
}
