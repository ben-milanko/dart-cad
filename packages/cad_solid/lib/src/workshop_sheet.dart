import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'drawing_view.dart';
import 'flat_pattern.dart';
import 'frame.dart';
import 'mesh.dart';
import 'openings.dart';
import 'part_edges.dart';
import 'part_source.dart';
import 'profile.dart';
import 'projection.dart';
import 'solid_outline.dart';
import 'thread.dart';

/// The words on a workshop drawing.
class SheetWords {
  const SheetWords({
    this.front = 'FRONT VIEW',
    this.top = 'TOP VIEW',
    this.right = 'RIGHT VIEW',
    this.section = 'SECTION A-A',
    this.isometric = 'ISOMETRIC VIEW',
    this.flat = 'FLAT PATTERN',
    this.bend = 'BEND',
    this.angle = 'ANGLE',
    this.direction = 'DIRECTION',
    this.up = 'UP',
    this.down = 'DOWN',
    this.radius = 'INSIDE RADIUS',
    this.length = 'LENGTH',
    this.allowance = 'ALLOWANCE',
    this.title = 'TITLE',
    this.number = 'DRAWING NUMBER',
    this.revision = 'REVISION',
    this.material = 'MATERIAL',
    this.finish = 'FINISH',
    this.thickness = 'THICKNESS',
    this.drawnBy = 'DRAWN BY',
    this.date = 'DATE',
    this.scale = 'SCALE',
    this.sheet = 'SHEET',
  });

  final String front, top, right, section, isometric, flat;
  final String bend, angle, direction, up, down, radius, length, allowance;
  final String title, number, revision, material, finish, thickness;
  final String drawnBy, date, scale, sheet;

  /// The headings of the bend table, then up and down.
  List<String> get table => [
    bend,
    angle,
    direction,
    radius,
    length,
    allowance,
    up,
    down,
  ];
}

/// What is filled in at the bottom of a workshop drawing.
class TitleBlock {
  const TitleBlock({
    this.title = '',
    this.number = '',
    this.revision = '',
    this.material = '',
    this.finish = '',
    this.drawnBy = '',
    this.date = '',
  });

  final String title, number, revision, material, finish, drawnBy, date;
}

/// One view on a [WorkshopSheet], or something else that follows the part,
/// to be a block placed at [position].
class PlacedView {
  const PlacedView(
    this.name,
    this.view,
    this.entities, {
    required this.position,
    required this.scale,
    this.data = const {},
  });

  final String name;

  /// How the part is shown, or null for its flat pattern.
  final DrawingView? view;

  /// The view at the part's own size.
  final List<CadEntity> entities;

  /// Where the view's origin is on the sheet, in its units.
  final CadVec3 position;

  /// Units of the sheet to one of the part's.
  final double scale;

  /// What the block is made from besides the part, for its source.
  final Map<String, Object?> data;

  /// The source of the block, so that it is made again when the part with
  /// the id [part] changes. A drawing needs `workshopBuilders` for that.
  PartSource source(String part, CadUnits units) => PartSource(
    id: PartSource.newId(),
    kind: view == null ? flatKind : viewKind,
    units: units,
    uses: [part],
    data: data,
  );

  /// The [PartSource.kind] of views, and of what is made from the flat
  /// pattern.
  static const viewKind = 'view', flatKind = 'flatPattern';
}

/// A workshop drawing of one part: views, sizes, bend table and title block
/// on one sheet of paper, in the third-angle arrangement (the top view above
/// the front view, the right view to its right).
class WorkshopSheet {
  const WorkshopSheet._(
    this.views,
    this.notes,
    this.entities,
    this.dimStyle,
    this.scale,
  );

  final List<PlacedView> views;

  /// The bend table and the thickness, when there is a flat pattern.
  final List<PlacedView> notes;

  /// Everything but the views and notes, from the lower left corner of the paper.
  final List<CadEntity> entities;

  /// The style of the dimensions, before each view's own scale.
  final CadDimStyle dimStyle;

  /// Millimetres on paper to one of the part's, for the main views.
  final double scale;

  static const sheetLayer = 'SHEET';
  static const textLayer = 'TEXT';
  static const dimensionLayer = 'DIMENSIONS';

  /// All layers a sheet can use.
  static final layers = [
    ...DrawingView.layers,
    for (final l in FlatPattern.layers)
      if (l.name != DrawingView.threadLayer) l,
    const CadLayer(dimensionLayer, color: CadIndexColor(5), lineweight: 18),
    const CadLayer(textLayer, lineweight: 18),
    const CadLayer(sheetLayer, color: CadIndexColor(8), lineweight: 25),
  ];

