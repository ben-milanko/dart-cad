import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';
import 'dxf_data.dart';
import 'dxf_tags.dart';
import 'insert_clip.dart';
import 'kept_solid.dart';

/// Reads an ASCII (R12 through 2018) or binary DXF file into a
/// [CadDrawing].
///
/// Lenient like the other readers: unknown sections, objects and entity
/// types are skipped and summarised in [CadDrawing.diagnostics], and counted
/// with everything else [writeDxf] can't put back in [CadDrawing.omitted]
/// and [CadDrawing.simplified]; malformed
/// lines and numbers are skipped or read as their defaults. Never throws
/// on bad input.
CadDrawing readDxf(Uint8List bytes) => _DxfReader(bytes).read();

/// One `0`-delimited record: its type and the tags after it, with
/// application groups (102), embedded objects (101) and xdata removed.
class _Rec {
  _Rec(this.type, this.tags, this.reader);

  final String type;
  final List<DxfTag> tags;
  final _DxfReader reader;

  /// The embedded object (101) the tags were followed by.
  List<DxfTag> embedded = const [];

  /// AutoCAD's own xdata (1001 ACAD), without that tag.
  List<DxfTag> acadXdata = const [];

  /// What DartCAD says a dimension on a sheet measures ([sheetLinkApp]).
  List<DxfTag> sheetLinks = const [];

  /// The opacity of a layer, which has no group of its own but is xdata.
  int layerOpacity = CadOpacity.opaque;

  /// The style of a viewport, where its render mode can't tell.
  CadViewStyle? viewStyle;

  /// The groups of an XRECORD with what viewports show a layer with.
  List<DxfTag> layerLooks = const [];

  /// What the user calls a viewport.
  String? viewportName;

  /// Has xdata of an application other than AutoCAD itself.
  bool foreignXdata = false;

  /// Non-zero thickness (group 39), cached during [_DxfReader._props].
  bool? hasThickness;

  DxfTag? _first(int code) {
    for (final t in tags) {
      if (t.code == code) return t;
    }
    return null;
  }

  bool has(int code) => _first(code) != null;

  /// Raw string value (no escape decoding).
  String? raw(int code) => _first(code)?.value;

  /// String value with `\U+XXXX` escapes decoded.
  String? s(int code) {
    final v = _first(code)?.value;
    return v == null ? null : unescapeDxfString(v);
  }

  double d(int code, [double def = 0]) {
    final t = _first(code);
    return t == null ? def : reader.toDouble(t.value, def);
  }

  int i(int code, [int def = 0]) {
    final t = _first(code);
    return t == null ? def : reader.toInt(t.value, def);
  }

  CadVec3 p(int code, [CadVec3 def = CadVec3.zero]) {
    String? sx, sy, sz;
    final cy = code + 10, cz = code + 20;
    for (var k = 0; k < tags.length; k++) {
      final t = tags[k];
      final c = t.code;
      if (c == code) {
        sx ??= t.value;
      } else if (c == cy) {
        sy ??= t.value;
      } else if (c == cz) {
        sz ??= t.value;
      }
    }
    if (sx == null && sy == null) return def;
    return CadVec3(
      sx == null ? 0 : reader.toDouble(sx, 0),
      sy == null ? 0 : reader.toDouble(sy, 0),
      sz == null ? 0 : reader.toDouble(sz, 0),
    );
  }

  /// Every point of a repeated [code] group, in order.
  List<CadVec3> points(int code) {
    final out = <CadVec3>[];
    double? x, y, z;
    void flush() {
      if (x case final x?) out.add(CadVec3(x, y ?? 0, z ?? 0));
    }

    for (final t in tags) {
      if (t.code == code) {
        flush();
        x = reader.toDouble(t.value, 0);
        y = z = null;
      } else if (x != null && t.code == code + 10) {
        y = reader.toDouble(t.value, 0);
      } else if (x != null && t.code == code + 20) {
        z = reader.toDouble(t.value, 0);
      }
    }
    flush();
    return out;
  }

  List<double> doubles(int code) => [
    for (final t in tags)
      if (t.code == code) reader.toDouble(t.value, 0),
  ];

  /// Tags after the `100` subclass marker [name] (all tags if absent).
  List<DxfTag> after(String name) {
    for (var k = 0; k < tags.length; k++) {
      if (tags[k].code == 100 && tags[k].value.trim() == name) {
        return tags.sublist(k + 1);
      }
    }
    return tags;
  }

  /// Owner handle (the first 330).
  String? get owner => raw(330)?.trim().toUpperCase();
  String? get handle => (raw(5) ?? raw(105))?.trim().toUpperCase();
}

/// An entity record with the records that follow it (VERTEX, ATTRIB).
class _Ent {
  _Ent(this.rec);
  final _Rec rec;
  final followers = <_Rec>[];
}

class _BlockDef {
  _BlockDef(this.name, this.base, this.flags, this.xrefPath);
  final String name;
  final CadVec3 base;
  final int flags;
  final String xrefPath;
}

class _Vtx {
  _Vtx(this.x, this.y);
  double x, y;
  double? sw, ew;
  double bulge = 0;
}

class _DxfReader {
  _DxfReader(this.bytes);

  final Uint8List bytes;
  final _diag = <CadDiagnostic>[];
  final _undrawn = <String, int>{};
  final _omitted = <String, int>{};
  final _simplified = <String, int>{};
  final _data = DxfDrawingData();
  final _dimStyleRecs = <_Rec>[];
  final _dimStyles = <String, CadDimStyle>{};

  /// The block each dimension is drawn from.
  final _dimensionBlocks = Map<CadDimension, String>.identity();
  final _styleByHandle = <String, String>{};
  final _ltypeByHandle = <String, String>{};
  final _attdefByHandle = <String, CadAttribute>{};
  final _imageDefs = <String, _Rec>{};

  /// Boundaries of clipped block references, by the reference's handle.
  final _clips = <String, _Rec>{};
  final _blockBases = <String, CadVec3>{};
  final _mlineStyles = <String, CadMLineStyle>{};
  final _drawOrders = <_Rec>[];
  var _keepHandles = false;
  var _wipeoutFrames = true, _imageFrames = true;

  /// For each hatch that follows its boundary, the handles of the objects
  /// along each loop.
  final _hatchSources = Map<CadHatch, List<List<String>>>.identity();

  /// The handles of the notes that leaders lead to.
  final _leaderNotes = Map<CadLeader, int>.identity();

  /// What says which objects each dimension is attached to.
  final _dimensionLinks = <_Rec>[];

  /// What each dimension on a sheet measures in the model.
  final _sheetLinks = Map<CadDimension, List<DxfTag>>.identity();

  /// For each viewport cut to a shape, the handle of the object with it.
  final _viewportShapes = Map<CadEntity, String>.identity();

  /// By handle.
  final _visualStyles = <String, CadViewStyle>{};

  CadModelView? _modelView;

  /// Handles by entity, kept only when there is a draw order to apply or a
  /// hatch or dimension follows something.
  final _entityHandles = Map<CadEntity, String>.identity();
  var _badNumbers = 0;

  final _header = <String, List<DxfTag>>{};
  final _layers = <String, CadLayer>{};
  final _linetypes = <String, CadLinetype>{};
  final _styles = <String, CadTextStyle>{};
  final _layerByHandle = <String, String>{};
  final _recordNames = <String, String>{};
  final _blockDefs = <_BlockDef>[];
  final _contents = <String, List<CadEntity>>{};
  final _model = <CadEntity>[];
  final _layoutRecs = <_Rec>[];

  double toDouble(String v, double def) {
    if (v == '0.0' || v == '0') return 0.0;
    final r = double.tryParse(v);
    if (r == null || !r.isFinite) {
      _badNumbers++;
      return def;
    }
    return r;
  }

  int toInt(String v, int def) {
    if (v == '0') return 0;
    if (v == '1') return 1;
    final r = int.tryParse(v);
    if (r != null) return r;
    final d = double.tryParse(v);
    if (d == null || !d.isFinite) {
      _badNumbers++;
      return def;
    }
    return d.toInt();
  }

  CadDrawing read() {
    final tags = tokenizeDxf(bytes, _diag);
    final recs = _split(tags);
    // What entities look up in objects that come after them.
    for (final r in recs) {
      switch (r.type) {
        case 'IMAGEDEF':
          if (r.handle case final h?) _imageDefs[h] = r;
        case 'MLINESTYLE':
          final style = _mlineStyle(r);
          _mlineStyles[style.name.toUpperCase()] = style;
          if (r.handle case final h?) _mlineStyles['#$h'] = style;
        case 'VISUALSTYLE':
          if (r.handle case final h?) {
            _visualStyles[h] = CadViewStyle.ofVisualStyle(r.i(70, 4));
          }
        case 'WIPEOUTVARIABLES':
          _wipeoutFrames = r.i(70, 1) != 0;
        case 'RASTERVARIABLES':
          _imageFrames = r.i(70, 1) != 0;
        case 'SORTENTSTABLE':
          _drawOrders.add(r);
        case 'DIMASSOC':
          _dimensionLinks.add(_Rec(r.type, r.after('AcDbDimAssoc'), this));
          _keepHandles = true;
        case 'DIMENSION' when r.sheetLinks.isNotEmpty:
        case 'LEADER' when _noteOf(r) != 0:
          _keepHandles = true;
        case 'HATCH' when r.i(71) & 1 != 0:
        case 'VIEWPORT' when r.i(90) & 0x10000 != 0:
          _keepHandles = true;
      }
    }
    _findClips(recs);
    _findLooks(recs);
    var k = 0;
    var sawEof = false;
    while (k < recs.length) {
      final r = recs[k++];
      if (r.type == 'EOF') {
        sawEof = true;
        break;
      }
      if (r.type != 'SECTION') continue;
      final name = (r.raw(2) ?? '').trim().toUpperCase();
      final body = <_Rec>[];
      var closed = false;
      while (k < recs.length) {
        final x = recs[k];
        if (x.type == 'ENDSEC') {
          k++;
          closed = true;
          break;
        }
        if (x.type == 'SECTION' || x.type == 'EOF') break;
        body.add(x);
        k++;
      }
      if (!closed) {
        _warn('section $name has no ENDSEC');
      }
      switch (name) {
        case 'HEADER':
          _readHeader(r.tags);
        case 'TABLES':
          _readTables(body);
        case 'BLOCKS':
          _readBlocks(body);
        case 'ENTITIES':
          _readEntitySection(body);
        case 'OBJECTS':
          _layoutRecs.addAll(body.where((x) => x.type == 'LAYOUT'));
          _readSources(body);
          for (final x in body) {
            if (_lostObjects.contains(x.type)) _omit(x.type);
          }
      }
    }
    if (_clips.isNotEmpty) _omit('SPATIAL_FILTER', _clips.length);
    if (recs.isEmpty) {
      _diag.add(
        const CadDiagnostic(CadDiagnosticLevel.error, 'no DXF data found'),
      );
    } else if (!sawEof) {
      _warn('no EOF marker; the file may be truncated');
    }
    return _build();
  }

