part of 'agent_tools.dart';

List<double> _xyz(CadVec3 p) => [p.x, p.y, p.z];

/// Only the exact snapshot that issued an id can resolve it. In particular,
/// never index into the edges of a later build, even if the count matches.
class _Geometry {
  _Geometry(this.part, this.block, this.revision, this.object);
  final PlacedDesign part;
  final CadBlock block;
  final int revision, object;
  final _token = PartSource.newId();
  final items = <String, _Pick>{};
  late final solid = SolidModel.from(part.source);
  late final sheet = SheetMetalModel.from(part.source);

  bool current(CadViewController c) =>
      c.session.revision == revision &&
      identical(c.drawing.block(part.insert.block), block);

  void _add(
    int body,
    int index,
    String type,
    Map<String, Object?> data, {
    required MateAnchor? Function() anchor,
    SheetEdge? edge,
    int? step,
  }) {
    final id = '$object:$_token:${items.length}';
    items[id] = _Pick(
      body,
      index,
      type,
      {'id': id, 'type': type, 'body': body, ...data},
      edge,
      step,
      anchor,
    );
  }

  void build() {
    switch (part) {
      case PlacedSolids p:
        for (final (i, s) in p.shown.indexed) {
          if (s.isOut) continue;
          final shape = s.build();
          _faces(
            i,
            meshSolid(shape, tolerance: 0.02 * unitsPerMm(p.source.units)),
            shape: shape,
          );
          solid.selected = [i];
          for (final (j, e) in solid.edges.indexed) {
            _add(
              i,
              j,
              'edge',
              _edge(e, p.scale),
              anchor: () => switch (e.curve) {
                LineCurve() => _line(e.at(0), e.at(1)),
                EllipseCurve c when c.isCircle => MateAnchor.axis(
                  c.center,
                  c.x.cross(c.y),
                  radius: c.a,
                ),
                _ => null,
              },
            );
          }
        }
      case PlacedSheet():
        final (mesh, steps) = sheet.foldedFaces;
        _faces(0, mesh, steps: steps);
        for (final (i, e) in sheet.edges().indexed) {
          final a = part.toSpace(e.start), b = part.toSpace(e.end);
          _add(
            0,
            i,
            'edge',
            {
              'kind': 'line',
              'start': _xyz(a),
              'end': _xyz(b),
              'length': (b - a).length,
              'used': e.used,
              'step': '${sheet.stepAt(e.path).id}',
            },
            edge: e,
            anchor: () => _line(e.start, e.end),
          );
        }
    }
  }

  static MateAnchor _line(CadVec3 a, CadVec3 b) =>
      MateAnchor.axis((a + b) * 0.5, (b - a).normalized());

  Map<String, Object?> _edge(SolidEdge e, double scale) {
    final a = part.toSpace(e.at(0)), b = part.toSpace(e.at(1));
    final curve = e.curve;
    final common = {
      'start': _xyz(a),
      'end': _xyz(b),
      'middle': _xyz(part.toSpace(e.middle)),
    };
    if (curve is LineCurve) {
      return {...common, 'kind': 'line', 'length': (b - a).length};
    }
    if (curve is EllipseCurve && curve.isCircle) {
      return {
        ...common,
        'kind': 'arc',
        'center': _xyz(part.toSpace(curve.center)),
        'radius': curve.a * scale,
        'length': (e.to - e.from) * curve.a * scale,
      };
    }
    final points = solid.lineOf(e);
    var length = 0.0;
    for (var i = 1; i < points.length; i++) {
      length += (points[i] - points[i - 1]).length;
    }
    return {
      ...common,
      'kind': switch (curve) {
        EllipseCurve() => 'ellipse',
        HelixCurve() => 'helix',
        SplineCurve() => 'spline',
        _ => 'intersection',
      },
      'length': length * scale,
      'approximate': true,
    };
  }

