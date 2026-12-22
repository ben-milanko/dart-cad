import 'dart:math' as math;

import 'dim_style.dart';
import 'drawing.dart';
import 'entities.dart';
import 'geometry.dart';
import 'text_width.dart';

const _tau = 2 * math.pi;

/// Arrowhead blocks that sit on the end of the line, which then isn't cut
/// back to make room for them.
const _arrowsOnLine = {
  '_ARCHTICK',
  '_OBLIQUE',
  '_DOTSMALL',
  '_SMALL',
  '_NONE',
  '_INTEGRAL',
};

/// Gives the dimensions of [d] the pictures in their blocks, which
/// [blockOf] names. Those blocks leave the drawing unless something else
/// uses them. A dimension without one is drawn from its measurements.
void attachDimensionPictures(CadDrawing d, Map<CadDimension, String> blockOf) {
  final taken = <String>{};
  void attach(List<CadEntity> list) {
    for (var i = 0; i < list.length; i++) {
      final e = list[i];
      if (e is! CadDimension) continue;
      final block = d.block(blockOf[e] ?? '');
      if (block != null) taken.add(block.name);
      list[i] = block == null || block.entities.isEmpty
          ? e.redrawn() ?? e
          : e.copyWith(picture: block.entities);
    }
  }

  attach(d.modelSpace);
  for (final b in [...d.blocks.values]) {
    if (!identical(b.entities, d.modelSpace)) attach(b.entities);
  }
  if (taken.isEmpty) return;
  final used = {
    for (final list in [
      d.modelSpace,
      for (final b in d.blocks.values) b.entities,
    ])
      for (final e in list)
        if (e is CadInsert) d.block(e.block)?.name,
    for (final l in d.layouts) d.block(l.block)?.name,
  };
  for (final name in taken) {
    if (!used.contains(name)) d.blocks.remove(name);
  }
  d.invalidateIndexes();
}

/// The corner an angular dimension measures, in the OCS: counter-clockwise from
/// [start], with where its extension lines come from.
typedef CadDimensionCorner = ({
  CadVec3 vertex,
  double start,
  double sweep,
  double radius,
  CadVec3 origin1,
  CadVec3 origin2,
});

/// What a dimension measures, and drawing it from that.
extension CadDimensionLayout on CadDimension {
  /// The measured length in drawing units, or angle in radians; null when
  /// the points don't give one (two parallel lines have no angle).
  double? get measurement {
    if (points.length != kind.pointCount) return null;
    final p = [for (final v in points) wcsToOcs(normal, v)];
    final value = switch (kind) {
      CadDimensionKind.linear => (p[1] - p[0]).dot(_dir(angle)).abs(),
      CadDimensionKind.aligned => _flat(p[1] - p[0]).length,
      CadDimensionKind.diameter ||
      CadDimensionKind.radius => _flat(p[1] - p[0]).length,
      CadDimensionKind.ordinate =>
        (p[1] - p[0])
            .dot(alongX ? _dir(horizontal) : _across(_dir(horizontal)))
            .abs(),
      CadDimensionKind.angularLines ||
      CadDimensionKind.angularPoints => _corner(p)?.sweep,
    };
    return value != null && value.isFinite ? value : null;
  }

  /// The corner measured by an angular dimension. Null for the other kinds,
  /// and when its sides don't meet.
  CadDimensionCorner? get corner =>
      isAngular && points.length == kind.pointCount
      ? _corner([for (final v in points) wcsToOcs(normal, v)])
      : null;

