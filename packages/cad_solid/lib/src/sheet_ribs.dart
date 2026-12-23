part of 'sheet_metal.dart';

/// A stiffener where it is in a solved part.
class _Rib {
  _Rib(this.bend, this.path, this.index, this.shape);

  final _Bend bend;

  /// As for [FlatBend.path].
  final List<int> path;

  /// Among those of its bend.
  final int index;
  final BendRib shape;

  /// Its middle, as X on the bend.
  double get at => shape.stiffener.position;

  /// Its edge on the flat bend, whose own coordinates start where the bend
  /// does.
  Loop edge(double tolerance) {
    final side = shape.edge(tolerance);
    return [
      for (final (x, y) in side) CadPolylineVertex(at + x, -y),
      for (final (x, y) in side.reversed)
        CadPolylineVertex(at + x, bend.allowance + y),
    ];
  }
}

extension _Ribbing on SheetMetalPart {
  /// Every stiffener, after a check that there is room for it.
  List<_Rib> _findRibs() {
    final out = <_Rib>[];
    void visit(_Piece piece, List<int> path) {
      final outline = flattenLoop([for (final s in piece.path) s.vertex]);
      // What the ribs have to keep off.
      final taken = [
        for (final h in piece.holes) flattenLoop(h),
        for (final f in piece.forms) f.rim(),
      ];
      void keep(BendRib rib, _Flat at, double side) {
        final x = rib.stiffener.position, r = rib.stiffener.width / 2;
        final near = 1e-6 * thickness, y = rib.reach;
        final place = [
          for (final v in rectangleLoop(
            x - r + near,
            side > 0 ? near : -y,
            2 * (r - near),
            y - near,
          ))
            at.vertex(v),
        ];
        if (loopReachesOutside(place, outline)) {
          throw SheetMetalException(
            'There is no room for the stiffener beside its bend',
          );
        }
        for (final o in taken) {
          if (loopsCross(place, o) ||
              loopContains(place, o.first.x, o.first.y) ||
              loopContains(o, place.first.x, place.first.y)) {
            throw SheetMetalException('Something is in the way of a stiffener');
          }
        }
        taken.add(place);
      }

      if (piece.attached) {
        for (final r in out) {
          if (identical(r.bend.child, piece)) keep(r.shape, _Flat.identity, 1);
        }
      }
      for (final (i, s) in piece.path.indexed) {
        final b = s.bend;
        if (b == null) continue;
        final e = piece.path[(i + 1) % piece.path.length];
        final own = b.on(s, e);
        final at = [...path, ?b.index];
        for (final (k, s) in b.flange.stiffeners.indexed) {
          if (b.flange.jog != null) {
            throw SheetMetalException('A jog can\'t have a stiffener');
          }
          final rib = BendRib(
            s,
            angle: b.flange.angle,
            radius: b.radius,
            thickness: thickness,
          );
          final r = s.width / 2;
          if (!(s.position - r > -1e-6) || !(s.position + r < b.width + 1e-6)) {
            throw SheetMetalException('A stiffener is outside its bend');
          }
          keep(rib, own, -1);
          out.add(_Rib(b, at, k, rib));
        }
        visit(b.child, at);
      }
    }

    visit(_solved, const []);
    return out;
  }

  /// Whether the folded part has stiffeners: they go where the bend is shown
  /// flat.
  bool get _ribbed => _ribs.any((r) => !r.bend.flange.unbent);
}

/// Presses the stiffeners of [part] into [whole], its exact solid without
/// them, folded as [folded] says.
Solid ribSheetSolid(SheetMetalPart part, FoldedPiece folded, Solid whole) {
  if (!part._ribbed) return whole;
  var out = whole;
  void visit(FoldedPiece piece) {
    for (final b in piece.bends.values) {
      if (!b.flat) {
        for (final s in b.stiffeners) {
          out = BendRib(
            s,
            angle: b.angle,
            radius: b.radius,
            thickness: part.thickness,
          ).press(out, from: b.from, down: b.down);
        }
      }
      visit(b.beyond);
    }
  }

  visit(folded);
  return out;
}
