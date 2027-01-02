import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'acis.dart';
import 'bit_reader.dart';
import 'dwg_file.dart';
import 'entity_decoder.dart';
import 'header_vars.dart';
import 'leaders.dart';
import 'multilines.dart';
import 'objects.dart';
import 'part_record.dart';
import 'proxy_graphics.dart';
import 'solid_history.dart';
import 'r2004.dart';
import 'r2007.dart';

/// Thrown for files this reader cannot open at all.
class DwgUnsupportedException implements Exception {
  DwgUnsupportedException(this.message);
  final String message;
  @override
  String toString() => 'DwgUnsupportedException: $message';
}

/// Reads a DWG file into a [CadDrawing].
///
/// Lenient: an object that fails to decode is skipped and reported in
/// [CadDrawing.diagnostics]. Throws [DwgUnsupportedException] only when the
/// container itself can't be read.
CadDrawing readDwg(Uint8List bytes) {
  if (bytes.length < 0x80) {
    throw DwgUnsupportedException('file too short to be a DWG');
  }
  final tag = String.fromCharCodes(bytes.sublist(0, 6));
  final version = DwgVersion.fromTag(tag);
  if (version == null) {
    throw DwgUnsupportedException('unsupported or pre-R13 DWG version $tag');
  }
  final DwgFile file;
  try {
    file = openDwgContainer(bytes, version);
  } on DwgFormatException catch (e) {
    throw DwgUnsupportedException('cannot read $version container: $e');
  } on RangeError catch (e) {
    // Offsets from a corrupt header that point outside the file.
    throw DwgUnsupportedException('cannot read $version container: $e');
  }
  return DwgDrawingBuilder(file).build();
}

/// Dispatches to the container reader for [version].
DwgFile openDwgContainer(Uint8List bytes, DwgVersion version) {
  if (!version.isR2004Plus) return readR15Container(bytes, version);
  if (version == DwgVersion.r2007) return readR2007Container(bytes, version);
  return readR2004Container(bytes, version);
}

class _BlockInfo {
  _BlockInfo(this.handle, this.name);
  final int handle;
  final String name;
  CadVec3 base = CadVec3.zero;
  bool isXref = false;
  bool isOverlay = false;
  String xrefPath = '';
  String? source;
  List<int> owned = const [];
}

/// Builds a [CadDrawing] from an opened [DwgFile].
class DwgDrawingBuilder {
  DwgDrawingBuilder(this.file) : reader = DwgObjectReader(file);

  final DwgFile file;
  final DwgObjectReader reader;
  final _diag = <CadDiagnostic>[];
  final _omitted = <String, int>{};
  final _simplified = <String, int>{};
  final _partRecords = <int>{};

  void omit(String name) => _omitted[name] = (_omitted[name] ?? 0) + 1;
  void simplify(String name) =>
      _simplified[name] = (_simplified[name] ?? 0) + 1;

  final _skipped = <String, int>{};
  final _failed = <String, int>{};
  final _firstError = <String, String>{};

  final layerNames = <int, String>{};
  final ltypeNames = <int, String>{};
  final styleNames = <int, String>{};
  final _blocks = <int, _BlockInfo>{};
  final _usedBlockNames = <String>{};
  final _anonCounter = <String, int>{};

  /// Blocks made of the pictures stored with objects, by name.
  final _pictures = <String, (List<CadEntity>, Uint8List?)>{};

  /// What solids with a history hold, by the name of their block.
  final _designs = <String, Uint8List>{};

  /// The views of solids, by the name of the block.
  final _views = <String, SolidViewPlace>{};

  static List<CadFeature> Function() _historyOf(
    Uint8List solid,
    SolidSteps steps,
  ) =>
      () => readSolidHistory(solid, steps);

  static CadSolidView? Function() _viewOf(
    SolidViewPlace view,
    SolidIds solids,
  ) =>
      () => view.of(solids);

  // Apart, to hold on to nothing but the picture.
  static List<CadSurface> Function() _surfacesOf(Uint8List picture) =>
      () => readProxySurfaces(picture);
  final _pictured = <String, int>{};
  final _outlined = <String, int>{};

  /// The shapes of the solids, surfaces and regions, by handle.
  late final Map<int, Uint8List> solids = () {
    var out = const <int, Uint8List>{};
    _guard('solid data', () {
      if (file.readSolidStore?.call() case final s?) out = readSolidStore(s);
    });
    return out;
  }();
  final _pictureStyles = <String, CadTextStyle>{};

  /// Keeps what the picture of an object of type [typeName] draws as a
  /// block, and returns its name.
  String addPicture(
    String typeName,
    List<CadEntity> entities,
    Uint8List bytes, {
    Uint8List? design,
    SolidViewPlace? view,
  }) {
    _pictured[typeName] = (_pictured[typeName] ?? 0) + 1;
    final name = _addBlock(entities, hasProxySurfaces(bytes) ? bytes : null);
    if (design != null) _designs[name] = design;
    if (view != null) _views[name] = view;
    return name;
  }

  /// Like [addPicture], for the edges of a solid or region.
  String addEdges(String typeName, List<CadEntity> entities) {
    _outlined[typeName] = (_outlined[typeName] ?? 0) + 1;
    return _addBlock(entities, null);
  }

