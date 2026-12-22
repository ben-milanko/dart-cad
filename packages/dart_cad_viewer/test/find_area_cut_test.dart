// Finding text, AREA and cutting, driven through the controller, and the
// find bar.
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _p = CadEntityProps(layer: '0');

CadText _text(String s, double x, double y, {String layer = '0'}) => CadText(
  CadEntityProps(layer: layer),
  text: s,
  position: CadVec3(x, y),
  height: 2,
);

const _square = CadPolyline(
  _p,
  closed: true,
  vertices: [
    CadPolylineVertex(0, 0),
    CadPolylineVertex(2000, 0),
    CadPolylineVertex(2000, 1000),
    CadPolylineVertex(0, 1000),
  ],
);

CadViewController _ctl(
  List<CadEntity> es, {
  CadUnits units = CadUnits.millimeters,
  Map<String, CadBlock> blocks = const {},
  List<CadLayout> layouts = const [],
}) {
  final c = CadViewController(
    CadDrawing(
      units: units,
      layers: {
        '0': const CadLayer('0'),
        'Notes': const CadLayer('Notes'),
        'Fixed': const CadLayer('Fixed', locked: true),
      },
      modelSpace: [...es],
      blocks: {...blocks},
      layouts: [...layouts],
    ),
  );
  c.attachViewport(const Size(800, 600));
  c.osnapOn = false;
  c.polarOn = false;
  return c;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: i);
  }
}

List<String> _found(CadViewController c) => [
  for (final m in c.findMatches) m.run.text,
];

