// The viewer's localizations: the English fallback, the ambient locale
// reaching the controller (prompts, history, Undo labels), translated
// option labels that still answer to English letters, and the label
// helpers.
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const p0 = CadEntityProps();

final de = lookupDartCadViewerLocalizations(const Locale('de'));
final ar = lookupDartCadViewerLocalizations(const Locale('ar'));

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'0': const CadLayer('0')},
  modelSpace: [
    CadLine(p0, start: const CadVec3(0, 0), end: const CadVec3(100, 50)),
  ],
);

Widget _host(CadViewController c, Locale? locale, {TextDirection? dir}) {
  final view = SizedBox(width: 400, height: 300, child: CadView(controller: c));
  final child = Directionality(
    textDirection: dir ?? TextDirection.ltr,
    child: Center(child: view),
  );
  if (locale == null) return child;
  return Localizations(
    locale: locale,
    delegates: const [
      DartCadViewerLocalizations.delegate,
      DefaultWidgetsLocalizations.delegate,
    ],
    child: child,
  );
}

void main() {
  test('every shipped locale resolves and formats its plurals', () {
    expect(DartCadViewerLocalizations.supportedLocales, hasLength(22));
    for (final l in DartCadViewerLocalizations.supportedLocales) {
      final s = lookupDartCadViewerLocalizations(l);
      expect(s.cancel, isNotEmpty, reason: '$l');
      for (final n in [0, 1, 2, 3, 5, 11, 21, 100]) {
        expect(s.noteJoined(n), isNotEmpty, reason: '$l $n');
        expect(s.noteNotExploded(n), isNotEmpty, reason: '$l $n');
      }
      expect(s.historyCommand('LINE'), contains('LINE'), reason: '$l');
      expect(s.promptTextHeight('2.5'), contains('2.5'), reason: '$l');
    }
    expect(
      lookupDartCadViewerLocalizations(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ).localeName,
      'zh_Hant',
    );
    expect(
      lookupDartCadViewerLocalizations(const Locale('en', 'GB')).colorGray,
      'Grey',
    );
    expect(cadEnglish.colorGray, 'Gray');
  });

  testWidgets('cadL10n falls back to English without the delegate', (t) async {
    late DartCadViewerLocalizations got;
    await t.pumpWidget(
      Builder(
        builder: (context) {
          got = cadL10n(context);
          return const SizedBox();
        },
      ),
    );
    expect(got.localeName, 'en');
    expect(got.cancel, 'Cancel');
  });

  testWidgets('CadView hands the ambient strings to its controller', (t) async {
    final c = CadViewController(_drawing());
    expect(c.strings.localeName, 'en');
    await t.pumpWidget(_host(c, const Locale('de')));
    await t.pump();
    expect(c.strings.localeName, 'de');

    c.runCommand('LINE');
    expect(c.history.last, de.historyCommand('LINE'));
    expect(c.command!.prompt, de.promptFirstPoint);
    c.commandInput('0,0');
    c.commandInput('10,0');
    expect(c.session.undoLabel, de.commandLine);
    c.commandInput('10,10');
    expect(c.command!.keywords, ['Close', 'Undo']);
    expect(
      [for (final k in c.command!.keywords) keywordLabel(k, c.strings)],
      [de.keywordClose, de.keywordUndo],
    );
    // The translated label answers too, as do the English name and letter.
    expect(c.commandInput(de.keywordUndo), isTrue);
    expect(c.commandInput('xyz'), isFalse);
    expect(c.history.last, de.historyInvalidInput('xyz'));
    c.cancel();
    expect(c.history.last, de.historyCancel);
    c.runCommand('NOPE');
    expect(c.history.last, de.historyUnknownCommand('NOPE'));

    // A new controller picks up the locale too.
    final next = CadViewController(_drawing());
    await t.pumpWidget(_host(next, const Locale('ar')));
    expect(next.strings.localeName, 'ar');
    expect(next.formatAngle(12.5), contains('°'));
  });

  testWidgets('labels by the cursor shape right-to-left text in place', (
    t,
  ) async {
    final c = CadViewController(_drawing());
    await t.pumpWidget(_host(c, const Locale('ar'), dir: TextDirection.rtl));
    c.runCommand('LINE');
    final g = await t.createGesture(kind: PointerDeviceKind.mouse);
    await g.addPointer(location: t.getCenter(find.byType(CadView)));
    await g.moveTo(t.getCenter(find.byType(CadView)) + const Offset(3, 2));
    await t.pump();
    expect(c.command!.prompt, ar.promptFirstPoint);
    expect(t.takeException(), isNull);
    await g.removePointer();
  });

  test('prompts follow the controller strings', () {
    final c = CadViewController(_drawing(), strings: de);
    c.runCommand('DIMLINEAR');
    expect(c.command!.prompt, de.promptDimFirst);
    c.select([c.entities.first]);
    c.runCommand('MIRROR');
    expect(c.command!.prompt, de.promptMirrorFirst);
    c.runCommand('HATCH');
    expect(c.command!.prompt, de.promptHatchSelect(de.keywordSolid));
    c.clearSelection();
    c.runCommand('HATCH');
    expect(c.command!.prompt, de.promptHatchPick(de.keywordSolid));
    expect(c.commandInput('C'), isTrue);
    expect(c.hatchPattern, CadHatchPattern.cross);
  });

  test('label helpers cover every value', () {
    for (final m in CadOsnapMode.values) {
      expect(osnapLabel(m, de), isNotEmpty);
    }
    expect(osnapLabel(CadOsnapMode.endpoint, cadEnglish), 'Endpoint');

    final entities = <CadEntity>[
      CadLine(p0, start: CadVec3.zero, end: const CadVec3(1, 0)),
      const CadPoint(p0, position: CadVec3.zero),
      const CadCircle(p0, center: CadVec3.zero, radius: 1),
      const CadArc(
        p0,
        center: CadVec3.zero,
        radius: 1,
        startAngle: 0,
        endAngle: 1,
      ),
      const CadEllipse(
        p0,
        center: CadVec3.zero,
        majorAxis: CadVec3(2, 0),
        ratio: 0.5,
        startParam: 0,
        endParam: 6,
      ),
      const CadPolyline(p0, vertices: [CadPolylineVertex(0, 0)]),
      const CadPolyline(p0, vertices: [CadPolylineVertex(0, 0)], is3d: true),
      const CadSolid(p0, corners: [CadVec3.zero]),
      const CadFace(p0, corners: [CadVec3.zero]),
      const CadSpline(p0, degree: 3, knots: [], controlPoints: []),
      const CadText(p0, text: 'a', position: CadVec3.zero, height: 1),
      const CadMText(p0, text: 'a', position: CadVec3.zero, height: 1),
      const CadInsert(p0, block: '*D1', position: CadVec3.zero),
      const CadInsert(p0, block: 'B', position: CadVec3.zero),
      const CadViewport(
        p0,
        center: CadVec3.zero,
        width: 1,
        height: 1,
        viewCenter: CadVec3.zero,
        viewHeight: 1,
      ),
      const CadHatch(p0, loops: []),
    ];
    final english = [for (final e in entities) entityTypeLabel(e, cadEnglish)];
    expect(english, [
      for (final e in entities) entityTypeName(e),
    ], reason: 'English matches cad_edit');
    expect({for (final e in entities) entityTypeLabel(e, de)}, hasLength(16));

    for (final (name, alias, help) in commandHelp) {
      expect(commandDescription(name, cadEnglish), help, reason: name);
      expect(commandDescription(name, de), isNotEmpty);
      expect(alias, isA<String>());
    }
    expect(commandDescription('NOPE', de), 'NOPE');

    for (final name in [
      'LINE', 'PLINE', 'CIRCLE', 'ARC', 'RECTANG', 'TEXT', 'POINT', //
      'DIMLINEAR', 'DIMALIGNED', 'HATCH', 'MOVE', 'COPY', 'ROTATE', 'SCALE',
      'MIRROR', 'OFFSET', 'STRETCH', 'TRIM', 'EXTEND', 'FILLET', 'ARRAY',
      'ARRAYPOLAR', 'JOIN', 'EXPLODE', 'MATCHPROP', 'ERASE', 'ELLIPSE',
      'POLYGON', 'MTEXT', 'CHAMFER', 'BREAK', 'DIMRADIUS', 'DIMDIAMETER',
      'DIMANGULAR', 'DIMORDINATE', 'DIMCONTINUE', 'DIMBASELINE',
      'LEADER',
    ]) {
      expect(commandLabel(name, de), isNot(name), reason: name);
    }
    expect(commandLabel('ZOOM', de), 'ZOOM');

    for (final k in [
      'Close', 'Undo', 'Yes', 'No', 'Radius', 'Solid', 'Lines', 'Cross', //
      'Center', 'Edge', 'Inscribed', 'Circumscribed', 'Height', 'Distance',
    ]) {
      expect(keywordLabel(k, cadEnglish), k);
    }
    expect(keywordLabel('First', cadEnglish), 'First point');
    expect(keywordLabel('Something unknown', de), 'Something unknown');
    for (final p in CadHatchPattern.values) {
      expect(hatchPatternLabel(p, de), isNotEmpty);
    }

    expect(spaceLabel(const CadModelSpace(), de), de.modelSpace);
    expect(
      spaceLabel(
        const CadLayoutSpace(CadLayout('Sheet 1', block: '*Paper_Space')),
        de,
      ),
      'Sheet 1',
    );

    expect(colorLabel(CadColor.byLayer, cadEnglish), 'ByLayer');
    expect(colorLabel(CadColor.byBlock, cadEnglish), 'ByBlock');
    for (var i = 1; i <= 9; i++) {
      expect(colorLabel(CadIndexColor(i), de), isNotNull, reason: '$i');
    }
    expect(colorLabel(const CadIndexColor(10), de), isNull);
    expect(colorLabel(const CadTrueColor(0x123456), de), isNull);
  });

  test('readouts use the locale; typed values keep the period', () {
    expect(formatDecimal(1234.5, 2, 'en'), '1234.50');
    expect(formatDecimal(1234.5, 2, 'de'), '1234,50');
    final c = CadViewController(_drawing(), strings: de);
    expect(c.formatMeasurement(12.5), '12,50 mm');
    expect(c.formatLength(12.5), '12.50 mm');
    expect(c.formatAngle(30), '30,0°');
    final unitless = CadViewController(CadDrawing(), strings: de);
    expect(unitless.formatMeasurement(0), '0,000');
    expect(describeDrawing(CadDrawing(), de), de.formatUnknown);
  });

  test('a file in no known format says so', () {
    expect(
      () => parseCadDrawing(Uint8List(16)),
      throwsA(
        isA<CadOpenException>().having((e) => e.notCad, 'notCad', isTrue),
      ),
    );
  });
}
