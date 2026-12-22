// Editing wipeouts, multilines, construction lines and tolerances.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_edit/src/affine.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();
const _red = CadEntityProps(color: CadIndexColor(1));
const _x = CadVec3(1, 0), _y = CadVec3(0, 1);

const _ray = CadRay(_p, start: CadVec3(5, 5), direction: _x);
const _line = CadRay(_p, start: CadVec3(5, 5), direction: _x, bothWays: true);
const _mask = CadWipeout(
  _p,
  boundary: [CadVec3(0, 0), CadVec3(10, 0), CadVec3(10, 10), CadVec3(0, 10)],
);
const _params = [
  [1.0, 0.0],
  [-1.0, 0.0],
];
const _mline = CadMLine(
  _p,
  style: CadMLineStyle(
    'WALL',
    elements: [
      CadMLineElement(offset: 1, linetype: CadLinetypeRef.named('Dashed')),
      CadMLineElement(offset: -1),
    ],
  ),
  vertices: [
    CadMLineVertex(CadVec3.zero, direction: _x, miter: _y, params: _params),
    CadMLineVertex(CadVec3(10, 0), direction: _x, miter: _y, params: _params),
  ],
);
const _tolerance = CadTolerance(
  _p,
  text: 'A%%vB',
  position: CadVec3(5, 5),
  textHeight: 2,
  gap: 1,
  textStyle: 'Notes',
);
const _all = <CadEntity>[_ray, _line, _mask, _mline, _tolerance];

Matcher _near(CadVec3 v) => predicate<CadVec3>(
  (a) => (a - v).length < 1e-9,
  'near (${v.x}, ${v.y}, ${v.z})',
);

CadPickIndex _index(List<CadEntity> es) => CadPickIndex(
  CadDisplayListBuilder(CadDrawing(modelSpace: es)).buildModel(),
);