  /// Draws [mesh], in units of which [unitsPerMm] make a millimetre, on
  /// paper of [width] by [height] mm. The sheet's own units are
  /// [sheetUnitsPerMm] to the millimetre. [flat] adds the flat pattern and
  /// the bend table. [thickness] is written in the title block, and is the
  /// flat pattern's if left out. [rounds] are the solids that [mesh] is of,
  /// for exact outlines, and [threads] those on it.
  factory WorkshopSheet({
    required TriMesh mesh,
    RoundSides? rounds,
    List<PartThread> threads = const [],
    FlatPattern? flat,
    double? thickness,
    double unitsPerMm = 1,
    double sheetUnitsPerMm = 1,
    double width = 420,
    double height = 297,
    bool hidden = true,
    bool tangent = true,
    bool section = false,
    bool dimensions = true,
    TitleBlock titleBlock = const TitleBlock(),
    SheetWords words = const SheetWords(),
  }) => _Composer(
    mesh,
    rounds,
    threads,
    flat,
    thickness ?? flat?.thickness,
    unitsPerMm,
    sheetUnitsPerMm,
    width,
    height,
    hidden,
    tangent,
    section,
    dimensions,
    titleBlock,
    words,
  ).compose();
}

/// The middles of the [threads] that [view] looks along, in its X and Y, with
/// the radius of the hole or bar each is on and what it is called. There are
/// [unitsPerMm] to the millimetre. One without a usual size isn't there.
List<(CadVec3, double, String)> threadCircles(
  Iterable<PartThread> threads,
  Frame3 view,
  double unitsPerMm,
) => [
  for (final t in threads)
    if (t.seat.frame.z.dot(view.z).abs() > 1 - 1e-9)
      if ((t.name(unitsPerMm), view.local(t.seat.frame.origin)) case (
        final name?,
        final at,
      ))
        (CadVec3(at.x, at.y), t.seat.radius, name),
];

/// What the thread on the circle of [radius] round [center] is called, null
/// when it has none.
String? threadAt(
  List<(CadVec3, double, String)> threads,
  CadVec3 center,
  double radius,
  double near,
) => threads
    .where((t) => (t.$1 - center).length < near && (t.$2 - radius).abs() < near)
    .firstOrNull
    ?.$3;

/// Scales drawings are made at, the largest first.
const _scales = [
  50.0, 20.0, 10.0, 5.0, 2.0, 1.0, //
  1 / 2, 1 / 5, 1 / 10, 1 / 20, 1 / 50, 1 / 100, 1 / 200, 1 / 500, 1 / 1000,
];

/// `1:5` or `2:1`.
String scaleName(double scale) =>
    scale >= 1 ? '${_number(scale)}:1' : '1:${_number(1 / scale)}';

String _number(double v, [int places = 2]) {
  final s = v.toStringAsFixed(places);
  final cut = s.replaceFirst(RegExp(r'\.?0+$'), '');
  return cut == '-0' ? '0' : cut;
}

/// Room round a view for its dimensions, and to the frame, in mm.
const _pad = 22.0, _margin = 10.0, _titleHeight = 32.0;

/// Height of the text of dimensions and labels.
const _text = 3.0;

/// Height of the names of bends on the flat pattern.
const _flatText = 2.5;

class _Composer {
  _Composer(
    this.mesh,
    this.rounds,
    this.threads,
    this.flat,
    this.thickness,
    this.u,
    this.p,
    this.width,
    this.height,
    this.hidden,
    this.tangent,
    this.section,
    this.dimensions,
    this.title,
    this.words,
  );

  final TriMesh mesh;
  final RoundSides? rounds;
  final List<PartThread> threads;
  final FlatPattern? flat;
  final double? thickness;

  /// Units of the part, and of the sheet, to the millimetre.
  final double u, p;

  final double width, height;
  final bool hidden, tangent, section, dimensions;
  final TitleBlock title;
  final SheetWords words;

  final views = <PlacedView>[], notes = <PlacedView>[];

  /// In mm, until the end.
  final out = <CadEntity>[];