  /// Sum triangles once, using the largest triangle for a representative
  /// point and outward normal. The centroid of a ring may lie in its hole.
  void _faces(int body, TriMesh mesh, {Solid? shape, List<int?>? steps}) {
    final points = mesh.points.map(part.toSpace).toList();
    final areas = List.filled(mesh.faceCount, 0.0);
    final largest = List.filled(mesh.faceCount, 0.0);
    final triangle = List.filled(mesh.faceCount, 0);
    final positions = List.filled(mesh.faceCount, CadVec3.zero);
    final normals = List.filled(mesh.faceCount, CadVec3.zero);
    for (final (i, f) in mesh.faces.indexed) {
      final j = i * 3;
      final a = points[mesh.triangles[j]],
          b = points[mesh.triangles[j + 1]],
          c = points[mesh.triangles[j + 2]];
      final n = (b - a).cross(c - a);
      final area = n.length / 2;
      areas[f] += area;
      if (area <= largest[f]) continue;
      largest[f] = area;
      triangle[f] = i;
      positions[f] = (a + b + c) * (1 / 3);
      normals[f] = n.normalized();
    }
    for (final (i, area) in areas.indexed) {
      if (area <= 0) continue;
      final face = shape?.faces[i];
      final step = steps?[i];
      final kind = switch (face?.surface) {
        PlaneSurface() => 'plane',
        CylinderSurface() => 'cylinder',
        ConeSurface() => 'cone',
        SphereSurface() => 'sphere',
        TorusSurface() => 'torus',
        LoftSurface() => 'loft',
        SplineSurface() => 'spline',
        ExtrudedSurface() => 'extrusion',
        TurnedSurface() => 'revolution',
        BendEndSurface() => 'bend_end',
        null => 'sheet',
      };
      _add(
        body,
        i,
        'face',
        {
          'kind': kind,
          'position': _xyz(positions[i]),
          'normal': _xyz(normals[i]),
          'area': area,
          if (kind != 'plane' ||
              face!.uses.any((u) => u.edge.curve is! LineCurve))
            'approximate': true,
          if (step != null) 'step': '$step',
        },
        step: step,
        anchor: () => PartFeatures.of(mesh).faceOf(triangle[i])?.anchor,
      );
    }
  }
}

class _Pick {
  const _Pick(
    this.body,
    this.index,
    this.type,
    this.data,
    this.edge,
    this.step,
    this.anchor,
  );
  final int body, index;
  final String type;
  final Map<String, Object?> data;
  final SheetEdge? edge;
  final int? step;
  final MateAnchor? Function() anchor;
}

const _stale = AgentRefusal(
  'Unknown or stale pick. Run list_geometry again for each insert.',
);

extension _PartGeometry on AgentTools {
  Future<AgentAnswer> _listGeometry(Map<String, dynamic> inputs) async {
    final c = _drawing, f = _Fields(inputs);
    final id = f.get<int>('object');
    if (id != null && id < 0) throw const AgentRefusal(AgentTools._readOnlyId);
    final insert = _objects.index(c.entities)[id];
    if (insert is! CadInsert) {
      throw const AgentRefusal('Give an insert object id from list_objects.');
    }
    final offset = f.get<int>('offset') ?? 0,
        limit = f.get<int>('limit') ?? 100;
    final type = f.get<String>('type');
    if (offset < 0 ||
        offset > 0x7fffffff ||
        limit < 1 ||
        limit > 500 ||
        !const {null, 'face', 'edge'}.contains(type)) {
      throw const AgentRefusal(
        'Choose face or edge, nonnegative offset and limit 1 to 500.',
      );
    }
    var g = _geometry[insert];
    if (g == null || !g.current(c)) {
      final part = PlacedDesign.of(c.drawing, insert);
      if (part == null) {
        throw const AgentRefusal(
          'Choose a DartCAD solid or sheet part without clipping, repetition, mirroring or uneven scale.',
        );
      }
      g = _Geometry(
        part,
        c.drawing.block(insert.block)!,
        c.session.revision,
        id!,
      )..build();
      _geometry[insert] = g;
    }
    final found = g.items.values.where((e) => type == null || e.type == type);
    final count = found.length;
    return AgentAnswer({
      'object': id,
      'part': g.part.source.id,
      'space': '${c.space}',
      'units': c.drawing.units.name,
      'valid_until': 'Edit or replacement of this insert or drawing. List again after editing.',
      'count': count,
      'items': [for (final p in found.skip(offset).take(limit)) p.data],
      if (offset + limit < count) 'next_offset': offset + limit,
      if (g.block.fromXref || !c.isSelectable(insert) || !c.editable)
        'read_only': true,
    });
  }

