import 'dart:typed_data';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const p0 = CadEntityProps();

CadLine line(double length, {String layer = 'Walls'}) => CadLine(
  CadEntityProps(layer: layer),
  start: CadVec3.zero,
  end: CadVec3(length, 0),
);

CadInsert insert(String block, [double x = 0]) =>
    CadInsert(p0, block: block, position: CadVec3(x, 0));

CadBlock xref(String name, String path) =>
    CadBlock(name, isXref: true, xrefPath: path);

/// Files by path, each made when it is read.
class Files extends CadXrefFiles {
  Files(this.files);

  final Map<String, CadDrawing Function()> files;

  @override
  String? locate(String path, String? from) =>
      files.containsKey(path) ? path : null;

  @override
  CadDrawing? read(String file) => files[file]!();
}

CadDrawing part(double length, {List<CadBlock> blocks = const []}) =>
    CadDrawing(
      units: CadUnits.millimeters,
      layers: {
        'Walls': const CadLayer('Walls', linetype: 'Dash'),
        'Odd': const CadLayer('Odd'),
      },
      linetypes: {
        'Dash': const CadLinetype('Dash', pattern: [1, -1]),
      },
      textStyles: {'Notes': const CadTextStyle('Notes', font: 'a.shx')},
      blocks: {
        'PIN': CadBlock('PIN', entities: [line(length / 10)], source: 'id-1'),
        for (final b in blocks) b.name: b,
      },
      modelSpace: [
        line(length),
        insert('PIN'),
        for (final b in blocks) insert(b.name),
      ],
    );

class Ids extends CadDesigns {
  const Ids();
  @override
  bool isPart(CadBlock block) => block.source != null;
  @override
  String? idOf(String source) => source;
  @override
  String newId() => 'id-new';
  @override
  String withIds(String source, Map<String, String> ids) =>
      ids[source] ?? source;
}