  /// Finds the [CadBlock.source] of each block, and the solid it is: XRECORDs
  /// in the extension dictionary of its record.
  void _readSources(List<_Rec> recs) {
    // By the handle of the record: the name it has, and its dictionary.
    final keys = <String, (String, String)>{}, owners = <String, String>{};
    for (final r in recs) {
      if (r.type != 'DICTIONARY') continue;
      String? key;
      for (final t in r.tags) {
        if (t.code == 3) {
          key = t.value.trim().toUpperCase();
        } else if ((t.code == 350 || t.code == 360) &&
            (key == blockSourceKey || key == blockSolidKey)) {
          keys[t.value.trim().toUpperCase()] = (key!, r.handle ?? '');
        }
      }
      if ((r.handle, r.owner) case (final h?, final o?)) owners[h] = o;
    }
    if (keys.isEmpty) return;
    for (final r in recs) {
      if (r.type != 'XRECORD') continue;
      final (key, dictionary) = keys[r.handle] ?? ('', '');
      final block = _recordNames[owners[dictionary]];
      if (block == null) continue;
      try {
        final bytes = base64.decode(
          [
            for (final t in r.tags)
              if (t.code == 1) t.value.trim(),
          ].join(),
        );
        if (key == blockSourceKey) {
          _sources[block.toUpperCase()] = utf8.decode(bytes);
        } else {
          _solids[block.toUpperCase()] = bytes;
        }
      } on FormatException {
        _warn('the design kept with block "$block" is damaged');
      }
    }
  }

  final _sources = <String, String>{};
  final _solids = <String, Uint8List>{};

  /// The solid kept with the block [name], unless it is damaged or not what
  /// the block shows any more.
  ({List<CadSurface> surfaces, List<CadFeature> history})? _solidOf(
    String name,
    List<CadEntity> entities,
  ) {
    final bytes = _solids[name.toUpperCase()];
    if (bytes == null) return null;
    try {
      return readKeptSolid(bytes, entities);
    } on FormatException {
      _warn('the solid kept with block "$name" is damaged');
      return null;
    }
  }

  /// Finds what viewports show layers with instead of what the layers say. It
  /// is kept with the layers, by the handles of the viewports: an XRECORD for
  /// each of colour, linetype, lineweight and transparency, in the extension
  /// dictionary of the layer.
  void _findLooks(List<_Rec> recs) {
    final found = [
      for (final r in recs)
        if (r.type == 'XRECORD' && r.layerLooks.isNotEmpty) r,
    ];
    if (found.isEmpty) return;
    final owners = {
      for (final r in recs)
        if (r.type == 'DICTIONARY') r.handle: r.owner,
    };
    for (final r in found) {
      final layer = owners[r.owner];
      if (layer == null) continue;
      String? viewport;
      for (final t in r.layerLooks) {
        if (t.code == 335) viewport = t.value.trim().toUpperCase();
        if (viewport == null || !const [420, 343, 91, 440].contains(t.code)) {
          continue;
        }
        ((_looks[viewport] ??= {})[layer] ??= []).add(t);
      }
    }
  }

  /// By the handles of the viewport and of the layer.
  final _looks = <String, Map<String, List<DxfTag>>>{};

  Map<String, CadLayerLook> _looksOf(_Rec viewport) {
    final out = <String, CadLayerLook>{};
    for (final MapEntry(:key, :value)
        in (_looks[viewport.handle] ?? const {}).entries) {
      final layer = _layerByHandle[key];
      if (layer == null) continue;
      CadColor? color;
      String? linetype;
      int? lineweight, opacity;
      for (final t in value) {
        switch (t.code) {
          case 420:
            // As in a DWG: the top byte says what kind it is.
            final n = toInt(t.value, 0);
            color = switch (n >> 24 & 0xFF) {
              0xC2 => CadTrueColor(n & 0xFFFFFF),
              0xC3 when n & 0xFF != 0 => CadIndexColor(n & 0xFF),
              _ => color,
            };
          case 343:
            linetype = _ltypeByHandle[t.value.trim().toUpperCase()];
          case 91:
            lineweight = toInt(t.value, CadLineweight.byDefault);
          default:
            final own = _opacityFrom(toInt(t.value, 0));
            if (own >= 0) opacity = own;
        }
      }
      final look = CadLayerLook(
        color: color,
        linetype: linetype,
        lineweight: lineweight,
        opacity: opacity,
      );
      if (!look.isPlain) out[layer] = look;
    }
    return out;
  }

  /// Finds the boundary of each clipped reference: a SPATIAL_FILTER, owned
  /// by the ACAD_FILTER dictionary in the reference's extension dictionary.
  /// Ones the model can't hold (turned off, inside out, or cut in depth)
  /// are only counted.
  void _findClips(List<_Rec> recs) {
    final filters = [
      for (final r in recs)
        if (r.type == 'SPATIAL_FILTER') r,
    ];
    if (filters.isEmpty) return;
    final dictionaries = <String, _Rec>{};
    for (final r in recs) {
      if (r.type == 'DICTIONARY') {
        if (r.handle case final h?) dictionaries[h] = r;
      } else if (r.type == 'BLOCK') {
        if (r.s(2) case final n?) _blockBases[n.toUpperCase()] = r.p(10);
      }
    }
    for (final f in filters) {
      final filter = dictionaries[f.owner];
      final insert = dictionaries[filter?.owner]?.owner;
      final inverted = filter?.tags.any(
        (t) =>
            t.code == 3 &&
            t.value.toUpperCase().startsWith('ACAD_INVERTEDCLIP'),
      );
      if (insert == null ||
          inverted! ||
          f.i(71, 1) == 0 ||
          f.i(72) != 0 ||
          f.i(73) != 0) {
        _omit(f.type);
      } else {
        _clips[insert] = f;
      }
    }
  }

  /// The boundary [f] of the reference [r], where it falls in the drawing.
  List<CadVec3> _clip(_Rec r, _Rec f) {
    var pts = f.points(10);
    if (pts.length == 2) {
      final [a, b] = pts;
      pts = [a, CadVec3(b.x, a.y), b, CadVec3(a.x, b.y)];
    }
    // Back to block coordinates from wherever the block was when it was
    // clipped, by three rows of a 3x4 matrix.
    final m = f.doubles(40);
    if (pts.length < 3 || m.length < 12) return const [];
    final to = InsertClip(
      r.p(10),
      CadVec3(r.d(41, 1), r.d(42, 1), r.d(43, 1)),
      r.d(50) * degToRad,
      _blockBases[(r.s(2) ?? '').toUpperCase()] ?? CadVec3.zero,
    );
    return [
      for (final p in pts)
        to.toDrawing(
          m[0] * p.x + m[1] * p.y + m[3],
          m[4] * p.x + m[5] * p.y + m[7],
        ),
    ];
  }

  void _warn(String m) =>
      _diag.add(CadDiagnostic(CadDiagnosticLevel.warning, m));

  static String _upperTrimmed(String s) {
    final n = s.length;
    if (n == 0) return s;
    if (s.codeUnitAt(0) > 0x20 && s.codeUnitAt(n - 1) > 0x20) {
      var allUpper = true;
      for (var i = 0; i < n; i++) {
        final c = s.codeUnitAt(i);
        if (c >= 0x61 && c <= 0x7A) {
          allUpper = false;
          break;
        }
      }
      if (allUpper) return s;
    }
    return s.trim().toUpperCase();
  }

  List<_Rec> _split(List<DxfTag> tags) {
    final recs = <_Rec>[];
    final len = tags.length;
    var k = 0;
    while (k < len && tags[k].code != 0) {
      k++;
    }
    while (k < len) {
      final type = _upperTrimmed(tags[k].value);
      var e = k + 1;
      var dirty = false;
      while (e < len) {
        final c = tags[e].code;
        if (c == 0) break;
        if (c == 1001 || c == 101 || c == 102) dirty = true;
        e++;
      }
      if (!dirty || type == 'SECTION') {
        recs.add(_Rec(type, tags.sublist(k + 1, e), this));
      } else {
        recs.add(_clean(type, tags, k + 1, e));
      }
      k = e;
    }
    return recs;
  }

  _Rec _clean(String type, List<DxfTag> tags, int start, int end) {
    final out = <DxfTag>[];
    final r = _Rec(type, out, this);
    var depth = 0;
    var xdata = false;
    var transparency = false, ownStyle = false, ownName = false;
    List<DxfTag>? embedded, acad, looks;
    for (var idx = start; idx < end; idx++) {
      final t = tags[idx];
      if (t.code == 1001) {
        xdata = true;
        acad = switch (t.value.trim().toUpperCase()) {
          'ACAD' => r.acadXdata = [],
          sheetLinkApp when type == 'DIMENSION' => r.sheetLinks = [],
          _ => null,
        };
        transparency = ownStyle = ownName = false;
        if (acad != null) continue;
        transparency = t.value.trim().toUpperCase() == 'ACCMTRANSPARENCY';
        ownStyle = t.value.trim().toUpperCase() == viewStyleApp;
        ownName = t.value.trim().toUpperCase() == viewportNameApp;
        if (ownStyle || ownName) continue;
        // AutoCAD's own (ACAD, AcadAnnotative, ...) holds nothing a user
        // put there.
        if (!transparency && !t.value.trim().toUpperCase().startsWith('ACAD')) {
          r.foreignXdata = true;
        }
      }
      if (xdata) {
        acad?.add(t);
        if (ownStyle && t.code == 1000) {
          r.viewStyle = CadViewStyle.values.asNameMap()[t.value.trim()];
        }
        if (ownName && t.code == 1000) {
          r.viewportName = unescapeDxfString(t.value);
        }
        if (transparency && t.code == 1071) {
          final own = _opacityFrom(toInt(t.value, 0));
          if (own >= 0) r.layerOpacity = own;
        }
        continue;
      }
      if (t.code == 101) embedded = r.embedded = [];
      if (embedded != null) {
        embedded.add(t);
        continue;
      }
      if (t.code == 102) {
        final v = t.value.trim();
        if (v.startsWith('{')) {
          depth++;
          looks = null;
          if (v.startsWith('{ADSK_LYR_')) {
            if (r.layerLooks.isEmpty) r.layerLooks = [];
            looks = r.layerLooks;
          }
        } else if (v == '}' && depth > 0) {
          depth--;
        }
        continue;
      }
      if (depth > 0) {
        looks?.add(t);
        continue;
      }
      out.add(t);
    }
    return r;
  }

  // --------------------------------------------------------------- header

  void _readHeader(List<DxfTag> tags) {
    List<DxfTag>? cur;
    for (final t in tags) {
      if (t.code == 9) {
        cur = _header[t.value.trim().toUpperCase()] = [];
      } else {
        cur?.add(t);
      }
    }
    for (final MapEntry(key: name, value: code)
        in keptHeaderVariables.entries) {
      final v = _headerString(name, code);
      if (v == null) continue;
      if (normalizedTag(DxfTag(code, v)) case final t?) _data.header[name] = t;
    }
  }

  String? _headerString(String name, int code) {
    for (final t in _header[name] ?? const <DxfTag>[]) {
      if (t.code == code) return t.value.trim();
    }
    return null;
  }

  int? _headerInt(String name) {
    final v = _headerString(name, 70);
    return v == null ? null : toInt(v, 0);
  }

  // --------------------------------------------------------------- tables

