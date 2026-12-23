// 2D views of the model follow a part that is edited.
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

PartSource _box(double height, {String? id}) => PartSource.solids([
  SolidFeature(
    kind: SolidKind.extrusion,
    sizes: {SolidSize.height: height},
    outline: rectangleLoop(0, 0, 40, 20),
  ),
], id: id);

void main() {
  test('editing a part draws its views again, in the same step', () {
    final part = _box(10);
    final c = CadViewController(
      CadDrawing(
        units: CadUnits.millimeters,
        blocks: {'BOX': part.block('BOX')!},
        modelSpace: [
          const CadInsert(
            CadEntityProps(),
            block: 'BOX',
            position: CadVec3.zero,
          ),
        ],
      ),
    )..attachViewport(const Size(800, 800));
    for (final i in ['VIEWBASE', '', '0,-100', '100,-100', '']) {
      expect(c.commandInput(i), isTrue, reason: i);
    }
    double height(String block) {
      final b = CadBounds();
      for (final e in c.drawing.block(block)!.entities.cast<CadLine>()) {
        b.add(e.start.x, e.start.y);
        b.add(e.end.x, e.end.y);
      }
      return b.height;
    }

    expect(height('VIEW1'), closeTo(10, 1e-9));
    expect(putPart(c, _box(25, id: part.id), label: 'Edit'), isTrue);
    expect(height('VIEW1'), closeTo(25, 1e-9));
    expect(height('VIEW2'), closeTo(25, 1e-9));
    c.undo();
    expect(height('VIEW1'), closeTo(10, 1e-9));
  });
}