  /// The corner given by [p], the points in the OCS.
  CadDimensionCorner? _corner(List<CadVec3> p) {
    p = [for (final v in p) _flat(v)];
    final CadVec3 vertex;
    // Directions of the sides, and what is drawn of each: from the point
    // nearest the vertex to the furthest.
    final sides = <(double, CadVec3, CadVec3)>[];
    if (kind == CadDimensionKind.angularPoints) {
      vertex = p[0];
      for (final q in [p[1], p[2]]) {
        if ((q - vertex).length == 0) return null;
        sides.add((_angleOf(q - vertex), q, q));
      }
    } else {
      final u = p[1] - p[0], v = p[3] - p[2];
      final cross = u.x * v.y - u.y * v.x;
      if (cross.abs() <= 1e-9 * u.length * v.length) return null;
      final w = p[2] - p[0];
      vertex = p[0] + u * ((w.x * v.y - w.y * v.x) / cross);
      // The lines cross in four corners.
      for (final (a, b) in [(p[0], p[1]), (p[2], p[3])]) {
        final along = (b - a).normalized();
        for (final d in [along, along * -1]) {
          final sa = (a - vertex).dot(d), sb = (b - vertex).dot(d);
          final (near, far) = sa > sb ? (b, a) : (a, b);
          sides.add((
            _angleOf(d),
            math.min(sa, sb) > 0 ? near : vertex,
            math.max(sa, sb) > 0 ? far : vertex,
          ));
        }
      }
    }
    final to = p.last - vertex;
    if (to.length == 0) return null;
    // Where the extension line starts: at the end of what is drawn that the
    // arc is beyond, or where the arc meets it, which leaves none.
    CadVec3 origin((double, CadVec3, CadVec3) side) {
      final r = to.length;
      return r <= (side.$2 - vertex).length
          ? side.$2
          : r >= (side.$3 - vertex).length
          ? side.$3
          : vertex + _dir(side.$1) * r;
    }

    // The sides on either side of the dimension arc.
    CadDimensionCorner at(double a) {
      (double, CadVec3, CadVec3) nearest(double Function(double) turn) =>
          sides.reduce((s, t) => turn(t.$1) < turn(s.$1) ? t : s);
      final first = nearest((s) => (a - s) % _tau);
      final second = nearest((s) => (s - a) % _tau);
      return (
        vertex: vertex,
        start: first.$1,
        sweep: (second.$1 - first.$1) % _tau,
        radius: to.length,
        origin1: origin(first),
        origin2: origin(second),
      );
    }

    // The arc can be given by a point on one of the sides, as when it was
    // snapped there: then it is the smaller corner.
    final before = at(_angleOf(to) - 1e-9), after = at(_angleOf(to) + 1e-9);
    return after.sweep < before.sweep ? after : before;
  }

  bool get isAngular =>
      kind == CadDimensionKind.angularLines ||
      kind == CadDimensionKind.angularPoints;

  /// The text that shows: the measurement, and what was typed around or
  /// instead of it. Null when there is nothing to measure.
  String? get label {
    final m = measurement;
    if (m == null) return null;
    String measured() => isAngular
        ? style.formatAngle(m)
        : style.formatLength(
            m,
            symbol: switch (kind) {
              CadDimensionKind.diameter => 'Ø',
              CadDimensionKind.radius => 'R',
              _ => '',
            },
          );
    if (text.isEmpty) return measured();
    // `\X` starts the part that goes below the line.
    return text.replaceAll('<>', measured()).replaceAll(r'\X', r'\P').trim();
  }

  /// This dimension with a picture made from its points, text and style.
  /// Null when there is nothing to measure.
  ///
  /// The text keeps the height it has in the current [picture], which can
  /// differ from the style's: a scale of 0 fits it to a layout, and a text
  /// style can have a height of its own.
  CadDimension? redrawn() {
    final label = this.label;
    if (label == null) return null;
    final d = _Drawing(this, label);
    if (!d.draw()) return null;
    return copyWith(picture: d.out, textPosition: d.textAt);
  }
}

CadVec3 _dir(double a) => CadVec3(math.cos(a), math.sin(a));
CadVec3 _across(CadVec3 v) => CadVec3(-v.y, v.x);
CadVec3 _flat(CadVec3 v) => CadVec3(v.x, v.y);
double _angleOf(CadVec3 v) => math.atan2(v.y, v.x);

