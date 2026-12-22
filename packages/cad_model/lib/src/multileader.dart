import 'dart:math' as math;

import 'color.dart';
import 'entities.dart';
import 'geometry.dart';

/// The leader lines that meet at one side of a multileader's note.
class CadMultiLeaderBranch {
  const CadMultiLeaderBranch({
    required this.end,
    this.direction = const CadVec3(1, 0, 0),
    this.landing = 0,
    this.vertical = false,
    this.lines = const [],
  });

  /// WCS point where the lines meet.
  final CadVec3 end;

  /// WCS direction and length of the landing from [end] towards the note.
  final CadVec3 direction;
  final double landing;

  /// Attached above or below the note, where there is no landing.
  final bool vertical;

  /// WCS vertices of each line, arrowhead first and without [end], with
  /// the line's own colour if it has one.
  final List<(List<CadVec3>, CadColor?)> lines;
}

/// A multileader (AutoCAD MLEADER) as its parts. The model has no entity
/// for it: readers turn it into the leaders and the note it draws with
/// [toEntities].
class CadMultiLeader {
  const CadMultiLeader(
    this.props, {
    this.branches = const [],
    this.visibleLines = true,
    this.splined = false,
    this.landings = true,
    this.lineColor = CadColor.byBlock,
    this.linetype = CadLinetypeRef.byBlock,
    this.lineweight = CadLineweight.byBlock,
    this.arrowSize = CadLeader.defaultArrowSize,
    this.arrowBlock = '',
    this.content,
  });

  /// Properties of the whole; ByBlock parts take them on.
  final CadEntityProps props;
  final List<CadMultiLeaderBranch> branches;
  final bool visibleLines, splined;

  /// Draw the landings as lines of their own. Otherwise the leader lines
  /// run straight to where a landing would end.
  final bool landings;
  final CadColor lineColor;
  final CadLinetypeRef linetype;
  final int lineweight;
  final double arrowSize;
  final String arrowBlock;

  /// The note: a [CadMText] or a [CadInsert].
  final CadEntity? content;

  /// [props] in colour [c], where ByBlock means the multileader's own.
  static CadEntityProps colored(CadEntityProps props, CadColor c) =>
      c is CadByBlock ? props : props.copyWith(color: c);

  List<CadEntity> toEntities() {
    final line = props.copyWith(
      linetype: linetype.isByBlock ? null : linetype,
      lineweight: lineweight == CadLineweight.byBlock ? null : lineweight,
    );
    return [
      if (visibleLines)
        for (final b in branches)
          for (final (vertices, color) in b.lines)
            if (vertices.isNotEmpty)
              CadLeader(
                colored(
                  line,
                  color == null || color is CadByBlock ? lineColor : color,
                ),
                vertices: _path(b, vertices),
                splined: splined,
                arrowSize: arrowSize,
                arrowBlock: arrowBlock,
                note: content,
              ),
      ?content,
    ];
  }

  List<CadVec3> _path(CadMultiLeaderBranch b, List<CadVec3> vertices) {
    final tip = b.end + b.direction.normalized() * b.landing;
    final path = [
      ...vertices,
      if (b.vertical || (landings && !splined)) b.end,
      if (!b.vertical) tip,
    ];
    return [
      for (var i = 0; i < path.length; i++)
        if (i == 0 || path[i] != path[i - 1]) path[i],
    ];
  }
}

/// A multileader's block note: a reference to [block] at the WCS point
/// [position], with [values] for its attributes. [blockBase] is the base
/// point of the block's definition.
CadInsert multiLeaderBlock(
  CadEntityProps props, {
  required String block,
  required CadVec3 blockBase,
  required CadVec3 position,
  required CadVec3 scale,
  required double rotation,
  required CadVec3 normal,
  List<(CadAttribute, String)> values = const [],
}) {
  final at = wcsToOcs(normal, position);
  final c = math.cos(rotation), s = math.sin(rotation);
  CadVec3 place(CadVec3 p) {
    final q = p - blockBase;
    final x = q.x * scale.x, y = q.y * scale.y;
    return at + CadVec3(x * c - y * s, x * s + y * c, q.z * scale.z);
  }

  return CadInsert(
    props,
    block: block,
    position: at,
    scale: scale,
    rotation: rotation,
    normal: normal,
    attributes: [
      for (final (def, text) in values)
        CadAttribute(
          def.props.copyWith(
            color: def.props.color is CadByBlock ? props.color : null,
          ),
          tag: def.tag,
          hidden: def.hidden,
          text: text,
          position: place(def.position),
          alignPoint: def.alignPoint == null ? null : place(def.alignPoint!),
          height: def.height * scale.y.abs(),
          rotation: def.rotation + rotation,
          widthFactor: def.widthFactor,
          oblique: def.oblique,
          hAlign: def.hAlign,
          vAlign: def.vAlign,
          style: def.style,
          normal: normal,
        ),
    ],
  );
}