  late final style = CadDimStyle('Workshop', {
    CadDimVar.scale: 1.0,
    CadDimVar.textHeight: _text * p,
    CadDimVar.arrowSize: _text * 0.8 * p,
    CadDimVar.extensionOffset: _text * 0.3 * p,
    CadDimVar.extensionPast: _text * 0.5 * p,
    CadDimVar.gap: _text * 0.25 * p,
    CadDimVar.baselineSpacing: _text * 2.5 * p,
    CadDimVar.textAbove: 1,
    CadDimVar.levelInside: 0,
    CadDimVar.levelOutside: 0,
    CadDimVar.lineInside: 1,
    CadDimVar.decimals: 2,
    CadDimVar.zeros: 8,
  });

  /// The size of the part seen from [d], in the view's coordinates.
  CadBounds _bounds(ViewDirection d) =>
      viewBounds(mesh, _edges, d.frame, rounds: rounds);

  late final _edges = partEdges(mesh);

  WorkshopSheet compose() {
    final front = _bounds(ViewDirection.front);
    final top = _bounds(ViewDirection.top);
    final right = _bounds(ViewDirection.right);
    final iso = _bounds(ViewDirection.isoSouthWest);
    final blank = CadBounds();
    for (final v in flattenLoop(flat?.outline ?? const [])) {
      blank.add(v.x, v.y);
    }

    const left = _margin, low = _margin + _titleHeight;
    final wide = width - 2 * _margin;
    final tall = height - low - _margin;
    final ends = section ? 2 : 1;
    final tableWidth = flat == null || flat!.bends.isEmpty ? 0.0 : 122.0;

    // The largest scale at which everything has room. The isometric view is
    // allowed to be smaller, and the flat pattern has a scale of its own.
    double mm(double size, double scale) => size / u * scale;
    double? fitting(double w, double h, CadBounds b, [double least = 0]) {
      for (final s in _scales) {
        if (s < least) return null;
        if (mm(b.width, s) <= w && mm(b.height, s) <= h) return s;
      }
      return null;
    }

    var scale = _scales.last, isoScale = _scales.last, flatScale = _scales.last;
    var flatRow = 0.0;
    for (final s in _scales) {
      final columns =
          mm(front.width, s) +
          ends * mm(right.width, s) +
          (1 + ends) * 2 * _pad;
      final rows = mm(top.height, s) + mm(front.height, s) + 4 * _pad;
      if (columns > wide || rows > tall) continue;
      final spare = tall - rows;
      final aside = wide - mm(front.width, s) - 2 * _pad;
      final i = fitting(
        aside - 10,
        mm(top.height, s) + 2 * _pad - 12 + (flat == null ? spare : 0),
        iso,
        s / 10,
      );
      if (i == null) continue;
      if (flat != null) {
        final f = fitting(
          wide - tableWidth - 2 * _pad,
          spare - 2 * _pad,
          blank,
          s / 5,
        );
        if (f == null) continue;
        flatScale = f;
        flatRow = mm(blank.height, f) + 2 * _pad;
      }
      scale = s;
      isoScale = i;
      break;
    }

    final extra = math.max(
      0.0,
      tall -
          flatRow -
          mm(top.height, scale) -
          mm(front.height, scale) -
          4 * _pad,
    );
    final gap = extra / (flat == null ? 2 : 3);
    final frontLow = low + flatRow + (flat == null ? 0 : gap) + _pad + gap / 2;
    final topLow = frontLow + mm(front.height, scale) + 2 * _pad + gap;
    final used =
        mm(front.width, scale) + ends * mm(right.width, scale) + 4 * _pad;
    final spread = math.max(0.0, wide - used - (ends - 1) * 2 * _pad);
    final frontLeft = left + _pad + spread / (2 + ends) / 2;

    _view(
      'Front',
      DrawingView(ViewDirection.front, hidden: hidden, tangent: tangent),
      words.front,
      front,
      frontLeft,
      frontLow,
      scale,
      cutHere: section,
    );
    _view(
      'Top',
      DrawingView(ViewDirection.top, hidden: hidden, tangent: tangent),
      words.top,
      top,
      frontLeft,
      topLow,
      scale,
    );
    var x = frontLeft + mm(front.width, scale) + 2 * _pad + spread / (2 + ends);
    _view(
      'Right',
      DrawingView(ViewDirection.right, hidden: hidden, tangent: tangent),
      words.right,
      right,
      x,
      frontLow,
      scale,
    );
    if (section) {
      x += mm(right.width, scale) + 2 * _pad + spread / (2 + ends);
      _view(
        'Section A',
        DrawingView(
          ViewDirection.right,
          hidden: false,
          tangent: tangent,
          section: true,
          hatch: 2 * u / scale,
        ),
        words.section,
        right,
        x,
        frontLow,
        scale,
      );
      _cuttingLine(front, frontLeft, frontLow, scale);
    }
    final aside = frontLeft + mm(front.width, scale) + _pad;
    _view(
      'Isometric',
      DrawingView(ViewDirection.isoSouthWest, hidden: false, tangent: tangent),
      isoScale == scale
          ? words.isometric
          : '${words.isometric}  ${scaleName(isoScale)}',
      iso,
      (aside + width - _margin - mm(iso.width, isoScale)) / 2,
      topLow + (mm(top.height, scale) - mm(iso.height, isoScale)) / 2,
      isoScale,
      sized: false,
    );

    if (flat case final flat?) {
      final h = mm(blank.height, flatScale);
      final x = left + (wide - tableWidth - mm(blank.width, flatScale)) / 2;
      final y = low + _pad + gap / 3;
      _place(
        'Flat pattern',
        null,
        drawFlatPattern(flat, text: _flatText * u / flatScale),
        flatScale == scale
            ? words.flat
            : '${words.flat}  ${scaleName(flatScale)}',
        blank,
        x,
        y,
        flatScale,
      );
      if (dimensions) _overall(blank, x, y, flatScale, 0, 0);
      // Also without bends: there can be some later.
      const data = {'show': 'table'};
      final table = {...data, 'words': words.table};
      _note('Bend table', table, width - _margin - 118, y + h + _pad / 2);
    }
    _frame(scale);

    return WorkshopSheet._(
      views,
      notes,
      [for (final e in out) _scaled(e, p)],
      style,
      scale,
    );
  }

