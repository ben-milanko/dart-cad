import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'block_mesh.dart';
import 'center_lines.dart';
import 'drawing_view.dart';
import 'frame.dart';
import 'part_edges.dart';
import 'part_source.dart';
import 'projection.dart';
import 'solid_outline.dart';
import 'view_break.dart';
import 'view_clip.dart';

/// The skins of the 3D parts among [entities], each where it is in the
/// drawing, those inside blocks too. [find] looks blocks up by name.
/// Everything that isn't a part is left out.
///
/// What is worked out about a block is kept with it, so asking again is quick.
List<ModelPiece> modelPieces(
  Iterable<CadEntity> entities,
  CadBlock? Function(String name) find,
) {
  final out = <ModelPiece>[];
  void add(CadInsert i, Frame3 to, int depth) {
    final block = find(i.block);
    // A block that holds itself would never end.
    if (block == null || depth > 20) return;
    final own = _ownPieces(block);
    final inner = block.entities.whereType<CadInsert>();
    if (own.isEmpty && inner.isEmpty) return;
    for (var row = 0; row < math.max(1, i.rows); row++) {
      for (var column = 0; column < math.max(1, i.columns); column++) {
        final at = to.moveFrame(
          _placeOf(
            i,
            block.basePoint,
            i.columnSpacing * column,
            i.rowSpacing * row,
          ),
        );
        out.addAll([for (final p in own) p.moved(at)]);
        for (final n in inner) {
          add(n, at, depth + 1);
        }
      }
    }
  }

  final faces = [...entities.whereType<CadFace>()];
  if (faces.isNotEmpty) out.addAll(_facePieces(faces));
  for (final i in entities.whereType<CadInsert>()) {
    add(i, Frame3.world, 0);
  }
  return out;
}

/// Where [i] takes the axes of its block, which it can stretch or mirror,
/// for the copy that is [column] and [row] along.
Frame3 _placeOf(CadInsert i, CadVec3 base, double column, double row) {
  final rigid = placeOfInsert(
    CadInsert(
      i.props,
      block: i.block,
      position: i.position,
      rotation: i.rotation,
      normal: i.normal,
    ),
    CadVec3.zero,
  )!;
  final s = i.scale;
  return Frame3(
    rigid.at(column - base.x * s.x, row - base.y * s.y, -base.z * s.z),
    rigid.x * s.x,
    rigid.y * s.y,
    rigid.z * s.z,
  );
}

final _kept = Expando<List<ModelPiece>>();

/// What [block] shows itself, without the blocks in it.
List<ModelPiece> _ownPieces(CadBlock block) {
  // Loose faces can be edited where they are, designs and solids can't.
  if (PartSource.decode(block.source) case final source?) {
    return _kept[block] ??=
        _designPieces(source) ?? _facePieces(block.entities);
  }
  return block.hasSurfaces
      ? _kept[block] ??= () {
          final mesh = meshOfBlock(block, (_) => null);
          return [
            ModelPiece(mesh, edges: partEdges(mesh, drawn: block.entities)),
          ];
        }()
      : _facePieces(block.entities);
}

List<ModelPiece>? _designPieces(PartSource source) {
  try {
    final mesh = source.mesh();
    if (mesh == null) return null;
    final f = source.frame, r = source.rounds;
    return [
      ModelPiece(
        mesh,
        threads: source.threads,
        rounds: r == null || identical(f, Frame3.world)
            ? r
            : RoundSides([
                for (final s in r.solids) s.moved(f),
              ], tolerance: r.tolerance),
      ),
    ];
  } on Exception {
    // Its picture will have to do.
    return null;
  }
}

List<ModelPiece> _facePieces(List<CadEntity> entities) {
  final faces = [...entities.whereType<CadFace>()];
  if (faces.isEmpty) return const [];
  final mesh = meshOfBlock(CadBlock('', entities: faces), (_) => null);
  return mesh.triangleCount == 0 ? const [] : [ModelPiece(mesh)];
}

/// The layers of [d] that don't show, in upper case.
Set<String> hiddenLayers(CadDrawing d) => {
  for (final l in d.layers.values)
    if (!l.visible || l.frozen) l.name.toUpperCase(),
};

