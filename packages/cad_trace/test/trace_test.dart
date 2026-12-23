import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';
import 'package:cad_trace/cad_trace.dart';
import 'package:cad_trace/src/marker_sheet.dart';
import 'package:test/test.dart';

import 'support/scene.dart';

const deg = math.pi / 180;

/// The bracket of [bracket] as traced, whichever corner it starts from.
void expectBracket(PhotoTrace trace, double within) {
  final part = trace.parts.first;
  expect(part.cutOff, isFalse);
  final [outside, ...holes] = part.shape.outlines;
  expect(outside.vertices, hasLength(7));
  final b = CadBounds();
  for (final p in outside.vertices) {
    b.add(p.x, p.y);
  }
  expect(b.maxX, closeTo(120, within));
  expect(b.maxY, closeTo(80, within));
  expect(holes, hasLength(4));
  final round = [for (final h in holes) ?h.circle]
    ..sort((a, b) => a.radius.compareTo(b.radius));
  expect(round, hasLength(2));
  expect(round[0].radius * 2, closeTo(6.5, within));
  expect(round[0].center.x, closeTo(20, within));
  expect(round[0].center.y, closeTo(20, within));
  expect(round[1].radius * 2, closeTo(11, within));
  expect(round[1].center.x, closeTo(100, within));
}