/// Lays out one dimension, in the OCS of its normal.
class _Drawing {
  _Drawing(this.e, this.label)
    : s = e.style,
      points = [for (final p in e.points) wcsToOcs(e.normal, p)] {
    final shown = e.picture
        .map(
          (p) => switch (p) {
            CadText(:final height, :final style) ||
            CadMText(:final height, :final style) => (height, style),
            _ => null,
          },
        )
        .nonNulls
        .firstOrNull;
    var scale = s.scale;
    final own = s.textHeight;
    if (s.number(CadDimVar.scale) == 0 && shown != null && own > 0) {
      scale = shown.$1 / own;
    }
    this.scale = scale;
    height = shown?.$1 ?? own * scale;
    textStyle = s.values.containsKey(CadDimVar.textStyle)
        ? s.textStyle
        : shown?.$2 ?? s.textStyle;
    arrow = s.arrowSize * scale;
    tick = s.number(CadDimVar.tickSize) * scale;
    gap = s.gap * scale;
    z = points.isEmpty ? 0 : points.last.z;
    final lines = label.split(RegExp(r'\\P|\n'));
    width =
        height *
        lines.fold(
          0.0,
          (w, l) => math.max(w, approximateTextWidth(l.replaceAll(_codes, ''))),
        );
    tall = height * (1 + 1.67 * (lines.length - 1));
    textMoved = e.textMoved && e.textPosition != null;
    placed = e.textPosition == null
        ? null
        : _flat(wcsToOcs(e.normal, e.textPosition!));
  }

  /// Formatting in MTEXT that takes no room.
  static final _codes = RegExp(r'\\[ACFHQTWcf][^;]*;|\\[LlOoKkS]|[{}]|;');

  final CadDimension e;
  final String label;
  final CadDimStyle s;
  final List<CadVec3> points;
  late final double scale, height, arrow, tick, gap, z, width, tall;
  late final String textStyle;
  late final bool textMoved;

  /// Where the text is now, in the OCS.
  late final CadVec3? placed;

  final out = <CadEntity>[];

  /// Middle of the text, in WCS.
  CadVec3? textAt;

  CadEntityProps _props(int color, [int? weight]) => CadEntityProps(
    color: s.color(color),
    linetype: CadLinetypeRef.byBlock,
    lineweight: weight == null ? CadLineweight.byBlock : s.integer(weight),
  );
  late final lineProps = _props(CadDimVar.lineColor, CadDimVar.lineWeight);
  late final extProps = _props(
    CadDimVar.extensionColor,
    CadDimVar.extensionWeight,
  );
  late final textProps = _props(CadDimVar.textColor);

  CadVec3 _world(CadVec3 p) => ocsToWcs(e.normal, CadVec3(p.x, p.y, z));

  void line(CadVec3 a, CadVec3 b, [CadEntityProps? props]) {
    if ((b - a).length <= 1e-9 * (1 + a.length)) return;
    out.add(CadLine(props ?? lineProps, start: _world(a), end: _world(b)));
  }

  bool draw() {
    if (points.any((p) => !p.length.isFinite) ||
        !(height > 0) ||
        !height.isFinite) {
      return false;
    }
    return switch (e.kind) {
      CadDimensionKind.linear || CadDimensionKind.aligned => _linear(),
      CadDimensionKind.radius || CadDimensionKind.diameter => _radial(),
      CadDimensionKind.angularLines ||
      CadDimensionKind.angularPoints => _angular(),
      CadDimensionKind.ordinate => _ordinate(),
    };
  }

  /// An extension line from near [origin] to past [end], unless they are
  /// too close to leave one.
  void _extension(CadVec3 origin, CadVec3 end, int hide) {
    if (s.flag(hide)) return;
    final v = end - origin;
    final start = s.number(CadDimVar.extensionOffset) * scale;
    if (v.length <= start || v.length == 0) return;
    final d = v.normalized();
    line(
      origin + d * start,
      end + d * (s.number(CadDimVar.extensionPast) * scale),
      extProps,
    );
  }

  /// The arrowhead at [tip], pointing along the unit vector [d].
  void _arrow(CadVec3 tip, CadVec3 d, {required bool second}) {
    if (tick > 0) {
      final slant = _dir(_angleOf(d) + math.pi / 4) * (tick * math.sqrt2);
      line(tip - slant, tip + slant);
      return;
    }
    if (!(arrow > 0)) return;
    final block = s.arrowBlock(second: second);
    if (block.toUpperCase() == '_NONE') return;
    if (block.isNotEmpty) {
      out.add(
        CadInsert(
          lineProps,
          block: block,
          position: CadVec3(tip.x, tip.y, z),
          scale: CadVec3(arrow, arrow, arrow),
          rotation: _angleOf(d) % _tau,
          normal: e.normal,
        ),
      );
      return;
    }
    final base = tip - d * arrow, side = _across(d) * (arrow / 6);
    CadVec3 at(CadVec3 p) => CadVec3(p.x, p.y, z);
    out.add(
      CadSolid(
        lineProps,
        corners: [at(tip), at(base + side), at(base - side), at(base - side)],
        normal: e.normal,
      ),
    );
  }