/// What a view of all of [d] shows: what is in its model space, less what is
/// hidden or on layers that are; [layers] says which in place of the drawing.
List<CadEntity> shownModel(CadDrawing d, {Set<String>? layers}) {
  layers ??= hiddenLayers(d);
  return [
    for (final e in d.modelSpace)
      if (e.props.visible && !layers.contains(e.props.layer.toUpperCase())) e,
  ];
}

/// How far [pieces] reach in the coordinates of [view].
(CadVec3, CadVec3) piecesBox(Iterable<ModelPiece> pieces, Frame3 view) {
  var lo = const CadVec3(1, 1, 1) * double.infinity;
  var hi = lo * -1;
  for (final piece in pieces) {
    for (final p in piece.mesh.points) {
      final q = view.local(p);
      lo = CadVec3(
        math.min(lo.x, q.x),
        math.min(lo.y, q.y),
        math.min(lo.z, q.z),
      );
      hi = CadVec3(
        math.max(hi.x, q.x),
        math.max(hi.y, q.y),
        math.max(hi.z, q.z),
      );
    }
  }
  return lo.x > hi.x ? (CadVec3.zero, CadVec3.zero) : (lo, hi);
}

/// A 2D view of 3D parts in the model space of a drawing: of some of them, or
/// of all there are. Its block is made from this and them, again when they
/// change.
///
/// Views that look at the same [center] are in line when their blocks are.
class ModelView {
  const ModelView({
    required this.look,
    this.shows = const [],
    this.hidden = true,
    this.tangent = true,
    this.centers = false,
    this.hatch = 3,
    this.dashes = 1,
    this.cut = const [],
    this.half = false,
    this.label = '',
    this.detail,
    this.scaleNote = '',
    this.breaks = const [],
    this.textHeight = 3.5,
    this.plain = false,
  });

  /// The [PartSource.kind] of its block.
  static const kind = 'modelView';

  /// X right, Y up and Z towards the viewer. Its origin, a point of the
  /// model, is at that of the block.
  final Frame3 look;

  /// The parts it is of. None for all of the model.
  final List<ViewedPart> shows;

  /// Whether lines behind something show, and those where a bend starts.
  final bool hidden, tangent;

  /// Whether round holes and sides have centre lines.
  final bool centers;

  /// Distance between the lines that hatch a section: 3 mm on paper, which
  /// the size of centre lines goes by too.
  final double hatch;

  /// How many times longer the dashes of hidden lines are than those of the
  /// linetype.
  final double dashes;

  /// The corners of the line it is cut along, points of the model; see
  /// [SectionPath.through]. None for a view that isn't a section.
  final List<CadVec3> cut;

  /// Whether the cut ends at the last of [cut].
  final bool half;

  /// The letter of a section, A for the view with A-A below it, or of a
  /// detail.
  final String label;

  /// The radius of the circle a detail shows, round the middle of the view.
  /// Null for a view that isn't one.
  final double? detail;

  /// The scale as it is below a detail, such as 2:1.
  final String scaleNote;

  /// What is left out of the middle of it.
  final List<ViewBreak> breaks;

  /// Where things are in it when there are [breaks]: 3 mm apart on paper.
  BrokenView get broken => BrokenView(breaks, hatch);

  /// Of what is below it.
  final double textHeight;

  /// Whether its lines look as its block does wherever that is, as those of a
  /// view another program drew do, in place of being on layers for each kind.
  /// Hidden lines still have dashes.
  final bool plain;

  /// The layer of the lines that show where a section is cut, and of its name.
  static const cutLayer = 'SECTION';

  ModelView copyWith({
    Frame3? look,
    List<ViewedPart>? shows,
    bool? hidden,
    bool? tangent,
    bool? centers,
    double? hatch,
    double? dashes,
    double? textHeight,
    String? scaleNote,
    List<ViewBreak>? breaks,
  }) => ModelView(
    look: look ?? this.look,
    shows: shows ?? this.shows,
    hidden: hidden ?? this.hidden,
    tangent: tangent ?? this.tangent,
    centers: centers ?? this.centers,
    hatch: hatch ?? this.hatch,
    dashes: dashes ?? this.dashes,
    cut: cut,
    half: half,
    label: label,
    detail: detail,
    scaleNote: scaleNote ?? this.scaleNote,
    breaks: breaks ?? this.breaks,
    textHeight: textHeight ?? this.textHeight,
    plain: plain,
  );

