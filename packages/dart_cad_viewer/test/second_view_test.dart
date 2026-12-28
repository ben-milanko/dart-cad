import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x) =>
    CadLine(const CadEntityProps(), start: CadVec3(x, 0), end: CadVec3(x, 10));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CadViewController a, b;
  setUp(() {
    a = CadViewController(
      CadDrawing(
        layers: {'0': const CadLayer('0'), 'Walls': const CadLayer('Walls')},
        modelSpace: [_line(0), _line(5)],
      ),
    );
    b = CadViewController(a.drawing, session: a.session);
  });
  tearDown(() {
    b.dispose();
    a.dispose();
  });

  test('both see each edit, and share its undo', () {
    var told = 0;
    a.addListener(() => told++);
    b.addEntities([_line(20)]);
    expect(told, greaterThan(0));
    expect(a.entities, hasLength(3));
    expect(a.displayList.primitives, hasLength(3));
    expect(a.undo(), isTrue);
    expect(b.entities, hasLength(2));
    expect(b.displayList.primitives, hasLength(2));
    expect(b.session.canRedo, isTrue);
  });

  test('a view keeps its own selection, less what the other deletes', () {
    final [first, second] = [...a.entities];
    a.select([first, second]);
    expect(b.selection, isEmpty);
    b
      ..select([first])
      ..runCommand('ERASE');
    expect(a.selection, [second]);
  });

  test('an edit in one ends the command of the other, not its own', () {
    a.runCommand('LINE');
    b.runCommand('LINE');
    a
      ..commandInput('0,0')
      ..commandInput('3,3');
    expect(a.entities, hasLength(3));
    expect(a.command?.name, 'LINE');
    expect(b.command, isNull);
    // Reading the other view in between changes nothing.
    expect(b.canUndo, isTrue);
    a.commandInput('6,3');
    expect(a.entities, hasLength(4));
    expect(a.command?.name, 'LINE');
  });

  test('a layer renamed in one is current in both', () {
    a.currentLayer = 'Walls';
    b.currentLayer = 'Walls';
    b.renameLayer('Walls', 'Outer');
    expect((a.currentLayer, b.currentLayer), ('Outer', 'Outer'));
  });

  test('pictures added in one are read in the other', () {
    b.addImages({'x.png': Uint8List(4)});
    b.addEntities([_line(1)]);
    expect(a.images.containsKey('x.png'), isTrue);
  });

  test('closing one leaves the other', () {
    final c = CadViewController(a.drawing, session: a.session)..dispose();
    a.addEntities([_line(7)]);
    expect(c.drawing, a.drawing);
    expect(b.entities, hasLength(3));
  });
}