  /// How far the line stops short of its end, under the arrowhead there.
  double _cut({required bool second}) =>
      tick > 0 ||
          _arrowsOnLine.contains(s.arrowBlock(second: second).toUpperCase())
      ? 0
      : arrow;

  void _text(CadVec3 middle, double rotation) {
    textAt = _world(middle);
    if (label.isEmpty) return;
    out.add(
      CadMText(
        textProps,
        text: label,
        position: textAt!,
        height: height,
        xAxis: ocsToWcs(e.normal, _dir(rotation)),
        attachment: 5,
        style: textStyle,
        normal: e.normal,
      ),
    );
  }

  /// [a] or its opposite, whichever reads left to right or upwards.
  double _readable(double a) {
    final t = (a - e.horizontal) % _tau;
    return t > math.pi / 2 + 1e-6 && t <= 3 * math.pi / 2 + 1e-6
        ? a + math.pi
        : a;
  }

  /// Rotation of the text on a line in direction [a], and whether it is
  /// level by the style rather than along the line.
  (double, bool) _turn(double a, {required bool inside}) {
    final level = s.flag(
      inside ? CadDimVar.levelInside : CadDimVar.levelOutside,
    );
    final r = level ? e.horizontal : _readable(a);
    final along = math.sin(r - a).abs() < 1e-6 && e.textRotation == 0;
    return (r + e.textRotation, !along);
  }

  /// How far the middle of the text is from the line it sits on, upwards
  /// as it reads.
  double _lift({required bool level}) {
    if (level || label.isEmpty) return 0;
    final place = s.integer(CadDimVar.textAbove);
    if (place == 0) return s.number(CadDimVar.textShift) * height;
    return (gap + tall / 2) * (place == 4 ? -1 : 1);
  }

  /// Room the text takes along a line it is turned [by] from.
  double _room(double by) => label.isEmpty
      ? 0
      : width * math.cos(by).abs() + tall * math.sin(by).abs();

  /// Whether arrowheads and text go between ends [length] apart, for text
  /// taking up [room].
  ({bool arrows, bool text}) _fit(double length, double room) {
    final needed = room == 0 ? 0.0 : room + 2 * gap;
    final heads = tick > 0 ? 0.0 : 2 * arrow;
    if (needed + heads <= length) return (arrows: true, text: true);
    if (s.flag(CadDimVar.textInside)) return (arrows: false, text: true);
    final text = needed <= length, arrows = heads < length;
    return switch (s.integer(CadDimVar.fit)) {
      0 => (arrows: false, text: false),
      1 => (arrows: false, text: text),
      2 => (arrows: arrows, text: false),
      _ => text ? (arrows: false, text: true) : (arrows: arrows, text: false),
    };
  }

  /// Draws the parts of a line that are in [draw] and not in [skip], each
  /// from one distance along it to another.
  void _pieces(
    List<(double, double)> draw,
    List<(double, double)> skip,
    void Function(double, double) piece,
  ) {
    final parts = [
      for (final (a, b) in draw)
        if (b > a) (a, b),
    ]..sort((x, y) => x.$1.compareTo(y.$1));
    final joined = <(double, double)>[];
    for (final p in parts) {
      if (joined.isNotEmpty && p.$1 <= joined.last.$2 + 1e-9) {
        final last = joined.removeLast();
        joined.add((last.$1, math.max(last.$2, p.$2)));
      } else {
        joined.add(p);
      }
    }
    final gaps = [
      for (final (a, b) in skip)
        if (b > a) (a, b),
    ]..sort((x, y) => x.$1.compareTo(y.$1));
    for (final (a, b) in joined) {
      var from = a;
      for (final (g0, g1) in gaps) {
        if (g1 <= from || g0 >= b) continue;
        if (g0 > from) piece(from, g0);
        from = math.max(from, g1);
      }
      if (b > from) piece(from, b);
    }
  }

  /// The halves of a dimension line of [length] that the style leaves out.
  List<(double, double)> _hidden(double length) => [
    if (s.flag(CadDimVar.hideLine1)) (0, length / 2),
    if (s.flag(CadDimVar.hideLine2)) (length / 2, length),
  ];