  /// The one [text], the source of a block, holds, or null.
  static ModelView? decode(String? text) {
    final s = PartSource.decode(text);
    if (s == null || s.kind != kind) return null;
    try {
      return ModelView.fromJson(s.data);
    } on FormatException {
      return null;
    }
  }

  /// Those of [model] that it is of, null when it was of some and they are
  /// all gone. A part that has moved is the nearest of its block left.
  List<CadEntity>? of(List<CadEntity> model) {
    if (shows.isEmpty) return model;
    final free = [...model.whereType<CadInsert>()];
    final found = <CadEntity>[];
    final moved = <ViewedPart>[];
    for (final p in shows) {
      final i = free.indexWhere(p.isAt);
      i < 0 ? moved.add(p) : found.add(free.removeAt(i));
    }
    for (final p in moved) {
      final alike = [
        for (final e in free)
          if (p.isOf(e)) e,
      ];
      if (alike.isEmpty) continue;
      double far(CadInsert e) => (e.position - p.position).length;
      final near = alike.reduce((a, b) => far(b) < far(a) ? b : a);
      free.remove(near);
      found.add(near);
    }
    return found.isEmpty ? null : found;
  }

  /// Draws [pieces] this way, at their own size.
  List<CadEntity> draw(Iterable<ModelPiece> pieces) {
    if (detail case final r? when cut.isEmpty) {
      // What is beside the circle takes time and shows nowhere.
      pieces = [
        for (final p in pieces)
          if (piecesBox([p], look) case (final lo, final hi)
              when lo.x <= r && lo.y <= r && hi.x >= -r && hi.y >= -r)
            p,
      ];
    }
    final seen = projectPieces(
      pieces,
      look,
      path: cut.length < 2
          ? null
          : SectionPath.through(cut, look.z, half: half),
    );
    var lines = [
      ...drawnView(
        seen,
        hidden: hidden,
        tangent: tangent,
        hatch: hatch,
        dashes: dashes,
        plain: plain,
      ),
      if (centers)
        ...centerLines(
          pieces,
          look,
          seen,
          hidden: hidden,
          mm: hatch / 3,
          dashes: dashes,
        ),
    ];
    final r = detail;
    var (lo, hi) = r == null
        ? piecesBox(pieces, look)
        : (CadVec3(-r, -r), CadVec3(r, r));
    if (breaks.isNotEmpty) {
      final parts = broken;
      lines = parts.draw(
        lines,
        lo,
        hi,
        props: const CadEntityProps(layer: DrawingView.tangentLayer),
        over: hatch,
      );
      (lo, hi) = (parts.place(lo), parts.place(hi));
    }
    if (label.isEmpty) return lines;
    final at = CadVec3((lo.x + hi.x) / 2, lo.y - 2 * textHeight);
    const thin = CadEntityProps(layer: cutLayer);
    return [
      if (r == null)
        ...lines
      else ...[
        ...ClipArea.circle(CadVec3.zero, r).clip(lines),
        CadCircle(thin, center: CadVec3.zero, radius: r),
      ],
      CadText(
        thin,
        text: r == null ? '$label-$label' : '$label ($scaleNote)',
        position: at,
        alignPoint: at,
        height: textHeight,
        hAlign: CadTextHAlign.center,
        vAlign: CadTextVAlign.top,
      ),
    ];
  }

