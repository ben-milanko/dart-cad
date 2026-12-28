import 'dart:math' as math;
// CadPictureRecorder over every primitive kind and text option.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/src/cad_painter.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

Float64List _xy(List<double> v) => Float64List.fromList(v);

CadTextRun _text(
  String s, {
  double x = 0,
  double y = 0,
  double height = 5,
  CadTextAnchorX ax = CadTextAnchorX.left,
  CadTextAnchorY ay = CadTextAnchorY.baseline,
  double oblique = 0,
  double fitWidth = 0,
  double wrapWidth = 0,
  double widthFactor = 1,
  int color = foregroundColor,
  String layer = 'T',
}) => CadTextRun(
  layer,
  color,
  text: s,
  x: x,
  y: y,
  height: height,
  anchorX: ax,
  anchorY: ay,
  oblique: oblique,
  fitWidth: fitWidth,
  wrapWidth: wrapWidth,
  widthFactor: widthFactor,
  rotation: 0.3,
);

List<CadPrimitive> _everything() => [
  CadStroke('A', 0xFF0000, _xy([1, 1])), // a single point
  CadStroke('A', 0xFF0000, _xy([0, 0, 10, 0, 10, 10]), closed: true),
  CadStroke('A', 0xFF0000, _xy([0, 0, 5, 5]), lineweight: 50),
  CadStroke('A', 0x00FF00, _xy([0, 0, 5, 5]), lineweight: 50),
  CadSegments('A', foregroundColor, _xy([0, 0, 1, 1, 2, 2, 3, 3])),
  CadSegments('A', foregroundTranslucent, _xy([0, 0, 1, 1])),
  CadSegments('A', 0x123456 | translucentBit, _xy([0, 0, 1, 1])),
  CadFill('A', 0x0000FF, [
    _xy([0, 0, 10, 0, 10, 10, 0, 10]),
    _xy([2, 2, 4, 2, 4, 4]),
  ]),
  CadClipGroup('V', _xy([0, 0, 50, 0, 50, 50, 0, 50]), [
    CadStroke('A', 0xFF00FF, _xy([0, 0, 100, 100])),
    CadStroke('HIDDEN', 0xFF00FF, _xy([0, 0, 100, 100])),
  ]),
  CadStroke('HIDDEN', 0xFF00FF, _xy([0, 0, 100, 100])),
  for (final ax in CadTextAnchorX.values)
    for (final ay in CadTextAnchorY.values) ...[
      _text('Hi', ax: ax, ay: ay),
      _text('two\nlines', ax: ax, ay: ay),
      _text('wrapped text here', ax: ax, ay: ay, wrapWidth: 20),
    ],
  _text('slanted', oblique: 0.2),
  _text('fitted', fitWidth: 40),
  _text('wide', widthFactor: 2),
  _text('nothing', height: 0),
  _text('nan', height: double.nan),
  _text('', fitWidth: 10), // fit with no width
];

ui.Picture _record(
  List<CadPrimitive> ps, {
  double? unitsPerMm = 1,
  double? pixelsPerUnit,
  Color? override,
  bool lineweights = true,
}) => CadPictureRecorder(
  displayList: CadDisplayList(ps, layers: const ['A'], unitsPerMm: unitsPerMm),
  origin: const Offset(1, 1),
  isLayerVisible: (l) => l != 'HIDDEN',
  foreground: const Color(0xFFFFFFFF),
  showLineweights: lineweights,
  pixelsPerUnit: pixelsPerUnit,
  colorOverride: override,
  hairlineWidth: 0.5,
  devicePixelRatio: 2,
).record();

Future<Color> _pixel(ui.Picture p, int x, int y, {int w = 64}) async {
  final img = await p.toImage(w, w);
  final data = (await img.toByteData())!;
  final i = (y * w + x) * 4;
  return Color.fromARGB(
    data.getUint8(i + 3),
    data.getUint8(i),
    data.getUint8(i + 1),
    data.getUint8(i + 2),
  );
}