  void _readTables(List<_Rec> recs) {
    for (final r in recs) {
      switch (r.type) {
        case 'LAYER':
          _readLayer(r);
        case 'LTYPE':
          final name = r.s(2);
          if (name == null || name.isEmpty) continue;
          // Shapes and text along the line.
          if (r.tags.any((t) => t.code == 74 && toInt(t.value, 0) != 0)) {
            _simplify('LTYPE');
          }
          if (r.handle case final h?) _ltypeByHandle[h] = name;
          _linetypes[name] = CadLinetype(
            name,
            description: r.s(3) ?? '',
            pattern: r.doubles(49),
          );
        case 'STYLE':
          final name = r.s(2);
          if (name == null || name.isEmpty) continue;
          final w = r.d(41, 1);
          // The family of a TrueType font, and flags of its face.
          final face = r.acadXdata
              .where((t) => t.code == 1000)
              .map((t) => unescapeDxfString(t.value).trim())
              .firstOrNull;
          final flags = switch (r.acadXdata
              .where((t) => t.code == 1071)
              .firstOrNull) {
            final t? => toInt(t.value, 0),
            null => 0,
          };
          final isShx = (r.s(3) ?? '').toLowerCase().endsWith('.shx');
          _styles[name] = CadTextStyle(
            name,
            font: r.s(3) ?? '',
            bigFont: r.s(4) ?? '',
            height: r.d(40),
            widthFactor: w == 0 ? 1 : w,
            oblique: r.d(50) * degToRad,
            typeface: isShx ? '' : face ?? '',
            bold: !isShx && flags & 0x2000000 != 0,
            italic: !isShx && flags & 0x1000000 != 0,
          );
          if (r.handle case final h?) _styleByHandle[h] = name;
        case 'DIMSTYLE':
          _dimStyleRecs.add(r);
        case 'VPORT':
          _readModelView(r);
        case 'VIEW' || 'UCS':
          _omit(r.type);
        case 'BLOCK_RECORD':
          final h = r.handle, name = r.s(2);
          if (h != null && name != null) _recordNames[h] = name;
      }
    }
  }

  void _readLayer(_Rec r) {
    final name = r.s(2);
    if (name == null || name.isEmpty) return;
    final flags = r.i(70);
    final aci = r.i(62, 7);
    CadColor color = aci.abs() >= 1 && aci.abs() <= 255
        ? CadIndexColor(aci.abs())
        : const CadIndexColor(7);
    if (r.has(420)) color = CadTrueColor(r.i(420) & 0xFFFFFF);
    _layers[name] = CadLayer(
      name,
      color: color,
      linetype: r.s(6) ?? 'Continuous',
      lineweight: r.i(370, CadLineweight.byDefault),
      opacity: r.layerOpacity,
      on: aci >= 0,
      frozen: flags & 1 != 0,
      locked: flags & 4 != 0,
      plottable: r.i(290, 1) != 0,
    );
    if (r.handle case final h?) _layerByHandle[h] = name;
  }

  // --------------------------------------------------------------- blocks

  void _readBlocks(List<_Rec> recs) {
    var k = 0;
    while (k < recs.length) {
      final r = recs[k++];
      if (r.type != 'BLOCK') continue;
      final name = r.s(2) ?? r.s(3) ?? '';
      final flags = r.i(70);
      if (r.owner case final o?) _recordNames.putIfAbsent(o, () => name);
      final body = <_Rec>[];
      while (k < recs.length &&
          recs[k].type != 'ENDBLK' &&
          recs[k].type != 'BLOCK') {
        body.add(recs[k++]);
      }
      if (k < recs.length && recs[k].type == 'ENDBLK') k++;
      final upper = name.toUpperCase();
      final entities = _convertAll(body);
      if (upper == '*MODEL_SPACE' || upper == r'$MODEL_SPACE') {
        _model.addAll(entities);
        continue;
      }
      if (_blockDefs.any((b) => b.name.toUpperCase() == upper)) {
        _warn('duplicate block definition "$name"; keeping both contents');
      } else {
        _blockDefs.add(_BlockDef(name, r.p(10), flags, r.s(1) ?? ''));
      }
      (_contents[upper] ??= []).addAll(entities);
    }
  }

  // ------------------------------------------------------------- entities

  void _readEntitySection(List<_Rec> recs) {
    for (final ent in _group(recs)) {
      final owner = _recordNames[ent.rec.owner ?? ''];
      final upper = owner?.toUpperCase();
      final List<CadEntity> target;
      // Only model space and a paper space live in ENTITIES, so an owner
      // naming anything else is broken (LibreDWG's R14 output names the
      // model space record "*U") and the paper-space flag decides.
      if (upper != null && upper.startsWith('*PAPER_SPACE')) {
        target = _contents[upper] ??= [];
      } else if (ent.rec.i(67) == 1) {
        target = _contents['*PAPER_SPACE'] ??= [];
      } else {
        target = _model;
      }
      target.addAll(_convert(ent));
    }
  }

  /// Attaches VERTEX/ATTRIB records (and their SEQEND) to their parent.
  List<_Ent> _group(List<_Rec> recs) {
    final out = <_Ent>[];
    var k = 0;
    while (k < recs.length) {
      final e = _Ent(recs[k++]);
      out.add(e);
      final follower = switch (e.rec.type) {
        'POLYLINE' => 'VERTEX',
        'INSERT' => 'ATTRIB',
        _ => null,
      };
      if (follower == null) continue;
      while (k < recs.length && recs[k].type == follower) {
        e.followers.add(recs[k++]);
      }
      if (k < recs.length && recs[k].type == 'SEQEND') k++;
    }
    return out;
  }

  List<CadEntity> _convertAll(List<_Rec> recs) => [
    for (final e in _group(recs)) ..._convert(e),
  ];

  static void _count(Map<String, int> m, String type, [int n = 1]) =>
      m[type] = (m[type] ?? 0) + n;

  void _omit(String type, [int n = 1]) => _count(_omitted, type, n);
  void _simplify(String type) => _count(_simplified, type);

  void _skip(String type) {
    _count(_undrawn, type);
    _omit(type);
  }

  /// Objects behind something a user made or sees, and that the model
  /// leaves out. Others (dictionaries, material and visual style tables)
  /// are in every file, so listing them would only be noise.
  static const _lostObjects = {
    'GROUP',
    'FIELD',
    'ACAD_EVALUATION_GRAPH', // dynamic blocks
  };

  /// True when [r] has properties its model entity lacks.
  bool _losesDetail(_Rec r) {
    if (r.hasThickness ?? (r.d(39) != 0)) return true; // thickness
    bool on(int code, int bits) => r.i(code) & bits != 0;
    return switch (r.type) {
      'TEXT' => r.i(71) != 0, // drawn backwards or upside down
      'MTEXT' =>
        r.d(44, 1) != 1 || // line spacing
            r.i(90) != 0 || // background fill
            r.embedded.any((t) => t.code == 71 && toInt(t.value, 0) != 0),
      'ATTRIB' || 'ATTDEF' => r.embedded.isNotEmpty, // several lines
      'LWPOLYLINE' => on(70, 128), // linetype through the vertices
      // Curve-fit, splined and meshed polylines become what they draw.
      'POLYLINE' => on(70, 2 | 4 | 16 | 64 | 128),
      // A gradient.
      'HATCH' => on(450, 1),
      _ => false,
    };
  }

  /// The [CadOpacity] in a stored transparency, whose top byte is its kind.
  static int _opacityFrom(int v) => switch (v >> 24 & 0xFF) {
    1 => CadOpacity.byBlock,
    2 => v & 0xFF,
    _ => CadOpacity.byLayer,
  };

  CadEntityProps _props(_Rec r) {
    String? layer, lt, aciStr, rgbStr, lwStr, opStr, scaleStr, visStr, thickStr;
    final tags = r.tags;
    for (var k = 0; k < tags.length; k++) {
      final t = tags[k];
      switch (t.code) {
        case 8:
          layer ??= t.value;
        case 6:
          lt ??= t.value;
        case 39:
          thickStr ??= t.value;
        case 62:
          aciStr ??= t.value;
        case 420:
          rgbStr ??= t.value;
        case 370:
          lwStr ??= t.value;
        case 440:
          opStr ??= t.value;
        case 48:
          scaleStr ??= t.value;
        case 60:
          visStr ??= t.value;
      }
    }
    r.hasThickness = thickStr != null && toDouble(thickStr, 0) != 0;
    CadColor color;
    final aci = aciStr == null ? 256 : toInt(aciStr, 256);
    if (rgbStr != null) {
      color = CadTrueColor(toInt(rgbStr, 0) & 0xFFFFFF);
    } else if (aci == 0) {
      color = CadColor.byBlock;
    } else if (aci.abs() >= 1 && aci.abs() <= 255) {
      color = CadIndexColor(aci.abs());
    } else {
      color = CadColor.byLayer;
    }
    final decodedLt = lt == null ? null : unescapeDxfString(lt);
    return CadEntityProps(
      layer: layer == null ? '0' : unescapeDxfString(layer),
      color: color,
      linetype: switch (decodedLt?.toUpperCase()) {
        null || 'BYLAYER' => CadLinetypeRef.byLayer,
        'BYBLOCK' => CadLinetypeRef.byBlock,
        _ => CadLinetypeRef.named(decodedLt!),
      },
      linetypeScale: scaleStr == null ? 1 : toDouble(scaleStr, 1),
      lineweight: lwStr == null
          ? CadLineweight.byLayer
          : toInt(lwStr, CadLineweight.byLayer),
      opacity: opStr == null
          ? CadOpacity.byLayer
          : _opacityFrom(toInt(opStr, 0)),
      visible: visStr == null ? true : toInt(visStr, 0) != 1,
    );
  }

  List<CadEntity> _convert(_Ent ent) {
    final r = ent.rec;
    final out = _entities(ent);
    if (out.isNotEmpty) {
      if (r.foreignXdata) _omit('XDATA');
      if (_losesDetail(r)) _simplify(r.type);
      final followers = ent.followers;
      for (var i = 0; i < followers.length; i++) {
        final x = followers[i];
        if (x.foreignXdata) _omit('XDATA');
        if (_losesDetail(x)) _simplify(x.type);
      }
    }
    if (_keepHandles || _drawOrders.isNotEmpty) {
      if (r.handle case final h?) {
        for (final e in out) {
          _entityHandles[e] = h;
        }
      }
    }
    return out;
  }

