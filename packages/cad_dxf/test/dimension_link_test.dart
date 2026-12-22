import 'dart:typed_data';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _line = CadLine(_p, start: CadVec3.zero, end: CadVec3(100, 0));
const _box = CadPolyline(
  _p,
  closed: true,
  vertices: [
    CadPolylineVertex(0, 50),
    CadPolylineVertex(100, 50),
    CadPolylineVertex(100, 90),
    CadPolylineVertex(0, 90),
  ],
);
const _circle = CadCircle(_p, center: CadVec3(200, 0), radius: 10);
const _point = CadPoint(_p, position: CadVec3(0, -50));
const _text = CadText(_p, text: 'A', position: CadVec3(0, -60), height: 2);

/// A dimension whose points are attached to [on], one each.
CadDimension _dim(
  CadDimensionKind kind,
  List<CadVec3> points,
  List<CadEntity?> on, {
  bool along = false,
}) => CadDimension(
  _p,
  kind: kind,
  points: points,
  links: [
    for (final (i, e) in on.indexed)
      e == null ? null : CadDimensionLink.find(e, points[i], along: along),
  ],
).redrawn()!;

final _all = [
  _dim(
    CadDimensionKind.linear,
    const [CadVec3.zero, CadVec3(100, 0), CadVec3(0, -20)],
    const [_line, _line, null],
  ),
  // The far corners of the box, one of them where it closes.
  _dim(
    CadDimensionKind.aligned,
    const [CadVec3(0, 50), CadVec3(100, 90), CadVec3(0, 120)],
    const [_box, _box, null],
  ),
  // Only one point.
  _dim(
    CadDimensionKind.linear,
    const [CadVec3(50, 0), CadVec3(77, 7), CadVec3(0, 20)],
    const [_line, null, null],
  ),
  _dim(
    CadDimensionKind.radius,
    const [CadVec3(200, 0), CadVec3(206, 8)],
    const [_circle, _circle],
    along: true,
  ),
  _dim(
    CadDimensionKind.diameter,
    const [CadVec3(190, 0), CadVec3(210, 0)],
    const [_circle, _circle],
  ),
  _dim(
    CadDimensionKind.angularPoints,
    const [CadVec3.zero, CadVec3(100, 0), CadVec3(0, 50), CadVec3(20, 20)],
    const [_line, _line, _box, null],
  ),
  _dim(
    CadDimensionKind.ordinate,
    const [CadVec3(5, 5), CadVec3(0, -50), CadVec3(0, -70)],
    const [null, _point, null],
  ),
  _dim(
    CadDimensionKind.linear,
    const [CadVec3(0, -60), CadVec3(200, 0), CadVec3(0, -80)],
    const [_text, _circle, null],
  ),
];

List<(String, String)> _tags(Uint8List bytes) {
  final lines = String.fromCharCodes(bytes).split(RegExp(r'\r?\n'));
  return [
    for (var i = 0; i + 1 < lines.length; i += 2)
      (lines[i].trim(), lines[i + 1]),
  ];
}

void main() {
  const objects = [_line, _box, _circle, _point, _text];

  test('dimensions are attached to the same objects after a save', () {
    final d = readDxf(encodeDxf(CadDrawing(modelSpace: [..._all, ...objects])));
    expect(d.omitted, isEmpty);
    expect(d.simplified, isEmpty);
    final dims = d.modelSpace.whereType<CadDimension>().toList();
    expect(dims, hasLength(_all.length));
    for (final (i, was) in _all.indexed) {
      expect(dims[i].picture, isNotEmpty);
      expect(dims[i].links, hasLength(was.points.length));
      for (final (k, l) in was.links.indexed) {
        final now = dims[i].links[k];
        expect(now?.object.runtimeType, l?.object.runtimeType);
        expect((now?.at, now?.segment), (l?.at, l?.segment));
        if (now == null) continue;
        expect(d.modelSpace, contains(same(now.object)));
        expect((now.point! - l!.point!).length, lessThan(1e-9));
      }
    }
  });

  test('what the link says, and who names whom', () {
    final tags = _tags(
      encodeDxf(CadDrawing(modelSpace: [_all[1], _line, _box])),
    );
    String handle(int at) => tags[at + 1].$2;
    final link = tags.indexOf(('0', 'DIMASSOC'));
    final dim = tags.indexOf(('0', 'DIMENSION'));
    final box = tags.lastIndexOf(('0', 'LWPOLYLINE'));
    final body = tags.sublist(
      link,
      tags.indexWhere((t) => t.$1 == '0', link + 1),
    );
    List<String> all(String code) => [
      for (final t in body)
        if (t.$1 == code) t.$2.trim(),
    ];
    expect(all('330').last, handle(dim));
    expect(all('331'), [handle(box), handle(box)]);
    expect(all('90'), ['3']);
    // The start of the first segment, and the end of the second.
    expect(all('72'), ['13', '1']);
    expect(all('91'), ['1', '2']);
    for (final at in [dim, box]) {
      expect(tags[at + 2], ('102', '{ACAD_REACTORS'));
      expect(tags[at + 3], ('330', handle(link)));
    }
    final dict = tags.lastIndexOf(('3', 'ACAD_DIMASSOC'));
    expect(tags[dict + 1], ('360', handle(link)));
    final handles = [
      for (final (code, value) in tags)
        if (code == '5' && value != '') value,
    ];
    expect(handles.toSet(), hasLength(handles.length));
  });

  test('a link that no longer holds is not saved', () {
    final moved = _all[0].copyWith(
      points: const [CadVec3(1, 1), CadVec3(100, 1), CadVec3(0, -20)],
    );
    for (final es in [
      [moved, _line],
      [_all[0], _box],
      [
        _all[0].copyWith(links: const [null]),
        _line,
      ],
    ]) {
      final bytes = encodeDxf(CadDrawing(modelSpace: es));
      expect(_tags(bytes), isNot(contains(('0', 'DIMASSOC'))));
      expect(
        readDxf(bytes).modelSpace.whereType<CadDimension>().single.links,
        isEmpty,
      );
    }
  });

  test('in a block too, and lost where the file has no such object', () {
    final d = CadDrawing(
      blocks: {
        'B': CadBlock('B', entities: [_line, _all[0]]),
      },
      modelSpace: [
        const CadInsert(_p, block: 'B', position: CadVec3.zero),
        _all[4],
        _circle,
      ],
    );
    final back = readDxf(encodeDxf(d));
    final e = back.block('B')!.entities;
    expect((e[1] as CadDimension).links[1]!.object, same(e[0]));

    final text = String.fromCharCodes(encodeDxf(d));
    final broken = readDxf(
      Uint8List.fromList(text.replaceAll('\nCIRCLE', '\nNONSENSE').codeUnits),
    );
    expect(broken.modelSpace.whereType<CadDimension>().single.links, isEmpty);
    expect(broken.omitted['DIMASSOC'], 1);
  });
}