  String _addBlock(List<CadEntity> entities, Uint8List? surfaces) {
    final name = _uniqueName('*U');
    _usedBlockNames.add(name);
    _pictures[name] = (entities, surfaces);
    return name;
  }

  /// [prefix] with the next number that no block has.
  String _uniqueName(String prefix) {
    var n = _anonCounter[prefix] ?? 1;
    while (_usedBlockNames.contains('$prefix$n'.toUpperCase())) {
      n++;
    }
    _anonCounter[prefix] = n + 1;
    return '$prefix$n';
  }

  /// A text style with these font files, made when the drawing has none.
  String styleForFont(String font, String bigFont) {
    if (font.isEmpty) return 'Standard';
    final key = '$font|$bigFont'.toLowerCase();
    return (_pictureStyles[key] ??=
            _styles.values
                .where(
                  (s) =>
                      s.font.toLowerCase() == font.toLowerCase() &&
                      s.bigFont.toLowerCase() == bigFont.toLowerCase(),
                )
                .firstOrNull ??
            () {
              var name = font;
              for (var n = 2; _styles.containsKey(name); n++) {
                name = '$font $n';
              }
              return _styles[name] = CadTextStyle(
                name,
                font: font,
                bigFont: bigFont,
              );
            }())
        .name;
  }

  late final Map<String, CadTextStyle> _styles;