  /// What shows on the view [on] where this one is, in that view's
  /// coordinates: the line a section is cut along, with arrows the way it
  /// looks and its letter at both ends, or the circle of a detail and its
  /// letter.
  List<CadEntity> mark(ModelView on) {
    const thin = CadEntityProps(layer: cutLayer);
    final h = textHeight;
    CadVec3 flat(CadVec3 p) {
      final q = on.look.local(p);
      return on.broken.place(CadVec3(q.x, q.y));
    }

    if (detail case final r?) {
      final middle = flat(look.origin);
      final at = middle + CadVec3(1, 1).normalized() * (r + h);
      return [
        CadCircle(thin, center: middle, radius: r),
        CadText(
          thin,
          text: label,
          position: at,
          alignPoint: at,
          height: h,
          hAlign: CadTextHAlign.center,
          vAlign: CadTextVAlign.middle,
        ),
      ];
    }
    final points = [for (final p in cut) flat(p)];
    final into = CadVec3(
      -look.z.dot(on.look.x),
      -look.z.dot(on.look.y),
    ).normalized();
    return [
      CadPolyline(
        thin.copyWith(
          linetype: const CadLinetypeRef.named('CENTER'),
          linetypeScale: dashes,
        ),
        vertices: [for (final p in points) CadPolylineVertex(p.x, p.y)],
      ),
      for (final (end, next) in [
        (points.first, points[1]),
        (points.last, points[points.length - 2]),
      ])
        ...() {
          final out = (end - next).normalized();
          final tip = end + into * (2.5 * h);
          final text = end + out * (1.2 * h) + into * (1.2 * h);
          return [
            CadPolyline(
              thin,
              vertices: [
                CadPolylineVertex(end.x, end.y),
                CadPolylineVertex(
                  end.x + into.x * 1.3 * h,
                  end.y + into.y * 1.3 * h,
                  startWidth: 0.6 * h,
                ),
                CadPolylineVertex(tip.x, tip.y),
              ],
            ),
            CadText(
              thin,
              text: label,
              position: text,
              alignPoint: text,
              height: h,
              hAlign: CadTextHAlign.center,
              vAlign: CadTextVAlign.middle,
            ),
          ];
        }(),
    ];
  }

  /// The layer of what sections add to those of any view.
  static const cutLayers = [CadLayer(cutLayer, lineweight: 25)];

  /// The layer centre lines add.
  static const centerLayers = [CadLayer(centerLayer, lineweight: 18)];

  /// The linetype of cutting lines and centre lines.
  static CadLinetype chain([double unitsPerMm = 1]) => CadLinetype(
    'CENTER',
    description: '____ _ ____ _',
    pattern: [
      for (final v in const [8.0, -1.5, 1.5, -1.5]) v * unitsPerMm,
    ],
  );

  /// The source of its block, to be made again when one of the designs [uses]
  /// changes.
  PartSource source(CadUnits units, {List<String> uses = const []}) =>
      PartSource(
        id: PartSource.newId(),
        kind: kind,
        units: units,
        uses: uses,
        data: toJson(),
      );