void main() {
  group('finding text', () {
    test('any case, in reading order, through line breaks and blocks', () {
      final block = CadBlock('TAG', entities: [_text('Door 3', 0, 0)]);
      const insert = CadInsert(_p, block: 'TAG', position: CadVec3(50, 10));
      final c = _ctl(
        [
          _text('DOOR 2', 50, 80),
          _text('door 1', 0, 80),
          _text('Window', 0, 90),
          const CadMText(
            _p,
            text: r'Fire\Pdoor',
            position: CadVec3(0, 200),
            height: 2,
          ),
          insert,
        ],
        blocks: {'TAG': block},
      );
      c.findQuery = 'door';
      expect(c.findMatches, isEmpty, reason: 'not finding yet');
      c.openFind();
      expect(_found(c), ['Fire\ndoor', 'door 1', 'DOOR 2', 'Door 3']);
      expect(c.findMatches.last.source, same(insert));
      c.findQuery = ' fire  door ';
      expect(_found(c), ['Fire\ndoor']);
      c.findQuery = '  ';
      expect(c.findMatches, isEmpty);
    });

    test('goes round the matches and shows each', () {
      final c = _ctl([_text('A1', 0, 0), _text('A2', 100000, -50000)]);
      c.zoomExtents();
      c.openFind();
      c.findQuery = 'a';
      final before = (c.center, c.scale);
      expect(c.findIndex, -1);
      expect((c.center, c.scale), before, reason: 'typing leaves the view');
      c.findNext();
      expect(c.findIndex, 0);
      // Zoomed in to read it.
      expect(c.scale * 2, closeTo(18, 1e-6));
      expect((c.center - const Offset(0, 0)).distance, lessThan(5));
      c.findNext();
      expect(c.findIndex, 1);
      expect((c.center - const Offset(100000, -50000)).distance, lessThan(5));
      c.findNext();
      expect(c.findIndex, 0);
      c.findPrevious();
      expect(c.findIndex, 1);
      // A readable size is left alone; one that overflows is not.
      c.zoomBy(2);
      final scale = c.scale;
      c.findNext();
      expect(c.scale, scale);
      c.zoomBy(1000);
      c.findNext();
      expect(c.scale * 2, closeTo(18, 1e-6));

      c.findQuery = 'a2';
      expect(c.findIndex, -1);
      c.findPrevious();
      expect(c.findIndex, 0);
      c.findQuery = 'zz';
      c.findNext();
      expect(c.findIndex, -1);
      c.closeFind();
      c.closeFind();
      expect(c.finding, isFalse);
    });

    test('follows layers and edits', () {
      final c = _ctl([
        _text('Note', 0, 0, layer: 'Notes'),
        _text('Note', 0, 50),
      ]);
      c.openFind();
      c.findQuery = 'note';
      c.findPrevious();
      expect((c.findMatches.length, c.findIndex), (2, 1));
      c.setLayerVisible('Notes', false);
      expect((c.findMatches.length, c.findIndex), (1, 0));
      c.selectAll();
      c.eraseSelection();
      expect((c.findMatches.length, c.findIndex), (0, -1));
    });

    test('looks through layout viewports, not outside them', () {
      final c = _ctl(
        [_text('Seen', 0, 0), _text('Seen too far off', 5000, 0)],
        blocks: {
          '*Paper_Space': CadBlock(
            '*Paper_Space',
            entities: [
              _text('Seen on paper', 0, 200),
              // The sheet itself, then a window onto the model.
              const CadViewport(
                _p,
                center: CadVec3(100, 100),
                width: 100,
                height: 100,
                viewCenter: CadVec3.zero,
                viewHeight: 100,
              ),
              const CadViewport(
                _p,
                center: CadVec3(100, 100),
                width: 100,
                height: 100,
                viewCenter: CadVec3.zero,
                viewHeight: 100,
              ),
            ],
          ),
        },
        layouts: const [CadLayout('Sheet', block: '*Paper_Space')],
      );
      c.space = c.spaces.last;
      c.openFind();
      c.findQuery = 'seen';
      expect(_found(c), ['Seen on paper', 'Seen']);
      expect(c.findMatches.last.source, isA<CadViewport>());
    });

    test('boxes turn and slant with the text', () {
      CadTextRun run({double rotation = 0, double height = 2}) => CadTextRun(
        '0',
        foregroundColor,
        text: 'Hello',
        x: 10,
        y: 20,
        height: height,
        rotation: rotation,
      );
      final flat = CadTextMatch(run()).bounds;
      expect(flat.minX, closeTo(10, 1e-6));
      expect(flat.minY, lessThan(20));
      expect(flat.maxY, greaterThan(22));
      final up = CadTextMatch(run(rotation: 1.5707963267948966)).bounds;
      expect(up.height, closeTo(flat.width, 1e-6));
      expect(up.minY, closeTo(20, 1e-6));
      expect(CadTextMatch(run(height: 0)).corners, isEmpty);
    });
  });

  group('AREA', () {
    test('by points', () {
      final c = _ctl([]);
      _type(c, ['AA', '0,0']);
      final cmd = c.command!;
      expect(cmd.keywords, ['Undo']);
      expect(cmd.readout(const Offset(10, 0)), contains('<'));
      _type(c, ['2000,0', '2000,1000']);
      expect(cmd.keywords, ['Close', 'Undo']);
      expect(cmd.readout(const Offset(0, 1000)), '2000000 mm² (2.000 m²)');
      expect(cmd.preview(const Offset(0, 1000)), hasLength(1));
      _type(c, ['5,5', 'U', '0,1000', '']);
      expect(cmd.result, 'Area 2000000 mm² (2.000 m²), perimeter 6000 mm');
      expect(c.history.last, cmd.result);
      expect(cmd.preview(Offset.zero), hasLength(1), reason: 'outline stays');

      // The next one follows, closed by its option.
      expect(cmd.prompt, 'Specify first point');
      _type(c, ['0,0']);
      expect(cmd.result, isNull);
      _type(c, ['10,0', '10,10', 'Close']);
      expect(cmd.result, startsWith('Area 50.00 mm²'));
      expect(cmd.keyword('C'), isFalse);
      expect(cmd.keyword('U'), isFalse);
      _type(c, ['']);
      expect(c.command, isNull);
      expect(c.entities, isEmpty);
      expect(c.session.dirty, isFalse);
    });

    test('of objects, locked ones too, with a total', () {
      final c = _ctl([
        _square,
        const CadCircle(
          CadEntityProps(layer: 'Fixed'),
          center: CadVec3(4000, 500),
          radius: 500,
        ),
        const CadLine(_p, start: CadVec3(0, 2000), end: CadVec3(2000, 2000)),
      ]);
      _type(c, ['AREA', 'Object']);
      final cmd = c.command!;
      expect(cmd.prompt, 'Select a closed object');
      expect(cmd.keywords, isEmpty);
      void tap(double x, double y) => c.tapAt(c.toScreen(Offset(x, y)));
      tap(1000, 0);
      expect(cmd.result, 'Area 2000000 mm² (2.000 m²), perimeter 6000 mm');
      tap(1000, 0); // Counted once.
      expect(cmd.result, isNot(contains('Total')));
      tap(3500, 500);
      expect(cmd.result, endsWith('\nTotal area 2785398 mm² (2.785 m²)'));
      tap(1000, 500); // Nothing there.
      expect(cmd.result, contains('Total'));
      tap(1000, 2000);
      expect(cmd.result, "That object isn't closed, so it has no area.");
      expect(cmd.preview(Offset.zero), isEmpty);
      c.enter();
      expect(c.command, isNull);
    });

    test('units', () {
      String area(CadUnits u) => _ctl([], units: u).formatArea(1440);
      expect(area(CadUnits.unitless), '1440');
      expect(area(CadUnits.meters), '1440 m²');
      expect(area(CadUnits.inches), '1440 in² (10.00 ft²)');
      expect(area(CadUnits.centimeters), '1440 cm² (0.1440 m²)');
      expect(_ctl([]).formatArea(0), '0.000 mm² (0.000 m²)');
    });
  });

  test('cut removes the selection in one Undo, and pastes back', () {
    final c = _ctl([_square, _text('Keep', 0, 0)]);
    expect(c.cut(), isNull);
    c.select([_square]);
    c.runCommand('MOVE');
    final clip = c.cut(label: 'Cut')!;
    expect(c.command, isNull);
    expect(c.selection, isEmpty);
    expect(c.entities, hasLength(1));
    expect(c.session.undoLabel, 'Cut');
    c.paste(clip, CadMatrix.translation(10, 0));
    expect((c.entities.last as CadPolyline).vertices.first.x, 10);
    c.undo();
    c.undo();
    expect(c.entities.first, same(_square));
    final fixed = CadViewController(
      CadDrawing(modelSpace: [_square]),
      editable: false,
    )..select([_square]);
    expect(fixed.cut(), isNull);
  });

  testWidgets('the find bar', (t) async {
    final c = _ctl([_text('Pump', 0, 0), _text('Pump', 0, 50)]);
    var closed = 0;
    Widget app(CadViewController c) => MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: c,
          builder: (context, _) => Column(
            children: [
              if (c.finding)
                CadFindBar(controller: c, onClosed: () => closed++),
              Expanded(child: CadView(controller: c)),
            ],
          ),
        ),
      ),
    );
    await t.pumpWidget(app(c));
    expect(c.runCommand('FIND'), isTrue);
    await t.pump();
    await t.pump();
    final field = find.byType(EditableText);
    bool focused() => t.widget<EditableText>(field).focusNode.hasFocus;
    expect(focused(), isTrue);

    await t.enterText(field, 'pump');
    await t.pump();
    expect(find.text('0/2'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(find.text('1/2'), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await t.pump();
    expect(find.text('2/2'), findsOneWidget);
    await t.tap(find.byTooltip('Next match (Enter)'));
    await t.pump();
    expect(find.text('1/2'), findsOneWidget);

    await t.enterText(field, 'valve');
    await t.pump();
    expect(find.text('No matches'), findsOneWidget);

    // Asking again takes focus back.
    FocusManager.instance.primaryFocus!.unfocus();
    await t.pump();
    expect(focused(), isFalse);
    c.openFind();
    await t.pump();
    await t.pump();
    expect(focused(), isTrue);

    // Another drawing has its own search.
    final other = _ctl([])
      ..findQuery = 'other'
      ..openFind();
    await t.pumpWidget(app(other));
    expect(find.text('other'), findsOneWidget);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(closed, 1);
    expect(find.byType(CadFindBar), findsNothing);
  });
}