void main() {
  setUp(CadPictureRecorder.clearLayoutCache);

  test('records every primitive kind in every mode', () {
    for (final override in [null, const Color(0xFF00FFFF)]) {
      for (final ppu in [null, 0.01, 1.0, 100.0]) {
        for (final upm in [null, 1.0]) {
          for (final lw in [true, false]) {
            final p = _record(
              _everything(),
              unitsPerMm: upm,
              pixelsPerUnit: ppu,
              override: override,
              lineweights: lw,
            );
            expect(p.approximateBytesUsed, greaterThan(0));
            p.dispose();
          }
        }
      }
    }
    expect(CadPictureRecorder.cachedLayouts, greaterThan(0));
  });

  test('text wider than its room is condensed, but only so far', () async {
    // Columns of the picture the text reaches.
    Future<int> inked(double maxWidth) async {
      final p = _record([
        CadTextRun(
          'T',
          0xFF0000,
          text: 'HHHH',
          x: 100,
          y: -50,
          height: 20,
          anchorX: CadTextAnchorX.center,
          anchorY: CadTextAnchorY.middle,
          maxWidth: maxWidth,
        ),
      ]);
      final img = await p.toImage(200, 100);
      final data = (await img.toByteData())!;
      var n = 0;
      for (var x = 0; x < 200; x++) {
        for (var y = 0; y < 100; y++) {
          if (data.getUint8((y * 200 + x) * 4 + 3) > 128) {
            n++;
            break;
          }
        }
      }
      return n;
    }

    final free = await inked(0);
    expect(free, greaterThan(100));
    expect(await inked(150), free);
    expect(await inked(80), closeTo(80, 2));
    expect(await inked(5), closeTo(free / 2, 2));
  });

  test('a line with a width is never fainter than a hairline', () async {
    CadFill band(double w, {bool isBand = true}) => CadFill('A', 0xFF0000, [
      Float64List.fromList([1, -20, 60, -20, 60, -20 - w, 1, -20 - w]),
    ], isBand: isBand);
    Future<double> ink(CadFill f) async {
      final p = _record([f], pixelsPerUnit: 1);
      var sum = 0.0;
      for (var y = 15; y < 30; y++) {
        sum += (await _pixel(p, 30, y)).a;
      }
      p.dispose();
      return sum;
    }

    expect(await ink(band(0.02, isBand: false)), lessThan(0.1));
    expect(await ink(band(0.02)), greaterThan(0.4));
    expect(await ink(band(4)), closeTo(4, 0.1));
  });

  test('text layouts are cached and reused', () {
    _record([_text('cached')]).dispose();
    final n = CadPictureRecorder.cachedLayouts;
    _record([_text('cached')]).dispose();
    expect(CadPictureRecorder.cachedLayouts, n);
    // A different colour is another layout.
    _record([_text('cached', color: 0x00FF00)]).dispose();
    expect(CadPictureRecorder.cachedLayouts, n + 1);
    CadPictureRecorder.clearLayoutCache();
    expect(CadPictureRecorder.cachedLayouts, 0);
  });

  test('text too small or too big for the screen is left out', () {
    _record([_text('tiny', height: 1)], pixelsPerUnit: 0.01).dispose();
    _record([_text('huge', height: 1000)], pixelsPerUnit: 10).dispose();
    expect(CadPictureRecorder.cachedLayouts, 0);
    _record([_text('fine', height: 10)], pixelsPerUnit: 1).dispose();
    expect(CadPictureRecorder.cachedLayouts, 1);
  });

  test('the layout cache evicts the oldest past its limit', () {
    // 50000 layouts; cheap single characters.
    final runs = [for (var i = 0; i < 50001; i++) _text('$i')];
    _record(runs).dispose();
    expect(CadPictureRecorder.cachedLayouts, 50000);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('opacity thins fills, lines and text, but not highlights', () async {
    CadFill fill(int opacity) => CadFill('A', 0xFF0000, [
      _xy([1, -63, 63, -63, 63, 1, 1, 1]),
    ])..opacity = opacity;
    CadStroke stroke(int opacity) =>
        CadStroke('A', 0xFF0000, _xy([0, -32, 64, -32]), lineweight: 1000)
          ..opacity = opacity;
    Future<int> alpha(CadPrimitive p, {Color? override}) async =>
        ((await _pixel(_record([p], override: override), 32, 32)).a * 255)
            .round();
    for (final p in [fill(51), stroke(51)]) {
      expect(await alpha(p), closeTo(51, 1));
      expect(await alpha(p, override: const Color(0xFF00FFFF)), 255);
    }
    // One batch must not take over the next one's opacity.
    final both = _record([stroke(0), stroke(255)]);
    expect((await _pixel(both, 32, 32)).a, 1);
    final faint = _text('a')..opacity = 51;
    _record([faint, _text('a')]).dispose();
    expect(CadPictureRecorder.cachedLayouts, 2);
  });

  test('fills and colours land in the picture', () async {
    final fill = CadFill('A', 0xFF0000, [
      _xy([1, -63, 63, -63, 63, 1, 1, 1]),
    ]);
    final rec = CadPictureRecorder(
      displayList: CadDisplayList([fill], layers: const ['A']),
      origin: Offset.zero,
      isLayerVisible: (_) => true,
      foreground: const Color(0xFFFFFFFF),
    );
    expect(await _pixel(rec.record(), 32, 32), const Color(0xFFFF0000));

    final over = CadPictureRecorder(
      displayList: CadDisplayList([fill], layers: const ['A']),
      origin: Offset.zero,
      isLayerVisible: (_) => true,
      foreground: const Color(0xFFFFFFFF),
      colorOverride: const Color(0xFF0000FF),
    );
    expect(await _pixel(over.record(), 32, 32), const Color(0xFF0000FF));

    // Hidden layers don't draw.
    final hidden = CadPictureRecorder(
      displayList: CadDisplayList([fill], layers: const ['A']),
      origin: Offset.zero,
      isLayerVisible: (_) => false,
      foreground: const Color(0xFFFFFFFF),
    );
    expect((await _pixel(hidden.record(), 32, 32)).a, 0);

    // Nor does a visible layer in a block inserted on a hidden frozen one.
    final frozen = CadPictureRecorder(
      displayList: CadDisplayList(
        [
          CadFill('A', 0xFF0000, fill.rings)..frozenBy = const ['ICE'],
        ],
        layers: const ['A'],
      ),
      origin: Offset.zero,
      isLayerVisible: (l) => l != 'ICE',
      foreground: const Color(0xFFFFFFFF),
    );
    expect((await _pixel(frozen.record(), 32, 32)).a, 0);

    // A clip group cuts the fill to its window.
    final clipped = CadPictureRecorder(
      displayList: CadDisplayList(
        [
          CadClipGroup('V', _xy([0, 0, 10, 0, 10, -10, 0, -10]), [fill]),
        ],
        layers: const ['A'],
      ),
      origin: Offset.zero,
      isLayerVisible: (_) => true,
      foreground: const Color(0xFFFFFFFF),
    ).record();
    expect(await _pixel(clipped, 5, 5), const Color(0xFFFF0000));
    expect((await _pixel(clipped, 32, 32)).a, 0);
  });

  test('translucent foreground fill is a quarter alpha', () async {
    final fill = CadFill('A', foregroundTranslucent, [
      _xy([0, -64, 64, -64, 64, 0, 0, 0]),
    ]);
    final p = CadPictureRecorder(
      displayList: CadDisplayList([fill], layers: const ['A']),
      origin: Offset.zero,
      isLayerVisible: (_) => true,
      foreground: const Color(0xFFFFFFFF),
    ).record();
    final c = await _pixel(p, 32, 32);
    expect(c.a, closeTo(0x40 / 255, 0.02));
  });

  test('a large circle is drawn on the true curve at any zoom', () async {
    // Halfway between two tessellated points, where a chord is 0.95 off.
    const a = 2.5 * math.pi / 180;
    final x = 1000 * math.cos(a), y = 1000 * math.sin(a);
    const circle = CadCircle(
      CadEntityProps(),
      center: CadVec3.zero,
      radius: 1000,
    );
    final list = CadDisplayListBuilder(CadDrawing(modelSpace: [circle]))
        .buildModel();
    final pic = CadPictureRecorder(
      displayList: list,
      origin: Offset.zero,
      isLayerVisible: (_) => true,
      foreground: const Color(0xFFFFFFFF),
    ).record();
    for (final zoom in [100.0, 5000.0]) {
      final rec = ui.PictureRecorder();
      Canvas(rec)
        ..translate(50, 50)
        ..scale(zoom)
        ..translate(-x, y)
        ..drawPicture(pic);
      final image = await rec.endRecording().toImage(100, 100);
      final px = (await image.toByteData())!;
      for (final row in [10, 50, 90]) {
        final wy = y - (row + 0.5 - 50) / zoom;
        final at = (math.sqrt(1e6 - wy * wy) - x) * zoom + 50;
        final lit = [
          for (var i = 0; i < 100; i++)
            if (px.getUint8((row * 100 + i) * 4 + 3) > 100) i + 0.5,
        ];
        expect(lit, isNotEmpty, reason: 'zoom $zoom row $row');
        for (final l in lit) {
          expect(l, closeTo(at, 1.5), reason: 'zoom $zoom row $row');
        }
      }
      image.dispose();
    }
    pic.dispose();
  });
}