  bool _linear() {
    final p1 = _flat(points[0]), p2 = _flat(points[1]), at = _flat(points[2]);
    final aligned = e.kind == CadDimensionKind.aligned;
    if (aligned && (p2 - p1).length == 0) return false;
    final direction = aligned ? _angleOf(p2 - p1) : e.angle;
    var u = _dir(direction);
    final n = _across(u);
    // Extension lines go at a right angle, or slanted.
    var x = n;
    if (e.oblique != 0) {
      final o = _dir(e.oblique);
      if (o.dot(n).abs() > 1e-3) x = o;
    }
    final d1 = p1 + x * ((at - p1).dot(n) / x.dot(n));
    final d2 = p2 + x * ((at - p2).dot(n) / x.dot(n));
    _extension(p1, d1, CadDimVar.hideExtension1);
    _extension(p2, d2, CadDimVar.hideExtension2);

    final length = (d2 - d1).dot(u).abs();
    // From the first end to the second.
    if ((d2 - d1).dot(u) < 0) u = u * -1;
    final a = _angleOf(u);

    var fit = _fit(length, _room(_turn(a, inside: true).$1 - a));
    double middle; // of the text, along the line from d1
    var (turn, level) = _turn(a, inside: true);
    var lift = _lift(level: level);
    CadVec3 text;
    if (textMoved) {
      text = placed!;
      middle = (text - d1).dot(u);
      final inside = middle > 0 && middle < length;
      if (!inside) {
        (turn, level) = _turn(a, inside: false);
        // Only the arrowheads have to fit now.
        fit = (arrows: tick > 0 || 2 * arrow < length, text: false);
      }
    } else {
      if (fit.text) {
        final room = _room(turn - a) / 2 + gap + (fit.arrows ? arrow : 0);
        middle = switch (s.integer(CadDimVar.justify)) {
          1 || 3 => room,
          2 || 4 => length - room,
          _ => length / 2,
        };
      } else {
        (turn, level) = _turn(a, inside: false);
        lift = _lift(level: level);
        middle =
            length + (fit.arrows ? 0 : 2 * arrow) + gap + _room(turn - a) / 2;
      }
      text = d1 + u * middle + _across(_dir(turn)) * lift;
    }

    // Where the text sits in the line, or the line runs under it.
    final half = _room(turn - a) / 2 + gap;
    final off = (text - d1).dot(n).abs();
    final crosses =
        label.isNotEmpty &&
        off <
            (tall * math.cos(turn - a).abs() +
                        width * math.sin(turn - a).abs()) /
                    2 +
                gap * 0.5;
    final carried = !textMoved || s.integer(CadDimVar.textMove) == 0;
    final past = tick > 0 ? s.number(CadDimVar.linePast) * scale : 0.0;
    final inside = fit.arrows || s.flag(CadDimVar.lineInside);
    _pieces(
      [
        if (inside)
          fit.arrows
              ? (_cut(second: false) - past, length - _cut(second: true) + past)
              : (0.0, length),
        if (!fit.arrows) ...[
          (-2 * arrow, -_cut(second: false)),
          (length + _cut(second: true), length + 2 * arrow),
        ],
        if (label.isNotEmpty && carried && middle >= length)
          (
            length + (fit.arrows ? 0 : _cut(second: true)),
            middle + (crosses ? -half : half - gap),
          ),
        if (label.isNotEmpty && carried && middle <= 0)
          (
            middle - (crosses ? -half : half - gap),
            fit.arrows ? 0 : -_cut(second: false),
          ),
      ],
      [..._hidden(length), if (crosses) (middle - half, middle + half)],
      (from, to) => line(d1 + u * from, d1 + u * to),
    );
    if (textMoved && s.integer(CadDimVar.textMove) == 1) {
      _leaderTo(text, d1 + u * (length / 2));
    }
    if (length > 0) {
      final away = fit.arrows ? -1.0 : 1.0;
      if (!s.flag(CadDimVar.hideLine1)) {
        _arrow(d1, u * away, second: false);
      }
      if (!s.flag(CadDimVar.hideLine2)) {
        _arrow(d2, u * -away, second: true);
      }
    }
    _text(text, turn);
    return true;
  }

  /// A leader from [from] to beside a text at [text].
  void _leaderTo(CadVec3 text, CadVec3 from) {
    final x = _dir(e.horizontal);
    final side = (text - from).dot(x) < 0 ? 1.0 : -1.0;
    line(from, text + x * (side * (width / 2 + gap)));
  }