  List<CadEntity> _entities(_Ent ent) {
    final r = ent.rec;
    final p = _props(r);
    switch (r.type) {
      case 'LINE':
      case '3DLINE': // R10 and older
        String? x0, y0, z0, x1, y1, z1;
        final tags = r.tags;
        for (var k = 0; k < tags.length; k++) {
          final t = tags[k];
          switch (t.code) {
            case 10:
              x0 ??= t.value;
            case 20:
              y0 ??= t.value;
            case 30:
              z0 ??= t.value;
            case 11:
              x1 ??= t.value;
            case 21:
              y1 ??= t.value;
            case 31:
              z1 ??= t.value;
          }
        }
        return [
          CadLine(
            p,
            start: x0 == null && y0 == null
                ? CadVec3.zero
                : CadVec3(
                    x0 == null ? 0 : toDouble(x0, 0),
                    y0 == null ? 0 : toDouble(y0, 0),
                    z0 == null ? 0 : toDouble(z0, 0),
                  ),
            end: x1 == null && y1 == null
                ? CadVec3.zero
                : CadVec3(
                    x1 == null ? 0 : toDouble(x1, 0),
                    y1 == null ? 0 : toDouble(y1, 0),
                    z1 == null ? 0 : toDouble(z1, 0),
                  ),
          ),
        ];
      case 'POINT':
        return [CadPoint(p, position: r.p(10))];
      case 'CIRCLE':
        String? cx, cy, cz, rad, nx, ny, nz;
        final tags = r.tags;
        for (var k = 0; k < tags.length; k++) {
          final t = tags[k];
          switch (t.code) {
            case 10:
              cx ??= t.value;
            case 20:
              cy ??= t.value;
            case 30:
              cz ??= t.value;
            case 40:
              rad ??= t.value;
            case 210:
              nx ??= t.value;
            case 220:
              ny ??= t.value;
            case 230:
              nz ??= t.value;
          }
        }
        return [
          CadCircle(
            p,
            center: cx == null && cy == null
                ? CadVec3.zero
                : CadVec3(
                    cx == null ? 0 : toDouble(cx, 0),
                    cy == null ? 0 : toDouble(cy, 0),
                    cz == null ? 0 : toDouble(cz, 0),
                  ),
            radius: rad == null ? 0 : toDouble(rad, 0),
            normal: nx == null && ny == null
                ? CadVec3.unitZ
                : CadVec3(
                    nx == null ? 0 : toDouble(nx, 0),
                    ny == null ? 0 : toDouble(ny, 0),
                    nz == null ? 0 : toDouble(nz, 0),
                  ),
          ),
        ];
      case 'ARC':
        String? cx, cy, cz, rad, a0, a1, nx, ny, nz;
        final tags = r.tags;
        for (var k = 0; k < tags.length; k++) {
          final t = tags[k];
          switch (t.code) {
            case 10:
              cx ??= t.value;
            case 20:
              cy ??= t.value;
            case 30:
              cz ??= t.value;
            case 40:
              rad ??= t.value;
            case 50:
              a0 ??= t.value;
            case 51:
              a1 ??= t.value;
            case 210:
              nx ??= t.value;
            case 220:
              ny ??= t.value;
            case 230:
              nz ??= t.value;
          }
        }
        return [
          CadArc(
            p,
            center: cx == null && cy == null
                ? CadVec3.zero
                : CadVec3(
                    cx == null ? 0 : toDouble(cx, 0),
                    cy == null ? 0 : toDouble(cy, 0),
                    cz == null ? 0 : toDouble(cz, 0),
                  ),
            radius: rad == null ? 0 : toDouble(rad, 0),
            startAngle: (a0 == null ? 0 : toDouble(a0, 0)) * degToRad,
            endAngle: (a1 == null ? 0 : toDouble(a1, 0)) * degToRad,
            normal: nx == null && ny == null
                ? CadVec3.unitZ
                : CadVec3(
                    nx == null ? 0 : toDouble(nx, 0),
                    ny == null ? 0 : toDouble(ny, 0),
                    nz == null ? 0 : toDouble(nz, 0),
                  ),
          ),
        ];
      case 'ELLIPSE':
        return [
          CadEllipse(
            p,
            center: r.p(10),
            majorAxis: r.p(11),
            ratio: r.d(40, 1),
            startParam: r.d(41),
            endParam: r.d(42, 2 * math.pi),
            normal: r.p(210, CadVec3.unitZ),
          ),
        ];
      case 'SOLID':
      case 'TRACE':
        final c = [for (var k = 10; k < 13; k++) r.p(k)];
        c.add(r.has(13) ? r.p(13) : c[2]);
        return [CadSolid(p, corners: c, normal: r.p(210, CadVec3.unitZ))];
      case '3DFACE':
        String? x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3, hid;
        final tags = r.tags;
        for (var k = 0; k < tags.length; k++) {
          final t = tags[k];
          switch (t.code) {
            case 10:
              x0 ??= t.value;
            case 20:
              y0 ??= t.value;
            case 30:
              z0 ??= t.value;
            case 11:
              x1 ??= t.value;
            case 21:
              y1 ??= t.value;
            case 31:
              z1 ??= t.value;
            case 12:
              x2 ??= t.value;
            case 22:
              y2 ??= t.value;
            case 32:
              z2 ??= t.value;
            case 13:
              x3 ??= t.value;
            case 23:
              y3 ??= t.value;
            case 33:
              z3 ??= t.value;
            case 70:
              hid ??= t.value;
          }
        }
        CadVec3 pt(String? x, String? y, String? z) => x == null && y == null
            ? CadVec3.zero
            : CadVec3(
                x == null ? 0 : toDouble(x, 0),
                y == null ? 0 : toDouble(y, 0),
                z == null ? 0 : toDouble(z, 0),
              );
        final c2 = pt(x2, y2, z2);
        return [
          CadFace(
            p,
            corners: [
              pt(x0, y0, z0),
              pt(x1, y1, z1),
              c2,
              x3 != null ? pt(x3, y3, z3) : c2,
            ],
            hiddenEdges: hid == null ? 0 : toInt(hid, 0),
          ),
        ];
      case 'LWPOLYLINE':
        return [_lwpolyline(r, p)];
      case 'POLYLINE':
        return _polyline(ent, p);
      case 'SPLINE':
        final weights = r.doubles(41);
        return [
          CadSpline(
            p,
            degree: r.i(71, 3),
            knots: r.doubles(40),
            controlPoints: r.points(10),
            weights: weights,
            fitPoints: r.points(11),
            startTangent: r.has(12) ? r.p(12) : null,
            endTangent: r.has(13) ? r.p(13) : null,
            closed: r.i(70) & 1 != 0,
          ),
        ];
      case 'TEXT':
        return [_text(r, p, attrib: false)];
      case 'MTEXT':
        return [_mtext(r, p)];
      case 'INSERT':
        return [_insert(ent, p)];
      case 'DIMENSION':
        final e = _dimension(r, p);
        // AutoCAD draws a dimension from its anonymous *D block (WCS).
        final block = r.s(2) ?? '';
        if (block.isEmpty && e.measurement == null) {
          _skip('DIMENSION (no block)');
          return const [];
        }
        _dimensionBlocks[e] = block;
        if (r.sheetLinks.isNotEmpty) _sheetLinks[e] = r.sheetLinks;
        return [e];
      case 'VIEWPORT':
        return [_viewport(r, p)];
      case 'HATCH':
        return [_hatch(r, p)];
      case 'LEADER':
        return [_leader(r, p)];
      case 'MULTILEADER' || 'MLEADER':
        final out = _multiLeader(r, p).toEntities();
        // Saved as the leaders and the note it looks like.
        if (out.isEmpty) {
          _skip('MULTILEADER');
        } else {
          _simplify('MULTILEADER');
        }
        return out;
      case 'ACAD_TABLE':
        // Drawn, like a dimension, from an anonymous block (*T).
        final block = r.s(2);
        if (block == null || block.isEmpty) {
          _skip('ACAD_TABLE (no block)');
          return const [];
        }
        _simplify(r.type);
        final along = r.p(11, const CadVec3(1, 0, 0)).normalized();
        final normal = r.p(210, CadVec3.unitZ);
        // The rotation is only given as a direction. The block may have been
        // drawn with it already, which its text shows.
        final turned = (_contents[block.toUpperCase()] ?? const []).any(
          (e) => e is CadMText && e.xAxis.normalized().dot(along) > 0.999,
        );
        final dir = turned ? const CadVec3(1, 0) : wcsToOcs(normal, along);
        return [
          CadInsert(
            p,
            block: block,
            position: r.p(10),
            rotation: math.atan2(dir.y, dir.x),
            normal: normal,
          ),
        ];
      case 'IMAGE':
        return [_image(r, p)];
      case 'RAY' || 'XLINE':
        return [
          CadRay(
            p,
            start: r.p(10),
            direction: r.p(11, const CadVec3(1, 0, 0)),
            bothWays: r.type == 'XLINE',
          ),
        ];
      case 'WIPEOUT':
        return [
          CadWipeout(
            p,
            boundary: CadWipeout.imageBoundary(
              position: r.p(10),
              u: r.p(11, const CadVec3(1, 0, 0)),
              v: r.p(12, const CadVec3(0, 1, 0)),
              width: r.d(13, 1),
              height: r.d(23, 1),
              clip: r.i(280, 1) != 0 ? r.points(14) : const [],
            ),
            frame: _wipeoutFrames,
          ),
        ];
      case 'MLINE':
        final m = _mline(r, p);
        if (m.vertices.isEmpty) {
          _skip(r.type);
          return const [];
        }
        return [m];
      case 'TOLERANCE':
        return [_tolerance(r, p)];
      case 'ATTDEF':
        return [_attdef(r)];
      case 'SEQEND':
      case 'ENDBLK':
        return const [];
      default:
        _skip(r.type);
        return const [];
    }
  }

  CadPolyline _lwpolyline(_Rec r, CadEntityProps p) {
    final verts = <_Vtx>[];
    var cw = 0.0;
    for (final t in r.tags) {
      final last = verts.isEmpty ? null : verts.last;
      switch (t.code) {
        case 10:
          verts.add(_Vtx(toDouble(t.value, 0), 0));
        case 20:
          last?.y = toDouble(t.value, 0);
        case 40:
          last?.sw = toDouble(t.value, 0);
        case 41:
          last?.ew = toDouble(t.value, 0);
        case 42:
          last?.bulge = toDouble(t.value, 0);
        case 43:
          cw = toDouble(t.value, 0);
      }
    }
    final flags = r.i(70);
    return CadPolyline(
      p,
      vertices: [
        for (final v in verts)
          CadPolylineVertex(
            v.x,
            v.y,
            bulge: v.bulge,
            startWidth: v.sw ?? cw,
            endWidth: v.ew ?? cw,
          ),
      ],
      closed: flags & 1 != 0,
      elevation: r.d(38),
      constantWidth: cw,
      normal: r.p(210, CadVec3.unitZ),
    );
  }

  List<CadEntity> _polyline(_Ent ent, CadEntityProps p) {
    final r = ent.rec;
    final flags = r.i(70);
    final verts = ent.followers;
    if (flags & 64 != 0) return _pface(verts, p);
    if (flags & 16 != 0) return _mesh(verts, p, flags, r.i(71), r.i(72));
    final splined = flags & 4 != 0;
    final used = [
      for (final v in verts)
        if (v.i(70) & 16 == 0 && (!splined || v.i(70) & 8 != 0)) v,
    ];
    if (flags & 8 != 0) {
      return [
        CadPolyline(
          p,
          vertices: [
            for (final v in used)
              CadPolylineVertex(v.d(10), v.d(20), z: v.d(30)),
          ],
          closed: flags & 1 != 0,
          is3d: true,
        ),
      ];
    }
    final sw = r.d(40), ew = r.d(41);
    return [
      CadPolyline(
        p,
        vertices: [
          for (final v in used)
            CadPolylineVertex(
              v.d(10),
              v.d(20),
              bulge: v.d(42),
              startWidth: v.has(40) ? v.d(40) : sw,
              endWidth: v.has(41) ? v.d(41) : ew,
            ),
        ],
        closed: flags & 1 != 0,
        elevation: r.d(30),
        normal: r.p(210, CadVec3.unitZ),
      ),
    ];
  }