void main() {
  late CadDrawing d;
  late CadEditSession session;
  late XrefKeeper keeper;
  late Map<String, CadDrawing Function()> files;

  XrefContents read(CadBlock b) => XrefHost(d).read(b, Files(files))!;
  double lengthOf(String xref) =>
      (d.block(xref)!.entities.first as CadLine).end.x;

  void attach(String name, String path) {
    final b = xref(name, path);
    keeper.attach(d.modelSpace, b, read(b), inserts: [insert(name)]);
  }

  setUp(() {
    d = CadDrawing(blocks: {'OWN': CadBlock('OWN')});
    session = CadEditSession(d);
    keeper = XrefKeeper.of(session);
    files = {
      'a/part.dxf': () => part(100),
      'b/part.dxf': () => part(200),
      'nest.dxf': () =>
          part(50, blocks: [xref('A', 'a/part.dxf'), xref('GONE', 'gone.dxf')]),
    };
  });

  test('attaches files that are called the same, and takes them out', () {
    expect(XrefKeeper.of(session), same(keeper));
    attach('A', 'a/part.dxf');
    attach('B', 'b/part.dxf');
    expect(ownXrefs(d).map((b) => b.name), ['A', 'B']);
    expect((lengthOf('A'), lengthOf('B')), (100, 200));
    expect(d.block('B|PIN')!.fromXref, isTrue);
    expect(d.layers.keys, containsAll(['A|Walls', 'B|Walls']));
    expect(keeper.contentsOf(d.block('A')!)!.units, CadUnits.millimeters);

    session.undo();
    expect(d.block('B'), isNull);
    expect(d.block('B|PIN'), isNull);
    expect(d.layers.keys, isNot(contains('B|Walls')));
    expect(d.block('A|PIN'), isNotNull);
    session.redo();
    expect(lengthOf('B'), 200);
    expect(d.block('B|PIN'), isNotNull);
  });

  test('a changed file shows without a step, also after undo', () {
    attach('A', 'a/part.dxf');
    session.markSaved();
    final revision = session.revision;
    files['a/part.dxf'] = () => part(150);
    keeper.reload({
      'A': read(d.block('A')!),
      'OWN': read(d.block('A')!),
      'NONE': read(d.block('A')!),
    });
    expect(lengthOf('A'), 150);
    expect((d.block('A|PIN')!.entities.single as CadLine).end.x, 15);
    expect(session.revision, revision);
    expect(session.dirty, isFalse);

    session
      ..undo()
      ..redo();
    expect(lengthOf('A'), 150);
    keeper.reload(const {});
    expect(lengthOf('A'), 150);
  });

  test('what the drawing says about a layer stays', () {
    attach('A', 'a/part.dxf');
    session.putLayer(d.layer('A|Walls')!.copyWith(on: false));
    files['a/part.dxf'] = () => part(150);
    keeper.reload({'A': read(d.block('A')!)});
    expect(d.layer('A|Walls')!.on, isFalse);
    keeper.detach('A');
    expect(d.layer('A|Walls'), isNull);
    session.undo();
    expect(d.layer('A|Walls')!.on, isFalse);
    expect(d.layer('A|Odd')!.fromXref, isTrue);
  });

  test('detaching takes every reference out, in blocks too', () {
    attach('A', 'a/part.dxf');
    session.change(
      d.modelSpace,
      add: [insert('HOLDER', 5), insert('A', 9)],
      blocks: [
        CadBlock(
          'HOLDER',
          entities: [
            insert('A'),
            line(1, layer: '0'),
          ],
        ),
      ],
    );
    keeper
      ..detach('HOLDER')
      ..detach('A');
    expect(d.block('A'), isNull);
    expect(d.block('A|PIN'), isNull);
    expect(d.modelSpace, hasLength(1));
    expect(d.block('HOLDER')!.entities, hasLength(1));
    session.undo();
    expect(d.modelSpace, hasLength(3));
    expect(d.block('HOLDER')!.entities, hasLength(2));
    expect(lengthOf('A'), 100);
    session.removeBlock('NONE');
    expect(session.canRedo, isTrue);
  });

  test('one that nothing refers to is detached as well', () {
    d.blocks['A'] = xref('A', 'a/part.dxf');
    keeper.detach('A');
    expect(d.block('A'), isNull);
    session.undo();
    expect(d.block('A'), isNotNull);
  });

  test('nested references come and go with the file they are in', () {
    attach('N', 'nest.dxf');
    expect(d.block('A')!.fromXref, isTrue);
    expect(d.block('A|PIN'), isNotNull);
    expect(ownXrefs(d).single.name, 'N');
    final problems = <CadDiagnostic>[];
    XrefHost(d).read(d.block('N')!, Files(files), problems: problems);
    expect(problems.single.message, contains('gone.dxf'));
    expect(keeper.contentsOf(d.block('N')!)!.files, ['nest.dxf', 'a/part.dxf']);
    keeper.detach('N');
    expect(d.block('A'), isNull);
    expect(d.block('A|PIN'), isNull);
  });

  test('a file that is not there gives nothing', () {
    final problems = <CadDiagnostic>[];
    expect(
      XrefHost(d).read(xref('X', 'x.dxf'), Files(files), problems: problems),
      isNull,
    );
    expect(problems.single.message, contains('x.dxf'));
  });

  test('takes over what was read when the drawing was opened', () {
    final host = CadDrawing(
      blocks: {'N': xref('N', 'nest.dxf'), 'E': xref('E', 'gone.dxf')},
      modelSpace: [insert('N')],
    );
    final filled = attachXrefFiles(host, Files(files));
    expect(filled.keys, ['N']);
    final s = CadEditSession(host);
    final k = XrefKeeper.of(s);
    expect(k.contentsOf(host.block('E')!), isNull);
    k.detach('N');
    expect(host.blocks.keys, ['E']);
    expect(host.layers, isEmpty);
    s.undo();
    expect(host.block('N')!.entities, isNotEmpty);
    expect(host.block('A|PIN'), isNotNull);
    expect(host.layer('N|Walls'), isNotNull);
    expect(host.linetypes.keys, contains('N|Dash'));
    expect(host.textStyles.keys, contains('N|Notes'));
  });

  test('another path keeps the name, and undo brings the old one back', () {
    attach('A', 'a/part.dxf');
    final next = xref('A', 'b/part.dxf');
    keeper
      ..setPath('A', 'b/part.dxf', read(next), overlay: true)
      ..setPath('OWN', 'b/part.dxf', read(next));
    expect(lengthOf('A'), 200);
    expect(d.block('A')!.isOverlay, isTrue);
    expect(d.block('OWN')!.isXref, isFalse);
    session.undo();
    expect(lengthOf('A'), 100);
    expect(d.block('A')!.xrefPath, 'a/part.dxf');
  });

  test('paths change together when the drawing moves', () {
    attach('A', 'a/part.dxf');
    attach('B', 'b/part.dxf');
    keeper.movePaths({
      'A': '../a/part.dxf',
      'B': 'b/part.dxf',
      'OWN': 'x',
      'NONE': 'x',
    });
    expect(d.block('A')!.xrefPath, '../a/part.dxf');
    expect(lengthOf('A'), 100);
    expect(d.block('A|PIN'), isNotNull);
    session.undo();
    expect(d.block('A')!.xrefPath, 'a/part.dxf');
    d.blocks['E'] = xref('E', 'gone.dxf');
    keeper.movePaths({'E': 'also gone.dxf'});
    expect(keeper.contentsOf(d.block('E')!), isNull);
  });

  test('pictures and fonts of the file come along', () {
    final b = xref('A', 'a/part.dxf'), found = read(b);
    keeper.attach(
      d.modelSpace,
      b,
      found.copyWith(
        images: {'x.png': Uint8List(1)},
        fonts: {'a.shx': Uint8List(2)},
      ),
      inserts: [insert('A')],
    );
    expect(d.images.keys, ['x.png']);
    expect(d.fonts.keys, ['a.shx']);
  });

  test('binding makes it part of the drawing', () {
    attach('N', 'nest.dxf');
    session.putLayer(d.layer('N|Walls')!.copyWith(on: false));
    // Takes the first names and the identity of the part.
    d.blocks[r'N$0$PIN'] = CadBlock(r'N$0$PIN', source: 'id-1');
    d.invalidateIndexes();
    expect(keeper.bind('N', designs: const Ids()), isTrue);
    final n = d.block('N')!;
    expect(n.isXref, isFalse);
    expect(ownXrefs(d), isEmpty);
    expect(d.blocks.values.any((b) => b.fromXref || b.isXref), isFalse);
    expect(d.blocks.keys.any((k) => k.contains('|')), isFalse);
    expect(d.layers.keys.any((k) => k.contains('|')), isFalse);
    final names = [for (final e in n.entities.whereType<CadInsert>()) e.block];
    expect(names.first, r'N$1$PIN');
    for (final name in names) {
      expect(d.block(name), isNotNull, reason: name);
    }
    expect(d.block(r'N$1$PIN')!.source, 'id-new');
    expect(d.layer(r'N$1$Walls')!.on, isFalse);
    expect(d.layer(r'N$1$Walls')!.linetype, r'N$1$Dash');
    expect(d.linetypes.keys, contains(r'N$1$Dash'));
    expect(d.textStyles.keys, contains(r'N$1$Notes'));

    session.undo();
    expect(d.block('N')!.isXref, isTrue);
    expect(d.block('N|PIN')!.fromXref, isTrue);
    expect(d.layer('N|Walls')!.on, isFalse);
    expect(d.block(r'N$1$PIN'), isNull);
  });

  test('binding without other parts keeps names and ids', () {
    attach('A', 'a/part.dxf');
    expect(keeper.bind('A'), isTrue);
    expect(d.block(r'A$0$PIN')!.source, 'id-1');
    expect(d.block('A')!.entities.last, isA<CadInsert>());
    expect(keeper.bind('A'), isFalse);
    d.blocks['Z'] = xref('Z', 'gone.dxf');
    expect(keeper.bind('Z'), isFalse);
  });

  test('sizes on a sheet follow a part whose file changed', () {
    files['box.dxf'] = () => CadDrawing(
      modelSpace: [
        for (final (a, b) in const [
          (CadVec3.zero, CadVec3(100, 0)),
          (CadVec3(100, 0), CadVec3(100, 40)),
          (CadVec3(100, 40), CadVec3(0, 40)),
          (CadVec3(0, 40), CadVec3.zero),
        ])
          CadLine(p0, start: a, end: b),
      ],
    );
    CadViewport view() => const CadViewport(
      p0,
      center: CadVec3.zero,
      width: 400,
      height: 400,
      viewCenter: CadVec3.zero,
      viewHeight: 400,
    );
    d.blocks['*Paper_Space'] = CadBlock(
      '*Paper_Space',
      entities: [
        view(),
        view(),
        CadDimension(
          p0,
          kind: CadDimensionKind.aligned,
          points: const [CadVec3.zero, CadVec3(100, 0), CadVec3(0, -10)],
        ).redrawn()!,
      ],
    );
    d.layouts.add(const CadLayout('S', block: '*Paper_Space'));
    d.invalidateIndexes();
    attach('BOX', 'box.dxf');
    CadDimension dim() =>
        d.block('*Paper_Space')!.entities.last as CadDimension;
    expect(dim().measurement, 100);
    session.markSaved();
    files['box.dxf'] = () => CadDrawing(
      modelSpace: [
        for (final (a, b) in const [
          (CadVec3.zero, CadVec3(150, 0)),
          (CadVec3(150, 0), CadVec3(150, 40)),
          (CadVec3(150, 40), CadVec3(0, 40)),
          (CadVec3(0, 40), CadVec3.zero),
        ])
          CadLine(p0, start: a, end: b),
      ],
    );
    keeper.reload({'BOX': read(d.block('BOX')!)});
    expect(dim().measurement == 150 || isLost(dim()), isTrue);
    // That is a change of this drawing.
    expect(session.dirty, isTrue);
    expect(session.undoLabel, 'Reload');
    session.undo();
    expect((d.block('BOX')!.entities.first as CadLine).end.x, 150);
  });

  test('what goes along with an edit goes along with a file', () {
    attach('A', 'a/part.dxf');
    session.companion = (edit) {
      expect(edit().blocks.keys, contains('A'));
      return (blocks: [CadBlock('VIEW')], replace: const {});
    };
    keeper.reload({'A': read(d.block('A')!)});
    expect(d.block('VIEW'), isNotNull);
  });
}