  bool _radial() {
    final diameter = e.kind == CadDimensionKind.diameter;
    final a = _flat(points[0]), b = _flat(points[1]);
    final center = diameter ? (a + b) * 0.5 : a;
    final r = (b - center).length;
    if (r == 0) return false;

    // The text, and the side of the circle it is nearest to.
    final given = placed;
    var tip = b;
    if (given != null && diameter && (given - a).length < (given - b).length) {
      tip = a;
    }
    final u = (tip - center) * (1 / r);
    final a0 = _angleOf(u);
    final inside = given == null
        ? _room(_turn(a0, inside: true).$1 - a0) + 2 * gap + 2 * arrow <=
              (diameter ? 2 * r : r)
        : (given - center).length < r;
    final (turn, level) = _turn(a0, inside: inside);
    final room = _room(turn - a0) / 2;
    final up = _across(_dir(turn));
    final lift = _lift(level: level);
    CadVec3 text;
    if (given == null) {
      final at = inside ? (diameter ? 0.0 : r / 2) : r + 2 * arrow + gap + room;
      text = center + u * at + up * lift;
    } else if (level || s.integer(CadDimVar.textMove) != 0) {
      text = given;
    } else {
      // Stays on its line, clear of the arrowhead.
      final at = (given - center).dot(u);
      text =
          center +
          u * (inside ? at : math.max(at, r + arrow + gap + room)) +
          up * lift;
    }

    final along = (text - center).dot(u);
    final under = lift == 0 ? 0.0 : room;
    final off = (text - center - u * along).length;
    final crosses =
        label.isNotEmpty && off < (level ? height : tall / 2 + gap * 0.5);
    final skip = [if (crosses) (along - room - gap, along + room + gap)];
    void piece(double from, double to) =>
        line(center + u * from, center + u * to);
    final cut = _cut(second: tip == b);
    if (inside) {
      _pieces(
        [(diameter ? -r + _cut(second: tip != b) : 0, r - cut)],
        skip,
        piece,
      );
      _arrow(tip, u, second: tip == b);
      if (diameter) _arrow(center - u * r, u * -1, second: tip != b);
    } else {
      if (s.flag(CadDimVar.lineInside)) {
        _pieces([(diameter ? -r : 0, r)], const [], piece);
        if (diameter) _arrow(center - u * r, u * -1, second: tip != b);
      } else {
        _centerMark(center, r);
      }
      _arrow(tip, u * -1, second: tip == b);
      if (level && label.isNotEmpty && math.sin(turn - a0).abs() > 1e-6) {
        // Bends level before the text.
        final x = _dir(turn);
        final side = (text - tip).dot(x) < 0 ? 1.0 : -1.0;
        final end = text + x * (side * (width / 2 + gap));
        final bend = end + x * (side * arrow);
        final way = (bend - tip).normalized();
        if ((bend - tip).length > cut) line(tip + way * cut, bend);
        line(bend, end);
      } else {
        _pieces(
          [(r + cut, math.max(along + under, r + 2 * arrow))],
          [if (crosses) (along - room - gap, double.infinity)],
          piece,
        );
      }
    }
    _text(text, turn);
    return true;
  }

  /// DIMCEN: a cross at [center], with lines out past the circle when
  /// negative.
  void _centerMark(CadVec3 center, double r) {
    final size = s.number(CadDimVar.centerMark) * scale;
    final m = size.abs();
    if (m == 0 || m >= r) return;
    for (var q = 0; q < 4; q++) {
      final d = _dir(e.horizontal + q * math.pi / 2);
      if (q < 2) line(center - d * m, center + d * m);
      if (size < 0) line(center + d * (2 * m), center + d * (r + m));
    }
  }