  List<CadEntity> _pface(List<_Rec> verts, CadEntityProps p) {
    final pts = <CadVec3>[];
    final faces = <List<int>>[];
    for (final v in verts) {
      final f = v.i(70);
      if (f & 128 != 0 && f & 64 == 0) {
        faces.add([for (var k = 71; k <= 74; k++) v.i(k)]);
      } else {
        pts.add(v.p(10));
      }
    }
    final out = <CadEntity>[];
    for (final f in faces) {
      final idx = f.where((i) => i != 0).toList();
      if (idx.length < 3 || idx.any((i) => i.abs() > pts.length)) continue;
      final corners = [for (final i in idx) pts[i.abs() - 1]];
      while (corners.length < 4) {
        corners.add(corners.last);
      }
      var hidden = 0;
      for (var e = 0; e < idx.length; e++) {
        if (idx[e] < 0) hidden |= 1 << e;
      }
      out.add(CadFace(p, corners: corners, hiddenEdges: hidden));
    }
    return out;
  }

  List<CadEntity> _mesh(
    List<_Rec> verts,
    CadEntityProps p,
    int flags,
    int m,
    int n,
  ) {
    final pts = [for (final v in verts) v.p(10)];
    if (m <= 0 || n <= 0 || m > pts.length || n > pts.length) return const [];
    if (pts.length < m * n) return const [];
    CadPolylineVertex vx(CadVec3 q) => CadPolylineVertex(q.x, q.y, z: q.z);
    return [
      for (var i = 0; i < m; i++)
        CadPolyline(
          p,
          vertices: [for (var j = 0; j < n; j++) vx(pts[i * n + j])],
          closed: flags & 32 != 0,
          is3d: true,
        ),
      for (var j = 0; j < n; j++)
        CadPolyline(
          p,
          vertices: [for (var i = 0; i < m; i++) vx(pts[i * n + j])],
          closed: flags & 1 != 0,
          is3d: true,
        ),
    ];
  }

  CadText _text(_Rec r, CadEntityProps p, {required bool attrib}) {
    final w = r.d(41, 1);
    return CadText(
      p,
      text: unescapeDxfString(uncaretDxfString(r.raw(1) ?? '')),
      position: r.p(10),
      alignPoint: r.has(11) ? r.p(11) : null,
      height: r.d(40),
      rotation: r.d(50) * degToRad,
      widthFactor: w == 0 ? 1 : w,
      oblique: r.d(51) * degToRad,
      hAlign: CadTextHAlign.values[r.i(72).clamp(0, 5)],
      vAlign: CadTextVAlign.values[r.i(attrib ? 74 : 73).clamp(0, 3)],
      style: r.s(7) ?? 'Standard',
      normal: r.p(210, CadVec3.unitZ),
    );
  }

  CadAttribute _attribute(_Rec r) {
    final t = _text(r, _props(r), attrib: true);
    final flags = r.i(70);
    return CadAttribute(
      t.props,
      tag: r.s(2) ?? '',
      hidden: flags & 1 != 0,
      constant: flags & 2 != 0,
      verify: flags & 4 != 0,
      preset: flags & 8 != 0,
      text: t.text,
      position: t.position,
      alignPoint: t.alignPoint,
      height: t.height,
      rotation: t.rotation,
      widthFactor: t.widthFactor,
      oblique: t.oblique,
      hAlign: t.hAlign,
      vAlign: t.vAlign,
      style: t.style,
      normal: t.normal,
    );
  }

  CadAttributeDefinition _attdef(_Rec r) {
    final a = _attribute(r);
    if (r.handle case final h?) _attdefByHandle[h] = a;
    return CadAttributeDefinition.of(a, prompt: r.s(3) ?? '');
  }

  /// The style [name], or AutoCAD's defaults when there is none.
  CadDimStyle _dimStyle(String name) =>
      _dimStyles.putIfAbsent(name.toUpperCase(), () {
        final upper = name.toUpperCase();
        final r = _dimStyleRecs
            .where((s) => s.s(2)?.toUpperCase() == upper)
            .firstOrNull;
        return CadDimStyle(
          r?.s(2) ?? name,
          r == null
              ? const {}
              : {...dimValues(r.tags), ..._dimRecords((c) => r.raw(c))},
        );
      });

  /// The text style and blocks a dimension style names by handle, where
  /// [raw] gives its groups. A block without a name is the usual arrowhead.
  Map<int, Object> _dimRecords(String? Function(int code) raw) => {
    for (var code = CadDimVar.textStyle; code <= CadDimVar.block2; code++)
      if (raw(code)?.trim().toUpperCase() case final h?)
        if (code != CadDimVar.textStyle)
          code: _recordNames[h] ?? ''
        else
          code: ?_styleByHandle[h],
  };

  /// The style of [r], a dimension or leader, with its own overrides.
  CadDimStyle _ownDimStyle(_Rec r) {
    final own = _dimOverrides(r.acadXdata);
    return _dimStyle(r.s(3) ?? 'Standard').withValues({
      ...dimValues([for (final o in own.entries) DxfTag(o.key, o.value)]),
      ..._dimRecords((c) => own[c]),
    });
  }

  CadDimension _dimension(_Rec r, CadEntityProps p) {
    final flags = r.i(70);
    final type = flags & 7;
    final kind = CadDimensionKind.values[type > 6 ? 0 : type];
    final normal = r.p(210, CadVec3.unitZ);
    return CadDimension(
      p,
      kind: kind,
      points: !r.has(10) && !r.has(13)
          ? const []
          : switch (kind) {
              CadDimensionKind.linear ||
              CadDimensionKind.aligned => [r.p(13), r.p(14), r.p(10)],
              CadDimensionKind.angularLines => [
                r.p(13),
                r.p(14),
                r.p(15),
                r.p(10),
                ocsToWcs(normal, r.p(16)),
              ],
              CadDimensionKind.diameter => [r.p(15), r.p(10)],
              CadDimensionKind.radius => [r.p(10), r.p(15)],
              CadDimensionKind.angularPoints => [
                r.p(15),
                r.p(13),
                r.p(14),
                r.p(10),
              ],
              CadDimensionKind.ordinate => [r.p(10), r.p(13), r.p(14)],
            },
      angle: r.d(50) * degToRad,
      oblique: r.d(52) * degToRad,
      text: r.s(1) ?? '',
      textPosition: r.has(11) ? ocsToWcs(normal, r.p(11)) : null,
      textMoved: flags & 128 != 0,
      textRotation: r.d(53) * degToRad,
      // Stored as the turn from the user's X axis to the object's.
      horizontal: -r.d(51) * degToRad,
      alongX: flags & 64 != 0,
      leaderLength: r.d(40),
      style: _ownDimStyle(r),
      normal: normal,
    );
  }

  CadLeader _leader(_Rec r, CadEntityProps p) {
    final style = _ownDimStyle(r);
    final horizontal = r.p(211, const CadVec3(1, 0, 0));
    final splined = r.i(72) == 1;
    var vertices = r.points(10);
    final width = r.d(41);
    final underlined =
        r.i(73, 3) == 0 &&
        !splined &&
        width > 0 &&
        style.flag(CadDimVar.textAbove);
    if (underlined) {
      vertices = CadLeader.underNote(
        vertices,
        horizontal,
        width + style.number(CadDimVar.gap) * style.scale,
        // The reference says 1 is the same direction; AutoCAD means the
        // opposite.
        backwards: r.i(74) == 1,
      );
    }
    final leader = CadLeader(
      CadMultiLeader.colored(p, style.color(CadDimVar.lineColor)),
      vertices: vertices,
      arrow: r.i(71, 1) != 0,
      splined: splined,
      style: r.s(3) ?? 'Standard',
      normal: r.p(210, CadVec3.unitZ),
      horizontal: horizontal,
      arrowSize: style.arrowSize * style.scale,
      arrowBlock: style.string(CadDimVar.leaderBlock),
      underlined: underlined && r.points(10).length > 1,
    );
    if (_noteOf(r) case final note when note != 0) _leaderNotes[leader] = note;
    return leader;
  }

  static int _noteOf(_Rec r) =>
      int.tryParse(r.raw(340)?.trim() ?? '', radix: 16) ?? 0;

  /// Gives the leaders in [entities] the notes that the file says they lead
  /// to.
  void _linkLeaders(List<CadEntity> entities) {
    if (_leaderNotes.isEmpty) return;
    final byHandle = {
      for (final e in entities)
        if (CadLeader.canBeNote(e))
          if (_entityHandles[e] case final h?) int.tryParse(h, radix: 16): e,
    };
    for (final (i, l) in entities.indexed) {
      if (l is! CadLeader) continue;
      final handle = _leaderNotes[l];
      if (handle == null) continue;
      final note = byHandle[handle];
      if (note == null) {
        _simplify('LEADER');
      } else {
        entities[i] = l.withNote(note);
      }
    }
  }

  /// Dimension style overrides (`DSTYLE { 1070 code, value ... }`) by code.
  static Map<int, String> _dimOverrides(List<DxfTag> xdata) {
    final out = <int, String>{};
    var k = xdata.indexWhere(
      (t) => t.code == 1000 && t.value.trim().toUpperCase() == 'DSTYLE',
    );
    if (k < 0) return out;
    for (k += 2; k + 1 < xdata.length; k += 2) {
      final code = int.tryParse(xdata[k].value.trim());
      if (xdata[k].code != 1070 || code == null) break;
      out[code] = xdata[k + 1].value;
    }
    return out;
  }

  /// Colours of a multileader are stored as one 32-bit number, whose high
  /// byte is the kind.
  CadColor _packedColor(DxfTag t) {
    final v = toInt(t.value, -0x3F000000) & 0xFFFFFFFF;
    return switch (v >> 24) {
      0xC0 => CadColor.byLayer,
      0xC2 => CadTrueColor(v & 0xFFFFFF),
      0xC3 when v & 0xFF != 0 => CadIndexColor(v & 0xFF),
      _ => CadColor.byBlock,
    };
  }