void main() {
  group('the sheet', () {
    test('has patterns that can\'t be taken for each other', () {
      for (var i = 0; i < markerCodes.length; i++) {
        var turned = markerCodes[i];
        for (var k = 0; k < 4; k++) {
          for (var j = 0; j < markerCodes.length; j++) {
            if (i == j && k == 0) continue;
            expect(
              differingBits(turned, markerCodes[j]),
              greaterThanOrEqualTo(7),
            );
          }
          turned = turnedCode(turned);
        }
        expect(turned, markerCodes[i]);
      }
    });

    test('has its own markers for each size, clear of each other', () {
      final seen = <int>{};
      for (final s in MarkerSheet.values) {
        for (final m in s.markers) {
          expect(seen.add(m.id), isTrue);
          expect(MarkerSheet.withMarker(m.id)!.$1, s);
          expect(m.left, greaterThanOrEqualTo(MarkerSheet.margin));
          expect(
            m.left + m.size,
            lessThanOrEqualTo(s.width - MarkerSheet.margin + 1e-9),
          );
        }
      }
      expect(seen.length, lessThanOrEqualTo(markerCodes.length));
      expect(MarkerSheet.withMarker(95), isNull);
    });

    test('is drawn at full size', () {
      final d = MarkerSheet.a4.toDrawing();
      final b = CadBounds();
      for (final h in d.modelSpace.whereType<CadHatch>()) {
        for (final p in h.loops.single) {
          b.add(p.x, p.y);
        }
      }
      expect(b.width, closeTo(190, 1e-9));
      expect(b.height, closeTo(277, 1e-9));
      expect(d.units, CadUnits.millimeters);
      expect(
        [for (final t in d.modelSpace.whereType<CadText>()) t.text],
        ['190 mm', '277 mm'],
      );
    });
  });

  group('a photo', () {
    test('from the side of a thick plate gives its true sizes', () {
      final flat = flattenPhoto(
        Scene(
          plate: Plate(bracket(105, 150, 12 * deg), 5),
          turn: 90 * deg,
          at: (170, 60, 380),
          lookAt: (108, 145),
        ).take(),
        focal35: 26,
      );
      expect(flat.sheet, MarkerSheet.a4);
      expect(flat.camera.markersUsed, 14);
      expect(flat.camera.error, lessThan(0.05));
      expect(flat.camera.place.z, closeTo(380, 8));
      final trace = traceParts(flat, const TraceOptions(thickness: 5));
      expectBracket(trace, 0.15);
      // Taken for paper thin, it looks larger.
      final thin = traceParts(flat).parts.first.shape.outlines.first;
      expect(
        thin.vertices.map((p) => p.x).reduce(math.max),
        greaterThan(120.4),
      );
      // The measured points are where the outline is on the sheet.
      final part = trace.parts.first;
      final corner = part.shape.back(0, 80);
      expect(
        part.measured.first
            .map((p) => (p.x - corner.x).abs() + (p.y - corner.y).abs())
            .reduce(math.min),
        lessThan(1),
      );
    });

    test('with a bent lens, a badly scaled print and hidden markers', () {
      final flat = flattenPhoto(
        Scene(
          plate: Plate(bracket(105, 150, 0), 0, shadow: 0),
          turn: -90 * deg,
          at: (120, 130, 430),
          bend: -0.06,
          stretch: (0.97, 0.965),
          hidden: {0, 5, 9},
        ).take(),
        checkWidth: 190 * 0.97,
        checkHeight: 277 * 0.965,
      );
      expect(flat.camera.markersUsed, 11);
      expectBracket(traceParts(flat), 0.15);
    });

    test('in soft shadow, and running out of the room', () {
      final flat = flattenPhoto(
        Scene(
          plate: Plate(
            (x, y) => x > 20 && x < 90 && y > 100 && y < 150,
            2,
            shadow: 0.25,
            gloss: 0.2,
          ),
          width: 1600,
          height: 1200,
          turn: 90 * deg,
        ).take(),
        focal35: 26,
      );
      final part = traceParts(
        flat,
        const TraceOptions(thickness: 2, threshold: 0.6),
      ).parts.single;
      expect(part.cutOff, isTrue);
      final ys = part.shape.outlines.single.vertices.map((p) => p.y);
      expect(ys.reduce(math.max), closeTo(50, 0.3));
    });

    test('without a sheet is refused', () {
      final blank = Photo(200, 150, Uint16List(200 * 150)..fillRange(0, 9, 9));
      expect(
        () => flattenPhoto(blank),
        throwsA(
          isA<TraceException>()
              .having((e) => e.problem, 'problem', TraceProblem.noSheet)
              .having((e) => '$e', 'text', contains('noSheet')),
        ),
      );
    });

    test('with too few markers is refused', () {
      final photo = Scene(
        width: 1000,
        height: 750,
        turn: 90 * deg,
        hidden: {for (var i = 3; i < 14; i++) i},
      ).take();
      expect(findMarkers(photo), hasLength(3));
      expect(() => flattenPhoto(photo), throwsA(isA<TraceException>()));
    });
  });

  test('bytes from a decoder become light', () {
    final p = Photo.fromRgba(
      2,
      2,
      Uint8List.fromList([
        ...[255, 255, 255, 255],
        ...[0, 0, 0, 255],
        ...[188, 188, 188, 255],
        ...[255, 0, 0, 255],
      ]),
    );
    expect(p.light[0], 65535);
    expect(p.light[1], 0);
    // Half the light is well over half the number.
    expect(p.light[2] / 65535, closeTo(0.5, 0.01));
    expect(p.at(0.5, 0), closeTo(65535 / 2, 1));
    expect(p.shrunk(1), same(p));
    expect(p.shrunk(2).light.single, closeTo(65535 * 0.428, 200));
  });

  group('the focal length', () {
    Uint8List notes(Endian e, {int pointer = 0x8769, int tag = 0xa405}) {
      final d = ByteData(64);
      final mark = e == Endian.little ? 0x49 : 0x4d;
      d
        ..setUint8(0, mark)
        ..setUint8(1, mark)
        ..setUint16(2, 42, e)
        ..setUint32(4, 8, e)
        ..setUint16(8, 1, e)
        ..setUint16(10, pointer, e)
        ..setUint16(12, 4, e)
        ..setUint32(14, 1, e)
        ..setUint32(18, 30, e)
        ..setUint16(30, 1, e)
        ..setUint16(32, tag, e)
        ..setUint16(34, 3, e)
        ..setUint32(36, 1, e)
        ..setUint16(40, 24, e);
      return Uint8List.fromList([
        ...[1, 2, 3],
        ...'Exif'.codeUnits,
        ...[0, 0],
        ...d.buffer.asUint8List(),
      ]);
    }

    test('is read in either byte order', () {
      expect(focalLength35(notes(Endian.little)), 24);
      expect(focalLength35(notes(Endian.big)), 24);
    });

    test('is null when it isn\'t there', () {
      expect(focalLength35(notes(Endian.big, tag: 1)), isNull);
      expect(focalLength35(notes(Endian.big, pointer: 1)), isNull);
      expect(focalLength35(Uint8List(100)), isNull);
      final odd = notes(Endian.big)..[9] = 0;
      expect(focalLength35(odd), isNull);
    });
  });
}