  bool _angular() {
    final c = e._corner(points);
    if (c == null) return false;
    final r = c.radius, length = r * c.sweep;
    CadVec3 at(double s) => c.vertex + _dir(c.start + s / r) * r;
    final d1 = at(0), d2 = at(length);
    _extension(c.origin1, d1, CadDimVar.hideExtension1);
    _extension(c.origin2, d2, CadDimVar.hideExtension2);

    double tangent(double s) => c.start + s / r + math.pi / 2;
    var middle = length / 2;
    if (textMoved) {
      final v = placed! - c.vertex;
      // Along the arc from its middle, whichever way is shorter.
      final by = (_angleOf(v) - c.start - c.sweep / 2 + math.pi) % _tau;
      middle += (by - math.pi) * r;
    }
    var (turn, level) = _turn(tangent(middle), inside: true);
    var fit = _fit(length, _room(turn - tangent(middle)));
    if (textMoved) {
      fit = (
        arrows: middle > 0 && middle < length ? fit.arrows : 2 * arrow < length,
        text: middle > 0 && middle < length,
      );
    } else if (!fit.text) {
      final guess = length + (fit.arrows ? 0 : 2 * arrow) + gap;
      middle =
          guess +
          _room(_turn(tangent(guess), inside: false).$1 - tangent(guess)) / 2;
    }
    if (!fit.text) (turn, level) = _turn(tangent(middle), inside: false);
    final by = turn - tangent(middle);
    final text = textMoved
        ? placed!
        : at(middle) + _across(_dir(turn)) * _clear(at(middle), c, turn, level);

    final half = _room(by) / 2 + gap;
    final off = ((text - c.vertex).length - r).abs();
    final crosses = label.isNotEmpty && off < tall / 2 + gap * 0.5;
    _pieces(
      [
        if (fit.arrows || s.flag(CadDimVar.lineInside)) (0, length),
        if (!fit.arrows) ...[(-2 * arrow, 0), (length, length + 2 * arrow)],
        if (label.isNotEmpty && middle > length)
          (length, middle + (crosses ? -half : half - gap)),
        if (label.isNotEmpty && middle < 0)
          (middle - (crosses ? -half : half - gap), 0),
      ],
      [..._hidden(length), if (crosses) (middle - half, middle + half)],
      (from, to) => out.add(
        CadArc(
          lineProps,
          center: CadVec3(c.vertex.x, c.vertex.y, z),
          radius: r,
          startAngle: (c.start + from / r) % _tau,
          endAngle: (c.start + to / r) % _tau,
          normal: e.normal,
        ),
      ),
    );
    // An arrowhead follows the chord it covers.
    final bend = math.min(arrow / r, 1) / 2;
    final away = fit.arrows ? 1.0 : -1.0;
    if (!s.flag(CadDimVar.hideLine1)) {
      _arrow(d1, _dir(tangent(0) + away * bend) * -away, second: false);
    }
    if (!s.flag(CadDimVar.hideLine2)) {
      _arrow(d2, _dir(tangent(length) - away * bend) * away, second: true);
    }
    _text(text, turn);
    return true;
  }

  /// [_lift] for text turned [turn] at [on], on the arc of [c]: with
  /// the text inside the arc its ends need more room than its middle.
  double _clear(CadVec3 on, CadDimensionCorner c, double turn, bool level) {
    final lift = _lift(level: level);
    final up = _across(_dir(turn)) * lift;
    final inside = (on + up - c.vertex).length < c.radius;
    final half = width / 2;
    if (lift == 0 || !inside || half >= c.radius) return lift;
    return lift +
        lift.sign * (c.radius - math.sqrt(c.radius * c.radius - half * half));
  }

  bool _ordinate() {
    final from = _flat(points[1]), end = _flat(points[2]);
    // The leader runs across the measured axis.
    final measured = _dir(e.horizontal + (e.alongX ? 0 : math.pi / 2));
    var u = _across(measured);
    if ((end - from).dot(u) < 0) u = u * -1;
    final start = s.number(CadDimVar.extensionOffset) * scale;
    final reach = (end - from).dot(u), shift = (end - from).dot(measured);
    if (reach > start) {
      if (shift.abs() <= 1e-9 * (1 + reach)) {
        line(from + u * start, end, extProps);
      } else {
        // Jogs sideways near the text.
        final jog = math.min(2 * arrow, reach / 3);
        final a = from + u * math.max(start, reach - 2 * jog);
        final b = end - u * jog;
        line(from + u * start, a, extProps);
        line(a, b, extProps);
        line(b, end, extProps);
      }
    }
    final turn = _readable(_angleOf(u)) + e.textRotation;
    final text = textMoved
        ? placed!
        : end + u * (gap + _room(turn - _angleOf(u)) / 2);
    _text(text, turn);
    return true;
  }
}