  CadMultiLeader _multiLeader(_Rec r, CadEntityProps p) {
    // CONTEXT_DATA{ ... LEADER{ ... LEADER_LINE{ ... } } } nests records
    // that reuse each other's group codes, so split it by level.
    final own = <DxfTag>[], context = <DxfTag>[];
    final branches = <(List<DxfTag>, List<List<DxfTag>>)>[];
    final open = <List<DxfTag>>[own];
    for (final t in r.tags) {
      final v = t.value.trim();
      if (t.code == 300 && v == 'CONTEXT_DATA{') {
        open.add(context);
      } else if (t.code == 302 && v == 'LEADER{') {
        branches.add((<DxfTag>[], <List<DxfTag>>[]));
        open.add(branches.last.$1);
      } else if (t.code == 304 && v == 'LEADER_LINE{' && branches.isNotEmpty) {
        branches.last.$2.add([]);
        open.add(branches.last.$2.last);
      } else if ((t.code == 301 || t.code == 303 || t.code == 305) &&
          v == '}') {
        if (open.length > 1) open.removeLast();
      } else {
        open.last.add(t);
      }
    }
    _Rec rec(List<DxfTag> tags) => _Rec(r.type, tags, this);
    final e = rec(own), c = rec(context);
    CadColor color(_Rec x, int code) => switch (x._first(code)) {
      null => CadColor.byBlock,
      final t => _packedColor(t),
    };
    String? named(_Rec x, int code, Map<String, String> names) =>
        names[x.raw(code)?.trim().toUpperCase()];

    CadEntity? content;
    if (c.i(290) != 0) {
      content = CadMText(
        CadMultiLeader.colored(p, color(c, 90)),
        text: c.s(304) ?? '',
        position: c.p(12),
        height: c.d(41),
        xAxis: c.p(13, const CadVec3(1, 0, 0)),
        width: c.d(43) * c.d(40, 1),
        attachment: c.i(171, 1).clamp(1, 3),
        style: named(c, 340, _styleByHandle) ?? 'Standard',
        normal: c.p(11, CadVec3.unitZ),
      );
    } else if (c.i(296) != 0) {
      if (named(c, 341, _recordNames) case final block?) {
        final values = <(CadAttribute, String)>[];
        CadAttribute? def;
        for (final t in own) {
          if (t.code == 330) {
            def = _attdefByHandle[t.value.trim().toUpperCase()];
          } else if (t.code == 302 && def != null) {
            values.add((def, unescapeDxfString(t.value)));
            def = null;
          }
        }
        final upper = block.toUpperCase();
        content = multiLeaderBlock(
          CadMultiLeader.colored(p, color(c, 93)),
          block: block,
          blockBase:
              _blockDefs
                  .where((b) => b.name.toUpperCase() == upper)
                  .firstOrNull
                  ?.base ??
              CadVec3.zero,
          position: c.p(15),
          scale: c.p(16, const CadVec3(1, 1, 1)),
          rotation: c.d(46),
          normal: c.p(14, CadVec3.unitZ),
          values: values,
        );
      }
    }
    final type = e.i(170, 1);
    final linetype = named(e, 341, _ltypeByHandle);
    return CadMultiLeader(
      p,
      branches: [
        for (final (tags, lines) in branches)
          () {
            final b = rec(tags);
            return CadMultiLeaderBranch(
              end: b.p(10),
              direction: b.p(11, const CadVec3(1, 0, 0)),
              landing: b.d(40),
              vertical: b.i(271) == 1,
              lines: [
                for (final l in lines.map(rec))
                  // Bit 2: the line has a colour of its own.
                  (l.points(10), l.i(93) & 2 != 0 ? color(l, 92) : null),
              ],
            );
          }(),
      ],
      visibleLines: type != 0,
      splined: type == 2,
      landings: e.i(291, 1) != 0,
      lineColor: color(e, 91),
      linetype: switch (linetype?.toUpperCase()) {
        null || 'BYBLOCK' => CadLinetypeRef.byBlock,
        'BYLAYER' => CadLinetypeRef.byLayer,
        _ => CadLinetypeRef.named(linetype!),
      },
      lineweight: e.i(171, CadLineweight.byBlock),
      arrowSize: c.d(140, CadLeader.defaultArrowSize),
      arrowBlock: named(e, 342, _recordNames) ?? '',
      content: content,
    );
  }

  /// A colour from the tags of a multiline style: an index, maybe followed
  /// by its true colour.
  CadColor _styleColor(CadColor now, DxfTag t) {
    if (t.code == 420) return CadTrueColor(toInt(t.value, 0) & 0xFFFFFF);
    return switch (toInt(t.value, 256)) {
      0 => CadColor.byBlock,
      final aci when aci >= 1 && aci <= 255 => CadIndexColor(aci),
      _ => CadColor.byLayer,
    };
  }

  CadMLineStyle _mlineStyle(_Rec r) {
    final elements = <CadMLineElement>[];
    CadColor fill = CadColor.byLayer;
    double? offset;
    CadColor color = CadColor.byLayer;
    var linetype = CadLinetypeRef.byLayer;
    void flush() {
      if (offset case final o?) {
        elements.add(
          CadMLineElement(offset: o, color: color, linetype: linetype),
        );
      }
    }

    for (final t in r.tags) {
      switch (t.code) {
        case 49:
          flush();
          offset = toDouble(t.value, 0);
          color = CadColor.byLayer;
          linetype = CadLinetypeRef.byLayer;
        case 62 || 420:
          offset == null
              ? fill = _styleColor(fill, t)
              : color = _styleColor(color, t);
        case 6:
          final name = unescapeDxfString(t.value).trim();
          linetype = switch (name.toUpperCase()) {
            '' || 'BYLAYER' => CadLinetypeRef.byLayer,
            'BYBLOCK' => CadLinetypeRef.byBlock,
            _ => CadLinetypeRef.named(name),
          };
      }
    }
    flush();
    return CadMLineStyle(
      r.s(2) ?? 'Standard',
      description: r.s(3) ?? '',
      flags: r.i(70),
      fillColor: fill,
      startAngle: r.d(51, 90) * degToRad,
      endAngle: r.d(52, 90) * degToRad,
      elements: elements,
    );
  }

  CadMLine _mline(_Rec r, CadEntityProps p) {
    final vertices = <CadMLineVertex>[];
    // One point and two vectors per vertex, then the parameters of each
    // element: how many, and that many values.
    final at = [for (var k = 0; k < 9; k++) 0.0];
    var params = <List<double>>[];
    var open = false, fillCuts = false;
    void flush() {
      if (!open) return;
      CadVec3 v(int k) => CadVec3(at[k], at[k + 1], at[k + 2]);
      vertices.add(
        CadMLineVertex(v(0), direction: v(3), miter: v(6), params: params),
      );
      params = [];
    }

    for (final t in r.tags) {
      switch (t.code) {
        case 11:
          flush();
          open = true;
          at.fillRange(0, 9, 0);
          at[0] = toDouble(t.value, 0);
        case 21 || 31 || 12 || 22 || 32 || 13 || 23 || 33:
          at[(t.code % 10 - 1) * 3 + t.code ~/ 10 - 1] = toDouble(t.value, 0);
        case 74:
          params.add([]);
        case 41:
          if (params.isNotEmpty) params.last.add(toDouble(t.value, 0));
        case 42:
          fillCuts = true;
      }
    }
    flush();
    // Where a fill is cut isn't kept; it is drawn whole.
    if (fillCuts) _simplify(r.type);
    final name = r.s(2) ?? 'Standard';
    final flags = r.i(71, 1);
    return CadMLine(
      p,
      style:
          _mlineStyles['#${r.raw(340)?.trim().toUpperCase()}'] ??
          _mlineStyles[name.toUpperCase()] ??
          CadMLineStyle(name),
      vertices: vertices,
      scale: r.d(40, 1),
      justification: r.i(70),
      closed: flags & 2 != 0,
      startCap: flags & 4 == 0,
      endCap: flags & 8 == 0,
      normal: r.p(210, CadVec3.unitZ),
    );
  }

  CadTolerance _tolerance(_Rec r, CadEntityProps p) {
    final style = _ownDimStyle(r);
    return CadTolerance(
      p,
      text: uncaretDxfString(r.s(1) ?? ''),
      position: r.p(10),
      xAxis: r.p(11, const CadVec3(1, 0, 0)),
      normal: r.p(210, CadVec3.unitZ),
      style: r.s(3) ?? 'Standard',
      textHeight: style.textHeight * style.scale,
      gap: style.gap * style.scale,
      textStyle: style.textStyle,
      lineColor: style.color(CadDimVar.lineColor),
      textColor: style.color(CadDimVar.textColor),
    );
  }

  /// Puts [entities] in the order the drawing says they are drawn in: by
  /// handle, where some stand in for others.
  void _sortByDrawOrder(List<CadEntity> entities, _Rec table) {
    final order = <String, int>{};
    String? entity;
    for (final t in table.after('AcDbSortentsTable')) {
      if (t.code == 331) {
        entity = t.value.trim().toUpperCase();
      } else if (t.code == 5 && entity != null) {
        if (int.tryParse(t.value.trim(), radix: 16) case final h?) {
          order[entity] = h;
        }
        entity = null;
      }
    }
    sortByDrawOrder(entities, (e) {
      final h = _entityHandles[e];
      return h == null ? null : order[h] ?? int.tryParse(h, radix: 16);
    });
  }

  CadImage _image(_Rec r, CadEntityProps p) {
    final def = _imageDefs[r.raw(340)?.trim().toUpperCase()];
    if (def == null) _warn('an image has no file name');
    return CadImage(
      p,
      path: def?.s(1) ?? '',
      position: r.p(10),
      u: r.p(11, const CadVec3(1, 0, 0)),
      v: r.p(12, const CadVec3(0, 1, 0)),
      pixelWidth: r.d(13),
      pixelHeight: r.d(23),
      clip: r.points(14),
      clipped: r.i(280) != 0,
      displayFlags: r.i(70, 7),
      brightness: r.i(281, 50),
      contrast: r.i(282, 50),
      fade: r.i(283),
      frame: _imageFrames,
    );
  }

  CadMText _mtext(_Rec r, CadEntityProps p) {
    final b = StringBuffer();
    for (final t in r.tags) {
      if (t.code == 3) b.write(t.value);
    }
    b.write(r.raw(1) ?? '');
    final normal = r.p(210, CadVec3.unitZ);
    var xAxis = const CadVec3(1, 0, 0);
    if (r.has(11)) {
      xAxis = r.p(11);
    } else if (r.has(50)) {
      final a = r.d(50) * degToRad;
      xAxis = CadVec3(math.cos(a), math.sin(a));
    }
    return CadMText(
      p,
      text: unescapeDxfString(b.toString()),
      position: r.p(10),
      height: r.d(40),
      xAxis: xAxis,
      width: r.d(41),
      attachment: r.i(71, 1).clamp(1, 9),
      style: r.s(7) ?? 'Standard',
      normal: normal,
    );
  }

  CadInsert _insert(_Ent ent, CadEntityProps p) {
    final r = ent.rec;
    final cols = r.i(70, 1), rows = r.i(71, 1);
    final filter = _clips.remove(r.handle);
    final clip = filter == null ? const <CadVec3>[] : _clip(r, filter);
    if (filter != null && clip.isEmpty) _omit(filter.type);
    return CadInsert(
      p,
      block: r.s(2) ?? '',
      position: r.p(10),
      scale: CadVec3(r.d(41, 1), r.d(42, 1), r.d(43, 1)),
      rotation: r.d(50) * degToRad,
      // 16-bit in AutoCAD; more is damage and would take forever to draw.
      columns: cols.clamp(1, 32767),
      rows: rows.clamp(1, 32767),
      columnSpacing: r.d(44),
      rowSpacing: r.d(45),
      normal: r.p(210, CadVec3.unitZ),
      attributes: [for (final a in ent.followers) _attribute(a)],
      clip: clip,
    );
  }