  void _view(
    String name,
    DrawingView view,
    String label,
    CadBounds size,
    double x,
    double y,
    double scale, {
    bool sized = true,
    bool cutHere = false,
  }) {
    final drawn = view.draw(mesh, rounds: rounds, threads: threads);
    _place(name, view, drawn, label, size, x, y, scale, cutHere: cutHere);
    if (!dimensions || !sized) return;
    if (view.section) return;
    _sizes(view, drawn, size, x, y, scale);
  }

  /// Puts a view with its lower left corner at [x], [y] mm. With [cutHere]
  /// its name makes room for the end of the cutting line.
  void _place(
    String name,
    DrawingView? view,
    List<CadEntity> entities,
    String label,
    CadBounds size,
    double x,
    double y,
    double scale, {
    bool cutHere = false,
  }) {
    final k = scale / u;
    views.add(
      PlacedView(
        name,
        view,
        entities,
        data:
            view?.toJson() ??
            {'show': 'pattern', 'text': _flatText * u / scale},
        position: CadVec3(x - size.minX * k, y - size.minY * k) * p,
        scale: k * p,
      ),
    );
    _write(
      label,
      x + size.width * k / 2 - (cutHere ? 9 : 0),
      y - _pad + 1.5,
      height: _text,
      align: cutHere ? CadTextHAlign.right : CadTextHAlign.center,
    );
  }

  // --- sizes ---