void main() {
  test('names and properties', () {
    expect(
      [for (final e in _all) entityTypeName(e)],
      ['Ray', 'Construction Line', 'Wipeout', 'Multiline', 'Tolerance'],
    );
    for (final e in _all) {
      final c = withProps(e, _red);
      expect(c.runtimeType, e.runtimeType);
      expect(c.props, same(_red));
      expect(
        transformAffine(e, CadTransforms.move(1, 0))!.single.runtimeType,
        e.runtimeType,
      );
    }
    expect((withProps(_line, _red) as CadRay).bothWays, isTrue);
  });

  group('transforms', () {
    final turn = CadTransforms.rotate(0, 0, math.pi / 2);

    test('rays and masks', () {
      final r = transformEntity(_ray, turn) as CadRay;
      expect(r.start, _near(const CadVec3(-5, 5)));
      expect(r.direction, _near(_y));
      final scaled =
          transformEntity(_ray, CadTransforms.scale(0, 0, 3)) as CadRay;
      expect(scaled.direction.length, closeTo(1, 1e-12));
      final w = transformEntity(_mask, turn) as CadWipeout;
      expect(w.boundary[1], _near(const CadVec3(0, 10)));
    });

    test('multilines', () {
      final m =
          transformEntity(_mline, CadTransforms.scale(0, 0, 3)) as CadMLine;
      expect(m.scale, closeTo(3, 1e-12));
      expect(m.vertices.last.params.first.first, closeTo(3, 1e-12));
      // Mirrored, what it draws is the mirror image of what it drew.
      final mirror = CadTransforms.mirror(0, 0, 1, 1);
      final n = transformEntity(_mline, mirror) as CadMLine;
      expect(n.scale, closeTo(-1, 1e-12));
      final [before, _] = _mline.toEntities().cast<CadLine>();
      final [after, _] = n.toEntities().cast<CadLine>();
      expect(after.start, _near(mirror.map(before.start)));
      expect(after.end, _near(mirror.map(before.end)));
    });

    test('tolerances stay readable when mirrored', () {
      final across = transformEntity(
        _tolerance,
        CadTransforms.mirror(0, 0, 0, 1),
      ) as CadTolerance;
      expect(across.xAxis, _near(_x));
      // The frame covers the mirror image of the area it covered.
      expect(across.position, _near(CadVec3(-5 - _tolerance.frameWidth, 5)));
      final down = transformEntity(
        _tolerance,
        CadTransforms.mirror(0, 0, 1, 0),
      ) as CadTolerance;
      expect((down.xAxis.x, down.position), (1, const CadVec3(5, -5)));
      final big = transformEntity(
        _tolerance,
        CadTransforms.scale(0, 0, 2),
      ) as CadTolerance;
      expect(big.textHeight, closeTo(4, 1e-12));
      expect(big.gap, closeTo(2, 1e-12));
    });
  });

  test('grips', () {
    CadEntity drag(CadEntity e, int i, double x, double y) =>
        moveGrip(e, gripsOf(e)[i], x, y);
    expect((drag(_ray, 0, 0, 0) as CadRay).start, CadVec3.zero);
    expect((drag(_ray, 1, 5, 9) as CadRay).direction, _y);
    expect(drag(_line, 1, 5, 5), same(_line));
    final w = drag(_mask, 2, 20, 30) as CadWipeout;
    expect(w.boundary[2], const CadVec3(20, 30));
    expect(gripsOf(_mask), hasLength(4));
    final m = drag(_mline, 0, 1, 1) as CadMLine;
    expect(m.vertices.last.point, const CadVec3(11, 1));
    expect(
      gripsOf(const CadMLine(_p, style: CadMLineStyle('S'), vertices: [])),
      isEmpty,
    );
    expect((drag(_tolerance, 0, 0, 0) as CadTolerance).position, CadVec3.zero);
  });

  test('object snaps', () {
    CadOsnapHit? at(CadEntity e, double x, double y) =>
        CadOsnap(_index([e])).find(
          x,
          y,
          0.5,
          modes: {
            CadOsnapMode.endpoint,
            CadOsnapMode.midpoint,
            CadOsnapMode.insertion,
          },
        );
    expect(at(_ray, 5.1, 5)!.mode, CadOsnapMode.endpoint);
    expect(at(_mask, 10, 10.1)!.mode, CadOsnapMode.endpoint);
    expect(
      at(CadWipeout(_p, boundary: _mask.boundary, frame: false), 10, 10),
      isNull,
    );
    expect(at(_mline, 5, 1.1)!.mode, CadOsnapMode.midpoint);
    expect(at(_mline, 10, 1.1)!.mode, CadOsnapMode.endpoint);
    expect(at(_tolerance, 5, 5)!.mode, CadOsnapMode.insertion);
  });

  group('picking', () {
    test('an endless line anywhere along it', () {
      const l = CadLine(_p, start: CadVec3.zero, end: CadVec3(10, 0));
      final index = _index([l, _ray]);
      expect(index.pick(500, 5, 1), _ray);
      expect(index.pick(-20, 5, 1), isNull);
      expect(index.boundsOf(_ray)!.width, 0);
      expect(index.select(400, 0, 410, 10, crossing: true), [_ray]);
      // Nothing holds all of it.
      expect(index.select(-20, -20, 20, 20), [l]);
    });

    test('a mask by its frame alone', () {
      final index = _index([_mask]);
      expect(index.pick(5, 5, 1), isNull);
      expect(index.pick(0, 5, 1), _mask);
      expect(index.select(4, 4, 6, 6, crossing: true), isEmpty);
      expect(index.select(-1, 4, 6, 6, crossing: true), [_mask]);
    });
  });

  test('explode', () {
    final d = CadDrawing();
    expect(explodeEntity(_mline, d), hasLength(2));
    expect(explodeEntity(_tolerance, d)!.whereType<CadText>(), hasLength(2));
    expect(
      explodeEntity(
        const CadMLine(_p, style: CadMLineStyle('S'), vertices: []),
        d,
      ),
      isNull,
    );
    expect(
      explodeEntity(
        const CadTolerance(_p, text: '', position: CadVec3.zero),
        d,
      ),
      isNull,
    );
  });

  final source = CadDrawing(
    linetypes: {
      'Dashed': const CadLinetype('Dashed', pattern: [2, -1]),
    },
    textStyles: {'Notes': const CadTextStyle('Notes', font: 'romans')},
    modelSpace: [_mline, _tolerance],
  );

  test('pasting brings linetypes and text styles along', () {
    final (_, defs) = CadClipboard(
      source,
      source.modelSpace,
    ).pasteInto(CadDrawing());
    expect(defs.linetypes.single.name, 'Dashed');
    expect(defs.textStyles.single.name, 'Notes');
  });

  test('referenced drawings keep their own', () {
    final host = CadDrawing(
      blocks: {'site': CadBlock('site', isXref: true, xrefPath: 'site.dwg')},
      modelSpace: [const CadInsert(_p, block: 'site', position: CadVec3.zero)],
    );
    attachXrefs(host, (_) => source);
    final [m as CadMLine, t as CadTolerance] = host.block('site')!.entities;
    expect(m.style.name, 'site|WALL');
    expect(m.style.elements.first.linetype.name, 'site|Dashed');
    expect(m.style.elements.last.linetype.isByLayer, isTrue);
    expect(t.textStyle, 'site|Notes');
    expect(host.linetypes, contains('site|Dashed'));
  });
}