  CadViewport _viewport(_Rec r, CadEntityProps p) {
    final center = r.p(10);
    final height = r.d(41);
    final hasView = r.has(45);
    var dir = r.p(16, CadVec3.unitZ);
    if (dir.length == 0) dir = CadVec3.unitZ;
    final viewport = CadViewport(
      p,
      center: center,
      width: r.d(40),
      height: height,
      viewCenter: hasView ? CadVec3(r.d(12), r.d(22)) : center,
      viewHeight: hasView ? r.d(45) : height,
      viewTarget: r.p(17),
      viewDirection: dir,
      twist: r.d(51) * degToRad,
      frozenLayers: [
        for (final t in r.tags)
          if (t.code == 331 || t.code == 341)
            ?_layerByHandle[t.value.trim().toUpperCase()],
      ],
      on: r.i(90) & 0x20000 == 0,
      locked: r.i(90) & 0x4000 != 0,
      style: _viewStyle(r),
      name: r.viewportName ?? '',
      layerLooks: _looksOf(r),
    );
    // Cut to the shape of another object.
    if (r.i(90) & 0x10000 != 0) {
      if (r.raw(340)?.trim().toUpperCase() case final shape?) {
        _viewportShapes[viewport] = shape;
      }
    }
    return viewport;
  }

  /// How a view shows parts: newer files name a visual style, older ones
  /// just have a number.
  CadViewStyle _viewStyle(_Rec r) =>
      r.viewStyle ??
      _visualStyles[r.raw(348)?.trim().toUpperCase()] ??
      CadViewStyle.ofRenderMode(r.i(281));

  /// How model space was last looked at. With the window split into tiles
  /// there is a record for each, and the first will do.
  void _readModelView(_Rec r) {
    if (_modelView != null || r.s(2)?.toUpperCase() != '*ACTIVE') return;
    final height = r.d(40), aspect = r.d(41);
    final direction = r.p(16, CadVec3.unitZ);
    if (!(height > 0) || direction.length == 0) return;
    _modelView = CadModelView(
      target: r.p(17),
      direction: direction,
      twist: r.d(51) * degToRad,
      center: CadVec3(r.d(12), r.d(22)),
      height: height,
      aspect: aspect > 0 ? aspect : 1.5,
      style: _viewStyle(r),
      perspective: r.i(71) & 1 != 0,
    );
  }

  /// Gives the viewports in [entities] the objects they are cut to.
  void _cutViewports(List<CadEntity> entities) {
    if (_viewportShapes.isEmpty) return;
    final byHandle = {for (final e in entities) ?_entityHandles[e]: e};
    final used = Set<CadEntity>.identity();
    for (final (i, v) in entities.indexed) {
      if (v is! CadViewport) continue;
      final shape = byHandle[_viewportShapes[v]];
      if (shape == null || !v.canBeCutTo(shape) || !used.add(shape)) {
        continue;
      }
      final cut = entities[i] = v.withBoundary(shape);
      if (_entityHandles[v] case final h?) _entityHandles[cut] = h;
    }
    entities.removeWhere(used.contains);
  }

  CadHatch _hatch(_Rec r, CadEntityProps p) {
    final c = _Cursor(r.tags, this);
    var elevation = 0.0, solid = false, name = '';
    var normal = CadVec3.unitZ;
    var nx = 0.0, ny = 0.0, nz = 1.0;
    while (!c.done) {
      final t = c.next();
      switch (t.code) {
        case 30:
          elevation = toDouble(t.value, 0);
        case 210:
          nx = toDouble(t.value, 0);
        case 220:
          ny = toDouble(t.value, 0);
        case 230:
          nz = toDouble(t.value, 1);
        case 2:
          name = unescapeDxfString(t.value);
        case 70:
          solid = toInt(t.value, 0) & 1 != 0;
      }
      if (t.code == 91) break;
    }
    normal = CadVec3(nx, ny, nz);
    final loops = <List<CadPolylineVertex>>[];
    final sources = <List<String>>[];
    // Every path starts with a 92 and the style (75) follows the last, so
    // the stored counts, which can be wrong, aren't needed.
    while (c.skipTo(92, before: 75)) {
      final flag = c.take(92) ?? 0;
      if (flag & 2 != 0) {
        c.take(72);
        c.take(73);
        final n = c.take(93) ?? 0;
        final loop = <CadPolylineVertex>[];
        for (var v = 0; v < n; v++) {
          final x = c.takeD(10), y = c.takeD(20);
          if (x == null || y == null) break;
          loop.add(CadPolylineVertex(x, y, bulge: c.takeD(42) ?? 0));
        }
        loops.add(loop);
      } else {
        loops.add(_edges(c));
      }
      final along = <String>[];
      if (c.take(97) != null) {
        while (c.peek == 330) {
          along.add(c.next().value.trim().toUpperCase());
        }
      }
      sources.add(along);
    }
    final lines = <CadHatchLine>[];
    double? angle, bx, by, ox, oy;
    var dashes = <double>[];
    void flush() {
      if (angle != null) {
        lines.add(
          CadHatchLine(
            angle: angle! * degToRad,
            base: CadVec3(bx ?? 0, by ?? 0),
            offset: CadVec3(ox ?? 0, oy ?? 0),
            dashes: dashes,
          ),
        );
      }
      angle = bx = by = ox = oy = null;
      dashes = [];
    }

    CadVec3? seed;
    var inLines = false;
    while (!c.done) {
      final t = c.next();
      if (t.code == 98) {
        final x = c.takeD(10), y = c.takeD(20);
        if (x != null && y != null && normal.isUnitZ) seed = CadVec3(x, y);
        break;
      }
      if (t.code == 78) inLines = true;
      if (!inLines) continue;
      final v = toDouble(t.value, 0);
      switch (t.code) {
        case 53:
          flush();
          angle = v;
        case 43:
          bx = v;
        case 44:
          by = v;
        case 45:
          ox = v;
        case 46:
          oy = v;
        case 49:
          dashes.add(v);
      }
    }
    flush();
    final hatch = CadHatch(
      p,
      loops: loops,
      solid: solid,
      pattern: name,
      patternLines: solid ? const [] : lines,
      elevation: elevation,
      normal: normal,
      seed: seed,
    );
    if (r.i(71) & 1 != 0) _hatchSources[hatch] = sources;
    return hatch;
  }