  /// The dimensions a shop needs to make what [view] shows: its size, the
  /// holes and where they are, and the inside radius of its bends.
  void _sizes(
    DrawingView view,
    List<CadEntity> drawn,
    CadBounds size,
    double x,
    double y,
    double scale,
  ) {
    final k = scale / u;
    CadVec3 at(CadVec3 v) =>
        CadVec3(x + (v.x - size.minX) * k, y + (v.y - size.minY) * k);

    final holes = <CadCircle>[];
    for (final c in drawn.whereType<CadCircle>()) {
      // Of a countersink or a boss in a hole, the first is enough.
      if (holes.every((h) => (h.center - c.center).length > 1e-6 * u)) {
        holes.add(c);
      }
    }
    final named = threadCircles(threads, view.direction.frame, u);
    final groups = <(int, String?), List<CadCircle>>{};
    for (final c in holes) {
      final name = threadAt(named, c.center, c.radius, 1e-3 * c.radius);
      (groups[((c.radius / u * 1e4).round(), name)] ??= []).add(c);
    }
    var turn = 0;
    for (final MapEntry(key: (_, name), value: same) in groups.entries) {
      final c = same.reduce(
        (a, b) => a.center.x + a.center.y >= b.center.x + b.center.y ? a : b,
      );
      final way = CadVec3(turn.isEven ? 1 : -1, 1).normalized();
      final center = at(c.center), r = c.radius * k;
      // Past the outline, unless that is a long way.
      final beside = way.x > 0
          ? size.maxX - c.center.x
          : c.center.x - size.minX;
      final out = math.min(beside, size.maxY - c.center.y) * k * math.sqrt2;
      final reach = out + 9 > r + 30 ? r + 9 : math.max(r, out) + 9;
      _dimension(
        CadDimensionKind.diameter,
        [center - way * r, center + way * r],
        scale,
        // A threaded hole goes by its thread, not by the drill.
        text: same.length == 1 ? name ?? '' : '${same.length}x ${name ?? '<>'}',
        textAt: center + way * reach,
      );
      turn++;
    }

    // Holes of another shape, by how far they reach.
    final seen = <CadVec3>[
      for (final e in drawn)
        if (e.props.layer == DrawingView.visibleLayer)
          ...switch (e) {
            CadLine() => [e.start, e.end],
            CadArc() => [
              for (final t in [e.startAngle, e.endAngle])
                e.center + CadVec3(math.cos(t), math.sin(t)) * e.radius,
            ],
            _ => const <CadVec3>[],
          },
    ];
    final near = 1e-4 * u;
    final cuts = [
      for (final b in openings(mesh, view.direction.frame))
        // Its lowest corner and its highest show, so nothing covers it.
        if ([b.minX, b.maxX].every(
              (x) => seen.any(
                (q) =>
                    (q.x - x).abs() < near &&
                    q.y > b.minY - near &&
                    q.y < b.maxY + near,
              ),
            ) ||
            [b.minY, b.maxY].every(
              (y) => seen.any(
                (q) =>
                    (q.y - y).abs() < near &&
                    q.x > b.minX - near &&
                    q.x < b.maxX + near,
              ),
            ))
          b,
    ];
    final alike = <(int, int), List<CadBounds>>{};
    for (final b in cuts) {
      (alike[((b.width / u * 1e4).round(), (b.height / u * 1e4).round())] ??=
              [])
          .add(b);
    }
    for (final same in alike.values) {
      final b = same.reduce(
        (a, b) => a.maxX + a.maxY >= b.maxX + b.maxY ? a : b,
      );
      final text = same.length == 1 ? '' : '${same.length}x <>';
      // Below and to the left, where text that has no room between the
      // arrows goes different ways.
      final corner = at(CadVec3(b.minX, b.minY));
      _dimension(
        CadDimensionKind.linear,
        [corner, at(CadVec3(b.maxX, b.minY)), corner - const CadVec3(0, 4)],
        scale,
        text: text,
      );
      _dimension(
        CadDimensionKind.linear,
        [corner, at(CadVec3(b.minX, b.maxY)), corner - const CadVec3(4, 0)],
        scale,
        text: text,
        upright: true,
      );
    }

    final columns = _chain(
      [
        for (final h in holes) h.center.x,
        for (final b in cuts) b.minX + b.width / 2,
      ],
      size.minX,
      size.maxX,
    );
    final rows = _chain(
      [
        for (final h in holes) h.center.y,
        for (final b in cuts) b.minY + b.height / 2,
      ],
      size.minY,
      size.maxY,
    );
    var above = false;
    for (final (a, b, text) in columns) {
      final middle = CadVec3(
        (at(CadVec3(a, 0)).x + at(CadVec3(b, 0)).x) / 2,
        y - 6,
      );
      final shift = text.isEmpty
          ? _aside((b - a) * k, (b - a) / u, above)
          : null;
      above = shift != null && shift > 0;
      _dimension(
        CadDimensionKind.linear,
        [
          at(CadVec3(a, size.minY)),
          at(CadVec3(b, size.minY)),
          CadVec3(x, y - 6),
        ],
        scale,
        text: text,
        textAt: shift == null ? null : middle + CadVec3(0, shift),
      );
    }
    above = false;
    for (final (a, b, text) in rows) {
      final middle = CadVec3(
        x - 5,
        (at(CadVec3(0, a)).y + at(CadVec3(0, b)).y) / 2,
      );
      final shift = text.isEmpty
          ? _aside((b - a) * k, (b - a) / u, above)
          : null;
      above = shift != null && shift > 0;
      _dimension(
        CadDimensionKind.linear,
        [
          at(CadVec3(size.minX, a)),
          at(CadVec3(size.minX, b)),
          CadVec3(x - 5, y),
        ],
        scale,
        text: text,
        upright: true,
        textAt: shift == null ? null : middle - CadVec3(shift, 0),
      );
    }
    // The depth is the same above and beside the front view.
    _overall(
      size,
      x,
      y,
      scale,
      columns.isEmpty ? 0 : 1,
      rows.isEmpty ? 0 : 1,
      across: view.direction != ViewDirection.top,
      up: view.direction != ViewDirection.right,
    );

    // Of the two arcs of a bend, the inside one.
    final inside = <int, CadArc>{};
    for (final a in drawn.whereType<CadArc>()) {
      if (a.props.layer != DrawingView.visibleLayer) continue;
      final outer = drawn.whereType<CadArc>().any(
        (b) =>
            b.radius < a.radius - 1e-6 * u &&
            (b.center - a.center).length < 1e-6 * u,
      );
      final paired = drawn.whereType<CadArc>().any(
        (b) =>
            b.radius > a.radius + 1e-6 * u &&
            (b.center - a.center).length < 1e-6 * u,
      );
      if (outer || !paired) continue;
      inside.putIfAbsent((a.radius / u * 1e4).round(), () => a);
    }
    for (final a in inside.values.take(3)) {
      final sweep = (a.endAngle - a.startAngle) % (2 * math.pi);
      final t = a.startAngle + sweep / 2;
      final way = CadVec3(math.cos(t), math.sin(t));
      final center = at(a.center);
      _dimension(
        CadDimensionKind.radius,
        [center, center + way * (a.radius * k)],
        scale,
        textAt: center - way * 8,
      );
    }
  }

