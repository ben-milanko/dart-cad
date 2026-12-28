import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _line = CadLine(
  CadEntityProps(),
  start: CadVec3(0, 0),
  end: CadVec3(10, 0),
);
const _circle = CadCircle(CadEntityProps(), center: CadVec3(5, 5), radius: 2);

CadDrawing _drawing({CadUnits units = CadUnits.millimeters}) => CadDrawing(
  units: units,
  modelSpace: [_line],
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [
        _circle,
        const CadHatch(
          CadEntityProps(),
          loops: [],
          solid: true,
          boundary: [_circle],
        ),
      ],
    ),
  },
  layouts: [const CadLayout('Plan', block: '*Paper_Space', tabOrder: 3)],
  initialLayout: 'Plan',
);

final _model = CadBounds()
  ..add(0, 0)
  ..add(9000, 5000);

void main() {
  test('names', () {
    final d = _drawing(), plan = d.layouts.single;
    expect(layoutNameProblem(d, ' '), CadLayoutNameProblem.empty);
    expect(layoutNameProblem(d, 'plan'), CadLayoutNameProblem.taken);
    expect(layoutNameProblem(d, 'PLAN', plan), isNull);
    expect(layoutNameProblem(d, 'Model'), CadLayoutNameProblem.taken);
    expect(layoutNameProblem(d, 'a/b'), CadLayoutNameProblem.invalid);
    expect(layoutNameProblem(d, 'a' * 256), CadLayoutNameProblem.invalid);
    expect(layoutNameProblem(d, 'Étage 1'), isNull);
    d.layouts.add(const CadLayout('LAYOUT1', block: 'x'));
    expect(newLayoutName(d), 'Layout2');
  });

  test('a new layout is an A3 sheet with the model on it', () {
    final d = _drawing();
    final (layout, block) = makeLayout(d, _model);
    expect((layout.name, layout.block), ('Layout1', '*Paper_Space0'));
    expect((layout.tabOrder, layout.unitsPerMm), (4, 1.0));
    expect((layout.page!.width, layout.page!.height), (420.0, 297.0));
    final [sheet as CadViewport, view as CadViewport] = block.entities;
    expect(viewportBounds(sheet).maxX, 400);
    expect(viewportBounds(view).maxY, 277);
    expect(view.scale, closeTo(1 / 25, 1e-12));
    expect(makeLayout(CadDrawing(), CadBounds()).$1.block, '*Paper_Space');

    // In inches, on tabloid paper.
    final (inches, _) = makeLayout(
      _drawing(units: CadUnits.feet),
      CadBounds(),
      name: 'A',
    );
    expect(inches.name, 'A');
    expect(inches.page!.width, 431.8);
    expect(inches.unitsPerMm, closeTo(1 / 25.4, 1e-12));

    // Then like the last one.
    d.layouts.add(
      copyLayout(layout, page: pageWithPaper(layout.page, 210, 297)),
    );
    expect(makeLayout(d, _model).$1.page!.width, 210);
  });

  test('a copy has its own objects, with hatches following them', () {
    final d = _drawing();
    final (copy, block) = duplicateLayout(d, d.layouts.single);
    expect((copy.name, copy.block), ('Plan (2)', '*Paper_Space0'));
    final [circle, hatch as CadHatch] = block.entities;
    expect(circle, isNot(same(_circle)));
    expect(hatch.boundary.single, same(circle));
    d.layouts.add(copy);
    d.blocks['*Paper_Space0'] = block;
    final (again, _) = duplicateLayout(d, copy);
    expect((again.name, again.block), ('Plan (3)', '*Paper_Space1'));
  });

  test('other paper keeps margins that fit', () {
    const page = CadPageSetup(
      width: 420,
      height: 297,
      left: 100,
      right: 100,
      bottom: 5,
    );
    final turned = pageWithPaper(page, 297, 420);
    expect((turned.width, turned.left, turned.bottom), (297.0, 100.0, 5.0));
    final small = pageWithPaper(page, 148, 210);
    expect((small.left, small.right, small.bottom), (0.0, 0.0, 0.0));
    expect(pageWithPaper(null, 210, 297).top, 10);
  });

  test('changes to layouts are undone and redone', () {
    final d = _drawing(), s = CadEditSession(d);
    final plan = d.layouts.single, sheet = d.block('*Paper_Space')!;
    final (made, block) = makeLayout(d, _model);
    s.changeLayouts([plan, made], add: [block], label: 'New');
    expect(d.block(made.block), same(block));
    expect(s.lastChange, isNull);

    final renamed = copyLayout(plan, name: 'Ground');
    s.changeLayouts([renamed, made]);
    expect(d.initialLayout, 'Ground');
    s.changeLayouts([made]);
    expect(d.initialLayout, isNull);
    expect(d.block('*Paper_Space'), isNull);

    s.undo();
    expect(d.block('*Paper_Space'), same(sheet));
    expect((d.layouts.length, d.initialLayout), (2, 'Ground'));
    s
      ..undo()
      ..undo();
    expect(d.layouts.single, same(plan));
    expect(d.initialLayout, 'Plan');
    expect(d.block(made.block), isNull);
    expect(s.dirty, isFalse);
    s.redo();
    expect(d.layouts, [same(plan), same(made)]);
  });

  test('a new layout brings what it uses, and takes it along', () {
    final d = _drawing(), s = CadEditSession(d);
    final (made, block) = makeLayout(d, _model);
    s.changeLayouts(
      [...d.layouts, made],
      add: [block],
      define: CadDefinitions(
        blocks: [CadBlock('View')],
        layers: const [CadLayer('VISIBLE')],
        linetypes: const [CadLinetype('HIDDEN')],
        dimStyles: const [CadDimStyle('Workshop', {})],
      ),
    );
    List<bool> has() => [
      d.block('View') != null,
      d.layer('VISIBLE') != null,
      d.linetypes.containsKey('HIDDEN'),
      d.dimStyles.containsKey('Workshop'),
    ];
    expect(has(), everyElement(isTrue));
    s.undo();
    expect(has(), everyElement(isFalse));
    s.redo();
    expect(has(), everyElement(isTrue));
  });
}
