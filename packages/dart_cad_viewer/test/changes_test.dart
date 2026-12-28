// What is built and recorded again after a change, and what isn't.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_cad_viewer/src/cad_picture_pieces.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadLine _line(int i) => CadLine(
  const CadEntityProps(),
  start: CadVec3(i * 1.0, 0),
  end: CadVec3(i * 1.0, 10),
);

List<CadPrimitive> _primitives(int n) => [
  for (var i = 0; i < n; i++)
    ...CadDisplayListBuilder(CadDrawing()).buildEntities([_line(i)]).primitives,
];

void main() {
  test('changes keeps quiet while the view moves', () {
    final c = CadViewController(
      CadDrawing(modelSpace: [for (var i = 0; i < 9; i++) _line(i)]),
    )..attachViewport(const Size(800, 600));
    addTearDown(c.dispose);
    var all = 0, changes = 0;
    c
      ..addListener(() => all++)
      ..changes.addListener(() => changes++);
    c
      ..zoomExtents()
      ..panBy(const Offset(10, 5))
      ..zoomAt(const Offset(100, 100), 2)
      ..lookAt(const Offset(1, 1), 3);
    expect(all, 4);
    expect(changes, 0);
    c.select([c.entities.first]);
    expect(changes, greaterThan(0));
    changes = 0;
    c.eraseSelection();
    expect(changes, greaterThan(0));
  });

  testWidgets('CadWhenChanged builds only for another value', (t) async {
    final a = ValueNotifier((1, 'x')), b = ValueNotifier((5, 'y'));
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final built = <int>[];
    Widget on(ValueNotifier<(int, String)> v) => CadWhenChanged(
      listenable: v,
      value: () => v.value.$1,
      builder: (_, value) {
        built.add(value);
        return const SizedBox();
      },
    );
    await t.pumpWidget(on(a));
    a.value = (1, 'z');
    await t.pump();
    expect(built, [1]);
    a.value = (2, 'z');
    await t.pump();
    expect(built, [1, 2]);
    // Another thing to listen to.
    await t.pumpWidget(on(b));
    a.value = (3, 'z');
    await t.pump();
    b.value = (6, 'y');
    await t.pump();
    expect(built, [1, 2, 5, 6]);
    await t.pumpWidget(const SizedBox());
    b.value = (7, 'y');
    await t.pump();
    expect(built, [1, 2, 5, 6]);
  });

  group('pieces of a picture', () {
    late CadPicturePieces pieces;
    late List<CadPrimitive> drawn;
    setUp(() {
      pieces = CadPicturePieces();
      drawn = [];
    });
    tearDown(() => pieces.dispose());

    /// Records [list] and says how many primitives were recorded for it.
    int record(List<CadPrimitive> list, [Object look = 'dark']) {
      drawn = [];
      pieces
          .record(
            list,
            look: look,
            draw: (some) {
              drawn.addAll(some);
              final rec = ui.PictureRecorder();
              Canvas(rec);
              return rec.endRecording();
            },
          )
          .dispose();
      return drawn.length;
    }

    test('are recorded again only where something changed', () {
      final list = _primitives(20000);
      expect(record(list), 20000);
      expect(drawn, list, reason: 'in the order of the list');
      expect(pieces.recorded, greaterThan(4));
      expect(record(list), 0);

      // At most the piece it is in, and the next when it ends elsewhere.
      final other = _primitives(1).single;
      for (final change in <List<CadPrimitive> Function()>[
        () => [...list]..[9000] = other,
        () => [...list]..removeAt(9000),
        () => [...list]..insert(9000, other),
      ]) {
        record(list);
        expect(record(change()), inInclusiveRange(1, 3 * 4096));
        expect(record(change()), 0);
      }
    });

    test('are all recorded again when it should look different', () {
      final list = _primitives(3000);
      record(list);
      expect(record(list, 'light'), 3000);
      expect(record(const [], 'light'), 0);
      expect(record(list, 'light'), 3000, reason: 'they had gone');
    });

    test('reuse zoom-independent pieces and untouched layer pieces', () {
      // > 4096 (_most) on layer A guarantees at least one piece has only A.
      final a = [
        for (var i = 0; i < 10000; i++)
          CadStroke(
            i < 5000 ? 'A' : 'B',
            0,
            Float64List.fromList([i.toDouble(), 0, i.toDouble(), 1]),
          ),
      ];
      int rec({Object? zoom, Set<String>? hidden, bool lw = false}) {
        var count = 0;
        pieces
            .record(
              a,
              look: 'dark',
              zoom: zoom,
              hiddenLayers: hidden,
              showLineweights: lw,
              draw: (some) {
                count += some.length;
                final r = ui.PictureRecorder();
                Canvas(r);
                return r.endRecording();
              },
            )
            .dispose();
        return count;
      }

      expect(rec(zoom: 1.0, hidden: const {}), 10000);
      // Hairline geometry does not depend on zoom.
      expect(rec(zoom: 4.0, hidden: const {}), 0);
      // Hiding layer B only re-records pieces containing B.
      final hiddenB = rec(zoom: 4.0, hidden: const {'B'});
      expect(hiddenB, greaterThan(0));
      expect(hiddenB, lessThan(10000));
      expect(rec(zoom: 4.0, hidden: const {'B'}), 0);
    });
  });

  testWidgets('a drawing looks the same after an edit as drawn anew', (
    t,
  ) async {
    CadDrawing drawing() => CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [for (var i = 0; i < 3000; i++) _line(i)],
    );
    Future<List<int>> pixels(CadViewController c) async {
      final key = GlobalKey();
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: CadView(key: ObjectKey(c), controller: c),
          ),
        ),
      );
      await t.pump();
      return [
        ...(await t.runAsync(() async {
          final image =
              await (key.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary)
                  .toImage();
          final data = await image.toByteData();
          image.dispose();
          return data!.buffer.asUint8List();
        }))!,
      ];
    }

    void erase(CadViewController c) {
      c
        ..select([for (var i = 1000; i < 1400; i++) c.entities[i]])
        ..eraseSelection()
        ..lookAt(const Offset(1200, 5), 1);
    }

    final edited = CadViewController(drawing());
    addTearDown(edited.dispose);
    final before = await pixels(edited);
    erase(edited);
    final after = await pixels(edited);
    expect(after, isNot(before));

    final fresh = CadViewController(edited.drawing);
    addTearDown(fresh.dispose);
    await pixels(fresh);
    fresh.lookAt(const Offset(1200, 5), 1);
    expect(await pixels(fresh), after);
  });
}