  Map<String, Object?> toJson() => {
    'look': [
      for (final v in [look.origin, look.x, look.y]) ...[v.x, v.y, v.z],
    ],
    if (shows.isNotEmpty) 'shows': [for (final p in shows) p.toJson()],
    'hidden': hidden,
    'tangent': tangent,
    if (centers) 'centers': true,
    'hatch': hatch,
    'dashes': dashes,
    if (cut.isNotEmpty) ...{
      'cut': [
        for (final p in cut) [p.x, p.y, p.z],
      ],
      'half': half,
    },
    if (detail != null) ...{'detail': detail, 'scale': scaleNote},
    if (breaks.isNotEmpty) 'breaks': [for (final b in breaks) b.toJson()],
    if (label.isNotEmpty) ...{'label': label, 'text': textHeight},
    if (plain) 'plain': true,
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory ModelView.fromJson(Object? json) {
    if (json
        case {
          'look': final List<Object?> look,
          'hidden': final bool hidden,
          'tangent': final bool tangent,
          'hatch': final num hatch,
          'dashes': final num dashes,
        }
        when look.length == 9 &&
            look.every((v) => v is num) &&
            hatch > 0 &&
            dashes > 0) {
      final shows = json['shows'] ?? const <Object?>[];
      final cut = json['cut'] ?? const <Object?>[];
      final text = json['text'] ?? 3.5;
      final detail = json['detail'];
      final breaks = json['breaks'] ?? const <Object?>[];
      CadVec3 at(int i) => _vector(look.sublist(i, i + 3));
      if (shows is List<Object?> &&
          breaks is List<Object?> &&
          cut is List<Object?> &&
          cut.length != 1 &&
          cut.every(
            (p) => p is List && p.length == 3 && p.every((v) => v is num),
          ) &&
          (detail == null || detail is num && detail > 0) &&
          text is num &&
          text > 0) {
        return ModelView(
          look: Frame3(at(0), at(3), at(6), at(3).cross(at(6))),
          shows: [for (final p in shows) ViewedPart.fromJson(p)],
          hidden: hidden,
          tangent: tangent,
          centers: json['centers'] == true,
          hatch: hatch.toDouble(),
          dashes: dashes.toDouble(),
          cut: [for (final p in cut) _vector(p! as List<Object?>)],
          half: json['half'] == true,
          label: '${json['label'] ?? ''}',
          detail: (detail as num?)?.toDouble(),
          scaleNote: '${json['scale'] ?? ''}',
          breaks: [for (final b in breaks) ViewBreak.fromJson(b)],
          textHeight: text.toDouble(),
          plain: json['plain'] == true,
        );
      }
    }
    throw const FormatException('Not a view this app knows');
  }
}

CadVec3 _vector(List<Object?> v) => CadVec3(
  (v[0] as num).toDouble(),
  (v[1] as num).toDouble(),
  (v[2] as num).toDouble(),
);

/// A part a [ModelView] is of: which block, and where, as inserts have no
/// name that lasts.
class ViewedPart {
  const ViewedPart(this.block, this.position, this.rotation, this.normal);

  ViewedPart.of(CadInsert i) : this(i.block, i.position, i.rotation, i.normal);

  final String block;
  final CadVec3 position, normal;
  final double rotation;

  bool isOf(CadInsert i) => i.block.toUpperCase() == block.toUpperCase();

  bool isAt(CadInsert i) =>
      isOf(i) &&
      (i.position - position).length <= 1e-6 * (1 + position.length) &&
      (i.normal - normal).length < 1e-6 &&
      math.cos(i.rotation - rotation) > 1 - 1e-12;

  Map<String, Object?> toJson() => {
    'block': block,
    'at': [
      for (final v in [position, normal]) ...[v.x, v.y, v.z],
      rotation,
    ],
  };

  factory ViewedPart.fromJson(Object? json) {
    if (json case {'block': final String block, 'at': final List<Object?> at}
        when at.length == 7 && at.every((v) => v is num)) {
      return ViewedPart(
        block,
        _vector(at.sublist(0, 3)),
        (at[6]! as num).toDouble(),
        _vector(at.sublist(3, 6)),
      );
    }
    throw const FormatException('Not a part this app knows');
  }
}

/// The ids of the designs that [entities] show, those inside blocks too.
Set<String> designsIn(
  Iterable<CadEntity> entities,
  CadBlock? Function(String name) find,
) {
  final out = <String>{};
  final seen = <CadBlock>{};
  void add(Iterable<CadEntity> es) {
    for (final i in es.whereType<CadInsert>()) {
      final block = find(i.block);
      if (block == null || !seen.add(block)) continue;
      final s = PartSource.decode(block.source);
      if (s != null && s.kind != ModelView.kind) out.add(s.id);
      add(block.entities);
    }
  }

  add(entities);
  return out;
}

/// Builders for `changePart` that draw each [ModelView] in [d] again.
Map<String, PartBuilder> modelViewBuilders(CadDrawing d) => {
  ModelView.kind: (old, source, sourceOf, blockOf) {
    final view = ModelView.decode(old.source);
    final shown = view?.of(shownModel(d));
    if (view == null || shown == null) return null;
    return PartRebuild(
      CadBlock(
        old.name,
        basePoint: old.basePoint,
        entities: view.draw(
          modelPieces(shown, (name) {
            final now = d.block(name);
            final id = PartSource.decode(now?.source)?.id;
            return id == null ? now : blockOf(id) ?? now;
          }),
        ),
        source: old.source,
      ),
    );
  },
};
