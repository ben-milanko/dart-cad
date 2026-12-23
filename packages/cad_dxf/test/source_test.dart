import 'dart:convert';

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  final source = '{"name":"Bräcket  ","long":"${'x ' * 400}"}';
  String written() => utf8.decode(
    encodeDxf(
      CadDrawing(
        layers: {'0': const CadLayer('0')},
        blocks: {
          'PART1': CadBlock('PART1', source: source),
          'PLAIN': CadBlock('PLAIN'),
        },
      ),
    ),
  );

  test('the design of a block survives saving', () {
    final d = readDxf(utf8.encode(written()));
    expect(d.block('PART1')!.source, source);
    expect(d.block('PLAIN')!.source, isNull);
    expect(d.omitted, isEmpty);
    final again = readDxf(encodeDxf(d));
    expect(again.block('PART1')!.source, source);
  });

  test('stays with a renamed block', () {
    final text = written();
    final renamed = readDxf(utf8.encode(text.replaceAll('PART1', 'BRACKET')));
    expect(renamed.block('BRACKET')!.source, source);
  });

  test('a damaged one is left out with a warning', () {
    final text = written();
    final at = text.indexOf('AcDbXrecord');
    final d = readDxf(
      utf8.encode(
        text.substring(0, at) + text.substring(at).replaceFirst('eyJ', '***'),
      ),
    );
    expect(d.block('PART1')!.source, isNull);
    expect(
      d.diagnostics.map((e) => e.message),
      contains(contains('is damaged')),
    );
  });

  group("another program's solid", () {
    const p = CadEntityProps();
    const surfaces = [
      CadSurface(
        CadEntityProps(layer: 'Blech ü', color: CadIndexColor(30)),
        points: [CadVec3.zero, CadVec3(1 / 3, 0), CadVec3(0, 0.1, 1e-9)],
        faces: [
          [0, 1, 2],
          [2, 1, 0],
        ],
      ),
      CadSurface(
        CadEntityProps(color: CadTrueColor(0x123456), opacity: 128),
        points: [],
        faces: [],
      ),
      CadSurface(
        CadEntityProps(color: CadColor.byBlock),
        points: [],
        faces: [],
      ),
      CadSurface(p, points: [], faces: []),
    ];
    const history = [
      CadFeature(
        name: 'Bend (2)',
        kind: CadFeatureKind.bend,
        sizes: [CadFeatureSize('rad1', 1.6, expression: '2*t')],
        edges: [
          CadLine(p, start: CadVec3.zero, end: CadVec3(300, 0)),
          CadEllipse(
            p,
            center: CadVec3(1, 2, 3),
            majorAxis: CadVec3(0, 0, 4),
            ratio: 1,
            endParam: 1.5,
            normal: CadVec3(1, 0),
          ),
          CadPoint(p, position: CadVec3.zero),
        ],
      ),
    ];
    const edge = CadLine(p, start: CadVec3.zero, end: CadVec3(1 / 3, 0, 2));
    CadDrawing drawing({
      List<CadEntity> entities = const [edge],
      List<CadFeature> steps = history,
      String? source,
    }) => CadDrawing(
      layers: {'0': const CadLayer('0')},
      blocks: {
        '*U1': CadBlock(
          '*U1',
          entities: entities,
          source: source,
          readSurfaces: () => surfaces,
          readHistory: () => steps,
        ),
      },
    );
    CadBlock saved(CadDrawing d) => readDxf(encodeDxf(d)).block('*U1')!;

    test('keeps its faces and its steps', () {
      for (final d in [
        drawing(),
        readDxf(encodeDxf(drawing())),
        drawing(entities: const []),
      ]) {
        final b = saved(d);
        expect(b.surfaces, hasLength(surfaces.length));
        for (final (i, s) in b.surfaces.indexed) {
          expect(s.points, surfaces[i].points);
          expect(s.faces, surfaces[i].faces);
          expect(s.props.layer, surfaces[i].props.layer);
          expect(s.props.color, surfaces[i].props.color);
          expect(s.props.opacity, surfaces[i].props.opacity);
        }
        final step = b.history.single;
        expect(step.name, 'Bend (2)');
        expect(step.kind, CadFeatureKind.bend);
        expect(step.size('rad1'), 1.6);
        expect(step.sizes.single.expression, '2*t');
        final [line as CadLine, arc as CadEllipse] = step.edges;
        expect(line.end, const CadVec3(300, 0));
        expect(arc.center, const CadVec3(1, 2, 3));
        expect(arc.majorAxis, const CadVec3(0, 0, 4));
        expect((arc.ratio, arc.startParam, arc.endParam), (1, 0, 1.5));
        expect(arc.normal, const CadVec3(1, 0));
      }
    });

    test('beside what is known of it', () {
      final b = saved(drawing(source: 'x', steps: const []));
      expect(b.source, 'x');
      expect(b.surfaces, hasLength(surfaces.length));
      expect(b.readHistory, isNull);
    });

    /// The file with the block's bytes changed.
    CadDrawing tampered(void Function(List<int> bytes) change) {
      final text = utf8.decode(encodeDxf(drawing()));
      final lines = const LineSplitter().convert(text);
      final from = lines.indexOf('AcDbXrecord') + 3;
      var to = from;
      while (lines[to].trim() == '1') {
        to += 2;
      }
      final bytes = [
        ...base64.decode(
          [for (var i = from + 1; i < to; i += 2) lines[i]].join(),
        ),
      ];
      change(bytes);
      return readDxf(
        utf8.encode(
          [
            ...lines.take(from),
            '  1',
            base64.encode(bytes),
            ...lines.skip(to),
          ].join('\n'),
        ),
      );
    }

    test('goes when it is damaged', () {
      expect(tampered((b) {}).block('*U1')!.hasSurfaces, isTrue);
      for (final change in <void Function(List<int>)>[
        (b) => b[0] = 9,
        (b) => b.length -= 20,
        (b) => b.setAll(0, [255, 255, 255, 255, 255, 255]),
        // The last corner of the first triangle.
        (b) {
          final at = b.length - 1;
          for (var i = 0; i < at; i++) {
            if (b[i] == 2 && b[i + 1] == 3 && b[i + 2] == 0 && b[i + 3] == 1) {
              b[i + 4] = 77;
              return;
            }
          }
          fail('not found');
        },
      ]) {
        final d = tampered(change);
        expect(d.block('*U1')!.hasSurfaces, isFalse);
        expect(d.block('*U1')!.entities, hasLength(1));
        expect(
          d.diagnostics.map((e) => e.message),
          contains(contains('is damaged')),
        );
      }
    });

    test('goes when another program changed the block', () {
      final text = utf8.decode(encodeDxf(drawing()));
      final at = text.indexOf(RegExp(r'AcDbLine\r?\n'));
      final d = readDxf(
        utf8.encode(
          text.substring(0, at) +
              text
                  .substring(at)
                  .replaceFirst(RegExp(r'\n2(\.0*)?\r?\n'), '\n5\n'),
        ),
      );
      final line = d.block('*U1')!.entities.single as CadLine;
      expect(line.end.z, 5);
      expect(d.block('*U1')!.hasSurfaces, isFalse);
      expect(d.diagnostics, isEmpty);
    });
  });
}
