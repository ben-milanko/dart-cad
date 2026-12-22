// Edits leave objects on locked and hidden layers alone, and stray letters
// don't end a command.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double y, String layer) => CadLine(
  CadEntityProps(layer: layer),
  start: CadVec3(0, y),
  end: CadVec3(100, y),
);

/// A line each on a plain, a locked, a hidden and a frozen layer, 10 apart.
CadViewController _ctl({
  List<CadEntity> more = const [],
  Map<String, CadBlock> blocks = const {},
}) {
  final c = CadViewController(
    CadDrawing(
      layers: {
        '0': const CadLayer('0'),
        'Locked': const CadLayer('Locked', locked: true),
        'Off': const CadLayer('Off', on: false),
        'Frozen': const CadLayer('Frozen', frozen: true),
      },
      blocks: {...blocks},
      modelSpace: [
        _line(0, '0'),
        _line(10, 'Locked'),
        _line(20, 'Off'),
        _line(30, 'Frozen'),
        ...more,
      ],
    ),
  )..attachViewport(const Size(800, 600));
  return c..zoomToRect(const Rect.fromLTWH(200, 100, 400, 400));
}

void _type(CadViewController c, String words) {
  for (final w in words.split(' ')) {
    c.commandInput(w);
  }
}

void _click(CadViewController c, Offset world) => c.tapAt(c.toScreen(world));

void main() {
  test('STRETCH moves only what can be selected', () {
    final c = _ctl();
    final before = [...c.entities];
    _type(c, 'S 80,-10 120,50');
    expect(c.selection, [before.first]);
    c.commandInput('0,0');
    expect(c.command!.preview(const Offset(20, 0)), hasLength(1));
    c.commandInput('20,0');
    expect((c.entities.first as CadLine).end.x, 120);
    expect(c.entities.skip(1), before.skip(1));
  });

  test('every way of selecting leaves locked and hidden objects out', () {
    final c = _ctl();
    final free = c.entities.first;
    c.selectAll();
    expect(c.selection, [free]);
    c.select(c.entities);
    expect(c.selection, [free]);
    c.clearSelection();
    c.selectBox(
      c.toScreen(const Offset(120, -10)),
      c.toScreen(const Offset(-10, 50)),
    );
    expect(c.selection, [free]);
    for (final y in [10.0, 20.0, 30.0]) {
      expect(c.entityAt(Offset(25, y)), isNull, reason: '$y');
    }
    expect(c.visibleEntityAt(const Offset(25, 10)), c.entities[1]);
  });

  test('locking or hiding a layer lets go of what is selected on it', () {
    for (final change in <void Function(CadViewController)>[
      (c) => c.setLayerLocked('Mine', true),
      (c) => c.setLayerVisible('Mine', false),
      (c) => c.setLayerFrozen('Mine', true),
    ]) {
      final c = _ctl(more: [_line(40, 'Mine')]);
      final free = c.entities.first, mine = c.entities.last;
      c.select([free, mine]);
      final shown = c.selectionVersion;
      change(c);
      expect(c.selection, [free]);
      expect(c.selectionVersion, greaterThan(shown));
      c.eraseSelection();
      expect(c.entities, contains(mine));
    }
  });

  test('a command holding an object ends when its layer is locked', () {
    final c = _ctl(more: [_line(40, 'Mine')]);
    c.filletRadius = 0;
    c.runCommand('FILLET');
    _click(c, const Offset(25, 40));
    expect(c.selection, hasLength(1));
    c.setLayerLocked('Mine', true);
    expect(c.command, isNull);

    // One still collecting objects carries on without it.
    c.setLayerLocked('Mine', false);
    c.runCommand('MOVE');
    _click(c, const Offset(25, 40));
    expect(c.selection, hasLength(1));
    c.setLayerLocked('Mine', true);
    expect(c.selection, isEmpty);
    expect(c.command, isA<MoveCommand>());

    // Locking a layer it has nothing on doesn't disturb a command.
    c.cancel();
    _type(c, 'PL 0,0 5,5');
    c.setLayerLocked('Mine', false);
    expect(c.command, isA<PolylineCommand>());
  });

  test('a grip being dragged is dropped when its layer is locked', () {
    final c = _ctl(more: [_line(40, 'Mine')]);
    c.select([c.entities.last]);
    expect(c.beginGripDrag(c.toScreen(const Offset(100, 40))), isTrue);
    c.setLayerLocked('Mine', true);
    expect(c.gripDrag, isNull);
  });

  test('objects moved to a locked layer are let go', () {
    final c = _ctl();
    c.select([c.entities.first]);
    c.setSelectionProps((p) => p.copyWith(layer: 'Locked'));
    expect(c.entities.first.props.layer, 'Locked');
    expect(c.selection, isEmpty);
  });

  test('a block goes by the layer it is on, not those inside it', () {
    final blocks = {
      'OnLocked': CadBlock('OnLocked', entities: [_line(0, 'Locked')]),
      'Plain': CadBlock('Plain', entities: [_line(0, 'Mine')]),
    };
    final c = _ctl(
      blocks: blocks,
      more: const [
        CadInsert(
          CadEntityProps(),
          block: 'OnLocked',
          position: CadVec3(0, 50),
        ),
        CadInsert(
          CadEntityProps(layer: 'Locked'),
          block: 'Plain',
          position: CadVec3(0, 60),
        ),
      ],
    );
    final free = c.entities[4], locked = c.entities[5];
    expect(c.entityAt(const Offset(25, 50)), free);
    expect(c.entityAt(const Offset(25, 60)), isNull);
    expect(c.isSelectable(free), isTrue);
    expect(c.isSelectable(locked), isFalse);
    _type(c, 'S -10,45 120,65 0,0 5,0');
    expect((c.entities[4] as CadInsert).position.x, 5);
    expect(c.entities[5], locked);
  });

  test('exploding into a locked layer leaves those parts unselected', () {
    final c = _ctl(
      blocks: {
        'B': CadBlock('B', entities: [_line(0, 'Locked'), _line(5, '0')]),
      },
      more: const [
        CadInsert(CadEntityProps(), block: 'B', position: CadVec3(0, 50)),
      ],
    );
    c.select([c.entities.last]);
    c.runCommand('EXPLODE');
    expect(c.entities, hasLength(6));
    expect([for (final e in c.selection) e.props.layer], ['0']);
  });

  test('a letter that is not an option keeps the command and its points', () {
    final c = _ctl();
    final n = c.entities.length;
    _type(c, 'PL 0,0 50,0');
    expect(c.commandInput('A'), isFalse);
    expect(c.command, isA<PolylineCommand>());
    expect(c.history.last, contains('A'));
    _type(c, '50,50');
    c.enter();
    expect(c.entities, hasLength(n + 1));
    expect((c.entities.last as CadPolyline).vertices, hasLength(3));

    // The same for every command, at its first prompt and once under way.
    for (final (name, _, _) in commandHelp) {
      if (commandFor(name, c) == null) continue;
      c.cancel();
      c.selectAll();
      c.runCommand(name);
      final running = c.command;
      if (running == null || running.acceptsText) continue;
      for (final step in ['', '1,1']) {
        if (step.isNotEmpty) c.commandInput(step);
        if (c.command == null || c.command!.acceptsText) break;
        c.commandInput('LINE');
        c.commandInput('M');
        expect(c.command, same(running), reason: '$name $step');
      }
    }
  });
}
