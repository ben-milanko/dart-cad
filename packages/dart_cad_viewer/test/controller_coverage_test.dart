// CadViewController paths without a widget: spaces and layouts, units,
// zoom, snaps, grips and the command line plumbing.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = 'A']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

const _viewport = CadViewport(
  CadEntityProps(layer: 'VP'),
  center: CadVec3(100, 100),
  width: 100,
  height: 100,
  viewCenter: CadVec3(50, 25),
  viewHeight: 100,
);

/// Model space plus two layouts: one with a viewport, one empty.
CadDrawing _withLayouts({String? initial}) => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'A': const CadLayer('A')},
  modelSpace: [_line(0, 0, 100, 0), _line(100, 0, 100, 50)],
  blocks: {
    '*Paper_Space': CadBlock(
      '*Paper_Space',
      entities: [_viewport, _line(0, 0, 200, 0, 'BORDER')],
    ),
    '*Paper_Space0': CadBlock('*Paper_Space0'),
  },
  layouts: [
    const CadLayout('Sheet', block: '*Paper_Space', unitsPerMm: 1),
    const CadLayout('Empty', block: '*Paper_Space0', tabOrder: 1),
  ],
  initialLayout: initial,
);

CadViewController _ctl(CadDrawing d, {bool editable = true}) {
  final c = CadViewController(d, editable: editable);
  c.attachViewport(const Size(400, 300));
  return c;
}

