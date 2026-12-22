// Text in SHX fonts, with the test font (1 em squares) for the rest.
import 'dart:ui' as ui;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:dart_cad_viewer/src/cad_text_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../cad_graphics/test/shx_builder.dart';

/// The height of capitals in a layout. A box is as far to the next
/// character, an `I` a third of it.
const _cap = CadTextLayout.capHeight;

CadTextRun _run(
  String mtext, {
  double wrapWidth = 0,
  double height = 70,
  int lineweight = 0,
}) {
  final d = CadDrawing(
    textStyles: {'S': const CadTextStyle('S', font: 'a.shx')},
    modelSpace: [
      CadMText(
        CadEntityProps(lineweight: lineweight),
        text: mtext,
        position: CadVec3.zero,
        height: height,
        width: wrapWidth,
        style: 'S',
      ),
    ],
  )..fonts = {'a.shx': boxFont};
  return CadDisplayListBuilder(d).buildModel().primitives.single as CadTextRun;
}

CadTextLayout _layout(CadTextRun run) {
  final l = CadTextLayout(
    run,
    maxWidth: run.wrapWidth > 0 ? run.wrapWidth : double.infinity,
    resolveColor: (c) => Color(0xFF000000 | c),
  );
  addTearDown(l.dispose);
  return l;
}

Rect _inkBounds(CadTextLayout l) =>
    [for (final i in l.ink) i.path.getBounds()]
        .reduce((a, b) => a.expandToInclude(b));

void main() {
  setUp(CadPictureRecorder.clearLayoutCache);

  test('text is as wide as its strokes', () {
    final l = _layout(_run('AAA'));
    expect(l.width, closeTo(3 * _cap, 0.01));
    expect(l.height, 125);
    expect(l.hasGlyphs, isFalse);
    final b = _inkBounds(l);
    expect(b.left, closeTo(0, 0.01));
    expect(b.bottom, closeTo(l.baseline, 0.5));
    expect(b.height, closeTo(_cap, 0.01));
  });

  test('spaces are as wide as the font has them', () {
    final l = _layout(_run('A A'));
    expect(l.width, closeTo(3 * _cap, 1));
    final b = _inkBounds(l);
    expect(b.left, closeTo(0, 0.01));
    expect(b.right, closeTo(2 * _cap + _cap * 4 / 6, 1));
  });

  test('lines break at spaces', () {
    expect(_layout(_run('AA AA AA', wrapWidth: 360)).height, 250);
    expect(_layout(_run(r'AA\PAA')).height, 250);
  });

  test('formatting', () {
    expect(_layout(_run(r'A{\W2;A}')).width, closeTo(3 * _cap, 0.01));
    expect(_layout(_run(r'A{\T2;A}')).width, closeTo(3 * _cap, 0.01));
    expect(_layout(_run(r'A{\H2x;A}')).width, closeTo(3 * _cap, 0.01));
    // Lines under, over and through run on under spaces.
    final l = _layout(_run(r'{\L\O\KI I}'));
    final b = _inkBounds(l);
    expect(b.bottom, closeTo(l.baseline + 13, 0.5));
    expect(b.top, closeTo(l.baseline - 85, 0.5));
    expect(b.right, closeTo(l.width, 0.01));
    final red = _layout(_run(r'A{\C1;A}'));
    expect([for (final i in red.ink) i.color], hasLength(2));
  });

  test('characters and fonts it lacks are ordinary text', () {
    final l = _layout(_run('AЖ'));
    expect(l.width, closeTo(_cap + 100, 0.01));
    expect(l.hasGlyphs, isTrue);
    expect(_layout(_run(r'A{\fArial|b0;B}')).hasGlyphs, isTrue);
    final stack = _layout(_run(r'\S1/Ж; \S1#2; \S+1^-2;'));
    expect(stack.ink, isNotEmpty);
    stack.paint(Canvas(ui.PictureRecorder()), Offset.zero);
  });

  test('drawn at its lineweight, and at any size', () async {
    Future<int> alpha(CadTextRun run, double x, double y, {double? ppu}) async {
      final image = await CadPictureRecorder(
        displayList: CadDisplayList([run], layers: const ['0'], unitsPerMm: 10),
        origin: const Offset(-20, 0),
        isLayerVisible: (_) => true,
        foreground: const Color(0xFFFFFFFF),
        pixelsPerUnit: ppu,
      ).record().toImage(200, 200);
      final data = (await image.toByteData())!;
      return data.getUint8((y.toInt() * 200 + x.toInt()) * 4 + 3);
    }

    // The left side of the box, at x = 20: 1 mm is 10 units wide.
    expect(await alpha(_run('A', lineweight: 100), 24, 60), 255);
    expect(await alpha(_run('A', lineweight: 100), 27, 60), 0);
    expect(await alpha(_run('A', lineweight: 20), 24, 60), 0);
    // Glyphs this big are left out, lines aren't.
    expect(await alpha(_run('A', lineweight: 100), 24, 60, ppu: 100), 255);
  });

  test('fonts come with the drawing or later', () {
    final bytes = encodeDxf(
      CadDrawing(
        textStyles: {'S': const CadTextStyle('S', font: 'Romans.shx')},
        modelSpace: [
          const CadText(
            CadEntityProps(),
            text: 'A',
            position: CadVec3.zero,
            height: 1,
            style: 'S',
          ),
        ],
      ),
    );
    final d = parseCadDrawing(bytes, references: {'ROMANS.SHX': boxFont});
    expect(d.fonts.keys, ['romans.shx']);

    final c = CadViewController(parseCadDrawing(bytes));
    addTearDown(c.dispose);
    var told = 0;
    c.addListener(() => told++);
    expect(c.addFonts((_) => null), 0);
    expect(told, 0);
    Iterable<String> notes() => [
      for (final d in c.drawing.diagnostics)
        if (d.message.contains('SHX')) d.message,
    ];
    expect(notes(), ['SHX fonts not found, drawn in similar ones: romans.shx']);
    expect(c.addFonts((f) => f == 'romans.shx' ? boxFont : null), 1);
    expect(told, 1);
    expect(notes(), isEmpty);
    final run = c.displayList.primitives.single as CadTextRun;
    expect(run.strokeFace(CadTextFormat.plain), isNotNull);
    expect(c.addFonts((f) => f == 'romans.shx' ? boxFont : null), 0);
  });
}