  Future<AgentAnswer> _useGeometry(
    String name,
    Map<String, dynamic> inputs,
  ) async {
    final c = _editable;
    final ids = inputs['geometry'], answers = inputs['inputs'] ?? const [];
    if (ids is! List ||
        ids.isEmpty ||
        ids.any((v) => v is! String) ||
        ids.toSet().length != ids.length ||
        answers is! List ||
        answers.any((v) => v is! String)) {
      throw const AgentRefusal(
        'Give distinct geometry ids from list_geometry and string inputs.',
      );
    }
    final was = _objects.index(c.entities);
    _Geometry snapshot(String key) {
      final insert = was[int.tryParse(key.split(':').first)];
      if (insert is! CadInsert) throw _stale;
      final g = _geometry[insert];
      if (g == null || !g.current(c) || !g.items.containsKey(key)) throw _stale;
      if (!keepsParts(c.drawing) ||
          g.block.fromXref ||
          !c.isSelectable(insert)) {
        throw const AgentRefusal(
          'Choose a visible, unlocked part in an editable drawing outside references.',
        );
      }
      return g;
    }

    final g = snapshot(ids.first as String);
    final id = g.object, insert = g.part.insert;
    if (name == 'ASSEMBLY') {
      final model = _window.shownTab?.assembly;
      if (model == null || ids.length != 2 || answers.isNotEmpty) {
        throw const AgentRefusal(
          'Open ASSEMBLY first, then pass two picks from different parts and no inputs.',
        );
      }
      final other = snapshot(ids.last as String);
      final a = model.partOf(insert), b = model.partOf(other.part.insert);
      if (a == null || b == null || identical(a, b)) {
        throw const AgentRefusal(
          'Choose two distinct unscaled parts in model space.',
        );
      }
      MateAnchor anchor(_Geometry owner, String key) =>
          owner.items[key]!.anchor()?.moved(owner.part.source.frame) ??
          (throw const AgentRefusal(
            'Pick a flat or cylindrical face, straight edge or circular edge.',
          ));
      final revision = c.session.revision;
      model.fitAnchors(
        a,
        anchor(g, ids.first as String),
        b,
        anchor(other, ids.last as String),
      );
      if (c.session.revision == revision) {
        throw const AgentRefusal(
          'These parts cannot fit there. Check their other constraints.',
        );
      }
      return AgentAnswer({
        'finished': true,
        ..._changes(c, was),
        ..._running(c),
      });
    }
    final picks = [for (final key in ids) g.items[key] ?? (throw _stale)];
    final first = picks.first;
    if (picks.any((p) => p.type != first.type || p.body != first.body)) {
      throw const AgentRefusal('Use only faces or only edges of one body.');
    }
    final rev = c.session.revision;
    final said = [...c.history];
    final args = answers.cast<String>();
    if (const {'3DCLIP', 'DVIEW', 'SECTIONPLANE'}.contains(name)) {
      final lens = c.lens;
      final offset = args.isEmpty ? 0.0 : double.tryParse(args.first);
      if (lens == null ||
          lens.modelBox == null ||
          picks.length != 1 ||
          first.type != 'face' ||
          args.length > 1 ||
          offset == null ||
          !offset.isFinite ||
          offset.abs() > 1e12) {
        throw const AgentRefusal(
          'Run SWISO first, then give one face and an optional cut offset.',
        );
      }
      CadVec3 vector(String key) {
        final p = first.data[key] as List<double>;
        return CadVec3(p[0], p[1], p[2]);
      }

      final command = CutViewCommand(c);
      if (g.part case final PlacedSolids p
          when first.data['kind'] == 'cylinder') {
        final frame = p.shown[first.body]
            .build()
            .faces[first.index]
            .surface
            .frame;
        final center = p.toSpace(frame.origin);
        command.alongFace(
          center,
          axis: (p.toSpace(frame.origin + frame.z) - center).normalized(),
        );
      } else {
        command.alongFace(vector('position'), normal: vector('normal'));
      }
      command.value(offset);
      return AgentAnswer({'finished': true, ..._running(c)});
    }
    switch (g.part) {
      case PlacedSolids p when first.type == 'face':
        final pull = name == 'PRESSPULL' || name == 'PULL';
        final shell = name == 'SHELL' || name == 'HOLLOW';
        final closed =
            shell && args.length == 2 && args.first.toUpperCase() == 'CLOSED';
        if (!pull && !shell ||
            pull && picks.length != 1 ||
            args.length != (closed ? 2 : 1)) {
          throw const AgentRefusal(
            'Use PRESSPULL with one flat face and a distance, or SHELL with openings and a wall thickness.',
          );
        }
        final distance = double.tryParse(args.last);
        if (distance == null ||
            !distance.isFinite ||
            distance.abs() < 1e-9 ||
            distance.abs() > 1e12) {
          throw const AgentRefusal(
            'Give one finite nonzero distance in drawing units.',
          );
        }
        final faces = [
          for (final pick in picks) PartFace(p, pick.body, pick.index),
        ];
        if (pull) {
          if (faces.first.normal == null) {
            throw const AgentRefusal('Pick a flat face for PRESSPULL.');
          }
          PressPullCommand(c, face: faces.first).value(distance);
        } else {
          final used = <int>{};
          for (final face in faces) {
            if (used.contains(face.face)) {
              throw const AgentRefusal(
                'Choose only one piece of each opening.',
              );
            }
            used.addAll(face.whole);
          }
          final command = ShellCommand(c, openings: faces);
          if (closed) command.keyword('C');
          command.value(distance);
        }
      case PlacedSolids():
        final kind = switch (name) {
          'FILLETEDGE' => SolidKind.fillet,
          'CHAMFEREDGE' => SolidKind.chamfer,
          'THREAD' => SolidKind.thread,
          _ => throw const AgentRefusal(
            'Choose FILLETEDGE, CHAMFEREDGE or THREAD for solid edges.',
          ),
        };
        if (args.isNotEmpty) {
          throw const AgentRefusal(
            'Omit inputs. Use change_part afterwards to adjust sizes.',
          );
        }
        final m = g.solid..selected = [first.body];
        // blend mutates the cached model, even if saving it later fails.
        _geometry[insert] = null;
        m.blend(kind, {for (final pick in picks) pick.index});
        if (m.error case final why?) throw AgentRefusal(why);
        putPart(c, m.source, label: tools[name]!.labelIn(_window.context));
      case PlacedSheet():
        if (picks.length != 1) {
          throw const AgentRefusal('Choose one sheet edge or face.');
        }
        final tool = SheetTool.values
            .where((t) => t.command == name)
            .firstOrNull;
        final m = SheetMetalModel.from(g.part.source);
        if (args.length != (tool == SheetTool.addEdge ? 1 : 0)) {
          throw const AgentRefusal(
            'Only SMADDEDGE takes an input here, the existing flange step from get_part.',
          );
        }
        if (first.edge case final edge?) {
          if (tool == null || !tool.onEdge) {
            throw const AgentRefusal(
              'Pick a sheet edge for SMFLANGE, SMADDEDGE, SMHEM, SMJOG or SMBEND.',
            );
          }
          if (tool == SheetTool.addEdge) {
            m.step =
                m.history.steps
                    .where((s) => '${s.id}' == args.single && m.contains(s))
                    .firstOrNull ??
                (throw const AgentRefusal('Give a flange step from get_part.'));
          }
          m.useOn(tool, edge);
        } else {
          final step = first.step;
          if (step == null) {
            throw const AgentRefusal('Choose a sheet face with a known step.');
          }
          m.step = m.history.step(step);
          if (name == 'THREAD' && m.canThread) {
            m.addThread();
          } else if (tool == null || !m.use(tool)) {
            throw const AgentRefusal(
              'Choose a sheet feature such as SMHOLE on a piece, or THREAD on a round hole.',
            );
          }
        }
        if (m.error case final why?) throw AgentRefusal(why);
        if (m.problems.isNotEmpty) {
          throw AgentRefusal(m.problems.values.join(', '));
        }
        putPart(c, m.source, label: tools[name]!.labelIn(_window.context));
    }
    if (rev == c.session.revision) {
      throw AgentRefusal(
        'No change. ${c.history.lastOrNull ?? "Check the geometry."}',
      );
    }
    _geometry[insert] = null;
    return AgentAnswer({
      'finished': true,
      'object': id,
      'said': AgentTools._newLines(said, c.history),
      ..._changes(c, was),
      ..._running(c),
      ..._besides,
    });
  }
}