  /// Where the text of a dimension in a row goes when [room] mm is too short
  /// for it and the arrows: this far to the side of its line. On the usual
  /// side, or on the other one when it would run into the one before, which
  /// is already on the [usual] side.
  static double? _aside(double room, double size, bool usual) {
    final wide = approximateTextWidth(_number(size)) * _text;
    if (room > wide + 6.5) return null;
    const off = _text * 0.75;
    return room > wide + 1 || !usual ? off : -off;
  }

  /// The gaps between [stops] on the way from [from] to [to], leaving out
  /// the last. Many equal ones in a row are one, such as `14x 58`.
  static List<(double, double, String)> _chain(
    List<double> stops,
    double from,
    double to,
  ) {
    final near = 1e-5 * (to - from);
    final all = [from];
    for (final s in [...stops]..sort()) {
      if (s - all.last > near && to - s > near) all.add(s);
    }
    final out = <(double, double, String)>[];
    for (var i = 1; i < all.length;) {
      final step = all[i] - all[i - 1];
      var j = i;
      while (j + 1 < all.length && (all[j + 1] - all[j] - step).abs() < near) {
        j++;
      }
      final n = j - i + 1;
      if (n > 2 && i > 1) {
        // One of them is measured, and stands for the rest.
        out.add((all[i - 1], all[i], '${n}x <>'));
      } else {
        for (var k = i; k <= j; k++) {
          out.add((all[k - 1], all[k], ''));
        }
      }
      i = j + 1;
    }
    return out;
  }

  /// The overall width below a view and its height to the left, [below] and
  /// [beside] rows of dimensions further out.
  void _overall(
    CadBounds size,
    double x,
    double y,
    double scale,
    int below,
    int beside, {
    bool across = true,
    bool up = true,
  }) {
    final k = scale / u;
    final a = CadVec3(x, y);
    if (across) {
      _dimension(CadDimensionKind.linear, [
        a,
        CadVec3(x + size.width * k, y),
        CadVec3(x, y - 6 - 8 * below),
      ], scale);
    }
    if (up) {
      _dimension(
        CadDimensionKind.linear,
        [a, CadVec3(x, y + size.height * k), CadVec3(x - 5 - 8 * beside, y)],
        scale,
        upright: true,
      );
    }
  }

  void _dimension(
    CadDimensionKind kind,
    List<CadVec3> points,
    double scale, {
    String text = '',
    CadVec3? textAt,
    bool upright = false,
  }) {
    final d = CadDimension(
      const CadEntityProps(layer: WorkshopSheet.dimensionLayer),
      kind: kind,
      points: [for (final q in points) q * p],
      angle: upright ? math.pi / 2 : 0,
      text: text,
      textPosition: textAt == null ? null : textAt * p,
      textMoved: textAt != null,
      style: style.withValues({CadDimVar.lengthFactor: u / scale / p}),
    ).redrawn();
    if (d != null) out.add(d);
  }

