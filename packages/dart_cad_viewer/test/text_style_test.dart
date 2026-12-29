// Text styles through TEXT, MTEXT and ATTDEF, and fonts for text there is.
import 'dart:io';

import 'package:cad_edit/cad_edit.dart' show CadFontChoice;
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

CadViewController _ctl([List<CadEntity> entities = const []]) {
  final c = CadViewController(
    CadDrawing(
      textStyles: {
        'Standard': const CadTextStyle('Standard', font: 'txt.shx'),
        'Fixed': const CadTextStyle(
          'Fixed',
          font: 'arial.ttf',
          height: 7,
          widthFactor: 0.8,
          oblique: 0.1,
        ),
      },
      modelSpace: [...entities],
    ),
  )..attachViewport(const Size(800, 800));
  addTearDown(c.dispose);
  return c;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

CadText _text(String s, String style) =>
    CadText(_p, text: s, position: CadVec3.zero, height: 1, style: style);

void main() {
  test('TEXT takes a style by name, with its height', () {
    final c = _ctl();
    c.runCommand('TEXT');
    final cmd = c.command!;
    expect(cmd.keywords, ['Style']);
    _type(c, ['S']);
    expect(cmd.prompt, contains('<Standard>'));
    expect(cmd.keywords, isEmpty);
    cmd.point(Offset.zero); // Clicks do nothing meanwhile.
    _type(c, ['nowhere']);
    expect(c.history, contains('There is no text style called nowhere'));
    _type(c, ['fixed', '1,2']);
    expect(cmd.keywords, isEmpty);
    // The style says how high.
    _type(c, ['0', 'Hello', '']);
    final t = c.entities.single as CadText;
    expect(
      (t.style, t.height, t.widthFactor, t.oblique),
      ('Fixed', 7, 0.8, 0.1),
    );
    expect(c.textStyle.name, 'Fixed');
    // Enter keeps the one there is.
    c.runCommand('TEXT');
    _type(c, ['S', '']);
    expect(c.command!.keywords, ['Style']);
    expect(c.textStyle.name, 'Fixed');
  });

  test('MTEXT takes a style, and a height over that of the style', () {
    final c = _ctl();
    _type(c, ['MTEXT', 'S', '']);
    expect(c.command!.keywords, ['Style']);
    _type(c, ['S', 'Fixed', '0,0', '10,10', 'a', '']);
    final a = c.entities.last as CadMText;
    expect((a.style, a.height), ('Fixed', 7));
    _type(c, ['MTEXT', '0,0', 'S']);
    expect(c.command!.prompt, contains('<Fixed>'));
    c.command!.point(const Offset(5, 5));
    _type(c, ['', 'H', '3', '10,10', 'b', '']);
    expect((c.entities.last as CadMText).height, 3);
  });

  test('ATTDEF takes a style', () {
    final c = _ctl();
    _type(c, ['ATTDEF', 'TAG', 'Which?', '1']);
    expect(c.command!.keywords, ['Style']);
    _type(c, ['S', 'Fixed', '0,0', '0']);
    final d = c.entities.single as CadAttributeDefinition;
    expect((d.style, d.height, d.widthFactor), ('Fixed', 7, 0.8));
  });

  test('a font for new text makes a style once', () {
    final c = _ctl();
    const arial = CadFontChoice('arialbd.ttf', typeface: 'Arial', bold: true);
    c.setTextFont(arial);
    expect(c.textStyle.name, 'Arial Bold');
    expect(c.drawing.textStyles, hasLength(3));
    c.setTextFont(arial);
    expect(c.drawing.textStyles, hasLength(3));
    c.undo();
    expect(c.textStyle.name, 'Standard');
  });

  test('a font for selected text, in one step', () {
    final c = _ctl([
      _text('a', 'Standard'),
      _text('b', 'STANDARD'),
      _text('c', 'Fixed'),
      const CadMText(
        _p,
        text: r'\fTahoma;d',
        position: CadVec3.zero,
        height: 1,
      ),
      const CadPoint(_p, position: CadVec3.zero),
    ]);
    c.setTextFont(
      const CadFontChoice('c.ttf', typeface: 'Corbel'),
      texts: [...c.entities],
    );
    String style(int i) => switch (c.entities[i]) {
      CadText(:final style) || CadMText(:final style) => style,
      _ => '',
    };
    expect(
      [for (var i = 0; i < 4; i++) style(i)],
      ['Corbel', 'Corbel', 'Corbel (Fixed)', 'Corbel'],
    );
    expect((c.entities[3] as CadMText).text, 'd');
    // What the style says besides the font stays.
    expect(c.drawing.textStyles['Corbel (Fixed)']!.widthFactor, 0.8);
    expect(c.drawing.textStyles['Corbel']!.typeface, 'Corbel');
    c.undo();
    expect(style(0), 'Standard');
    expect(c.drawing.textStyles, hasLength(2));
  });

  test('without styles, text is in Standard', () {
    final c = CadViewController(CadDrawing());
    addTearDown(c.dispose);
    expect(c.textStyle.name, 'Standard');
    c.setTextStyles([const CadTextStyle('Standard', font: 'a.ttf')]);
    expect(c.textStyle.font, 'a.ttf');
  });

  for (final inSpace in [false, true]) {
    final where = inSpace ? 'in space' : 'in the plan';
    testWidgets('a font that comes later is drawn $where', (t) async {
      final family = 'Late $inSpace';
      final c = CadViewController(
        CadDrawing(
          textStyles: {
            'S': CadTextStyle('S', font: 'late.ttf', typeface: family),
          },
          modelSpace: [_text('ii', 'S')],
        ),
      );
      addTearDown(c.dispose);
      final Widget view;
      if (inSpace) {
        final scene = CadSceneController(c);
        addTearDown(scene.dispose);
        view = CadSceneView(controller: scene);
      } else {
        view = CadView(controller: c);
      }
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(child: view),
        ),
      );
      Future<List<int>> picture() async {
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 50));
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
        }
        final boundary = t.renderObject<RenderRepaintBoundary>(
          find.byType(RepaintBoundary).first,
        );
        final data = await t.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = await image.toByteData();
          image.dispose();
          return bytes;
        });
        return data!.buffer.asUint8List();
      }

      final before = await picture();
      expect(await picture(), before);
      final font = File('../../app/web/fonts/LiberationMono-Regular.ttf');
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
      await t.runAsync(loader.load);
      expect(await picture(), isNot(equals(before)));
    });
  }
}
