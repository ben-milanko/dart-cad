import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'snippet.dart';

const _square = '''
92 2
72 0
73 1
93 3
10 0
20 0
10 1
20 0
10 1
20 1
97 0
''';

/// A hatch with the path list [paths] between two lines.
CadDrawing _hatched(String paths) => readDxf(
  entitiesDxf('''
0 LINE
10 0
20 0
11 1
21 1
0 HATCH
2 ANSI31
70 0
$paths
75 0
76 1
78 1
53 45
43 0
44 0
45 1
46 1
79 0
0 LINE
10 0
20 0
11 2
21 2
'''),
);

CadHatch _hatch(CadDrawing d) {
  expect(d.modelSpace, hasLength(3));
  return d.modelSpace[1] as CadHatch;
}

void main() {
  test('a wrong hatch path count reads the paths that are there', () {
    for (final count in ['2147483647', '0', '-1', 'x']) {
      final h = _hatch(_hatched('91 $count\n$_square$_square'));
      expect(h.loops, hasLength(2), reason: count);
      expect(h.loops.last, hasLength(3), reason: count);
      expect(h.patternLines, hasLength(1), reason: count);
    }
  });

  test('a damaged hatch path does not lose the ones after it', () {
    final h = _hatch(
      _hatched('''
91 3
92 1
93 2147483647
72 9
10 0
20 0
$_square$_square'''),
    );
    expect(h.loops, hasLength(3));
    expect(h.loops.first, isEmpty);
    expect(h.loops.last, hasLength(3));
  });

  test('hatch arcs with impossible angles', () {
    CadHatch arc(String start, String end) => _hatch(
      _hatched('''
91 1
92 1
93 1
72 2
10 0
20 0
40 1
50 $start
51 $end
73 1
97 0
'''),
    );
    expect(arc('1e300', '0').loops.single, isNotEmpty);
    expect(arc('1.7e308', '-1.7e308').loops.single, isNotEmpty);
  });

  test('integers too large to hold read as the default', () {
    final d = readDxf(
      entitiesDxf('''
0 INSERT
2 B
10 0
20 0
70 1e999
66 0
60 2e0
71 2147483647
'''),
    );
    final ins = d.modelSpace.single as CadInsert;
    expect(ins.columns, 1);
    expect(ins.rows, 32767);
  });

  test('a mesh with impossible dimensions is dropped', () {
    final d = readDxf(
      entitiesDxf('''
0 POLYLINE
70 16
71 4294967296
72 4294967296
0 VERTEX
10 0
20 0
0 SEQEND
'''),
    );
    expect(d.modelSpace, isEmpty);
  });
}