  CadDrawing build() {
    for (final w in file.warnings) {
      _diag.add(CadDiagnostic(CadDiagnosticLevel.warning, w));
    }
    final codePage = file.codepageName;
    if (!file.version.isR2007Plus &&
        codePage != null &&
        CadCodePage.named(codePage) == null) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'code page $codePage is not supported; text outside ASCII is '
          'decoded as Windows-1252',
        ),
      );
    }
    final byType = <int, List<int>>{};
    // Handles in file order with their types (peeked once).
    final order = <int>[];
    final orderTypes = <int>[];
    for (final handle in file.objectMap.keys) {
      final type = reader.peekType(handle);
      if (type == null) {
        omit('OBJECT');
        continue;
      }
      // Ordinary controls and dictionaries are structural. Count unknown
      // objects by instance, never by the mere presence of a class.
      if (!reader.isEntityType(type) &&
          (reader.canonicalType(type) >= 500 ||
              DwgType.fixedName(reader.canonicalType(type)) == null &&
                  type < 500 ||
              const {0x3d, 0x3f, 0x48, 0x51, 0x1f3}.contains(type))) {
        omit(reader.typeName(type));
      }
      (byType[type] ??= []).add(handle);
      order.add(handle);
      orderTypes.add(type);
    }

    if (reader.badChecksums != 0) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'objects with a bad checksum: ${reader.badChecksums}',
        ),
      );
    }
    final vars = _readHeader();
    final drawing = CadDrawing(
      format: CadFormat.dwg,
      version: file.version.tag,
      units: _unitsOf(vars.insUnits ?? 0),
      linetypeScale: vars.ltScale,
      codePage: CadCodePage.named(file.codepageName ?? ''),
    );
    _styles = drawing.textStyles;

    for (final h in byType[DwgType.layer] ?? const <int>[]) {
      _guard('LAYER', () => _readLayer(h, drawing), h);
    }
    for (final h in byType[DwgType.ltype] ?? const <int>[]) {
      _guard('LTYPE', () => _readLtype(h, drawing));
    }
    for (final h in byType[DwgType.style] ?? const <int>[]) {
      _guard('STYLE', () => _readStyle(h, drawing));
    }
    for (final MapEntry(key: layer, value: h) in _layerDicts.entries) {
      _guard('XRECORD', () => _readLayerLooks(layer, h), h);
    }
    for (final h in byType[DwgType.blockHeader] ?? const <int>[]) {
      _guard('BLOCK_HEADER', () => _readBlockHeader(h), h);
    }

    for (final h in byType[DwgType.vport] ?? const <int>[]) {
      _guard('VPORT', () => _readModelView(h, drawing), h);
    }

    for (final h in byType[DwgType.ltypeControl] ?? const <int>[]) {
      _guard('LTYPE_CONTROL', () => _readLtypeOrder(h));
    }
    Iterable<int> ofClass(int type) => [
      for (final c in file.classes.keys)
        if (reader.canonicalType(c) == type) ...?byType[c],
    ];
    for (final h in ofClass(DwgType.wipeoutVariables)) {
      _guard('WIPEOUTVARIABLES', () {
        wipeoutFrames = open(h)!.$1.data.readBS() != 0;
      }, h);
    }
    final drawOrder = <int, Map<int, int>>{};
    for (final h in ofClass(DwgType.sortEnts)) {
      _guard('SORTENTSTABLE', () {
        final read = readDrawOrder(open(h)!.$1, (e) {
          final type = reader.peekType(e);
          return type != null && reader.isEntityType(type);
        });
        if (read != null) drawOrder[read.$1] = read.$2;
      }, h);
    }

    // Keep unused styles as well. A later edit can still select one.
    for (final h in byType[DwgType.dimStyle] ?? const <int>[]) {
      dimStyle(h);
    }
    for (final h in byType[DwgType.xrecord] ?? const <int>[]) {
      if (!_partRecords.contains(h)) omit('XRECORD');
    }
    final decoder = DwgEntityDecoder(this);
    final records = <int, DwgEntityRecord>{};
    for (var i = 0; i < order.length; i++) {
      final handle = order[i], type = orderTypes[i];
      if (!reader.isEntityType(type)) continue;
      final name = reader.typeName(type);
      // _guard inlined: a closure per entity costs more than the decode
      // of a simple one.
      try {
        final rec = decoder.decode(handle);
        if (rec != null) {
          records[handle] = rec;
        } else {
          _skipped[name] = (_skipped[name] ?? 0) + 1;
        }
      } on DwgFormatException catch (e) {
        _fail(name, '${e.message}${_at(handle)}');
      } on RangeError catch (e) {
        _fail(name, '$e${_at(handle)}');
      }
    }

    // Group entities by the block that owns them, children under parents.
    int? modelHandle, paperHandle;
    for (final b in _blocks.values) {
      final upper = b.name.toUpperCase();
      if (upper == '*MODEL_SPACE') modelHandle = b.handle;
      if (upper == '*PAPER_SPACE') paperHandle = b.handle;
    }
    final contents = <int, List<DwgEntityRecord>>{};
    for (final rec in records.values) {
      final owner = switch (rec.header.entmode) {
        2 => modelHandle,
        1 => paperHandle,
        _ => rec.header.owner,
      };
      if (owner == null ||
          !records.containsKey(owner) && !_blocks.containsKey(owner)) {
        omit(rec.typeName);
        continue;
      }
      final parent = records[owner];
      if (parent != null) {
        parent.children.add(rec);
      } else {
        (contents[owner] ??= []).add(rec);
      }
    }

    // What each dimension is attached to, by handle.
    final attached = <int, List<int>>{};
    for (final h in ofClass(DwgType.dimAssoc)) {
      _guard('DIMASSOC', () {
        // The ODA spec leaves this object out. After the common handles
        // come that of the dimension and those of the objects it follows.
        final o = open(h)!.$1;
        int? dimension;
        while (o.handles.bitsRemaining >= 8) {
          final ref = o.readHandle();
          if (dimension != null) {
            attached[dimension]!.add(ref);
          } else if (records[ref] case final r?
              when DwgType.isDimension(r.type)) {
            attached[dimension = ref] = [];
          }
        }
      }, h);
    }

    final linking =
        decoder.hatchSources.isNotEmpty ||
        decoder.viewportShapes.isNotEmpty ||
        attached.isNotEmpty ||
        leaderNotes.isNotEmpty;
    for (final b in _blocks.values) {
      var recs = contents[b.handle] ?? const <DwgEntityRecord>[];
      if (b.owned.isNotEmpty && !_inOwnedOrder(recs, b.owned)) {
        final rank = {for (var i = 0; i < b.owned.length; i++) b.owned[i]: i};
        // Look each rank up once, not twice per comparison. Same
        // comparisons in the same order, so ties land as before.
        final keyed = [for (final r in recs) (rank[r.handle] ?? 1 << 30, r)]
          ..sort((x, y) => x.$1.compareTo(y.$1));
        recs = [for (final k in keyed) k.$2];
      }
      if (drawOrder[b.handle] case final order?) {
        final keyed = [
          for (final (i, r) in recs.indexed)
            (order[r.handle] ?? r.handle, i, r),
        ];
        keyed.sort((x, y) {
          final c = x.$1.compareTo(y.$1);
          return c != 0 ? c : x.$2.compareTo(y.$2);
        });
        // The first viewport of a layout is the sheet itself, whatever was
        // drawn or put behind since. It shows nothing.
        final sheet = recs.where((r) => r.type == DwgType.viewport).firstOrNull;
        recs = [
          ?sheet,
          for (final (_, _, r) in keyed)
            if (r != sheet) r,
        ];
      }
      final entities = <CadEntity>[];
      final byHandle = <int, CadEntity>{};
      for (final rec in recs) {
        _guard(rec.typeName, () {
          final made = rec.finish(rec);
          if (made.isEmpty &&
              !const {
                DwgType.block,
                DwgType.endblk,
                DwgType.seqend,
              }.contains(rec.type)) {
            omit(rec.typeName);
          }
          if (linking && made.length == 1) byHandle[rec.handle] = made.single;
          entities.addAll(made);
        });
      }
      if (linking) {
        _linkHatches(entities, decoder.hatchSources, byHandle);
        _cutViewports(entities, decoder.viewportShapes, byHandle);
        _linkDimensions(entities, attached, byHandle);
        _linkLeaders(entities, byHandle);
      }
      if (b.handle == modelHandle) {
        drawing.modelSpace.addAll(entities);
      } else {
        drawing.blocks[b.name] = CadBlock(
          b.name,
          basePoint: b.base,
          entities: entities,
          source: b.source,
          isXref: b.isXref,
          isOverlay: b.isOverlay,
          xrefPath: b.xrefPath,
        );
      }
    }

    final steps = <Uint8List>[];
    if (_designs.isNotEmpty) {
      for (final c in file.classes.values) {
        if (!solidHistoryParts.contains(c.dxfName)) continue;
        for (final h in byType[c.number] ?? const <int>[]) {
          _guard(c.dxfName, () {
            final data = reader.open(h)!.$1.data;
            steps.add(data.readBytes(data.bitsRemaining ~/ 8));
          });
        }
      }
    }
    final shared = SolidSteps(steps);
    final solids = SolidIds(_designs);
    for (final MapEntry(key: name, value: (entities, bytes))
        in _pictures.entries) {
      final design = _designs[name], view = _views[name];
      drawing.blocks[name] = CadBlock(
        name,
        basePoint: view?.at ?? CadVec3.zero,
        entities: entities,
        readSurfaces: bytes == null ? null : _surfacesOf(bytes),
        readHistory: design == null ? null : _historyOf(design, shared),
        readView: view == null ? null : _viewOf(view, solids),
      );
    }

    final layouts = <CadLayout>[];
    for (final h in byType[DwgType.layout] ?? const <int>[]) {
      _guard('LAYOUT', () => _readLayout(h, layouts));
    }
    for (final c in file.classes.values) {
      if (c.dxfName == 'LAYOUT') {
        for (final h in byType[c.number] ?? const <int>[]) {
          _guard('LAYOUT', () => _readLayout(h, layouts));
        }
      }
    }
    layouts.sort((a, b) => a.tabOrder.compareTo(b.tabOrder));
    drawing.layouts.addAll(layouts);

    if (_skipped.isNotEmpty) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'entity types not drawn yet: ${_fmtCounts(_skipped)}',
        ),
      );
    }
    if (_pictured.isNotEmpty) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'drawn from the pictures stored with them: ${_fmtCounts(_pictured)}',
        ),
      );
    }
    if (_outlined.isNotEmpty) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'only edges are drawn: ${_fmtCounts(_outlined)}',
        ),
      );
    }
    if (_failed.isNotEmpty) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'objects that failed to decode: ${_fmtCounts(_failed)}',
        ),
      );
      for (final e in _firstError.entries) {
        _diag.add(
          CadDiagnostic(
            CadDiagnosticLevel.info,
            'first ${e.key} error: ${e.value}',
          ),
        );
      }
    }
    void include(Map<String, int> target, Map<String, int> counts) {
      for (final e in counts.entries) {
        target[e.key] = (target[e.key] ?? 0) + e.value;
      }
    }

    for (final counts in [_skipped, _failed, _omitted]) {
      include(drawing.omitted, counts);
    }
    for (final counts in [_pictured, _outlined, _simplified]) {
      include(drawing.simplified, counts);
    }
    drawing.diagnostics.addAll(_diag);
    for (final style in _dimStyles.values) {
      drawing.dimStyles.putIfAbsent(style.name, () => style);
    }
    attachDimensionPictures(drawing, dimensionBlocks);
    return drawing;
  }

  DwgHeaderVars _readHeader() {
    final bytes = file.headerVars;
    if (bytes == null) return DwgHeaderVars();
    final vars = readHeaderVars(bytes, file.version);
    if (vars.problem case final p?) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'header variables unreadable, so the units are unknown: $p',
        ),
      );
    }
    return vars;
  }

  CadUnits _unitsOf(int insUnits) {
    if (insUnits < CadUnits.values.length) return CadUnits.values[insUnits];
    _diag.add(
      CadDiagnostic(
        CadDiagnosticLevel.info,
        'INSUNITS $insUnits has no model equivalent; read as unitless',
      ),
    );
    simplify('INSUNITS');
    return CadUnits.unitless;
  }

  /// Links the hatches in [entities] to the objects that [sources] says they
  /// follow. One whose objects aren't all there stays a plain hatch.
  static void _linkHatches(
    List<CadEntity> entities,
    Map<CadHatch, List<List<int>>> sources,
    Map<int, CadEntity> byHandle,
  ) {
    for (var i = 0; i < entities.length; i++) {
      final h = entities[i];
      if (h is! CadHatch) continue;
      final loops = sources[h];
      if (loops == null) continue;
      final handles = {for (final l in loops) ...l}.toList();
      final boundary = [for (final s in handles) ?byHandle[s]];
      if (handles.isEmpty || boundary.length < handles.length) continue;
      entities[i] = CadHatch(
        h.props,
        loops: h.loops,
        solid: h.solid,
        pattern: h.pattern,
        patternLines: h.patternLines,
        elevation: h.elevation,
        normal: h.normal,
        boundary: boundary,
        loopSources: [
          for (final l in loops) [for (final s in l) handles.indexOf(s)],
        ],
        seed: h.seed,
      );
    }
  }

  /// Gives the viewports in [entities] the objects that [shapes] says they
  /// are cut to.
  static void _cutViewports(
    List<CadEntity> entities,
    Map<CadViewport, int> shapes,
    Map<int, CadEntity> byHandle,
  ) {
    final used = Set<CadEntity>.identity();
    for (final (i, v) in entities.indexed) {
      final shape = byHandle[shapes[v]];
      if (v is! CadViewport ||
          shape == null ||
          !v.canBeCutTo(shape) ||
          !used.add(shape)) {
        continue;
      }
      entities[i] = v.withBoundary(shape);
    }
    entities.removeWhere(used.contains);
  }

  /// Gives the leaders in [entities] the notes that the file says they lead
  /// to.
  void _linkLeaders(List<CadEntity> entities, Map<int, CadEntity> byHandle) {
    for (final (i, l) in entities.indexed) {
      if (l is! CadLeader) continue;
      final note = byHandle[leaderNotes[l]];
      if (CadLeader.canBeNote(note)) entities[i] = l.withNote(note);
    }
  }

  /// Attaches the dimensions in [entities] to the objects that [attached]
  /// says they follow.
  void _linkDimensions(
    List<CadEntity> entities,
    Map<int, List<int>> attached,
    Map<int, CadEntity> byHandle,
  ) {
    final objects = Map<CadEntity, List<CadEntity>>.identity();
    for (final MapEntry(key: h, value: refs) in attached.entries) {
      if (byHandle[h] case final d?) {
        objects[d] = [for (final r in refs) ?byHandle[r]];
      }
    }
    if (objects.isEmpty) return;
    for (final (i, d) in entities.indexed) {
      if (d is! CadDimension) continue;
      final next = d.attachedTo(objects[d] ?? const []);
      if (next == null) continue;
      entities[i] = next;
      if (dimensionBlocks.remove(d) case final block?) {
        dimensionBlocks[next] = block;
      }
    }
  }

  /// Whether [recs] are exactly the [owned] handles in order, so sorting
  /// them by their rank in [owned] would leave them as they are.
  static bool _inOwnedOrder(List<DwgEntityRecord> recs, List<int> owned) {
    if (recs.length != owned.length) return false;
    for (var i = 0; i < recs.length; i++) {
      if (recs[i].handle != owned[i]) return false;
    }
    return true;
  }

  static String _fmtCounts(Map<String, int> m) =>
      (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
          .map((e) => '${e.key} x${e.value}')
          .join(', ');

  void _guard(String what, void Function() body, [int? handle]) {
    try {
      body();
    } on DwgFormatException catch (e) {
      _fail(what, '${e.message}${_at(handle)}');
    } on RangeError catch (e) {
      _fail(what, '$e${_at(handle)}');
    }
  }

  static String _at(int? handle) =>
      handle == null ? '' : ' (handle 0x${handle.toRadixString(16)})';

  void _fail(String what, String message) {
    _failed[what] = (_failed[what] ?? 0) + 1;
    _firstError[what] ??= message;
  }

  /// Layer name for a handle, falling back to "0".
  String layerName(int handle) => layerNames[handle] ?? '0';
  String? ltypeName(int handle) => ltypeNames[handle];
  String styleName(int handle) => styleNames[handle] ?? 'Standard';
  String? blockName(int handle) => _blocks[handle]?.name;
  CadVec3 blockBase(int handle) => _blocks[handle]?.base ?? CadVec3.zero;

  CadLinetypeRef linetypeRef(int handle) => switch (ltypeNames[handle]) {
    null => CadLinetypeRef.byBlock,
    final n => switch (n.toUpperCase()) {
      'BYLAYER' => CadLinetypeRef.byLayer,
      'BYBLOCK' => CadLinetypeRef.byBlock,
      _ => CadLinetypeRef.named(n),
    },
  };

  /// How the visual style at [handle] shows parts.
  CadViewStyle viewStyle(int handle) {
    var style = CadViewStyle.wireframe;
    if (handle == 0) return style;
    _guard('VISUALSTYLE', () {
      final o = open(handle)?.$1;
      if (o == null || o.typeName != 'VISUALSTYLE') return;
      o.readTV(); // description
      style = CadViewStyle.ofVisualStyle(o.data.readBL());
    }, handle);
    return style;
  }

  final _dimStyles = <int, CadDimStyle>{};

  /// Dimension styles are read when something first uses them.
  CadDimStyle dimStyle(int handle) => _dimStyles.putIfAbsent(handle, () {
    var style = const CadDimStyle('Standard');
    _guard('DIMSTYLE', () {
      final o = open(handle)?.$1;
      if (o == null || o.type != DwgType.dimStyle) return;
      style = CadDimStyle(tableName(o));
      style = style.withValues(_named(readDimStyle(o)));
    }, handle);
    return style;
  });

  /// The dimension style at [handle] with the overrides of [o].
  CadDimStyle ownDimStyle(DwgObject o, int handle) =>
      dimStyle(handle).withValues(_named({...o.dimOverrides}));

  /// [values] of a dimension style with the names of the text style and
  /// blocks they give by handle, and colours for their numbers.
  Map<int, Object> _named(Map<int, Object> values) => {
    for (final MapEntry(key: code, :value) in values.entries)
      code: switch (value) {
        final num n when code == CadDimVar.textStyle => styleName(n.toInt()),
        final num n
            when code >= CadDimVar.leaderBlock && code <= CadDimVar.block2 =>
          arrowName(this, n.toInt()),
        final num n
            when code >= CadDimVar.lineColor && code <= CadDimVar.textColor =>
          colorFrom(n.toInt(), null),
        _ => value,
      },
  };

  /// The block each dimension is drawn from.
  final dimensionBlocks = Map<CadDimension, String>.identity();

  /// The handles of the notes that leaders lead to.
  final leaderNotes = Map<CadLeader, int>.identity();

  /// Whether masks show their outline (WIPEOUTFRAME).
  bool wipeoutFrames = true;

  /// Linetype handles in the order of their table, which multiline styles
  /// refer to by position before R2018.
  var _ltypeOrder = const <int>[];

  void _readLtypeOrder(int handle) {
    final o = open(handle)!.$1;
    final n = o.data.readBL();
    _ltypeOrder = [
      for (var i = 0; i < n && o.handles.bitsRemaining >= 8; i++)
        o.readHandle(),
    ];
  }

  CadLinetypeRef linetypeAt(int index) => switch (index & 0xFFFF) {
    0x7FFE => CadLinetypeRef.byBlock,
    final i when i < _ltypeOrder.length => linetypeRef(_ltypeOrder[i]),
    _ => CadLinetypeRef.byLayer,
  };

  final _mlineStyles = <int, CadMLineStyle>{};

  /// Multiline styles are read when a multiline first uses them.
  CadMLineStyle mlineStyle(int handle) => _mlineStyles.putIfAbsent(handle, () {
    var style = const CadMLineStyle('Standard');
    _guard('MLINESTYLE', () {
      final o = open(handle)?.$1;
      if (o == null || o.type != DwgType.mlineStyle) return;
      style = readMLineStyle(this, o);
    }, handle);
    return style;
  });

  final _bookColors = <int, CadColor>{};

  /// The colour-book colour (a DBCOLOR object) at [handle].
  CadColor bookColor(int handle) => _bookColors.putIfAbsent(handle, () {
    CadColor color = CadColor.byLayer;
    _guard('DBCOLOR', () {
      final o = open(handle)?.$1;
      if (o != null && o.typeName == 'DBCOLOR') color = o.readCmc();
    }, handle);
    return color;
  });

  final _imagePaths = <int, String>{};

  /// The file an IMAGEDEF names, empty if there is none.
  String imagePath(int handle) => _imagePaths.putIfAbsent(handle, () {
    var path = '';
    _guard('IMAGEDEF', () {
      final o = open(handle)?.$1;
      if (o == null || o.type != DwgType.imageDef) return;
      o.data.readBL(); // class version
      o.data.read2RD(); // size
      path = o.readTV();
    }, handle);
    return path;
  });

  /// How wide the text of the MTEXT at [handle] came out, 0 if unknown.
  double mtextWidth(int handle) {
    var width = 0.0;
    _guard('MTEXT', () {
      final o = open(handle)?.$1;
      if (o == null || o.type != DwgType.mtext) return;
      width = DwgEntityDecoder(this).mtextExtents(o);
    }, handle);
    return width;
  }

  /// The attribute definition at [handle], for values stored apart from
  /// any ATTRIB.
  CadAttribute? attributeDefinition(int handle) {
    CadAttribute? out;
    _guard(
      'ATTDEF',
      () => out = DwgEntityDecoder(this).attributeDefinition(handle),
      handle,
    );
    return out;
  }

  (DwgObject, DwgEntityHeader?)? open(int handle) => reader.open(handle);

  /// Reads the common table-record prefix: name, 64-flag, xref index, xdep.
  ///
  /// R2007+ files store only two flag bits here (no xref-index BS), which
  /// real files confirm: the following fields only line up that way.
  String tableName(DwgObject o) {
    final name = o.readTV();
    o.data.readBit();
    if (!o.version.isR2007Plus) o.data.readBS();
    o.data.readBit();
    return name;
  }

  /// How model space was last looked at: the record named *Active. With the
  /// window split into tiles there is one for each, and the first will do.
  void _readModelView(int handle, CadDrawing drawing) {
    if (drawing.modelView != null) return;
    final (o, _) = open(handle)!;
    if (tableName(o).toUpperCase() != '*ACTIVE') return;
    final r = o.data;
    final height = r.readBD();
    // The spec has the aspect ratio here. Real files have the width.
    final width = r.readBD();
    final center = r.read2RD();
    final target = r.read3BD();
    final direction = r.read3BD();
    final twist = r.readBD();
    r.readBD(); // lens length
    r.readBD(); // front clip
    r.readBD(); // back clip
    final perspective = r.readBit();
    r.readBit(); // front clip on
    r.readBit(); // back clip on
    r.readBit(); // front clip at the eye
    var style = CadViewStyle.wireframe;
    if (o.version.isR2000Plus) {
      style = CadViewStyle.ofRenderMode(r.readRC());
    }
    if (o.version.isR2007Plus) {
      o.readHandle(); // xref block
      o.readHandle(); // background
      final own = o.readHandle();
      if (own != 0) style = viewStyle(own);
    }
    if (!(height > 0) || !height.isFinite || direction.length == 0) return;
    drawing.modelView = CadModelView(
      target: target,
      direction: direction,
      twist: twist,
      center: center,
      height: height,
      aspect: width > 0 && width.isFinite ? width / height : 1.5,
      style: style,
      perspective: perspective,
    );
  }

  void _readLayer(int handle, CadDrawing drawing) {
    final (o, _) = open(handle)!;
    final r = o.data;
    final name = tableName(o);
    var frozen = false, on = true, locked = false, plot = true;
    var lw = CadLineweight.byDefault;
    if (o.version.isR13R14) {
      frozen = r.readBit();
      on = r.readBit();
      r.readBit();
      locked = r.readBit();
    } else {
      final v = r.readBS();
      frozen = v & 1 != 0;
      on = v & 2 == 0;
      locked = v & 8 != 0;
      plot = v & 16 != 0;
      lw = lineweightFromIndex((v & 0x3E0) >> 5);
    }
    final (color, index) = o.readCmcWithIndex();
    if (index < 0) on = false;
    o.readHandle(); // xref block
    if (o.version.isR2000Plus) o.readHandle(); // plot style
    if (o.version.isR2007Plus) o.readHandle(); // material
    final lt = o.readHandle();
    layerNames[o.handle] = name;
    if (o.dictionary != 0) _layerDicts[name] = o.dictionary;
    drawing.layers[name] = CadLayer(
      name,
      color: color is CadIndexColor || color is CadTrueColor
          ? color
          : const CadIndexColor(7),
      linetype: ltypeNames[lt] ?? 'Continuous',
      lineweight: lw,
      opacity: o.layerOpacity,
      on: on,
      frozen: frozen,
      locked: locked,
      plottable: plot,
    );
    _pendingLayerLtypes[name] = lt;
  }

  final _pendingLayerLtypes = <String, int>{};

  /// The extension dictionaries of the layers that have one.
  final _layerDicts = <String, int>{};

  /// What viewports show layers with instead of what the layers say, by the
  /// handle of the viewport.
  final layerLooks = <int, Map<String, CadLayerLook>>{};

  /// Reads what viewports show [layer] with from its extension dictionary: an
  /// XRECORD for each of colour, linetype, lineweight and transparency, with
  /// a group for every viewport.
  void _readLayerLooks(String layer, int dictionary) {
    final (dict, _) = open(dictionary) ?? (null, null);
    if (dict == null || dict.type != DwgType.dictionary) return;
    final count = dict.data.readBL();
    for (var i = 0; i < count && dict.handles.bitsRemaining >= 8; i++) {
      final h = dict.readHandle();
      if (reader.peekType(h) != DwgType.xrecord) continue;
      final (o, _) = open(h)!;
      final r = o.data;
      final end = r.readBL() * 8 + r.bitPosition;
      int? viewport;
      void look(CadLayerLook Function(CadLayerLook) change) {
        if (viewport case final v?) {
          final all = layerLooks[v] ??= {};
          all[layer] = change(all[layer] ?? const CadLayerLook());
        }
      }

      // A dictionary can hold records of other programs too: those have
      // groups that are none of these.
      groups:
      while (r.bitPosition < end) {
        switch (r.readRS()) {
          case 102:
            final n = r.readRS();
            if (!o.version.isR2007Plus) r.readRC(); // code page
            r.readBytes(o.version.isR2007Plus ? n * 2 : n);
          case 335:
            viewport = _wholeHandle(r);
          case 420:
            final color = colorFrom(0, r.readRL());
            if (color is CadTrueColor || color is CadIndexColor) {
              look((l) => l.copyWith(color: color));
            }
          case 343:
            final name = ltypeNames[_wholeHandle(r)];
            look((l) => l.copyWith(linetype: name));
          case 91:
            final weight = r.readRL().toSigned(32);
            look((l) => l.copyWith(lineweight: weight));
          case 440:
            final v = opacityFrom(r.readRL());
            if (v >= 0) look((l) => l.copyWith(opacity: v));
          default:
            break groups;
        }
      }
    }
  }

  /// A handle among other data, as eight bytes.
  static int _wholeHandle(BitReader r) {
    final low = r.readRL() & 0xFFFFFFFF, high = r.readRL() & 0xFFFFFFFF;
    return high * 0x100000000 + low;
  }

  void _readLtype(int handle, CadDrawing drawing) {
    final (o, _) = open(handle)!;
    final r = o.data;
    final name = tableName(o);
    final desc = o.readTV();
    r.readBD(); // pattern length
    r.readRC(); // alignment
    final n = r.readRC();
    final pattern = <double>[];
    var complex = false;
    for (var i = 0; i < n; i++) {
      pattern.add(r.readBD());
      final shape = r.readBS();
      r.readRD();
      r.readRD();
      r.readBD();
      r.readBD();
      if (r.readBS() != 0 || shape != 0) complex = true;
    }
    if (complex) simplify('LTYPE');
    ltypeNames[o.handle] = name;
    drawing.linetypes[name] = CadLinetype(
      name,
      description: desc,
      pattern: pattern,
    );
    // Layers read before their linetype get patched up.
    for (final e in _pendingLayerLtypes.entries) {
      if (e.value == o.handle) {
        final l = drawing.layers[e.key]!;
        drawing.layers[e.key] = CadLayer(
          l.name,
          color: l.color,
          linetype: name,
          lineweight: l.lineweight,
          opacity: l.opacity,
          on: l.on,
          frozen: l.frozen,
          locked: l.locked,
          plottable: l.plottable,
        );
      }
    }
  }

  void _readStyle(int handle, CadDrawing drawing) {
    final (o, _) = open(handle)!;
    final r = o.data;
    final name = tableName(o);
    r.readBit(); // vertical
    r.readBit(); // shape file
    final height = r.readBD();
    final width = r.readBD();
    final oblique = r.readBD();
    r.readRC(); // generation
    r.readBD(); // last height
    final font = o.readTV();
    final bigFont = o.readTV();
    styleNames[o.handle] = name;
    if (name.isNotEmpty) {
      final face = font.toLowerCase().endsWith('.shx') ? null : o.typeface;
      drawing.textStyles[name] = CadTextStyle(
        name,
        font: font,
        bigFont: bigFont,
        height: height,
        widthFactor: width == 0 ? 1 : width,
        oblique: oblique,
        typeface: face?.family ?? '',
        bold: face?.bold ?? false,
        italic: face?.italic ?? false,
      );
    }
  }

  void _readBlockHeader(int handle) {
    final (o, _) = open(handle)!;
    final r = o.data;
    var name = tableName(o);
    final anonymous = r.readBit();
    r.readBit(); // has attdefs
    final isXref = r.readBit();
    final overlaid = r.readBit();
    if (o.version.isR2000Plus) r.readBit(); // loaded
    var ownedCount = 0;
    if (o.version.isR2004Plus) ownedCount = r.readBL();
    final base = r.read3BD();
    final xrefPath = o.readTV();
    // Anonymous blocks are stored as a bare prefix (`*D`, `*U`, ...);
    // number them the way AutoCAD does on load so names stay unique.
    if (anonymous || _usedBlockNames.contains(name.toUpperCase())) {
      name = _uniqueName(name.isEmpty ? '*U' : name);
    }
    _usedBlockNames.add(name.toUpperCase());
    final info = _BlockInfo(o.handle, name)
      ..base = base
      ..isXref = isXref || overlaid
      ..isOverlay = overlaid
      ..xrefPath = xrefPath;
    _blocks[o.handle] = info;
    o.readHandle(); // NULL
    o.readHandle(); // BLOCK entity
    if (o.version.isR2004Plus) {
      info.owned = [for (var i = 0; i < ownedCount; i++) o.readHandle()];
    }
    if (o.dictionary != 0 && o.version.isR2000Plus && !info.isXref) {
      // A broken design record mustn't take the visible block with it.
      _guard('XRECORD', () {
        info.source = readPartRecord(reader, o, onRead: _partRecords.add);
      }, handle);
    }
  }

  void _readLayout(int handle, List<CadLayout> out) {
    final (o, _) = open(handle)!;
    final r = o.data;
    o.readTV(); // page setup name
    o.readTV(); // printer / config
    final flags = r.readBS();
    // Left, bottom, right, top.
    final margins = [for (var i = 0; i < 4; i++) r.readBD()];
    final width = r.readBD(), height = r.readBD();
    o.readTV(); // paper size
    final offset = r.read2BD();
    final paperUnits = r.readBS(); // 0 inches, 1 millimetres, 2 pixels
    final rotation = r.readBS();
    final plotType = r.readBS();
    final window0 = r.read2BD(), window1 = r.read2BD();
    if (!o.version.isR2004Plus) r.readT(); // plot view name
    // Plot scale: this many paper units per this many drawing units.
    final paper = r.readBD(), drawn = r.readBD();
    o.readTV(); // style sheet
    final standardScale = r.readBS();
    r.readBD();
    r.read2BD();
    if (o.version.isR2004Plus) {
      r.readBS();
      r.readBS();
      r.readBS();
    }
    final name = o.readTV();
    final tab = r.readBL();
    if (o.version.isR2004Plus) o.readHandle(); // plot view
    if (o.version.isR2007Plus) o.readHandle(); // visual style
    final block = blockName(o.readHandle());
    if (block == null || block.toUpperCase() == '*MODEL_SPACE') return;
    // A sheet nobody has opened yet has no paper size, and its scale is
    // just a default: 1:1 in inches, even in real metric drawings.
    final setUp = width > 0 && height > 0;
    final perMm = setUp && (paperUnits == 0 || paperUnits == 1)
        ? drawn / paper / (paperUnits == 0 ? 25.4 : 1)
        : 0.0;
    out.add(
      CadLayout(
        name,
        block: block,
        tabOrder: tab,
        unitsPerMm: perMm > 0 && perMm.isFinite ? perMm : null,
        page: CadPageSetup.fromPlotSettings(
          paperWidth: width,
          paperHeight: height,
          margins: margins,
          offsetX: offset.x,
          offsetY: offset.y,
          rotation: rotation,
          flags: flags,
          plotType: plotType,
          standardScale: standardScale,
          windowX0: window0.x,
          windowY0: window0.y,
          windowX1: window1.x,
          windowY1: window1.y,
        ),
      ),
    );
  }
}