void main() {
  test('spaces: equality, names, switching and the initial layout', () {
    const m = CadModelSpace();
    expect(m, const CadModelSpace());
    expect(m.hashCode, 0);
    expect(m.toString(), 'Model');
    const l = CadLayoutSpace(CadLayout('Sheet', block: '*Paper_Space'));
    expect(l, const CadLayoutSpace(CadLayout('Other', block: '*Paper_Space')));
    expect(l == const CadLayoutSpace(CadLayout('S', block: 'x')), isFalse);
    expect(l.hashCode, '*Paper_Space'.hashCode);
    expect(l.toString(), 'Sheet');

    final c = _ctl(_withLayouts());
    expect(c.spaces, hasLength(2)); // the empty layout isn't offered
    expect(c.space, isA<CadModelSpace>());
    c.select([c.entities.first]);
    c.runCommand('LINE');
    final sheet = c.spaces[1];
    c.space = sheet;
    c.space = sheet; // no change
    expect(c.command, isNull);
    expect(c.selection, isEmpty);
    expect(c.unitLabel, 'mm');
    expect(c.entities, hasLength(2));
    expect(c.layers, contains('BORDER'));

    final opened = _ctl(_withLayouts(initial: 'Sheet'));
    expect(opened.space.toString(), 'Sheet');
  });

  test('edits in a layout; viewport edits rebuild the whole list', () {
    final c = _ctl(_withLayouts(initial: 'Sheet'));
    c.zoomExtents();
    final before = c.displayList.primitives.length;
    c.addEntities([_line(0, 10, 50, 10, 'NEW')], select: true);
    expect(c.selection, hasLength(1));
    expect(c.displayList.primitives.length, before + 1);
    // Copying the viewport is a viewport edit: a full rebuild, which
    // still shows model space through both windows.
    final vp = c.entities.whereType<CadViewport>().single;
    c.select([vp]);
    c.transformSelection(CadTransforms.move(0, 120), copy: true);
    expect(c.entities.whereType<CadViewport>(), hasLength(2));
    expect(c.displayList.primitives.length, greaterThan(before + 1));
    expect(c.undo(), isTrue);
    expect(c.entities.whereType<CadViewport>(), hasLength(1));
  });

  test('a layout of unknown units has no unit label', () {
    final d = _withLayouts();
    d.layouts[0] = const CadLayout('Sheet', block: '*Paper_Space');
    final c = _ctl(d);
    c.space = c.spaces[1];
    expect(c.unitLabel, '');
    expect(c.formatLength(12.5), '12.50');
  });

  test('a layout plotted at one inch to the unit measures in inches', () {
    final d = _withLayouts();
    d.layouts[0] = const CadLayout(
      'Sheet',
      block: '*Paper_Space',
      unitsPerMm: 1 / 25.4,
    );
    final c = _ctl(d);
    c.space = c.spaces[1];
    expect(c.unitLabel, 'in');
  });

  test('unit labels and number formatting', () {
    final d = CadDrawing(modelSpace: [_line(0, 0, 1, 1)]);
    final c = _ctl(d);
    final want = {
      CadUnits.unitless: '',
      CadUnits.inches: 'in',
      CadUnits.feet: 'ft',
      CadUnits.miles: 'mi',
      CadUnits.millimeters: 'mm',
      CadUnits.centimeters: 'cm',
      CadUnits.meters: 'm',
      CadUnits.kilometers: 'km',
    };
    for (final MapEntry(:key, :value) in want.entries) {
      d.units = key;
      expect(c.unitLabel, value);
    }
    d.units = CadUnits.unitless;
    expect(c.formatLength(0), '0.000');
    expect(c.formatLength(12345), '12345');
    expect(c.formatLength(0.000012), '0.0000');
    c.zoomAt(Offset.zero, 1e-6 / c.scale);
    expect(c.formatCoordinate(1.23456), '1');
    c.zoomAt(Offset.zero, 1000 / c.scale);
    expect(c.formatCoordinate(1.23456), '1.235');
  });

  test('layer visibility, solo, all, lineweights, background', () {
    final c = _ctl(_withLayouts());
    var notified = 0;
    c.addListener(() => notified++);
    final v = c.contentVersion;
    c.setAllLayersVisible(false);
    expect(c.visibleLayerCount, 0);
    // Everything hidden: zoom extents fits all there is.
    c.zoomExtents();
    expect(c.center.dx, closeTo(50, 1e-9));
    c.setAllLayersVisible(true);
    c.soloLayer('A');
    expect(c.visibleLayerCount, 1);
    c.setLayerVisible('A', true); // already
    c.showLineweights = false;
    c.showLineweights = false;
    expect(c.showLineweights, isFalse);
    c.darkBackground = false;
    c.darkBackground = false;
    expect(c.darkBackground, isFalse);
    expect(c.contentVersion, greaterThan(v));
    expect(notified, greaterThan(4));
  });

  test('read-only controllers list only used layers and have no grips', () {
    final d = _withLayouts()..layers['UNUSED'] = const CadLayer('UNUSED');
    final ro = _ctl(d, editable: false);
    expect(ro.listedLayers, isNot(contains('UNUSED')));
    expect(ro.tool, CadTool.pan);
    expect(ro.defaultTool, CadTool.pan);
    ro.select([ro.entities.first]);
    expect(ro.grips, isEmpty);
    // Hovering a read-only view reports the world point only.
    ro.hover(const Offset(200, 150));
    expect(ro.pointer.value!.hover, isNull);
    final ed = _ctl(d);
    expect(ed.listedLayers, contains('UNUSED'));
  });

  test('zooming, panning and empty viewports', () {
    final c = CadViewController(CadDrawing());
    // No viewport yet: extents is the identity.
    c.zoomExtents();
    expect(c.scale, 1);
    expect(c.center, Offset.zero);
    c.zoomToRect(const Rect.fromLTWH(0, 0, 50, 50)); // no viewport: ignored
    c.attachViewport(const Size(200, 100));
    c.attachViewport(const Size(200, 100)); // same size
    c.zoomBy(2);
    expect(c.scale, 2);
    c.panBy(const Offset(10, -10));
    expect(c.center, const Offset(-5, -5));
    c.zoomToRect(const Rect.fromLTWH(0, 0, 2, 2)); // too small
    expect(c.scale, 2);
    c.zoomToRect(const Rect.fromLTWH(0, 0, 100, 50));
    expect(c.scale, closeTo(4, 1e-9));
    c.hover(null);
    expect(c.pointer.value, isNull);
    final blind = CadViewController(CadDrawing());
    blind.hover(Offset.zero); // no viewport
    expect(blind.pointer.value, isNull);
  });

  test('osnap modes, ortho, polar and grid snap from a base point', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [_line(0, 0, 100, 0), _line(0, 100, 100, 100)],
      ),
    );
    c.zoomExtents();
    c.setOsnapMode(CadOsnapMode.nearest, true);
    expect(c.osnapModes, contains(CadOsnapMode.nearest));
    c.setOsnapMode(CadOsnapMode.nearest, false);
    expect(c.osnapModes, isNot(contains(CadOsnapMode.nearest)));

    c.runCommand('LINE');
    c.commandInput('50,50');
    c.osnapOn = false;
    c.polarOn = false;
    // Ortho: horizontal when the cursor is more across than up, and
    // vertical otherwise.
    c.toggleOrtho();
    expect(c.orthoOn, isTrue);
    c.hover(c.toScreen(const Offset(80, 55)));
    expect(c.pointer.value!.ortho, const Offset(80, 50));
    c.hover(c.toScreen(const Offset(52, 80)));
    expect(c.pointer.value!.ortho, const Offset(50, 80));
    // Polar turns ortho off.
    c.togglePolar();
    expect(c.orthoOn, isFalse);
    c.hover(c.toScreen(const Offset(70, 70.1)));
    expect(c.pointer.value!.polarAngle, closeTo(math.pi / 4, 1e-9));
    // Far off any ray: no polar point.
    c.hover(c.toScreen(const Offset(70, 58)));
    expect(c.pointer.value!.polarAngle, isNull);
    c.togglePolar();
    c.toggleGridSnap();
    c.hover(c.toScreen(const Offset(61.3, 58)));
    final g = c.gridSpacing;
    final p = c.pointer.value!.point;
    expect(p.dx / g, closeTo((p.dx / g).roundToDouble(), 1e-9));
    c.toggleGridSnap();
    c.toggleGrid();
    expect(c.gridOn, isFalse);
    c.toggleOsnap();
    expect(c.osnapOn, isTrue);
    // With osnap modes all off, vertices still snap.
    c.osnapModes = {};
    c.hover(c.toScreen(const Offset(100.1, 0.1)));
    expect(c.pointer.value!.snap, const Offset(100, 0));
    expect(c.pointer.value!.snapMode, isNull);
    c.cancel();
  });

  test('grid spacing steps 1, 2, 5', () {
    final c = _ctl(CadDrawing(modelSpace: [_line(0, 0, 1, 1)]));
    for (final (scale, want) in [(12.0, 1.0), (6.0, 2.0), (3.0, 5.0)]) {
      c.zoomAt(Offset.zero, scale / c.scale);
      expect(c.gridSpacing, closeTo(want, 1e-9), reason: '$scale');
    }
  });

  test('grips on many entity kinds; drag cancel; drag to nowhere', () {
    final c = _ctl(
      CadDrawing(
        units: CadUnits.millimeters,
        modelSpace: [
          _line(0, 0, 100, 0),
          const CadCircle(
            CadEntityProps(layer: 'A'),
            center: CadVec3(50, 50),
            radius: 10,
          ),
          const CadArc(
            CadEntityProps(layer: 'A'),
            center: CadVec3(150, 50),
            radius: 10,
            startAngle: 0,
            endAngle: 2,
          ),
          CadPolyline(
            const CadEntityProps(layer: 'A'),
            vertices: const [
              CadPolylineVertex(0, 100),
              CadPolylineVertex(50, 120),
            ],
          ),
          const CadText(
            CadEntityProps(layer: 'A'),
            text: 'T',
            position: CadVec3(10, 10),
            height: 5,
          ),
          const CadPoint(CadEntityProps(layer: 'A'), position: CadVec3(5, 5)),
        ],
      ),
    );
    c.zoomExtents();
    c.selectAll();
    expect(c.grips.length, greaterThan(10));
    final (_, g) = c.grips.firstWhere((x) => x.$1 is CadLine);
    final at = c.toScreen(Offset(g.x, g.y));
    expect(c.beginGripDrag(at), isTrue);
    expect(c.gripPreview(const Offset(1, 1)), isNotNull);
    // Escape drops a grip drag first.
    c.cancel();
    expect(c.gripDrag, isNull);
    expect(c.gripPreview(Offset.zero), isNull);
    c.endGripDrag(at); // no drag
    expect(c.beginGripDrag(const Offset(-50, -50)), isFalse);
    // A running command hides the grips.
    c.runCommand('MOVE');
    expect(c.grips, isEmpty);
  });

  test('dropping a grip where it started changes nothing', () {
    final c = _ctl(CadDrawing(modelSpace: [_line(0, 0, 100, 0)]));
    c.zoomExtents();
    c.selectAll();
    final (_, g) = c.grips.first;
    final at = c.toScreen(Offset(g.x, g.y));
    expect(c.beginGripDrag(at), isTrue);
    c.endGripDrag(at);
    expect(c.session.canUndo, isFalse);
  });

  test('measuring by taps; tool changes; Escape order', () {
    final c = _ctl(_withLayouts());
    c.zoomExtents();
    c.tool = CadTool.measure;
    c.tool = CadTool.measure;
    c.measureTap(c.toScreen(Offset.zero));
    expect(c.measureFrom, Offset.zero);
    c.measureTap(c.toScreen(const Offset(100, 0)));
    expect(c.measurement!.distance, closeTo(100, 1e-9));
    expect(c.measurement!.angleDegrees, closeTo(0, 1e-9));
    expect(
      const CadMeasurement(Offset.zero, Offset(0, -1)).angleDegrees,
      closeTo(270, 1e-9),
    );
    c.cancel(); // drops the measurement
    expect(c.measurement, isNull);
    expect(c.tool, CadTool.measure);
    c.cancel(); // back to select
    expect(c.tool, CadTool.select);
    c.tool = CadTool.pan;
    // Starting a command from another tool returns to select.
    c.startCommand(LineCommand(c));
    expect(c.tool, CadTool.select);
  });

  test('undo and redo from the command line; history cap', () {
    final c = _ctl(_withLayouts());
    c.runCommand('U'); // nothing to undo
    c.addEntities([_line(0, 0, 1, 1)]);
    c.addEntities(const []); // no-op
    c.runCommand('UNDO');
    expect(c.history.last, startsWith('Undid'));
    c.runCommand('REDO');
    expect(c.entities, hasLength(3));
    for (var i = 0; i < 250; i++) {
      c.commandInput('NOPE$i');
    }
    expect(c.history, hasLength(200));
  });

  test('trim pieces replace; erase removes; setSelectionProps', () {
    final c = _ctl(_withLayouts());
    final a = c.entities.first;
    c.select([a]);
    c.replaceWithPieces(a, const []);
    expect(c.entities, hasLength(1));
    expect(c.selection, isEmpty);
    final b = c.entities.first;
    c.replaceWithPieces(b, [_line(0, 0, 1, 0), _line(2, 0, 3, 0)]);
    expect(c.entities, hasLength(2));
    c.selectAll();
    c.setSelectionProps((p) => p.copyWith(layer: 'Z'));
    expect(c.entities.every((e) => e.props.layer == 'Z'), isTrue);
    c.eraseSelection();
    expect(c.entities, isEmpty);
    c.eraseSelection(); // nothing selected
  });

  test('tapAt with a command that picks objects uses the raw point', () {
    final c = _ctl(_withLayouts());
    c.zoomExtents();
    c.runCommand('O');
    c.commandInput('5');
    c.tapAt(c.toScreen(const Offset(50, 0)));
    expect(c.selection, hasLength(1));
    c.tapAt(c.toScreen(const Offset(50, 10)));
    expect(c.entities, hasLength(3));
    c.cancel();
  });

  test('a block on a frozen layer shows once its layer is turned on', () {
    final c = _ctl(
      CadDrawing(
        layers: {
          'A': const CadLayer('A'),
          'ICE': const CadLayer('ICE', frozen: true),
        },
        blocks: {
          'B': CadBlock('B', entities: [_line(0, 0, 10, 0)]),
        },
        modelSpace: [
          const CadInsert(
            CadEntityProps(layer: 'ICE'),
            block: 'B',
            position: CadVec3.zero,
          ),
        ],
      ),
    );
    expect(c.layers, ['A', 'ICE']);
    c.selectAll();
    expect(c.selection, isEmpty);
    expect(c.entityAt(const Offset(5, 0)), isNull);
    c.setLayerVisible('ICE', true);
    expect(c.entityAt(const Offset(5, 0)), isNotNull);
    c.selectAll();
    expect(c.selection, hasLength(1));
  });
}