  /// Links the hatches in [entities] to the objects they follow. One whose
  /// objects aren't all there becomes a plain hatch.
  void _linkHatches(List<CadEntity> entities) {
    if (_hatchSources.isEmpty) return;
    final byHandle = {for (final e in entities) ?_entityHandles[e]: e};
    for (var i = 0; i < entities.length; i++) {
      final h = entities[i];
      if (h is! CadHatch) continue;
      final sources = _hatchSources[h];
      if (sources == null) continue;
      final handles = {for (final l in sources) ...l}.toList();
      final boundary = [for (final s in handles) ?byHandle[s]];
      if (handles.isEmpty ||
          boundary.length < handles.length ||
          !h.normal.isUnitZ) {
        _simplify('HATCH');
        continue;
      }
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
          for (final l in sources) [for (final s in l) handles.indexOf(s)],
        ],
        seed: h.seed,
      );
    }
  }

  /// Attaches dimensions to the objects that the file says they follow.
  void _linkDimensions() {
    if (_dimensionLinks.isEmpty) return;
    final sources = <String, List<String>>{};
    for (final r in _dimensionLinks) {
      if (r.s(330) case final dimension?) {
        sources[dimension.toUpperCase()] = [
          for (final t in r.tags)
            if (t.code == 331) t.value.trim().toUpperCase(),
        ];
      }
    }
    var linked = 0;
    for (final list in [_model, ..._contents.values]) {
      Map<String, CadEntity>? byHandle;
      for (final (i, d) in list.indexed) {
        if (d is! CadDimension) continue;
        final from = sources[_entityHandles[d]?.toUpperCase()];
        if (from == null) continue;
        byHandle ??= {
          for (final e in list) ?_entityHandles[e]?.toUpperCase(): e,
        };
        final next = d.attachedTo([for (final h in from) ?byHandle[h]]);
        if (next == null) continue;
        linked++;
        list[i] = next;
        if (_sheetLinks[d] case final more?) _sheetLinks[next] = more;
        if (_dimensionBlocks.remove(d) case final block?) {
          _dimensionBlocks[next] = block;
        }
      }
    }
    if (linked < _dimensionLinks.length) {
      _omit('DIMASSOC', _dimensionLinks.length - linked);
    }
  }

  /// Attaches dimensions on sheets to what they measure in the model, where
  /// that is still so.
  void _linkSheets() {
    if (_sheetLinks.isEmpty) return;
    Map<String, CadEntity> byHandle(List<CadEntity> list) => {
      for (final e in list) ?_entityHandles[e]?.toUpperCase(): e,
    };
    final model = byHandle(_model);
    for (final list in _contents.values) {
      Map<String, CadEntity>? sheet;
      for (final (i, d) in list.indexed) {
        final tags = _sheetLinks[d];
        if (tags == null || d is! CadDimension) continue;
        sheet ??= byHandle(list);
        final links = d.links.length == d.points.length
            ? [...d.links]
            : List<CadDimensionLink?>.filled(d.points.length, null);
        for (var k = 0; k + 2 < tags.length; k += 3) {
          final at = int.tryParse(tags[k].value.trim()) ?? -1;
          final v = sheet[tags[k + 1].value.trim().toUpperCase()];
          final e = model[tags[k + 2].value.trim().toUpperCase()];
          if (at < 0 || at >= links.length || e == null) continue;
          if (v is! CadViewport) continue;
          links[at] = CadDimensionLink.find(e, d.points[at], through: v);
        }
        if (links.nonNulls.isEmpty) continue;
        final next = list[i] = d.copyWith(links: links);
        if (_dimensionBlocks.remove(d) case final block?) {
          _dimensionBlocks[next] = block;
        }
      }
    }
  }

  /// An edge-defined hatch boundary, as one loop.
  List<CadPolylineVertex> _edges(_Cursor c) {
    final out = CadHatchPath();
    final add = out.add;
    final n = c.take(93) ?? 0;
    for (var k = 0; k < n && !c.done; k++) {
      final type = c.take(72);
      switch (type) {
        case 1:
          final ax = c.takeD(10) ?? 0, ay = c.takeD(20) ?? 0;
          final bx = c.takeD(11) ?? 0, by = c.takeD(21) ?? 0;
          add(ax, ay);
          add(bx, by);
        case 2:
          final cx = c.takeD(10) ?? 0, cy = c.takeD(20) ?? 0;
          final radius = c.takeD(40) ?? 0;
          final a0 = (c.takeD(50) ?? 0) * degToRad;
          final a1 = (c.takeD(51) ?? 0) * degToRad;
          final ccw = (c.take(73) ?? 1) != 0;
          out.addArc(cx, cy, radius, radius, 0, a0, a1, ccw: ccw);
        case 3:
          final cx = c.takeD(10) ?? 0, cy = c.takeD(20) ?? 0;
          final mx = c.takeD(11) ?? 0, my = c.takeD(21) ?? 0;
          final ratio = c.takeD(40) ?? 1;
          final a0 = (c.takeD(50) ?? 0) * degToRad;
          final a1 = (c.takeD(51) ?? 0) * degToRad;
          final ccw = (c.take(73) ?? 1) != 0;
          final len = math.sqrt(mx * mx + my * my);
          out.addArc(
            cx,
            cy,
            len,
            len * ratio,
            math.atan2(my, mx),
            a0,
            a1,
            ccw: ccw,
          );
        case 4:
          final degree = c.take(94) ?? 3;
          c.take(73); // rational
          c.take(74); // periodic
          final nk = c.take(95) ?? 0;
          final nc = c.take(96) ?? 0;
          final knots = <double>[];
          for (var i = 0; i < nk; i++) {
            final v = c.takeD(40);
            if (v == null) break;
            knots.add(v);
          }
          final ctrl = <CadVec3>[];
          final w = <double>[];
          for (var i = 0; i < nc; i++) {
            final x = c.takeD(10), y = c.takeD(20);
            if (x == null || y == null) break;
            ctrl.add(CadVec3(x, y));
            if (c.peek == 42) w.add(c.takeD(42)!);
          }
          final fit = <CadVec3>[];
          if (c.peek == 97) {
            final nf = c.take(97)!;
            for (var i = 0; i < nf; i++) {
              final x = c.takeD(11), y = c.takeD(21);
              if (x == null || y == null) break;
              fit.add(CadVec3(x, y));
            }
            for (final code in const [12, 22, 13, 23]) {
              c.takeD(code);
            }
          }
          for (final pt in evalSpline(degree, knots, ctrl, w, fit)) {
            add(pt.x, pt.y);
          }
        default:
          _warn('unknown hatch edge type $type');
          return out.vertices;
      }
    }
    return out.vertices;
  }

  /// The paper of a layout, from its plot settings.
  static CadPageSetup? _pageSetup(_Rec r) {
    // Paper without a name is what our writer puts down when it doesn't
    // know the sheet's size.
    if (r.raw(2) == 'none_device' && r.raw(4)?.trim() == '') return null;
    return CadPageSetup.fromPlotSettings(
      paperWidth: r.d(44),
      paperHeight: r.d(45),
      margins: [for (var code = 40; code <= 43; code++) r.d(code)],
      offsetX: r.d(46),
      offsetY: r.d(47),
      rotation: r.i(73),
      flags: r.i(70),
      plotType: r.i(74, 5),
      standardScale: r.i(75, 16),
      windowX0: r.d(48),
      windowY0: r.d(49),
      windowX1: r.d(140),
      windowY1: r.d(141),
    );
  }

  // ---------------------------------------------------------------- build

  CadDrawing _build() {
    for (final r in _drawOrders) {
      final owner = _Rec(r.type, r.after('AcDbSortentsTable'), this).owner;
      final upper = _recordNames[owner ?? '']?.toUpperCase();
      final entities = upper == '*MODEL_SPACE' ? _model : _contents[upper];
      if (entities == null) continue;
      // The first viewport of a layout is the sheet itself, whatever was
      // drawn or put behind since. It shows nothing.
      final sheet = entities.whereType<CadViewport>().firstOrNull;
      _sortByDrawOrder(entities, r);
      if (sheet != null) {
        entities
          ..removeWhere((e) => identical(e, sheet))
          ..insert(0, sheet);
      }
    }
    [_model, ..._contents.values].forEach(_linkHatches);
    _linkDimensions();
    [_model, ..._contents.values].forEach(_linkLeaders);
    _contents.values.forEach(_cutViewports);
    _linkSheets();
    final blocks = <String, CadBlock>{};
    final defined = <String>{};
    for (final b in _blockDefs) {
      final upper = b.name.toUpperCase();
      defined.add(upper);
      final solid = _solidOf(b.name, _contents[upper] ?? const []);
      blocks[b.name] = CadBlock(
        b.name,
        basePoint: b.base,
        entities: _contents[upper] ?? [],
        isXref: b.flags & 12 != 0,
        isOverlay: b.flags & 8 != 0,
        xrefPath: b.xrefPath,
        source: _sources[upper],
        readSurfaces: solid == null ? null : () => solid.surfaces,
        readHistory: solid == null || solid.history.isEmpty
            ? null
            : () => solid.history,
      );
    }
    // Paper space entities with no BLOCK definition (R12 files).
    for (final e in _contents.entries) {
      if (defined.contains(e.key)) continue;
      final name = e.key == '*PAPER_SPACE'
          ? '*Paper_Space'
          : _recordNames.values.where((n) => n.toUpperCase() == e.key).first;
      blocks[name] = CadBlock(name, entities: e.value);
    }

    final dimStyles = {
      for (final r in _dimStyleRecs)
        if (r.s(2) case final name? when name.isNotEmpty) name: _dimStyle(name),
    };

    final layouts = <CadLayout>[];
    for (final r in _layoutRecs) {
      final tail = _Rec(r.type, r.after('AcDbLayout'), this);
      final block = _recordNames[tail.owner ?? ''];
      if (block == null) {
        _warn('layout "${tail.s(1)}" has no block record');
        continue;
      }
      final isModel = block.toUpperCase() == '*MODEL_SPACE';
      final plot = keptPlotTags(
        r.tags.takeWhile(
          (t) => t.code != 100 || t.value.trim() != 'AcDbLayout',
        ),
      );
      if (isModel) {
        _data.modelPlot = plot;
        continue;
      }
      // Plot scale: 142 paper units per 143 drawing units; 72 is the
      // paper unit (0 inches, 1 millimetres).
      final paperUnits = r.i(72, 1);
      final num = r.d(142), den = r.d(143);
      double? perMm;
      // A sheet nobody has opened yet has paper of size 0 (44 by 45), and
      // its scale is just a default: 1:1 in inches, even in metric files.
      final setUp = r.d(44, 1) > 0 && r.d(45, 1) > 0;
      if (setUp && num > 0 && den > 0 && (paperUnits == 0 || paperUnits == 1)) {
        perMm = den / num / (paperUnits == 0 ? 25.4 : 1);
      }
      // The record and BLOCK may differ in case; a layout whose block was
      // never defined gets an empty sheet.
      final key =
          blocks.keys
              .where((n) => n.toUpperCase() == block.toUpperCase())
              .firstOrNull ??
          (blocks[block] = CadBlock(block)).name;
      final page = _pageSetup(
        _Rec(
          r.type,
          r.tags
              .takeWhile((t) => t.code != 100 || t.value.trim() != 'AcDbLayout')
              .toList(),
          this,
        ),
      );
      _data.layoutPlots.add((
        block: key,
        page: page,
        unitsPerMm: perMm,
        tags: plot,
      ));
      layouts.add(
        CadLayout(
          tail.s(1) ?? block,
          block: key,
          tabOrder: tail.i(71),
          unitsPerMm: perMm,
          page: page,
        ),
      );
    }
    if (_layoutRecs.isEmpty) {
      // R12/R14: no LAYOUT objects, but paper space should stay reachable.
      final ps = blocks.keys.where((n) => n.toUpperCase() == '*PAPER_SPACE');
      if (ps.isNotEmpty && blocks[ps.first]!.entities.isNotEmpty) {
        layouts.add(CadLayout('Layout1', block: ps.first, tabOrder: 1));
      }
    }
    layouts.sort((a, b) => a.tabOrder.compareTo(b.tabOrder));

    String? initial;
    if (_headerInt(r'$TILEMODE') == 0) {
      for (final l in layouts) {
        if (l.block.toUpperCase() == '*PAPER_SPACE') initial = l.name;
      }
    }

    final insunits = _headerInt(r'$INSUNITS') ?? 0;
    if (insunits < 0 || insunits >= CadUnits.values.length) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          r'$INSUNITS '
          '$insunits has no model equivalent; read as unitless',
        ),
      );
    }

    if (_undrawn.isNotEmpty) {
      final list = _undrawn.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'entity types not drawn yet: '
          '${list.map((e) => '${e.key} x${e.value}').join(', ')}',
        ),
      );
    }
    if (_badNumbers > 0) {
      _warn('$_badNumbers unreadable numbers were read as defaults');
    }

    final ltscale = toDouble(_headerString(r'$LTSCALE', 40) ?? '1', 1);
    final drawing = CadDrawing(
      format: CadFormat.dxf,
      version: _headerString(r'$ACADVER', 1) ?? '',
      layers: _layers,
      linetypes: _linetypes,
      textStyles: _styles,
      dimStyles: dimStyles,
      blocks: blocks,
      modelSpace: _model,
      layouts: layouts,
      diagnostics: _diag,
      units: insunits >= 0 && insunits < CadUnits.values.length
          ? CadUnits.values[insunits]
          : CadUnits.unitless,
      initialLayout: initial,
      modelView: _modelView,
      linetypeScale: ltscale > 0 ? ltscale : 1,
      codePage: CadCodePage.named(_headerString(r'$DWGCODEPAGE', 3) ?? ''),
      omitted: _omitted,
      simplified: _simplified,
      formatData: _data,
    );
    attachDimensionPictures(drawing, _dimensionBlocks);
    return drawing;
  }
}

/// Sequential tag reader for entities whose groups repeat (HATCH).
class _Cursor {
  _Cursor(this.tags, this.reader);
  final List<DxfTag> tags;
  final _DxfReader reader;
  var _k = 0;

  bool get done => _k >= tags.length;
  int? get peek => done ? null : tags[_k].code;
  DxfTag next() => tags[_k++];

  /// Moves to the next tag with [code]; false if [before] or the end comes
  /// first.
  bool skipTo(int code, {required int before}) {
    while (!done && peek != before) {
      if (peek == code) return true;
      _k++;
    }
    return false;
  }

  /// The next tag's integer value if it has [code].
  int? take(int code) {
    if (peek != code) return null;
    return reader.toInt(next().value, 0);
  }

  double? takeD(int code) {
    if (peek != code) return null;
    return reader.toDouble(next().value, 0);
  }
}

/// Samples a B-spline (de Boor); falls back to fit or control points.
List<CadVec3> evalSpline(
  int p,
  List<double> knots,
  List<CadVec3> ctrl,
  List<double> w,
  List<CadVec3> fit,
) {
  final n = ctrl.length;
  if (n < 2 || p < 1 || knots.length != n + p + 1) {
    return fit.isNotEmpty ? fit : ctrl;
  }
  final t0 = knots[p], t1 = knots[n];
  final samples = (n * 8).clamp(8, 400);
  final out = <CadVec3>[];
  for (var s = 0; s <= samples; s++) {
    final t = t0 + (t1 - t0) * s / samples;
    var span = p;
    while (span < n - 1 && t >= knots[span + 1]) {
      span++;
    }
    final xs = <double>[], ys = <double>[], ws = <double>[];
    for (var j = 0; j <= p; j++) {
      final idx = span - p + j;
      final wt = w.length == n ? w[idx] : 1.0;
      xs.add(ctrl[idx].x * wt);
      ys.add(ctrl[idx].y * wt);
      ws.add(wt);
    }
    for (var r = 1; r <= p; r++) {
      for (var j = p; j >= r; j--) {
        final i = span - p + j;
        final den = knots[i + p - r + 1] - knots[i];
        final a = den.abs() < 1e-12 ? 0.0 : (t - knots[i]) / den;
        xs[j] = (1 - a) * xs[j - 1] + a * xs[j];
        ys[j] = (1 - a) * ys[j - 1] + a * ys[j];
        ws[j] = (1 - a) * ws[j - 1] + a * ws[j];
      }
    }
    final ww = ws[p] == 0 ? 1.0 : ws[p];
    out.add(CadVec3(xs[p] / ww, ys[p] / ww));
  }
  return out;
}