  /// Where section A-A goes through the front view, with arrows the way it
  /// is looked at.
  void _cuttingLine(CadBounds size, double x, double y, double scale) {
    final k = scale / u;
    final at = x + size.width * k / 2;
    // Below the dimensions.
    final low = y - (dimensions ? 17 : 4), high = y + size.height * k + 4;
    const props = CadEntityProps(layer: WorkshopSheet.textLayer);
    for (final (end, way) in [(low, -1.0), (high, 1.0)]) {
      out
        ..add(
          CadLine(
            props,
            start: CadVec3(at, end - way * 3),
            end: CadVec3(at, end + way * 3),
          ),
        )
        ..add(
          CadPolyline(
            props,
            vertices: [
              CadPolylineVertex(at, end + way * 3),
              CadPolylineVertex(at - 3, end + way * 3, startWidth: 1.6),
              CadPolylineVertex(at - 6, end + way * 3),
            ],
          ),
        );
      _write('A', at + 1.5, end + way * 3 - 1.5, height: _text);
    }
  }

  // --- the rest of the sheet ---

  /// Places what [drawFlatNote] makes of [data].
  void _note(String name, Map<String, Object?> data, double x, double y) =>
      notes.add(
        PlacedView(
          name,
          null,
          drawFlatNote(flat!, data),
          position: CadVec3(x, y) * p,
          scale: p,
          data: data,
        ),
      );

  void _frame(double scale) {
    const m = _margin, t = _margin + _titleHeight;
    final r = width - m;
    _line(m, m, r, m);
    _line(r, m, r, height - m);
    _line(r, height - m, m, height - m);
    _line(m, height - m, m, m);
    _line(m, t, r, t);

    // Three columns: what it is made of, what it is, and its numbers.
    final a = m + (r - m) * 0.34, b = r - 96;
    _line(a, m, a, t);
    _line(b, m, b, t);
    const half = _titleHeight / 2, third = _titleHeight / 3;
    for (final (i, (name, value)) in [
      (words.material, title.material),
      (
        words.thickness,
        thickness == null || flat != null ? '' : _number(thickness!),
      ),
      (words.finish, title.finish),
    ].indexed) {
      final y = t - (i + 1) * third;
      if (i > 0) _line(m, y + third, a, y + third);
      _field(name, value, m, y, a - m, third, 3);
      if (i == 1 && flat != null) {
        const data = {'show': 'thickness'};
        _note('Thickness', data, m + 3, y + (third - 3) / 2 - 1);
      }
    }
    _field(words.title, title.title, a, m + half, b - a, half, 5);
    _line(a, m + half, b, m + half);
    final c = a + (b - a) * 0.72;
    _field(words.number, title.number, a, m, c - a, half, 4);
    _line(c, m, c, m + half);
    _field(words.revision, title.revision, c, m, b - c, half, 4);
    final d = b + 48;
    _line(d, m, d, t);
    for (final (i, (name, value)) in [
      (words.drawnBy, title.drawnBy),
      (words.date, title.date),
    ].indexed) {
      _field(name, value, b, t - (i + 1) * half, d - b, half, 3);
      if (i > 0) _line(b, m + half, d, m + half);
    }
    _field(words.scale, scaleName(scale), d, m + half, r - d - 22, half, 3);
    _line(d, m + half, r, m + half);
    _field(words.sheet, '1 / 1', d, m, r - d, half, 3);
    _thirdAngle(r - 12, m + half * 1.5);
  }

  /// The sign for the third-angle arrangement: a cone from its small end,
  /// left of its side.
  void _thirdAngle(double x, double y) {
    const props = CadEntityProps(layer: WorkshopSheet.sheetLayer);
    for (final r in [1.5, 3.0]) {
      out.add(CadCircle(props, center: CadVec3(x - 4, y), radius: r));
    }
    out.add(
      CadPolyline(
        props,
        closed: true,
        vertices: [
          CadPolylineVertex(x + 1.5, y - 1.5),
          CadPolylineVertex(x + 8, y - 3),
          CadPolylineVertex(x + 8, y + 3),
          CadPolylineVertex(x + 1.5, y + 1.5),
        ],
      ),
    );
  }

  /// A cell of the title block with its name in small letters.
  void _field(
    String name,
    String value,
    double x,
    double y,
    double w,
    double h,
    double height,
  ) {
    _write(name, x + 1.2, y + h - 2.8, height: 1.6, fit: w - 2.4);
    if (value.isEmpty) return;
    _write(value, x + 3, y + (h - height) / 2 - 1, height: height, fit: w - 6);
  }

