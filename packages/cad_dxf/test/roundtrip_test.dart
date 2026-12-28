import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

import 'compare.dart';
import 'fixtures.dart';

void main() {
  final original = richDrawing();
  final bytes = encodeDxf(original);
  final back = readDxf(bytes);

  test('reads back as DXF AC1015 without warnings', () {
    expect(back.format, CadFormat.dxf);
    expect(back.version, 'AC1015');
    expect(sniffCadFormat(bytes), CadFormat.dxf);
    expect(
      back.diagnostics.where((d) => d.level != CadDiagnosticLevel.info),
      isEmpty,
      reason: back.diagnostics.join('\n'),
    );
    expect(back.diagnostics, isEmpty, reason: back.diagnostics.join('\n'));
  });

  test('output is ASCII and handles are unique', () {
    expect(bytes.every((b) => b < 0x80), isTrue);
    final lines = writeDxf(original).split('\n');
    final handles = <String>[];
    final classes = lines.indexOf('CLASSES');
    for (var i = classes - 1; i + 1 < lines.length; i += 2) {
      final code = lines[i].trim();
      if (code == '5' || code == '105') handles.add(lines[i + 1]);
    }
    expect(handles.toSet().length, handles.length);
    final seedAt = lines.indexOf(r'$HANDSEED');
    final seed = int.parse(lines[seedAt + 2], radix: 16);
    for (final h in handles) {
      expect(int.parse(h, radix: 16), lessThan(seed));
    }
  });

  test('opacity round-trips on objects and layers', () {
    final d = CadDrawing(
      format: CadFormat.dxf,
      layers: {
        '0': const CadLayer('0'),
        'Faint': const CadLayer('Faint', opacity: 64),
      },
      blocks: {},
      modelSpace: [
        for (final o in [CadOpacity.byLayer, CadOpacity.byBlock, 0, 38, 255])
          CadPoint(CadEntityProps(opacity: o), position: CadVec3.zero),
      ],
    );
    final r = readDxf(encodeDxf(d));
    expect(r.diagnostics, isEmpty, reason: r.diagnostics.join('\n'));
    expect(r.modelSpace.map((e) => e.props.opacity), [
      CadOpacity.byLayer,
      CadOpacity.byBlock,
      0,
      38,
      255,
    ]);
    expect(r.layers['Faint']!.opacity, 64);
    expect(r.layers['0']!.opacity, CadOpacity.opaque);
  });

  test('units, initial layout and layouts round-trip', () {
    expect(back.units, CadUnits.millimeters);
    expect(back.initialLayout, 'Sheet A');
    expect(back.layouts.map((l) => l.name), ['Sheet A', 'Sheet B']);
    expect(back.layouts.map((l) => l.block), ['*Paper_Space', '*Paper_Space0']);
    expect(back.layouts.map((l) => l.tabOrder), [1, 2]);
    expect(back.layouts.map((l) => l.unitsPerMm), [1, 0.5]);
  });

  test('model space round-trips entity by entity', () {
    expectEntities(back.modelSpace, original.modelSpace);
  });

  test('blocks round-trip, including paper space and xrefs', () {
    for (final b in original.blocks.values) {
      final r = back.blocks[b.name];
      expect(r, isNotNull, reason: b.name);
      expect(r!.basePoint, b.basePoint);
      expect(r.isXref, b.isXref);
      expect(r.isOverlay, b.isOverlay);
      expect(r.xrefPath, b.xrefPath);
      expect(r.isAnonymous, b.isAnonymous);
      expectEntities(r.entities, b.entities);
    }
    expect(back.blocks.length, original.blocks.length);
  });

  test('layers round-trip every property', () {
    for (final l in original.layers.values) {
      final r = back.layers[l.name]!;
      expect(r.color, l.color, reason: l.name);
      expect(r.linetype, l.linetype);
      expect(r.lineweight, l.lineweight);
      expect(r.on, l.on);
      expect(r.frozen, l.frozen);
      expect(r.locked, l.locked);
      expect(r.plottable, l.plottable);
    }
    expect(back.layers.keys, original.layers.keys);
  });

  test('linetypes and text styles round-trip', () {
    for (final l in original.linetypes.values) {
      final r = back.linetypes[l.name]!;
      expect(r.description, l.description);
      expect(r.pattern, l.pattern);
    }
    expect(back.linetypes.keys, original.linetypes.keys);
    for (final s in original.textStyles.values) {
      final r = back.textStyles[s.name]!;
      expect(r.font, s.font);
      expect(r.bigFont, s.bigFont);
      expect(r.height, s.height);
      expect(r.widthFactor, s.widthFactor);
      expect(r.oblique, angle(s.oblique));
    }
    expect(back.textStyles.keys, original.textStyles.keys);
  });

  test('writing what was read is stable', () {
    expect(writeDxf(readDxf(encodeDxf(back))), writeDxf(back));
  });
}