  void _line(double x0, double y0, double x1, double y1) =>
      out.add(_sheetLine(x0, y0, x1, y1));

  void _write(
    String text,
    double x,
    double y, {
    required double height,
    CadTextHAlign align = CadTextHAlign.left,
    double fit = double.infinity,
  }) => out.add(_sheetText(text, x, y, height: height, align: align, fit: fit));
}

CadLine _sheetLine(double x0, double y0, double x1, double y1) => CadLine(
  const CadEntityProps(layer: WorkshopSheet.sheetLayer),
  start: CadVec3(x0, y0),
  end: CadVec3(x1, y1),
);

/// Text no wider than [fit].
CadText _sheetText(
  String text,
  double x,
  double y, {
  required double height,
  CadTextHAlign align = CadTextHAlign.left,
  double fit = double.infinity,
}) {
  final wide = approximateTextWidth(text) * height;
  return CadText(
    const CadEntityProps(layer: WorkshopSheet.textLayer),
    text: text,
    position: CadVec3(x, y),
    alignPoint: align == CadTextHAlign.left ? null : CadVec3(x, y),
    height: height,
    widthFactor: wide > fit ? fit / wide : 1,
    hAlign: align,
  );
}

/// What the source of something made from the flat pattern says to show:
/// the pattern itself, its bend table (in millimetres on paper, from its top
/// left corner) or the thickness. Throws a [FormatException] for anything
/// else.
List<CadEntity> drawFlatNote(FlatPattern flat, Map<String, Object?> data) =>
    switch (data) {
      {'show': 'pattern', 'text': final num text} => drawFlatPattern(
        flat,
        text: text.toDouble(),
      ),
      {'show': 'table', 'words': final List<Object?> words}
          when words.length == 8 =>
        _bendTable(flat, [for (final w in words) '$w']),
      {'show': 'thickness'} => [
        _sheetText(_number(flat.thickness), 0, 0, height: 3),
      ],
      _ => throw const FormatException('Not a view this app knows'),
    };

/// [words] are those of [SheetWords.table].
List<CadEntity> _bendTable(FlatPattern flat, List<String> words) {
  if (flat.bends.isEmpty) return const [];
  const row = 5.0, widths = [13.0, 17.0, 22.0, 26.0, 18.0, 22.0];
  final [...names, up, down] = words;
  final rows = [
    names,
    for (final (i, b) in flat.bends.indexed)
      [
        'B${i + 1}',
        '${_number(b.angle * 180 / math.pi, 1)}°',
        b.down ? down : up,
        _number(b.radius),
        _number(b.length),
        _number(b.allowance, 3),
      ],
  ];
  final wide = widths.fold(0.0, (a, b) => a + b), low = -rows.length * row;
  final out = <CadEntity>[
    for (var i = 0; i <= rows.length; i++)
      _sheetLine(0, -i * row, wide, -i * row),
    _sheetLine(wide, 0, wide, low),
  ];
  var at = 0.0;
  for (final (c, w) in widths.indexed) {
    out.add(_sheetLine(at, 0, at, low));
    for (final (i, r) in rows.indexed) {
      out.add(
        _sheetText(
          r[c],
          at + w / 2,
          -(i + 1) * row + 1.5,
          height: i == 0 ? 1.8 : 2.2,
          align: CadTextHAlign.center,
          fit: w - 1.5,
        ),
      );
    }
    at += w;
  }
  return out;
}

/// [e], which was laid out in millimetres, in units of which [k] make one.
/// Dimensions are in those already.
CadEntity _scaled(CadEntity e, double k) {
  if (k == 1) return e;
  return switch (e) {
    CadLine() => CadLine(e.props, start: e.start * k, end: e.end * k),
    CadCircle() => CadCircle(
      e.props,
      center: e.center * k,
      radius: e.radius * k,
    ),
    CadPolyline() => CadPolyline(
      e.props,
      closed: e.closed,
      vertices: [
        for (final v in e.vertices)
          CadPolylineVertex(
            v.x * k,
            v.y * k,
            startWidth: v.startWidth * k,
            endWidth: v.endWidth * k,
          ),
      ],
    ),
    CadText() => CadText(
      e.props,
      text: e.text,
      position: e.position * k,
      alignPoint: e.alignPoint == null ? null : e.alignPoint! * k,
      height: e.height * k,
      widthFactor: e.widthFactor,
      hAlign: e.hAlign,
    ),
    _ => e,
  };
}
