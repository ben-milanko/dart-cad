import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'dxf_common.dart';
import 'dxf_data.dart';
import 'insert_clip.dart';
import 'kept_solid.dart';
import 'sheet_views.dart';
import 'dxf_tags.dart';

/// Writes [drawing] as an AutoCAD 2000 (AC1015) ASCII DXF.
///
/// Every table, block record and layout AutoCAD needs is written, with
/// unique handles and owner (330) links. Names that AutoCAD would reject
/// are sanitised, and layers, linetypes, text styles and blocks that
/// entities reference but the drawing lacks are added with defaults.
///
/// Referenced drawings (xrefs) stay references: what was loaded from them
/// is not written.
///
/// The file replaces whatever it was read from: check [CadDrawing.omitted]
/// and [CadDrawing.simplified] before writing over the original.
///
/// What a layout shows of model space through a cropped reference (a DGN
/// sheet) is written as a viewport.
String writeDxf(CadDrawing drawing) =>
    const AsciiDecoder().convert(encodeDxf(drawing));

/// [writeDxf] as bytes. The text is pure ASCII (non-ASCII characters are
/// written as `\U+XXXX` escapes).
Uint8List encodeDxf(CadDrawing drawing) =>
    _DxfWriter(sheetViewsAsViewports(drawing)).encode();

/// Pre-encoded ASCII group-code lines (`  0\n`, ` 10\n`, ..., `1079\n`).
final List<Uint8List> _codeBytes = List.generate(1080, (c) {
  final s = '${c.toString().padLeft(3)}\n';
  final out = Uint8List(s.length);
  for (var i = 0; i < s.length; i++) {
    out[i] = s.codeUnitAt(i);
  }
  return out;
}, growable: false);

const _hexDigits = [
  0x30, 0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37, // 0..7
  0x38, 0x39, 0x41, 0x42, 0x43, 0x44, 0x45, 0x46, // 8..F
];

/// Scratch buffer for integer/hex formatting (single-threaded Dart isolate).
final _numScratch = Uint8List(24);

/// Tag writer for one section, writing pure ASCII directly to bytes so
/// [encodeDxf] avoids intermediate String/StringBuffer/ascii.encode copies.
class _Out {
  _Out([int capacity = 4096]) : _buf = Uint8List(capacity);

  Uint8List _buf;
  int _len = 0;

  void _ensure(int extra) {
    final need = _len + extra;
    if (need <= _buf.length) return;
    var cap = _buf.length * 2;
    while (cap < need) {
      cap *= 2;
    }
    _buf = Uint8List(cap)..setRange(0, _len, _buf);
  }

  void _writeCode(int code) {
    if (code >= 0 && code < _codeBytes.length) {
      final cb = _codeBytes[code];
      final n = cb.length;
      _ensure(n);
      final buf = _buf;
      var p = _len;
      for (var i = 0; i < n; i++) {
        buf[p++] = cb[i];
      }
      _len = p;
      return;
    }
    _writeAscii(code.toString().padLeft(3));
  }

  void _writeAscii(String s) {
    final n = s.length;
    _ensure(n + 1);
    final buf = _buf;
    var p = _len;
    for (var i = 0; i < n; i++) {
      buf[p++] = s.codeUnitAt(i);
    }
    buf[p++] = 0x0A;
    _len = p;
  }

  void _writeIntDigits(int v) {
    if (v == 0) {
      _ensure(1);
      _buf[_len++] = 0x30;
      return;
    }
    var n = v;
    final neg = n < 0;
    if (neg) {
      // Handle min 64-bit int safely via toString fallback.
      if (n == -n) {
        final s = n.toString();
        _ensure(s.length);
        for (var i = 0; i < s.length; i++) {
          _buf[_len++] = s.codeUnitAt(i);
        }
        return;
      }
      n = -n;
    }
    var k = 0;
    while (n > 0) {
      final q = n ~/ 10;
      _numScratch[k++] = 0x30 + (n - q * 10);
      n = q;
    }
    _ensure(k + (neg ? 1 : 0));
    final buf = _buf;
    var p = _len;
    if (neg) buf[p++] = 0x2D;
    for (var i = k - 1; i >= 0; i--) {
      buf[p++] = _numScratch[i];
    }
    _len = p;
  }

  void raw(int code, String value) {
    _writeCode(code);
    _writeAscii(value);
  }

  void str(int code, String value) => raw(code, escapeDxfString(value));

  void i(int code, int value) {
    _writeCode(code);
    _writeIntDigits(value);
    _ensure(1);
    _buf[_len++] = 0x0A;
  }

  void d(int code, double value) {
    _writeCode(code);
    if (!value.isFinite) {
      _ensure(4);
      final buf = _buf;
      var p = _len;
      buf[p++] = 0x30;
      buf[p++] = 0x2E;
      buf[p++] = 0x30;
      buf[p++] = 0x0A;
      _len = p;
      return;
    }
    if (value == 0) {
      if (value.isNegative) {
        _ensure(5);
        final buf = _buf;
        var p = _len;
        buf[p++] = 0x2D;
        buf[p++] = 0x30;
        buf[p++] = 0x2E;
        buf[p++] = 0x30;
        buf[p++] = 0x0A;
        _len = p;
      } else {
        _ensure(4);
        final buf = _buf;
        var p = _len;
        buf[p++] = 0x30;
        buf[p++] = 0x2E;
        buf[p++] = 0x30;
        buf[p++] = 0x0A;
        _len = p;
      }
      return;
    }
    if (value == value.truncateToDouble() && value.abs() < 1e15) {
      _writeIntDigits(value.toInt());
      _ensure(3);
      final buf = _buf;
      var p = _len;
      buf[p++] = 0x2E;
      buf[p++] = 0x30;
      buf[p++] = 0x0A;
      _len = p;
      return;
    }
    _writeAscii(value.toString());
  }

  void h(int code, int handle) {
    _writeCode(code);
    if (handle == 0) {
      _ensure(2);
      final buf = _buf;
      buf[_len++] = 0x30;
      buf[_len++] = 0x0A;
      return;
    }
    if (handle < 0) {
      _writeAscii(handle.toRadixString(16).toUpperCase());
      return;
    }
    var n = handle, k = 0;
    while (n > 0) {
      _numScratch[k++] = _hexDigits[n & 0xF];
      n >>= 4;
    }
    _ensure(k + 1);
    final buf = _buf;
    var p = _len;
    for (var i = k - 1; i >= 0; i--) {
      buf[p++] = _numScratch[i];
    }
    buf[p++] = 0x0A;
    _len = p;
  }

  void pt(int code, CadVec3 p) {
    d(code, p.x);
    d(code + 10, p.y);
    d(code + 20, p.z);
  }

  void pt2(int code, double x, double y) {
    d(code, x);
    d(code + 10, y);
  }

  void append(_Out other) {
    final n = other._len;
    if (n == 0) return;
    _ensure(n);
    _buf.setRange(_len, _len + n, other._buf, 0);
    _len += n;
  }

  int get length => _len;

  Uint8List toBytes() => Uint8List.sublistView(_buf, 0, _len);
}

/// The IMAGEDEF object for one image file, and the images showing it.
class _ImageDef {
  _ImageDef(this.handle, this.first);
  final int handle;
  final CadImage first;

  /// (image, reactor) handles.
  final users = <(int, int)>[];
}

/// The MLINESTYLE object for one multiline style.
class _MLineStyleOut {
  _MLineStyleOut(this.handle, this.name, this.style);
  final int handle;
  final String name;
  final CadMLineStyle style;
}

/// Assigns table names that AutoCAD accepts: invalid characters become
/// `_` and names that collide case-insensitively get a numeric suffix.
class _Names {
  _Names({this.allowStar = false, this.isXrefName});

  final bool allowStar;

  /// Whether a name containing `|` belongs to an xref (`SITE|WALLS`), the
  /// one place AutoCAD allows that character.
  final bool Function(String)? isXrefName;
  final _map = <String, String>{};
  final _used = <String>{};
  final order = <String>[];

  static final _invalid = RegExp(r'[<>/\\":;?*|=`,\x00-\x1F]');

  bool has(String original) => _map.containsKey(original);

  /// Registers [original] (once) and returns its output name.
  String add(String original, {String? fixed}) {
    final known = _map[original];
    if (known != null) return known;
    var name = fixed ?? original;
    if (fixed == null) {
      final star = allowStar && name.startsWith('*');
      final bar = isXrefName?.call(name) ?? false ? name.indexOf('|') : -1;
      name =
          (star ? '*' : '') +
          name.substring(star ? 1 : 0).replaceAll(_invalid, '_');
      if (bar > 0) name = name.replaceRange(bar, bar + 1, '|');
      name = name.trim();
      if (name.isEmpty || name == '*') name = '${name}UNNAMED';
    }
    var unique = name;
    for (var n = 2; _used.contains(unique.toUpperCase()); n++) {
      unique = '${name}_$n';
    }
    _used.add(unique.toUpperCase());
    _map[original] = unique;
    order.add(original);
    return unique;
  }

  /// Makes [original] write as the already registered [target] name.
  void alias(String original, String target) =>
      _map.putIfAbsent(original, () => target);

  String operator [](String original) => _map[original] ?? add(original);
}

class _BlockOut {
  _BlockOut(this.name, this.entities)
    : base = CadVec3.zero,
      xref = false,
      overlay = false,
      xrefPath = '',
      source = null,
      solid = null;
  _BlockOut.of(this.name, CadBlock b)
    : entities = b.isXref ? const [] : b.entities,
      base = b.basePoint,
      xref = b.isXref,
      overlay = b.isOverlay,
      xrefPath = b.xrefPath,
      source = b.source,
      solid = b.hasSurfaces && !b.isXref ? b : null;

  final String name;
  final List<CadEntity> entities;
  final CadVec3 base;
  final bool xref, overlay;
  final String xrefPath;

  /// See [CadBlock.source], and the handle of the dictionary that holds it.
  final String? source;
  int sourceDict = 0;

  /// This block, when it is another program's solid.
  final CadBlock? solid;

  int record = 0, begin = 0, end = 0, layout = 0;
  bool paper = false;
}

class _LayoutOut {
  _LayoutOut(
    this.name,
    this.source,
    this.block,
    this.tabOrder,
    this.unitsPerMm,
    this.page,
  );

  final String name;

  /// The drawing's own name for its block.
  final String source;
  final _BlockOut block;
  int tabOrder;
  final double? unitsPerMm;
  final CadPageSetup? page;
  int handle = 0;
}

class _DxfWriter {
  _DxfWriter(this.d);

  final CadDrawing d;
  var _next = 0x30;
  int _alloc() => _next++;

  /// In the list being written: handles set aside for hatches and dimensions
  /// that follow objects, and for those objects, which name each other.
  final _linked = Map<CadEntity, int>.identity();

  /// What dimensions on sheets are attached to in the model: for each, the
  /// place of the point, the viewport and the object.
  final _sheetLinks =
      Map<CadDimension, List<(int, CadEntity, CadEntity)>>.identity();

  /// The handles of the viewports and objects in [_sheetLinks], settled
  /// before anything is written.
  final _seen = Map<CadEntity, int>.identity();

  void _findSheetLinks() {
    if (_paper.isEmpty) return;
    final model = Set<CadEntity>.identity()..addAll(_model.entities);
    for (final b in _paper) {
      final sheet = Set<CadEntity>.identity()..addAll(b.entities);
      for (final d in sheet) {
        if (d is! CadDimension || d.links.length != d.points.length) continue;
        final links = [
          for (final (i, l) in d.links.indexed)
            if (l?.viewport case final v?)
              if (sheet.contains(v) && model.contains(l!.object))
                (i, v, l.object),
        ];
        if (links.isEmpty) continue;
        _sheetLinks[d] = links;
        for (final (_, v, object) in links) {
          _seen[v] ??= _alloc();
          _seen[object] ??= _alloc();
        }
      }
    }
  }

  /// What follows an object, by handle: hatches, and the links of
  /// dimensions.
  final _followers = Map<CadEntity, List<int>>.identity();

  /// The entity [_head] writes next, until it has.
  CadEntity? _writing;

  late final _layers = _Names(isXrefName: _isXrefName);
  late final _ltypes = _Names(isXrefName: _isXrefName);
  late final _styles = _Names(isXrefName: _isXrefName);
  final _blocks = _Names(allowStar: true);
  final _dimStyles = _Names();
  final _dimStyleHandles = <String, int>{};

  /// The dimension styles that are written, by upper-case name.
  final _dimStyleDefs = <String, CadDimStyle>{};

  /// The block with the picture of each dimension.
  final _dimensionBlocks = Map<CadDimension, _BlockOut>.identity();
  final _images = <String, _ImageDef>{};

  /// Clipped references: their extension dictionary's handle, their own,
  /// and the boundary in block coordinates.
  final _clips = <(int, int, List<CadVec3>)>[];

  /// Attached dimensions, with the handles of their extension dictionary, of
  /// their link, their own, and those of the objects their points are on.
  final _dimensionLinks =
      <(CadDimension, int, int, int, List<(int, CadDimensionLink, int)>)>[];
  final _dimensionDicts = Map<CadDimension, int>.identity();

  /// By what they look like: two drawings pasted together can have
  /// different styles of one name.
  final _mlineStyles = <String, _MLineStyleOut>{};
  final _mlineNames = _Names();
  bool? _wipeoutFrames;

  /// Whether any image shows its edge.
  bool _imageFrames = false;
  late final DxfDrawingData _data = switch (d.formatData) {
    final DxfDrawingData x => x,
    _ => DxfDrawingData(),
  };
  final _layerHandles = <String, int>{};

  /// The extension dictionaries of the layers that some viewport shows in its
  /// own way, by layer.
  final _lookDicts = <String, int>{};

  /// Those viewports, with their handles.
  final _looking = <(int, CadViewport)>[];
  final _styleHandles = <String, int>{};
  final _ltypeHandles = <String, int>{};

  late final _BlockOut _model;
  final _paper = <_BlockOut>[];
  final _layouts = <_LayoutOut>[];
  final _userBlocks = <_BlockOut>[];
  final _blockByOriginal = <String, String>{};

  Uint8List encode() {
    _collectNames();
    _planBlocks();

    // The standard objects get the handles AutoCAD gives them (some
    // readers, LibreDWG's dxf2dwg among them, expect *Model_Space at 1F);
    // everything else is numbered from 0x30. All are known before any
    // section is written, so tables can point forward.
    const hRootDict = 0xC, hGroupDict = 0xD, hLayoutDict = 0x1A;
    const hMlineDict = 0x17;
    const tables = {
      'BLOCK_RECORD': 1,
      'LAYER': 2,
      'STYLE': 3,
      'LTYPE': 5,
      'VIEW': 6,
      'UCS': 7,
      'VPORT': 8,
      'APPID': 9,
      'DIMSTYLE': 0xA,
    };
    for (final l in _layers.order) {
      final name = _layers[l];
      _layerHandles[name] = name == '0' ? 0x10 : _alloc();
    }
    for (final s in _styles.order) {
      final name = _styles[s];
      _styleHandles[name] = name == 'Standard' ? 0x11 : _alloc();
    }
    for (final l in _ltypes.order) {
      final name = _ltypes[l];
      _ltypeHandles[name] = switch (name) {
        'ByBlock' => 0x14,
        'ByLayer' => 0x15,
        'Continuous' => 0x16,
        _ => _alloc(),
      };
    }
    for (final s in _dimStyles.order) {
      final name = _dimStyles[s];
      _dimStyleHandles[name] = name == 'Standard' ? 0x27 : _alloc();
    }
    _model
      ..record = 0x1F
      ..begin = 0x20
      ..end = 0x21
      ..layout = 0x22;
    _paper.first
      ..record = 0x1B
      ..begin = 0x1C
      ..end = 0x1D;
    _layouts.first.handle = 0x1E;
    for (final b in [..._paper.skip(1), ..._userBlocks]) {
      b
        ..record = _alloc()
        ..begin = _alloc()
        ..end = _alloc();
    }
    for (final l in _layouts) {
      if (l.handle == 0) l.handle = _alloc();
      l.block.layout = l.handle;
    }
    const hModelLayout = 0x22;

    _findSheetLinks();
    final entities = _Out();
    _writeEntities(entities, _model.entities, _model.record, false);
    if (_paper.isNotEmpty) {
      _writeEntities(
        entities,
        _paper.first.entities,
        _paper.first.record,
        true,
      );
    }
    final blocks = _Out();
    for (final b in [_model, ..._paper, ..._userBlocks]) {
      _writeBlock(blocks, b, inline: b == _model || b == _paper.firstOrNull);
    }
    final tablesOut = _Out();
    _writeTables(tablesOut, tables);
    final objects = _Out();
    _writeObjects(
      objects,
      hRootDict,
      hGroupDict,
      hLayoutDict,
      hMlineDict,
      hModelLayout,
    );

    final header = _Out();
    _writeHeader(header);

    final classes = _Out()
      ..raw(0, 'CLASS')
      ..raw(1, 'LAYOUT')
      ..raw(2, 'AcDbLayout')
      ..raw(3, 'ObjectDBX Classes')
      ..i(90, 0)
      ..i(280, 0)
      ..i(281, 0);
    for (final (name, cls, app, flags, isEntity) in [
      if (_images.isNotEmpty) ...const [
        ('IMAGE', 'AcDbRasterImage', 'ISM', 127, 1),
        ('IMAGEDEF', 'AcDbRasterImageDef', 'ISM', 0, 0),
        ('IMAGEDEF_REACTOR', 'AcDbRasterImageDefReactor', 'ISM', 1, 0),
        ('RASTERVARIABLES', 'AcDbRasterVariables', 'ISM', 0, 0),
      ],
      if (_wipeoutFrames != null) ...const [
        ('WIPEOUT', 'AcDbWipeout', 'WipeOut', 127, 1),
        ('WIPEOUTVARIABLES', 'AcDbWipeoutVariables', 'WipeOut', 0, 0),
      ],
    ]) {
      classes
        ..raw(0, 'CLASS')
        ..raw(1, name)
        ..raw(2, cls)
        ..raw(3, app)
        ..i(90, flags)
        ..i(280, 0)
        ..i(281, isEntity);
    }
    if (_clips.isNotEmpty) {
      classes
        ..raw(0, 'CLASS')
        ..raw(1, 'SPATIAL_FILTER')
        ..raw(2, 'AcDbSpatialFilter')
        ..raw(3, 'ObjectDBX Classes')
        ..i(90, 0)
        ..i(280, 0)
        ..i(281, 0);
    }
    if (_dimensionLinks.isNotEmpty) {
      classes
        ..raw(0, 'CLASS')
        ..raw(1, 'DIMASSOC')
        ..raw(2, 'AcDbDimAssoc')
        ..raw(3, 'AcDbDimAssoc')
        ..i(90, 0)
        ..i(280, 0)
        ..i(281, 0);
    }
    final total =
        header.length +
        classes.length +
        tablesOut.length +
        blocks.length +
        entities.length +
        objects.length +
        256;
    final out = _Out(total);
    void section(String name, _Out body) {
      out.raw(0, 'SECTION');
      out.raw(2, name);
      out.append(body);
      out.raw(0, 'ENDSEC');
    }

    section('HEADER', header);
    section('CLASSES', classes);
    section('TABLES', tablesOut);
    section('BLOCKS', blocks);
    section('ENTITIES', entities);
    section('OBJECTS', objects);
    out.raw(0, 'EOF');
    return out.toBytes();
  }

  // ---------------------------------------------------------------- names

  void _forEachEntity(void Function(CadEntity) visit) {
    void walk(List<CadEntity> list) {
      for (var i = 0; i < list.length; i++) {
        final e = list[i];
        visit(e);
        if (e is CadDimension) walk(e.picture);
        if (e case CadViewport(:final boundary?)) visit(boundary);
      }
    }

    walk(d.modelSpace);
    for (final b in d.blocks.values) {
      if (!b.isXref && !b.fromXref) walk(b.entities);
    }
  }

  /// The xref block a `block|name` name belongs to.
  CadBlock? _xrefOf(String name) {
    final bar = name.indexOf('|');
    final b = bar > 0 ? d.block(name.substring(0, bar)) : null;
    return b != null && b.isXref ? b : null;
  }

  bool _isXrefName(String name) => _xrefOf(name)?.fromXref == false;

  /// Whether a table entry was only loaded from a referenced drawing. What
  /// the file itself says about an xref's layers is kept, as AutoCAD does.
  bool _loaded(String name, bool fromXref) =>
      fromXref || (_xrefOf(name)?.fromXref ?? false);

  /// Table record flags: 16 depends on an xref, 32 and that was found.
  static int _xrefFlags(String name) => name.contains('|') ? 48 : 0;

  void _collectNames() {
    _ltypes
      ..add('ByBlock', fixed: 'ByBlock')
      ..add('ByLayer', fixed: 'ByLayer')
      ..add('Continuous', fixed: 'Continuous');
    for (final MapEntry(key: n, value: l) in d.linetypes.entries) {
      if (_loaded(n, l.fromXref)) continue;
      final u = n.toUpperCase();
      if (u == 'BYBLOCK' || u == 'BYLAYER' || u == 'CONTINUOUS') {
        _ltypes.alias(n, _canonLtype(u));
      } else {
        _ltypes.add(n);
      }
    }
    _layers.add('0', fixed: '0');
    for (final MapEntry(key: n, value: l) in d.layers.entries) {
      if (!_loaded(n, l.fromXref)) _layers.add(n);
    }
    _styles.add('Standard', fixed: 'Standard');
    for (final MapEntry(key: n, value: s) in d.textStyles.entries) {
      if (!_loaded(n, s.fromXref)) _styles.add(n);
    }

    // Names are case-insensitive: an object on `walls` is on `Walls`.
    void layer(String name) {
      if (_layers.has(name)) return;
      final def = d.layer(name)?.name;
      if (def != null && _layers.has(def)) _layers.alias(name, _layers[def]);
      _layers[name];
    }

    void props(CadEntityProps p) {
      layer(p.layer);
      if (p.linetype.name case final n?) _ltype(n);
    }

    // Names are case-insensitive, and a leader needs a style that exists.
    _dimStyles.add('Standard', fixed: 'Standard');
    for (final s in d.dimStyles.values) {
      if (!_loaded(s.name, false)) _addDimStyle(s.name, s);
    }
    _forEachEntity((e) {
      props(e.props);
      switch (e) {
        case CadText(:final style) || CadMText(:final style):
          _styles[style];
        case CadInsert():
          for (final a in e.attributes) {
            props(a.props);
            _styles[a.style];
          }
        case CadViewport():
          e.frozenLayers.forEach(layer);
          for (final MapEntry(:key, :value) in e.layerLooks.entries) {
            layer(key);
            _lookDicts[_layers[key]] = 0;
            if (value.linetype case final n?) _ltype(n);
          }
        case CadLeader():
          _addDimStyle(e.style);
        case CadDimension():
          _addDimStyle(e.style.name, e.style);
          _styles[e.style.textStyle];
        case CadTolerance():
          _addDimStyle(e.style);
          _styles[e.textStyle];
        case CadMLine():
          for (final l in e.style.elements) {
            if (l.linetype.name case final n?) _ltype(n);
          }
        default:
      }
    });
    // After the entities, which can use a layer that isn't the file's own.
    for (final n in _layers.order) {
      if (d.layers[n] case final l?) _ltype(l.linetype);
    }
  }

  void _addDimStyle(String name, [CadDimStyle? style]) {
    final u = name.toUpperCase();
    if (style != null && !_dimStyleDefs.containsKey(u)) {
      _dimStyleDefs[u] = style;
      _styles[style.textStyle];
    }
    for (final known in _dimStyles.order) {
      if (known.toUpperCase() == u) {
        _dimStyles.alias(name, _dimStyles[known]);
        return;
      }
    }
    _dimStyles.add(name);
  }

  static String _canonLtype(String upper) => switch (upper) {
    'BYBLOCK' => 'ByBlock',
    'BYLAYER' => 'ByLayer',
    _ => 'Continuous',
  };

  String _ltype(String name) {
    final u = name.toUpperCase();
    if (u == 'BYBLOCK' || u == 'BYLAYER' || u == 'CONTINUOUS') {
      return _ltypes[_canonLtype(u)];
    }
    if (!_ltypes.has(name)) {
      // Names are case-insensitive.
      for (final known in _ltypes.order) {
        if (known.toUpperCase() == u) {
          _ltypes.alias(name, _ltypes[known]);
          break;
        }
      }
    }
    return _ltypes[name];
  }

  void _planBlocks() {
    _blocks.add('*Model_Space', fixed: '*Model_Space');
    _model = _BlockOut('*Model_Space', d.modelSpace);

    final sorted = [...d.layouts]
      ..sort((a, b) => a.tabOrder.compareTo(b.tabOrder));
    if (sorted.isEmpty) {
      final ps = d.block('*Paper_Space');
      sorted.add(CadLayout('Layout1', block: ps?.name ?? '*Paper_Space'));
    }
    if (d.initialLayout case final init?) {
      final i = sorted.indexWhere((l) => l.name == init);
      if (i > 0) sorted.insert(0, sorted.removeAt(i));
    }
    final layoutNames = _Names()..add('\u0000model', fixed: 'Model');
    final tabs = {for (final l in sorted) l.tabOrder};
    final keepTabs = tabs.length == sorted.length && !tabs.any((t) => t < 1);
    final layoutBlocks = <String>{};
    for (var i = 0; i < sorted.length; i++) {
      final l = sorted[i];
      final name = i == 0 ? '*Paper_Space' : '*Paper_Space${i - 1}';
      _blocks.add('\u0000layout$i', fixed: name);
      final src = d.block(l.block);
      layoutBlocks.add(l.block.toUpperCase());
      _blockByOriginal.putIfAbsent(l.block, () => name);
      final b = _BlockOut(name, src?.entities ?? const [])..paper = true;
      _paper.add(b);
      _layouts.add(
        _LayoutOut(
          layoutNames[l.name],
          l.block,
          b,
          keepTabs ? l.tabOrder : i + 1,
          l.unitsPerMm,
          l.page,
        ),
      );
    }
    for (final b in d.blocks.values) {
      if (b.fromXref) continue;
      final upper = b.name.toUpperCase();
      // Layout blocks were written above; a paper space block no layout
      // claims can't be written (AutoCAD requires a LAYOUT for each).
      if (layoutBlocks.contains(upper) ||
          upper.startsWith('*MODEL_SPACE') ||
          upper.startsWith('*PAPER_SPACE')) {
        continue;
      }
      final name = _blocks.add(b.name);
      _blockByOriginal[b.name] = name;
      _userBlocks.add(_BlockOut.of(name, b));
    }
    // Every dimension has its picture in a block of its own, and blocks
    // inserted but never defined get an empty definition.
    var number = 0;
    final missingInserts = <CadInsert>[];
    _forEachEntity((e) {
      if (e is CadDimension && !_dimensionBlocks.containsKey(e)) {
        do {
          number++;
        } while (d.block('*D$number') != null);
        final b = _BlockOut(
          _blocks.add('\u0000dimension$number', fixed: '*D$number'),
          e.picture,
        );
        _dimensionBlocks[e] = b;
        _userBlocks.add(b);
      } else if (e is CadInsert && _blockName(e.block) == null) {
        missingInserts.add(e);
      }
    });
    for (final e in missingInserts) {
      if (_blockName(e.block) != null) continue;
      if (_blocks.has(e.block)) {
        _blockByOriginal[e.block] = _blocks[e.block];
        continue;
      }
      final name = _blocks.add(e.block);
      _blockByOriginal[e.block] = name;
      _userBlocks.add(_BlockOut(name, const []));
    }
  }

  static const _dimBlockCodes = [
    CadDimVar.leaderBlock,
    CadDimVar.block,
    CadDimVar.block1,
    CadDimVar.block2,
  ];

  /// Handle of the record of the block the drawing calls [original], or 0.
  int _blockRecord(String original) {
    final target = original.isEmpty ? null : _blockName(original);
    if (target == null) return 0;
    return [
          ..._paper,
          ..._userBlocks,
        ].where((b) => b.name == target).firstOrNull?.record ??
        0;
  }

  String? _blockName(String original) =>
      _blockByOriginal[original] ??
      _blockByOriginal[d.block(original)?.name ?? '\u0000'];

  // --------------------------------------------------------------- header

  void _writeHeader(_Out o) {
    void v(String name) => o.raw(9, name);
    v(r'$ACADVER');
    o.raw(1, 'AC1015');
    v(r'$ACADMAINTVER');
    o.i(70, 6);
    v(r'$DWGCODEPAGE');
    o.raw(3, 'ANSI_1252');
    v(r'$INSBASE');
    o.pt(10, CadVec3.zero);
    final ext = modelExtents(d.modelSpace);
    v(r'$EXTMIN');
    o.pt(10, ext?.$1 ?? CadVec3.zero);
    v(r'$EXTMAX');
    o.pt(10, ext?.$2 ?? CadVec3.zero);
    v(r'$LIMMIN');
    o.pt2(10, 0, 0);
    v(r'$LIMMAX');
    o.pt2(10, 420, 297);
    v(r'$LTSCALE');
    o.d(40, d.linetypeScale);
    for (final e in _data.header.entries) {
      v(e.key);
      o.raw(e.value.code, e.value.value);
    }
    v(r'$TEXTSTYLE');
    o.raw(7, 'Standard');
    v(r'$CLAYER');
    o.raw(8, '0');
    v(r'$CELTYPE');
    o.raw(6, 'ByLayer');
    v(r'$DIMSTYLE');
    o.raw(2, 'Standard');
    v(r'$INSUNITS');
    o.i(70, d.units.index);
    v(r'$MEASUREMENT');
    o.i(70, switch (d.units) {
      CadUnits.inches || CadUnits.feet || CadUnits.miles => 0,
      _ => 1,
    });
    v(r'$TILEMODE');
    o.i(70, d.initialLayout == null ? 1 : 0);
    v(r'$HANDSEED');
    o.h(5, _next);
  }

  // --------------------------------------------------------------- tables

  void _table(
    _Out o,
    String name,
    int handle,
    int count,
    void Function() records, {
    void Function()? extra,
  }) {
    o
      ..raw(0, 'TABLE')
      ..raw(2, name)
      ..h(5, handle)
      ..h(330, 0)
      ..raw(100, 'AcDbSymbolTable')
      ..i(70, count);
    extra?.call();
    records();
    o.raw(0, 'ENDTAB');
  }

  void _record(
    _Out o,
    String type,
    int handle,
    int owner,
    String subclass, {
    int dictionary = 0,
  }) {
    o
      ..raw(0, type)
      ..h(type == 'DIMSTYLE' ? 105 : 5, handle);
    if (dictionary != 0) {
      o
        ..raw(102, '{ACAD_XDICTIONARY')
        ..h(360, dictionary)
        ..raw(102, '}');
    }
    o
      ..h(330, owner)
      ..raw(100, 'AcDbSymbolTableRecord')
      ..raw(100, subclass);
  }

  void _writeTables(_Out o, Map<String, int> t) {
    final ext = modelExtents(d.modelSpace);
    _table(o, 'VPORT', t['VPORT']!, 1, () {
      _record(o, 'VPORT', 0x29, t['VPORT']!, 'AcDbViewportTableRecord');
      final lo = ext?.$1 ?? CadVec3.zero, hi = ext?.$2 ?? const CadVec3(1, 1);
      final v =
          d.modelView ??
          CadModelView(
            center: CadVec3((lo.x + hi.x) / 2, (lo.y + hi.y) / 2),
            height: (hi.y - lo.y) > 0 ? (hi.y - lo.y) * 1.1 : 1.0,
          );
      o
        ..raw(2, '*Active')
        ..i(70, 0)
        ..pt2(10, 0, 0)
        ..pt2(11, 1, 1)
        ..pt2(12, v.center.x, v.center.y)
        ..pt2(13, 0, 0)
        ..pt2(14, 10, 10)
        ..pt2(15, 10, 10)
        ..pt(16, v.direction)
        ..pt(17, v.target)
        ..d(40, v.height)
        ..d(41, v.aspect)
        ..d(42, 50)
        ..d(43, 0)
        ..d(44, 0)
        ..d(50, 0)
        ..d(51, v.twist * radToDeg)
        ..i(71, v.perspective ? 1 : 0)
        ..i(72, 1000)
        ..i(73, 1)
        ..i(74, 3)
        ..i(75, 0)
        ..i(76, 0)
        ..i(77, 0)
        ..i(78, 0);
      if (v.style != CadViewStyle.wireframe) o.i(281, v.style.renderMode);
      _ownStyle(o, v.style);
    });

    final lt = t['LTYPE']!;
    _table(o, 'LTYPE', lt, _ltypes.order.length, () {
      for (final orig in _ltypes.order) {
        final name = _ltypes[orig];
        final def = d.linetypes[orig];
        final pattern =
            name == 'Continuous' || name == 'ByLayer' || name == 'ByBlock'
            ? const <double>[]
            : def?.pattern ?? const <double>[];
        _record(
          o,
          'LTYPE',
          _ltypeHandles[name]!,
          lt,
          'AcDbLinetypeTableRecord',
        );
        o
          ..str(2, name)
          ..i(70, _xrefFlags(name))
          ..str(
            3,
            def?.description ?? (name == 'Continuous' ? 'Solid line' : ''),
          )
          ..i(72, 65)
          ..i(73, pattern.length)
          ..d(40, pattern.fold(0.0, (s, v) => s + v.abs()));
        for (final dash in pattern) {
          o
            ..d(49, dash)
            ..i(74, 0);
        }
      }
    });

    final la = t['LAYER']!;
    _table(o, 'LAYER', la, _layers.order.length, () {
      for (final orig in _layers.order) {
        final name = _layers[orig];
        final l = d.layers[orig] ?? CadLayer(name);
        if (_lookDicts.containsKey(name)) _lookDicts[name] = _alloc();
        _record(
          o,
          'LAYER',
          _layerHandles[name]!,
          la,
          'AcDbLayerTableRecord',
          dictionary: _lookDicts[name] ?? 0,
        );
        o
          ..str(2, name)
          ..i(70, (l.frozen ? 1 : 0) | (l.locked ? 4 : 0) | _xrefFlags(name));
        final (aci, rgb) = switch (l.color) {
          CadIndexColor(:final index) when index > 0 && index < 256 => (
            index,
            null,
          ),
          CadTrueColor(:final rgb) => (nearestAci(rgb), rgb),
          _ => (7, null),
        };
        o.i(62, l.on ? aci : -aci);
        if (rgb != null) o.i(420, rgb & 0xFFFFFF);
        o.str(6, _ltype(l.linetype));
        if (!l.plottable) o.i(290, 0);
        o.i(370, snapLineweight(l.lineweight));
        if (l.opacity != CadOpacity.opaque) {
          o
            ..raw(1001, 'AcCmTransparency')
            ..i(1071, _transparency(l.opacity));
        }
      }
    });

    final st = t['STYLE']!;
    _table(o, 'STYLE', st, _styles.order.length, () {
      for (final orig in _styles.order) {
        final name = _styles[orig];
        final s = d.textStyles[orig];
        _record(
          o,
          'STYLE',
          _styleHandles[name]!,
          st,
          'AcDbTextStyleTableRecord',
        );
        o
          ..str(2, name)
          ..i(70, _xrefFlags(name))
          ..d(40, s?.height ?? 0)
          ..d(41, s?.widthFactor ?? 1)
          ..d(50, (s?.oblique ?? 0) * radToDeg)
          ..i(71, 0)
          ..d(42, s == null || s.height == 0 ? 2.5 : s.height)
          // What such text is shown in.
          ..str(3, s?.font ?? 'arial.ttf')
          ..str(4, s?.bigFont ?? '');
        if (s != null && s.typeface.isNotEmpty) {
          o
            ..raw(1001, 'ACAD')
            ..str(1000, s.typeface)
            ..i(1071, (s.bold ? 0x2000000 : 0) | (s.italic ? 0x1000000 : 0));
        }
      }
    });

    _table(o, 'VIEW', t['VIEW']!, 0, () {});
    _table(o, 'UCS', t['UCS']!, 0, () {});
    // Xdata is only allowed from applications listed here.
    final apps = [
      (0x12, 'ACAD'),
      if (d.layers.values.any((l) => l.opacity != CadOpacity.opaque))
        (_alloc(), 'AcCmTransparency'),
      if (_hasOwnStyle(d.modelView?.style ?? CadViewStyle.wireframe) ||
          d.blocks.values.any(
            (b) => b.entities.any(
              (e) => e is CadViewport && _hasOwnStyle(e.style),
            ),
          ))
        (_alloc(), viewStyleApp),
      if (d.blocks.values.any(
        (b) => b.entities.any((e) => e is CadViewport && e.name.isNotEmpty),
      ))
        (_alloc(), viewportNameApp),
      if (_sheetLinks.isNotEmpty) (_alloc(), sheetLinkApp),
    ];
    _table(o, 'APPID', t['APPID']!, apps.length, () {
      for (final (handle, name) in apps) {
        _record(o, 'APPID', handle, t['APPID']!, 'AcDbRegAppTableRecord');
        o
          ..raw(2, name)
          ..i(70, 0);
      }
    });
    final ds = t['DIMSTYLE']!;
    final all = [_model, ..._paper, ..._userBlocks];
    _table(
      o,
      'DIMSTYLE',
      ds,
      _dimStyles.order.length,
      () {
        for (final original in _dimStyles.order) {
          final name = _dimStyles[original];
          final s =
              _dimStyleDefs[original.toUpperCase()] ??
              const CadDimStyle('Standard');
          _record(
            o,
            'DIMSTYLE',
            _dimStyleHandles[name]!,
            ds,
            'AcDbDimStyleTableRecord',
          );
          o
            ..str(2, name)
            ..i(70, 0);
          for (final t in dimTags(s.values)) {
            o.raw(t.code, t.value);
          }
          o.h(340, _styleHandles[_styles[s.textStyle]]!);
          for (final code in _dimBlockCodes) {
            final record = _blockRecord(s.string(code));
            if (record != 0) o.h(code, record);
          }
        }
      },
      extra: () {
        o
          ..raw(100, 'AcDbDimStyleTable')
          ..i(71, _dimStyles.order.length);
        for (final s in _dimStyles.order) {
          o.h(340, _dimStyleHandles[_dimStyles[s]]!);
        }
      },
    );
    final br = t['BLOCK_RECORD']!;
    _table(o, 'BLOCK_RECORD', br, all.length, () {
      for (final b in all) {
        if (b.source != null || b.solid != null) b.sourceDict = _alloc();
        _record(
          o,
          'BLOCK_RECORD',
          b.record,
          br,
          'AcDbBlockTableRecord',
          dictionary: b.sourceDict,
        );
        o.str(2, b.name);
        if (b.layout != 0) o.h(340, b.layout);
      }
    });
  }

  // --------------------------------------------------------------- blocks

  void _writeBlock(_Out o, _BlockOut b, {required bool inline}) {
    void common(String type, int handle) {
      o
        ..raw(0, type)
        ..h(5, handle)
        ..h(330, b.record)
        ..raw(100, 'AcDbEntity');
      if (b.paper) o.i(67, 1);
      o.raw(8, '0');
    }

    common('BLOCK', b.begin);
    final anonymous =
        b.name.startsWith('*') && b != _model && !_paper.contains(b);
    o
      ..raw(100, 'AcDbBlockBegin')
      ..str(2, b.name)
      ..i(
        70,
        (anonymous ? 1 : 0) |
            (b.entities.any((e) => e is CadAttributeDefinition && !e.constant)
                ? 2
                : 0) |
            (b.xref ? 4 : 0) |
            (b.overlay ? 8 : 0),
      )
      ..pt(10, b.base)
      ..str(3, b.name)
      ..str(1, b.xrefPath);
    if (!inline) _writeEntities(o, b.entities, b.record, b.paper);
    common('ENDBLK', b.end);
    o.raw(100, 'AcDbBlockEnd');
  }

  // ------------------------------------------------------------- entities

  void _writeEntities(_Out o, List<CadEntity> entities, int owner, bool paper) {
    _linkHatches(entities);
    var viewportId = 0;
    for (final e in entities) {
      if (e is CadViewport) viewportId++;
      _entity(o, e, owner, paper, viewportId);
      if (e case CadViewport(:final boundary?)) {
        _entity(o, boundary, owner, paper, viewportId);
      }
    }
  }

  /// Attribute definitions written so far, to name the ones without a tag.
  var _definitions = 0;

  void _linkHatches(List<CadEntity> entities) {
    _linked
      ..clear()
      ..addAll(_seen);
    _followers.clear();
    _dimensionDicts.clear();
    final here = Set<CadEntity>.identity()..addAll(entities);
    for (final h in here) {
      if (h is! CadHatch ||
          h.boundary.isEmpty ||
          h.loopSources.length != h.loops.length ||
          !h.boundary.every(here.contains)) {
        continue;
      }
      final handle = _linked[h] ??= _alloc();
      for (final i in {...h.loopSources.expand((l) => l)}) {
        final e = h.boundary[i];
        _linked[e] ??= _alloc();
        (_followers[e] ??= []).add(handle);
      }
    }
    for (final l in here) {
      if (l is! CadLeader || !here.contains(l.note)) continue;
      final note = l.note!;
      _linked[note] ??= _alloc();
      (_followers[note] ??= []).add(_linked[l] ??= _alloc());
    }
    for (final d in here) {
      if (d is! CadDimension || d.links.length != d.points.length) continue;
      final links = [
        for (final (i, l) in d.links.indexed)
          if (l != null && l.viewport == null && here.contains(l.object))
            if (l.point case final p?
                when (p - d.points[i]).length <= CadDimensionLink.tolerance(p))
              (_linkIndex(d.kind, i), l, _linked[l.object] ??= _alloc()),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      if (links.isEmpty) continue;
      final own = _linked[d] ??= _alloc();
      final dict = _dimensionDicts[d] = _alloc(), link = _alloc();
      _dimensionLinks.add((d, dict, link, own, links));
      for (final e in {d, for (final (_, l, _) in links) l.object}) {
        (_followers[e] ??= []).add(link);
      }
    }
    // A viewport and the shape it is cut to name each other as well.
    for (final v in here) {
      if (v case CadViewport(:final boundary?)) {
        final handle = _linked[v] ??= _alloc();
        _linked[boundary] ??= _alloc();
        _followers[boundary] = [handle];
      }
    }
  }

  /// The number a DIMASSOC has for point [i]: extension lines first, and the
  /// point on a circle before its centre.
  static int _linkIndex(CadDimensionKind kind, int i) => switch (kind) {
    CadDimensionKind.angularPoints => (i + 2) % 3,
    CadDimensionKind.radius => 1 - i,
    _ => i,
  };

  /// The object that attaches [d] to [links]. The numbers for the parts of an
  /// object aren't in Autodesk's reference; a polyline's segments count
  /// from 1, as 0 is no marker.
  void _dimensionLink(
    _Out o,
    CadDimension d,
    int handle,
    int dict,
    int own,
    List<(int, CadDimensionLink, int)> links,
  ) {
    o
      ..raw(0, 'DIMASSOC')
      ..h(5, handle)
      ..raw(102, '{ACAD_REACTORS')
      ..h(330, dict)
      ..raw(102, '}')
      ..h(330, dict)
      ..raw(100, 'AcDbDimAssoc')
      ..h(330, own)
      ..i(90, links.fold(0, (bits, l) => bits | 1 << l.$1))
      ..i(70, 0)
      ..i(71, 0);
    for (final (_, l, object) in links) {
      final part = l.object is CadPolyline;
      o
        ..raw(1, 'AcDbOsnapPointRef')
        ..i(72, switch (l.at) {
          CadLinkPoint.start => 13,
          CadLinkPoint.end => 1,
          CadLinkPoint.middle => 2,
          CadLinkPoint.center => 3,
          CadLinkPoint.position => l.object is CadPoint ? 4 : 7,
          CadLinkPoint.along => 10,
        })
        ..h(331, object)
        ..i(73, part ? 2 : 0)
        ..i(91, part ? l.segment + 1 : 0)
        ..d(40, l.param)
        ..pt(10, l.point!)
        ..i(75, 0);
    }
  }

  int _head(
    _Out o,
    String type,
    CadEntityProps p,
    int owner,
    bool paper, {
    int extension = 0,
  }) {
    // What follows a POLYLINE or an INSERT comes here too, but isn't it.
    final e = _writing;
    _writing = null;
    final handle = _linked[e] ?? _alloc();
    o
      ..raw(0, type)
      ..h(5, handle);
    if (_followers[e] case final followers?) {
      o.raw(102, '{ACAD_REACTORS');
      for (final h in followers) {
        o.h(330, h);
      }
      o.raw(102, '}');
    }
    if (extension != 0) {
      o
        ..raw(102, '{ACAD_XDICTIONARY')
        ..h(360, extension)
        ..raw(102, '}');
    }
    o
      ..h(330, owner)
      ..raw(100, 'AcDbEntity');
    if (paper) o.i(67, 1);
    o.str(8, _layers[p.layer]);
    if (p.linetype.isByBlock) {
      o.raw(6, 'ByBlock');
    } else if (p.linetype.name case final n?) {
      o.str(6, _ltype(n));
    }
    switch (p.color) {
      case CadByLayer():
        break;
      case CadByBlock():
        o.i(62, 0);
      case CadIndexColor(:final index):
        o.i(62, index.clamp(1, 255));
      case CadTrueColor(:final rgb):
        o
          ..i(62, nearestAci(rgb))
          ..i(420, rgb & 0xFFFFFF);
    }
    if (p.lineweight != CadLineweight.byLayer) {
      o.i(370, snapLineweight(p.lineweight));
    }
    if (p.opacity != CadOpacity.byLayer) o.i(440, _transparency(p.opacity));
    if (p.linetypeScale != 1) o.d(48, p.linetypeScale);
    if (!p.visible) o.i(60, 1);
    return handle;
  }

  static int _transparency(int opacity) => opacity == CadOpacity.byBlock
      ? 0x01000000
      : 0x02000000 | opacity.clamp(0, 255);

  void _normal(_Out o, CadVec3 n) {
    if (!n.isUnitZ) o.pt(210, n);
  }

  void _entity(_Out o, CadEntity e, int owner, bool paper, int viewportId) {
    _writing = e;
    final p = e.props;
    switch (e) {
      case CadLine():
        _head(o, 'LINE', p, owner, paper);
        o
          ..raw(100, 'AcDbLine')
          ..pt(10, e.start)
          ..pt(11, e.end);
      case CadPoint():
        _head(o, 'POINT', p, owner, paper);
        o
          ..raw(100, 'AcDbPoint')
          ..pt(10, e.position);
      case CadCircle():
        _head(o, 'CIRCLE', p, owner, paper);
        o
          ..raw(100, 'AcDbCircle')
          ..pt(10, e.center)
          ..d(40, e.radius);
        _normal(o, e.normal);
      case CadArc():
        _head(o, 'ARC', p, owner, paper);
        o
          ..raw(100, 'AcDbCircle')
          ..pt(10, e.center)
          ..d(40, e.radius);
        _normal(o, e.normal);
        o
          ..raw(100, 'AcDbArc')
          ..d(50, e.startAngle * radToDeg)
          ..d(51, e.endAngle * radToDeg);
      case CadEllipse():
        _ellipse(o, e, owner, paper);
      case CadPolyline():
        if (e.is3d) {
          _polyline3d(o, e, owner, paper);
        } else {
          _lwpolyline(o, e, owner, paper);
        }
      case CadSolid():
        _head(o, 'SOLID', p, owner, paper);
        o.raw(100, 'AcDbTrace');
        for (var i = 0; i < 4; i++) {
          o.pt(10 + i, _corner(e.corners, i));
        }
        _normal(o, e.normal);
      case CadFace():
        _head(o, '3DFACE', p, owner, paper);
        o.raw(100, 'AcDbFace');
        for (var i = 0; i < 4; i++) {
          o.pt(10 + i, _corner(e.corners, i));
        }
        if (e.hiddenEdges != 0) o.i(70, e.hiddenEdges);
      case CadSpline():
        _spline(o, e, owner, paper);
      case CadAttributeDefinition():
        _head(o, 'ATTDEF', p, owner, paper);
        _textBody(o, e);
        o
          ..raw(100, 'AcDbAttributeDefinition')
          ..str(3, e.prompt);
        _attributeTail(o, e, _definitions++);
      case CadText():
        _head(o, 'TEXT', p, owner, paper);
        _textBody(o, e);
        o.raw(100, 'AcDbText');
        if (e.vAlign.index != 0) o.i(73, e.vAlign.index);
      case CadMText():
        _mtext(o, e, owner, paper);
      case CadInsert():
        _insert(o, e, owner, paper);
      case CadDimension():
        _dimension(o, e, owner, paper);
      case CadViewport():
        _viewport(o, e, owner, paper, viewportId);
      case CadHatch():
        _hatch(o, e, owner, paper);
      case CadLeader():
        _leader(o, e, owner, paper);
      case CadImage():
        _image(o, e, owner, paper);
      case CadRay():
        _head(o, e.bothWays ? 'XLINE' : 'RAY', p, owner, paper);
        o
          ..raw(100, e.bothWays ? 'AcDbXline' : 'AcDbRay')
          ..pt(10, e.start)
          ..pt(11, e.direction.normalized());
      case CadWipeout():
        _wipeout(o, e, owner, paper);
      case CadMLine():
        _mline(o, e, owner, paper);
      case CadTolerance():
        _tolerance(o, e, owner, paper);
    }
  }

  static CadVec3 _corner(List<CadVec3> c, int i) => c.isEmpty
      ? CadVec3.zero
      : i < c.length
      ? c[i]
      : c.last;

  void _ellipse(_Out o, CadEllipse e, int owner, bool paper) {
    var major = e.majorAxis, ratio = e.ratio;
    var s = e.startParam, t = e.endParam;
    if (ratio > 1) {
      // AutoCAD needs ratio <= 1: the minor axis becomes the major one.
      major = e.normal.normalized().cross(major) * ratio;
      ratio = 1 / ratio;
      s -= 1.5707963267948966;
      t -= 1.5707963267948966;
    }
    _head(o, 'ELLIPSE', e.props, owner, paper);
    o
      ..raw(100, 'AcDbEllipse')
      ..pt(10, e.center)
      ..pt(11, major)
      ..pt(210, e.normal)
      ..d(40, ratio)
      ..d(41, s)
      ..d(42, t);
  }

  void _lwpolyline(_Out o, CadPolyline e, int owner, bool paper) {
    _head(o, 'LWPOLYLINE', e.props, owner, paper);
    final cw = e.constantWidth;
    final widths = e.vertices.any(
      (v) => v.startWidth != cw || v.endWidth != cw,
    );
    o
      ..raw(100, 'AcDbPolyline')
      ..i(90, e.vertices.length)
      ..i(70, e.closed ? 1 : 0);
    if (cw != 0) o.d(43, cw);
    if (e.elevation != 0) o.d(38, e.elevation);
    for (final v in e.vertices) {
      o.pt2(10, v.x, v.y);
      if (widths) {
        o
          ..d(40, v.startWidth)
          ..d(41, v.endWidth);
      }
      if (v.bulge != 0) o.d(42, v.bulge);
    }
    _normal(o, e.normal);
  }

  void _polyline3d(_Out o, CadPolyline e, int owner, bool paper) {
    final h = _head(o, 'POLYLINE', e.props, owner, paper);
    o
      ..raw(100, 'AcDb3dPolyline')
      ..i(66, 1)
      ..pt(10, CadVec3.zero)
      ..i(70, 8 | (e.closed ? 1 : 0));
    for (final v in e.vertices) {
      _head(o, 'VERTEX', e.props, h, paper);
      o
        ..raw(100, 'AcDbVertex')
        ..raw(100, 'AcDb3dPolylineVertex')
        ..pt(10, CadVec3(v.x, v.y, v.z))
        ..i(70, 32);
    }
    _head(o, 'SEQEND', e.props, h, paper);
  }

  void _spline(_Out o, CadSpline e, int owner, bool paper) {
    _head(o, 'SPLINE', e.props, owner, paper);
    // A fit-point-only spline (as R2013+ DWGs store them) also gets the
    // control points of a curve through its fit points: readers such as
    // GDAL reject a SPLINE without them.
    final curve = e.controlPoints.isEmpty ? splineThroughFitPoints(e) ?? e : e;
    final CadSpline(:knots, controlPoints: ctrl) = curve;
    final rational = e.weights.isNotEmpty && ctrl.isNotEmpty && curve == e;
    o
      ..raw(100, 'AcDbSpline')
      ..i(70, (e.closed ? 1 : 0) | (rational ? 4 : 0))
      ..i(71, curve.degree)
      ..i(72, knots.length)
      ..i(73, ctrl.length)
      ..i(74, e.fitPoints.length)
      ..d(42, 1e-10)
      ..d(43, 1e-10);
    if (e.fitPoints.isNotEmpty) {
      o.d(44, 1e-10);
      if (e.startTangent case final t?) o.pt(12, t);
      if (e.endTangent case final t?) o.pt(13, t);
    }
    for (final k in knots) {
      o.d(40, k);
    }
    for (var i = 0; i < ctrl.length; i++) {
      o.pt(10, ctrl[i]);
      if (rational) o.d(41, i < e.weights.length ? e.weights[i] : 1);
    }
    for (final f in e.fitPoints) {
      o.pt(11, f);
    }
  }

  /// AcDbText subclass shared by TEXT and ATTRIB, up to the extrusion.
  void _textBody(_Out o, CadText t) {
    o
      ..raw(100, 'AcDbText')
      ..pt(10, t.position)
      ..d(40, t.height)
      ..raw(1, caretSafe(escapeDxfString(t.text)));
    if (t.rotation != 0) o.d(50, t.rotation * radToDeg);
    if (t.widthFactor != 1) o.d(41, t.widthFactor);
    if (t.oblique != 0) o.d(51, t.oblique * radToDeg);
    o.str(7, _styles[t.style]);
    if (t.hAlign.index != 0) o.i(72, t.hAlign.index);
    final align =
        t.alignPoint ??
        (t.hAlign.index != 0 || t.vAlign.index != 0 ? t.position : null);
    if (align != null) o.pt(11, align);
    _normal(o, t.normal);
  }

  void _mtext(_Out o, CadMText e, int owner, bool paper) {
    _head(o, 'MTEXT', e.props, owner, paper);
    o
      ..raw(100, 'AcDbMText')
      ..pt(10, e.position)
      ..d(40, e.height)
      ..d(41, e.width)
      ..i(71, e.attachment.clamp(1, 9))
      ..i(72, 1);
    final text = e.text.replaceAll('\r\n', r'\P').replaceAll('\n', r'\P');
    // At most 250 characters per group once escaped (an escaped literal
    // backslash can add 6), never splitting an escape.
    final chunks = <String>[];
    final cur = StringBuffer();
    var len = 0;
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      final n = escapedLength(c);
      if (len + n > 244) {
        chunks.add(cur.toString());
        cur.clear();
        len = 0;
      }
      cur.writeCharCode(c);
      len += n;
    }
    chunks.add(cur.toString());
    for (var i = 0; i < chunks.length - 1; i++) {
      o.str(3, chunks[i]);
    }
    o
      ..str(1, chunks.last)
      ..str(7, _styles[e.style]);
    _normal(o, e.normal);
    o.pt(11, e.xAxis);
  }

  void _insert(_Out o, CadInsert e, int owner, bool paper) {
    var clipDict = 0;
    if (e.clip.length >= 3 && e.scale.x != 0 && e.scale.y != 0) {
      clipDict = _alloc();
    }
    final h = _head(o, 'INSERT', e.props, owner, paper, extension: clipDict);
    if (clipDict != 0) {
      final base = d.block(e.block)?.basePoint ?? CadVec3.zero;
      final to = InsertClip(e.position, e.scale, e.rotation, base);
      _clips.add((clipDict, h, [for (final p in e.clip) to.toBlock(p)]));
    }
    final array = e.columns != 1 || e.rows != 1;
    o.raw(100, array ? 'AcDbMInsertBlock' : 'AcDbBlockReference');
    if (e.attributes.isNotEmpty) o.i(66, 1);
    o
      ..str(2, _blockName(e.block)!)
      ..pt(10, e.position);
    if (e.scale.x != 1) o.d(41, e.scale.x);
    if (e.scale.y != 1) o.d(42, e.scale.y);
    if (e.scale.z != 1) o.d(43, e.scale.z);
    if (e.rotation != 0) o.d(50, e.rotation * radToDeg);
    if (e.columns != 1) o.i(70, e.columns);
    if (e.rows != 1) o.i(71, e.rows);
    if (e.columnSpacing != 0) o.d(44, e.columnSpacing);
    if (e.rowSpacing != 0) o.d(45, e.rowSpacing);
    _normal(o, e.normal);
    if (e.attributes.isEmpty) return;
    for (var i = 0; i < e.attributes.length; i++) {
      final a = e.attributes[i];
      _head(o, 'ATTRIB', a.props, h, paper);
      _textBody(o, a);
      o.raw(100, 'AcDbAttribute');
      _attributeTail(o, a, i);
    }
    _head(o, 'SEQEND', e.props, h, paper);
  }

  /// Tag, flags and alignment, which ATTRIB and ATTDEF share. A value
  /// whose format names no tag gets one from its position [i].
  void _attributeTail(_Out o, CadText t, int i) {
    final a = t is CadAttribute ? t : null;
    o
      ..str(2, a == null || a.tag.isEmpty ? 'ATTR${i + 1}' : a.tag)
      ..i(
        70,
        a == null
            ? 0
            : (a.hidden ? 1 : 0) |
                  (a.constant ? 2 : 0) |
                  (a.verify ? 4 : 0) |
                  (a.preset ? 8 : 0),
      );
    if (t.vAlign.index != 0) o.i(74, t.vAlign.index);
  }

  void _leader(_Out o, CadLeader e, int owner, bool paper) {
    final note = e.note, linked = _linked[note];
    final kind = linked == null
        ? 3
        : switch (note) {
            CadMText() => 0,
            CadTolerance() => 1,
            CadInsert() => 2,
            _ => 3,
          };
    final style = _dimStyle(e.style);
    // The line under a note isn't saved: its length comes from the text's.
    final under = kind == 0 && e.underlined && style.flag(CadDimVar.textAbove);
    final vertices = under
        ? e.vertices.sublist(0, e.vertices.length - 1)
        : e.vertices;
    var backwards = false;
    var width = 0.0;
    if (kind != 3 && e.vertices.length > 1) {
      final last = e.vertices.last - e.vertices[e.vertices.length - 2];
      backwards = last.dot(e.horizontal) < 0;
      if (under) {
        // An arrowhead of another size is written with a scale of 1.
        final scale = _ownArrow(e, style) ? 1 : style.scale;
        width = last.length - style.number(CadDimVar.gap) * scale;
      }
    }
    _head(o, 'LEADER', e.props, owner, paper);
    o
      ..raw(100, 'AcDbLeader')
      ..str(3, _dimStyles[e.style])
      ..i(71, e.arrow ? 1 : 0)
      ..i(72, e.splined ? 1 : 0)
      ..i(73, kind)
      // The reference has these the wrong way round; see the reader.
      ..i(74, backwards ? 1 : 0)
      ..i(75, under ? 1 : 0)
      ..d(40, note is CadMText && kind == 0 ? note.height : 0)
      ..d(41, width)
      ..i(76, vertices.length);
    for (final v in vertices) {
      o.pt(10, v);
    }
    if (kind != 3) o.h(340, linked!);
    o
      ..pt(210, e.normal)
      ..pt(211, e.horizontal)
      ..pt(212, CadVec3.zero)
      ..pt(213, CadVec3.zero);
    _arrowOverrides(o, e, beside: kind == 0 && !under);
  }

  /// The style written under [name].
  CadDimStyle _dimStyle(String name) =>
      _dimStyleDefs[name.toUpperCase()] ?? CadDimStyle(name);

  /// Whether the arrowhead of [e] isn't as big as [style] has it.
  static bool _ownArrow(CadLeader e, CadDimStyle style) {
    final size = style.arrowSize * style.scale;
    return (e.arrowSize - size).abs() > 1e-9 * size.abs();
  }

  /// Gives [e] its arrowhead where the dimension style has another one
  /// (leaders from multileaders or from other formats).
  /// With [beside], its note has no line under it whatever the style says.
  void _arrowOverrides(_Out o, CadLeader e, {required bool beside}) {
    final style = _dimStyle(e.style);
    _overrides(o, style, {
      if (_ownArrow(e, style)) ...{
        CadDimVar.scale: 1.0,
        CadDimVar.arrowSize: e.arrowSize,
      },
      CadDimVar.leaderBlock: e.arrowBlock,
      if (beside && style.flag(CadDimVar.textAbove)) CadDimVar.textAbove: 0,
    });
  }

  /// Writes those of [values] that differ from what the written [style]
  /// has.
  void _overrides(_Out o, CadDimStyle style, Map<int, Object> values) {
    final out = <DxfTag>[];
    final plain = {for (final t in dimTags(values)) t.code: t.value};
    final base = {for (final t in dimTags(style.values)) t.code: t.value};
    for (final MapEntry(key: code, :value) in values.entries) {
      if (_dimBlockCodes.contains(code)) {
        final block = '$value';
        if (block.toUpperCase() != style.string(code).toUpperCase()) {
          out.add(DxfTag(code, _hex(_blockRecord(block))));
        }
      } else if (code == CadDimVar.textStyle) {
        final name = _styles['$value'];
        if (name != _styles[style.textStyle]) {
          out.add(DxfTag(code, _hex(_styleHandles[name]!)));
        }
      } else if (plain[code] case final v?) {
        final same = value is num
            ? (value - style.number(code)).abs() <= 1e-9 * value.abs()
            : value is CadColor
            ? dimColorIndex(value) == dimColorIndex(style.color(code))
            : v == (base[code] ?? '');
        if (!same) out.add(DxfTag(code, v));
      }
    }
    if (out.isEmpty) return;
    o
      ..raw(1001, 'ACAD')
      ..raw(1000, 'DSTYLE')
      ..raw(1002, '{');
    for (final t in out) {
      o
        ..i(1070, t.code)
        ..raw(switch (t.code) {
          < 10 => 1000,
          >= 340 && <= 344 => 1005,
          final c when dimRealCode(c) => 1040,
          _ => 1070,
        }, t.value);
    }
    o.raw(1002, '}');
  }

  static String _hex(int handle) => handle.toRadixString(16).toUpperCase();

  void _dimension(_Out o, CadDimension e, int owner, bool paper) {
    final kind = e.kind;
    final p = [
      for (var i = 0; i < kind.pointCount; i++)
        i < e.points.length ? e.points[i] : CadVec3.zero,
    ];
    // The one that places the dimension line, or that is measured from.
    final definition = switch (kind) {
      CadDimensionKind.linear || CadDimensionKind.aligned => p[2],
      CadDimensionKind.angularLines || CadDimensionKind.angularPoints => p[3],
      CadDimensionKind.diameter => p[1],
      CadDimensionKind.radius || CadDimensionKind.ordinate => p[0],
    };
    _head(
      o,
      'DIMENSION',
      e.props,
      owner,
      paper,
      extension: _dimensionDicts[e] ?? 0,
    );
    o
      ..raw(100, 'AcDbDimension')
      ..raw(2, _dimensionBlocks[e]!.name)
      ..pt(10, definition)
      ..pt(11, wcsToOcs(e.normal, e.textPosition ?? definition))
      ..i(
        70,
        kind.index |
            32 | // the block is this dimension's own
            (kind == CadDimensionKind.ordinate && e.alongX ? 64 : 0) |
            (e.textMoved ? 128 : 0),
      );
    if (e.text.isNotEmpty) o.raw(1, caretSafe(escapeDxfString(e.text)));
    o
      ..i(71, 5)
      ..d(42, e.measurement ?? 0);
    if (e.textRotation != 0) o.d(53, e.textRotation * radToDeg);
    if (e.horizontal != 0) o.d(51, -e.horizontal * radToDeg);
    _normal(o, e.normal);
    o.str(3, _dimStyles[e.style.name]);
    switch (kind) {
      case CadDimensionKind.linear || CadDimensionKind.aligned:
        o
          ..raw(100, 'AcDbAlignedDimension')
          ..pt(13, p[0])
          ..pt(14, p[1]);
        if (kind == CadDimensionKind.linear) {
          o.d(50, e.angle * radToDeg);
        }
        if (e.oblique != 0) o.d(52, e.oblique * radToDeg);
        if (kind == CadDimensionKind.linear) {
          o.raw(100, 'AcDbRotatedDimension');
        }
      case CadDimensionKind.angularLines:
        o
          ..raw(100, 'AcDb2LineAngularDimension')
          ..pt(13, p[0])
          ..pt(14, p[1])
          ..pt(15, p[2])
          ..pt(16, wcsToOcs(e.normal, p[4]));
      case CadDimensionKind.angularPoints:
        o
          ..raw(100, 'AcDb3PointAngularDimension')
          ..pt(13, p[1])
          ..pt(14, p[2])
          ..pt(15, p[0]);
      case CadDimensionKind.diameter || CadDimensionKind.radius:
        o
          ..raw(
            100,
            kind == CadDimensionKind.radius
                ? 'AcDbRadialDimension'
                : 'AcDbDiametricDimension',
          )
          ..pt(15, kind == CadDimensionKind.radius ? p[1] : p[0])
          ..d(40, e.leaderLength);
      case CadDimensionKind.ordinate:
        o
          ..raw(100, 'AcDbOrdinateDimension')
          ..pt(13, p[1])
          ..pt(14, p[2]);
    }
    final style = _dimStyle(e.style.name);
    _overrides(o, style, {
      // A pasted dimension can lack what the style of that name sets here.
      for (final MapEntry(key: code, :value) in style.values.entries)
        code: switch (value) {
          num() => e.style.number(code),
          CadColor() => e.style.color(code),
          _ when code == CadDimVar.textStyle => e.style.textStyle,
          _ => e.style.string(code),
        },
      ...e.style.values,
    });
    if (_sheetLinks[e] case final links?) {
      o.raw(1001, sheetLinkApp);
      for (final (i, v, object) in links) {
        o
          ..i(1070, i)
          ..raw(1005, _hex(_seen[v]!))
          ..raw(1005, _hex(_seen[object]!));
      }
    }
  }

  void _wipeout(_Out o, CadWipeout e, int owner, bool paper) {
    if (e.boundary.length < 3) return;
    _wipeoutFrames = (_wipeoutFrames ?? false) || e.frame;
    // The plane of the boundary (Newell's method), facing up.
    var n = CadVec3.zero;
    for (var i = 0; i < e.boundary.length; i++) {
      final a = e.boundary[i], b = e.boundary[(i + 1) % e.boundary.length];
      n += CadVec3(
        (a.y - b.y) * (a.z + b.z),
        (a.z - b.z) * (a.x + b.x),
        (a.x - b.x) * (a.y + b.y),
      );
    }
    n = n.normalized() * (n.z < 0 ? -1 : 1);
    final (x, y, z) = n.x.abs() < 1e-9 && n.y.abs() < 1e-9
        ? (const CadVec3(1, 0), const CadVec3(0, 1), CadVec3.unitZ)
        : ocsAxes(n);
    // A one pixel image as large as the boundary, clipped to it.
    final box = CadBounds();
    for (final p in e.boundary) {
      box.add(p.dot(x), p.dot(y));
    }
    final w = box.width > 0 ? box.width : 1.0;
    final h = box.height > 0 ? box.height : 1.0;
    final corners = [...e.boundary, e.boundary.first];
    _head(o, 'WIPEOUT', e.props, owner, paper);
    o
      ..raw(100, 'AcDbWipeout')
      ..i(90, 0)
      ..pt(10, x * box.minX + y * box.minY + z * e.boundary.first.dot(z))
      ..pt(11, x * w)
      ..pt(12, y * h)
      ..pt2(13, 1, 1)
      ..h(340, 0)
      ..i(70, 7)
      ..i(280, 1)
      ..i(281, 50)
      ..i(282, 50)
      ..i(283, 0)
      ..h(360, 0)
      ..i(71, 2)
      ..i(91, corners.length);
    for (final p in corners) {
      o.pt2(
        14,
        (p.dot(x) - box.minX) / w - 0.5,
        0.5 - (p.dot(y) - box.minY) / h,
      );
    }
  }

  _MLineStyleOut _mlineStyle(CadMLineStyle s) {
    final key = [
      s.name.toUpperCase(),
      s.description,
      s.flags,
      s.fillColor,
      s.startAngle,
      s.endAngle,
      for (final l in s.elements) ...[l.offset, l.color, l.linetype],
    ].join('\u0000');
    return _mlineStyles[key] ??= () {
      final clean = s.name.replaceAll(_Names._invalid, '_').trim();
      final name = _mlineNames.add(key, fixed: clean.isEmpty ? '_' : clean);
      return _MLineStyleOut(
        name.toUpperCase() == 'STANDARD' ? 0x18 : _alloc(),
        name,
        s,
      );
    }();
  }

  void _mline(_Out o, CadMLine e, int owner, bool paper) {
    if (e.vertices.isEmpty) return;
    final style = _mlineStyle(e.style);
    _head(o, 'MLINE', e.props, owner, paper);
    o
      ..raw(100, 'AcDbMline')
      ..str(2, style.name)
      ..h(340, style.handle)
      ..d(40, e.scale)
      ..i(70, e.justification)
      ..i(
        71,
        1 | (e.closed ? 2 : 0) | (e.startCap ? 0 : 4) | (e.endCap ? 0 : 8),
      )
      ..i(72, e.vertices.length)
      ..i(73, e.style.elements.length)
      ..pt(10, e.vertices.first.point)
      ..pt(210, e.normal);
    for (final v in e.vertices) {
      o
        ..pt(11, v.point)
        ..pt(12, v.direction)
        ..pt(13, v.miter);
      for (var k = 0; k < e.style.elements.length; k++) {
        final params = k < v.params.length ? v.params[k] : const <double>[];
        o.i(74, params.length);
        for (final p in params) {
          o.d(41, p);
        }
        o.i(75, 0);
      }
    }
  }

  void _mlineStyleObject(_Out o, _MLineStyleOut s, int dict) {
    void color(CadColor c) {
      switch (c) {
        case CadByBlock():
          o.i(62, 0);
        case CadByLayer():
          o.i(62, 256);
        case CadIndexColor(:final index):
          o.i(62, index.clamp(1, 255));
        case CadTrueColor(:final rgb):
          o
            ..i(62, nearestAci(rgb))
            ..i(420, rgb & 0xFFFFFF);
      }
    }

    o
      ..raw(0, 'MLINESTYLE')
      ..h(5, s.handle)
      ..raw(102, '{ACAD_REACTORS')
      ..h(330, dict)
      ..raw(102, '}')
      ..h(330, dict)
      ..raw(100, 'AcDbMlineStyle')
      ..str(2, s.name)
      ..i(70, s.style.flags)
      ..str(3, s.style.description);
    color(s.style.fillColor);
    o
      ..d(51, s.style.startAngle * radToDeg)
      ..d(52, s.style.endAngle * radToDeg)
      ..i(71, s.style.elements.length);
    for (final l in s.style.elements) {
      o.d(49, l.offset);
      color(l.color);
      final linetype = l.linetype;
      o.str(6, switch (linetype.name) {
        final n? => _ltype(n),
        null => linetype.isByBlock ? 'BYBLOCK' : 'BYLAYER',
      });
    }
  }

  void _tolerance(_Out o, CadTolerance e, int owner, bool paper) {
    _head(o, 'TOLERANCE', e.props, owner, paper);
    o
      ..raw(100, 'AcDbFcf')
      ..str(3, _dimStyles[e.style])
      ..pt(10, e.position)
      ..raw(
        1,
        e.text.split('\n').map((l) => caretSafe(escapeDxfString(l))).join('^J'),
      )
      ..pt(210, e.normal)
      ..pt(11, e.xAxis);
    // What the dimension style has otherwise, or isn't there to say.
    final style = _dimStyle(e.style);
    bool differs(double a, double b) => (a - b).abs() > 1e-9 * a.abs();
    _overrides(o, style, {
      if (differs(e.textHeight, style.textHeight * style.scale) ||
          differs(e.gap, style.gap * style.scale)) ...{
        CadDimVar.scale: 1.0,
        CadDimVar.textHeight: e.textHeight,
        CadDimVar.gap: e.gap,
      },
      CadDimVar.lineColor: e.lineColor,
      CadDimVar.textColor: e.textColor,
      CadDimVar.textStyle: e.textStyle,
    });
  }

  void _image(_Out o, CadImage e, int owner, bool paper) {
    final h = _head(o, 'IMAGE', e.props, owner, paper);
    _imageFrames = _imageFrames || e.frame;
    final def = _images[e.path] ??= _ImageDef(_alloc(), e);
    final reactor = _alloc();
    def.users.add((h, reactor));
    // Without a boundary of its own an image is clipped to its edges,
    // half a pixel outside the outer pixel centres.
    final clip = e.clip.length >= 2
        ? e.clip
        : [
            const CadVec3(-0.5, -0.5),
            CadVec3(e.pixelWidth - 0.5, e.pixelHeight - 0.5),
          ];
    o
      ..raw(100, 'AcDbRasterImage')
      ..i(90, 0)
      ..pt(10, e.position)
      ..pt(11, e.u)
      ..pt(12, e.v)
      ..pt2(13, e.pixelWidth, e.pixelHeight)
      ..h(340, def.handle)
      ..i(70, e.displayFlags)
      ..i(280, e.clipped ? 1 : 0)
      ..i(281, e.brightness.clamp(0, 100))
      ..i(282, e.contrast.clamp(0, 100))
      ..i(283, e.fade.clamp(0, 100))
      ..h(360, reactor)
      ..i(71, clip.length == 2 ? 1 : 2)
      ..i(91, clip.length);
    for (final c in clip) {
      o.pt2(14, c.x, c.y);
    }
  }

  void _viewport(_Out o, CadViewport e, int owner, bool paper, int id) {
    final handle = _head(o, 'VIEWPORT', e.props, owner, paper);
    if (e.layerLooks.isNotEmpty) _looking.add((handle, e));
    o
      ..raw(100, 'AcDbViewport')
      ..pt(10, e.center)
      ..d(40, e.width)
      ..d(41, e.height)
      ..i(68, e.on ? id : 0)
      ..i(69, id)
      ..pt2(12, e.viewCenter.x, e.viewCenter.y)
      ..pt2(13, 0, 0)
      ..pt2(14, 10, 10)
      ..pt2(15, 10, 10)
      ..pt(16, e.viewDirection)
      ..pt(17, e.viewTarget)
      ..d(42, 50)
      ..d(43, 0)
      ..d(44, 0)
      ..d(45, e.viewHeight)
      ..d(50, 0)
      ..d(51, e.twist * radToDeg)
      ..i(72, 1000);
    for (final l in e.frozenLayers) {
      o.h(331, _layerHandles[_layers[l]]!);
    }
    final shape = _linked[e.boundary];
    o.i(
      90,
      32800 |
          (e.on ? 0 : 0x20000) |
          (e.locked ? 0x4000 : 0) |
          (shape != null ? 0x10000 : 0),
    );
    if (shape != null) o.h(340, shape);
    o
      ..raw(1, '')
      ..i(281, e.style.renderMode)
      ..i(71, 1)
      ..i(74, 0)
      ..pt(110, CadVec3.zero)
      ..pt(111, const CadVec3(1, 0, 0))
      ..pt(112, const CadVec3(0, 1, 0))
      ..i(79, 0)
      ..d(146, 0);
    _ownStyle(o, e.style);
    if (e.name.isNotEmpty) {
      o
        ..raw(1001, viewportNameApp)
        ..str(1000, e.name);
    }
  }

  void _ownStyle(_Out o, CadViewStyle style) {
    if (!_hasOwnStyle(style)) return;
    o
      ..raw(1001, viewStyleApp)
      ..raw(1000, style.name);
  }

  /// Whether the render mode alone doesn't tell [style].
  static bool _hasOwnStyle(CadViewStyle style) =>
      CadViewStyle.ofRenderMode(style.renderMode) != style;

  void _hatch(_Out o, CadHatch e, int owner, bool paper) {
    final linked = _linked.containsKey(e);
    _head(o, 'HATCH', e.props, owner, paper);
    final name = e.pattern.isNotEmpty
        ? e.pattern
        : e.solid
        ? 'SOLID'
        : 'USER';
    o
      ..raw(100, 'AcDbHatch')
      ..pt(10, CadVec3(0, 0, e.elevation))
      ..pt(210, e.normal)
      ..str(2, name)
      ..i(70, e.solid ? 1 : 0)
      ..i(71, linked ? 1 : 0)
      ..i(91, e.loops.length);
    for (var i = 0; i < e.loops.length; i++) {
      final loop = e.loops[i];
      final bulges = loop.any((v) => v.bulge != 0);
      o
        ..i(92, i == 0 ? 3 : 2)
        ..i(72, bulges ? 1 : 0)
        ..i(73, 1)
        ..i(93, loop.length);
      for (final v in loop) {
        o.pt2(10, v.x, v.y);
        if (bulges) o.d(42, v.bulge);
      }
      final sources = linked ? e.loopSources[i] : const <int>[];
      o.i(97, sources.length);
      for (final s in sources) {
        o.h(330, _linked[e.boundary[s]]!);
      }
    }
    o
      ..i(75, 0)
      ..i(76, e.solid || e.pattern.isNotEmpty ? 1 : 0);
    if (!e.solid) {
      o
        ..d(52, 0)
        ..d(41, 1)
        ..i(77, 0)
        ..i(78, e.patternLines.length);
      for (final l in e.patternLines) {
        o
          ..d(53, l.angle * radToDeg)
          ..d(43, l.base.x)
          ..d(44, l.base.y)
          ..d(45, l.offset.x)
          ..d(46, l.offset.y)
          ..i(79, l.dashes.length);
        for (final dash in l.dashes) {
          o.d(49, dash);
        }
      }
    }
    final seed = e.normal.isUnitZ ? e.seed : null;
    o.i(98, seed == null ? 0 : 1);
    if (seed != null) o.pt2(10, seed.x, seed.y);
  }

  // -------------------------------------------------------------- objects

  void _writeObjects(
    _Out o,
    int root,
    int groups,
    int layouts,
    int mlines,
    int modelLayout,
  ) {
    void dict(
      int handle,
      int owner,
      Map<String, int> entries, {
      bool owns = false,
    }) {
      o
        ..raw(0, 'DICTIONARY')
        ..h(5, handle);
      if (owner != 0) {
        o
          ..raw(102, '{ACAD_REACTORS')
          ..h(330, owner)
          ..raw(102, '}');
      }
      o
        ..h(330, owner)
        ..raw(100, 'AcDbDictionary');
      if (owns) o.i(280, 1);
      o.i(281, 1);
      for (final e in entries.entries) {
        o
          ..str(3, e.key)
          ..h(owns ? 360 : 350, e.value);
      }
    }

    final imageDict = _images.isEmpty ? 0 : _alloc();
    final imageVars = _images.isEmpty ? 0 : _alloc();
    final frames = _wipeoutFrames == null ? 0 : _alloc();
    if (!_mlineNames._used.contains('STANDARD')) {
      _mlineStyle(const CadMLineStyle('Standard'));
    }
    dict(root, 0, {
      if (imageDict != 0) 'ACAD_IMAGE_DICT': imageDict,
      if (imageVars != 0) 'ACAD_IMAGE_VARS': imageVars,
      'ACAD_GROUP': groups,
      'ACAD_LAYOUT': layouts,
      'ACAD_MLINESTYLE': mlines,
      if (frames != 0) 'ACAD_WIPEOUT_VARS': frames,
    });
    dict(groups, root, const {});
    dict(layouts, root, {
      'Model': modelLayout,
      for (final l in _layouts) l.name: l.handle,
    });
    dict(mlines, root, {for (final s in _mlineStyles.values) s.name: s.handle});

    if (imageDict != 0) {
      final names = _Names();
      dict(imageDict, root, {
        for (final e in _images.entries)
          names.add(_imageName(e.key)): e.value.handle,
      });
      for (final e in _images.entries) {
        _imageDef(o, e.key, e.value, imageDict);
      }
      o
        ..raw(0, 'RASTERVARIABLES')
        ..h(5, imageVars)
        ..raw(102, '{ACAD_REACTORS')
        ..h(330, root)
        ..raw(102, '}')
        ..h(330, root)
        ..raw(100, 'AcDbRasterVariables')
        ..i(90, 0)
        ..i(70, _imageFrames ? 1 : 0)
        ..i(71, 1)
        ..i(72, 0);
    }

    for (final (handle, insert, boundary) in _clips) {
      final filters = _alloc(), filter = _alloc();
      dict(handle, insert, {'ACAD_FILTER': filters}, owns: true);
      dict(filters, handle, {'SPATIAL': filter}, owns: true);
      _spatialFilter(o, filter, filters, boundary);
    }

    for (final (d, handle, link, own, links) in _dimensionLinks) {
      dict(handle, own, {'ACAD_DIMASSOC': link}, owns: true);
      _dimensionLink(o, d, link, handle, own, links);
    }
    for (final b in _userBlocks) {
      // As base 64, so that no program changes its spaces or letters.
      final kept = {
        if (b.source case final source?)
          blockSourceKey: (_alloc(), utf8.encode(source)),
        if (b.solid case final solid?)
          blockSolidKey: (_alloc(), writeKeptSolid(solid)),
      };
      if (kept.isEmpty) continue;
      dict(b.sourceDict, b.record, {
        for (final MapEntry(:key, value: (record, _)) in kept.entries)
          key: record,
      }, owns: true);
      for (final (record, bytes) in kept.values) {
        o
          ..raw(0, 'XRECORD')
          ..h(5, record)
          ..h(330, b.sourceDict)
          ..raw(100, 'AcDbXrecord')
          ..i(280, 1);
        final text = base64.encode(bytes);
        for (var i = 0; i < text.length; i += 240) {
          o.raw(1, text.substring(i, math.min(i + 240, text.length)));
        }
      }
    }

    for (final MapEntry(key: layer, value: owner) in _lookDicts.entries) {
      _layerLooks(o, layer, owner, dict);
    }

    _layout(o, modelLayout, layouts, 'Model', 0, _model.record, null);
    for (final l in _layouts) {
      _layout(o, l.handle, layouts, l.name, l.tabOrder, l.block.record, l);
    }

    for (final s in _mlineStyles.values) {
      _mlineStyleObject(o, s, mlines);
    }
    if (frames != 0) {
      o
        ..raw(0, 'WIPEOUTVARIABLES')
        ..h(5, frames)
        ..raw(102, '{ACAD_REACTORS')
        ..h(330, root)
        ..raw(102, '}')
        ..h(330, root)
        ..raw(100, 'AcDbWipeoutVariables')
        ..i(70, _wipeoutFrames! ? 1 : 0);
    }
  }

  /// What viewports show [layer] with, in its extension dictionary [owner].
  void _layerLooks(
    _Out o,
    String layer,
    int owner,
    void Function(int, int, Map<String, int>, {bool owns}) dict,
  ) {
    final looks = [
      for (final (handle, v) in _looking)
        for (final MapEntry(:key, :value) in v.layerLooks.entries)
          if (_layers[key] == layer) (handle, value),
    ];
    final kinds = <(String, String, void Function()? Function(CadLayerLook))>[
      (
        'ADSK_XREC_LAYER_ALPHA_OVR',
        'ALPHA',
        (l) => switch (l.opacity) {
          final v? => () => o.i(440, _transparency(v)),
          null => null,
        },
      ),
      (
        'ADSK_XREC_LAYER_COLOR_OVR',
        'COLOR',
        (l) => switch (l.color) {
          CadIndexColor(:final index) when index > 0 && index < 256 =>
            () => o.i(420, (0xC3000000 | index).toSigned(32)),
          CadTrueColor(:final rgb) => () => o.i(
            420,
            (0xC2000000 | rgb & 0xFFFFFF).toSigned(32),
          ),
          _ => null,
        },
      ),
      (
        'ADSK_XREC_LAYER_LINETYPE_OVR',
        'LINETYPE',
        (l) => switch (l.linetype) {
          final v? => () => o.h(343, _ltypeHandles[_ltype(v)]!),
          null => null,
        },
      ),
      (
        'ADSK_XREC_LAYER_LINEWT_OVR',
        'LINEWT',
        (l) => switch (l.lineweight) {
          final v? => () => o.i(91, snapLineweight(v)),
          null => null,
        },
      ),
    ];
    final written = [
      for (final (name, group, value) in kinds)
        (
          name,
          group,
          [
            for (final (handle, look) in looks)
              if (value(look) case final write?) (handle, write),
          ],
        ),
    ].where((k) => k.$3.isNotEmpty).toList();
    final handles = {for (final (name, _, _) in written) name: _alloc()};
    dict(owner, _layerHandles[layer]!, handles, owns: true);
    for (final (name, group, values) in written) {
      o
        ..raw(0, 'XRECORD')
        ..h(5, handles[name]!)
        ..raw(102, '{ACAD_REACTORS')
        ..h(330, owner)
        ..raw(102, '}')
        ..h(330, owner)
        ..raw(100, 'AcDbXrecord')
        ..i(280, 1);
      for (final (viewport, write) in values) {
        o
          ..raw(102, '{ADSK_LYR_${group}_OVERRIDE')
          ..h(335, viewport);
        write();
        o.raw(102, '}');
      }
    }
  }

  /// The file name without folder and extension, as AutoCAD names images.
  static String _imageName(String path) {
    final file = path.substring(path.lastIndexOf(RegExp(r'[/\\]')) + 1);
    final dot = file.lastIndexOf('.');
    return dot > 0 ? file.substring(0, dot) : file;
  }

  void _imageDef(_Out o, String path, _ImageDef def, int dict) {
    o
      ..raw(0, 'IMAGEDEF')
      ..h(5, def.handle)
      ..raw(102, '{ACAD_REACTORS')
      ..h(330, dict);
    for (final (_, reactor) in def.users) {
      o.h(330, reactor);
    }
    o
      ..raw(102, '}')
      ..h(330, dict)
      ..raw(100, 'AcDbRasterImageDef')
      ..i(90, 0)
      ..str(1, path)
      ..pt2(10, def.first.pixelWidth, def.first.pixelHeight)
      ..pt2(11, 1, 1)
      ..i(280, 1)
      ..i(281, 0);
    for (final (image, reactor) in def.users) {
      o
        ..raw(0, 'IMAGEDEF_REACTOR')
        ..h(5, reactor)
        ..h(330, image)
        ..raw(100, 'AcDbRasterImageDefReactor')
        ..i(90, 2)
        ..h(330, image);
    }
  }

  /// The boundary of a clipped block reference (AutoCAD's XCLIP), in block
  /// coordinates, so both matrices are the identity.
  void _spatialFilter(_Out o, int handle, int owner, List<CadVec3> boundary) {
    o
      ..raw(0, 'SPATIAL_FILTER')
      ..h(5, handle)
      ..raw(102, '{ACAD_REACTORS')
      ..h(330, owner)
      ..raw(102, '}')
      ..h(330, owner)
      ..raw(100, 'AcDbFilter')
      ..raw(100, 'AcDbSpatialFilter')
      ..i(70, boundary.length);
    for (final p in boundary) {
      o.pt2(10, p.x, p.y);
    }
    o
      ..pt(210, CadVec3.unitZ)
      ..pt(11, CadVec3.zero)
      ..i(71, 1)
      ..i(72, 0)
      ..i(73, 0);
    for (var m = 0; m < 2; m++) {
      for (var i = 0; i < 12; i++) {
        o.d(40, i % 5 == 0 ? 1 : 0);
      }
    }
  }

  void _layout(
    _Out o,
    int handle,
    int owner,
    String name,
    int tab,
    int record,
    _LayoutOut? l,
  ) {
    final perMm = l?.unitsPerMm;
    final ok = perMm != null && perMm > 0 && perMm.isFinite;
    final isModel = l == null;
    o
      ..raw(0, 'LAYOUT')
      ..h(5, handle)
      ..raw(102, '{ACAD_REACTORS')
      ..h(330, owner)
      ..raw(102, '}')
      ..h(330, owner)
      ..raw(100, 'AcDbPlotSettings');
    final kept = isModel ? _data.modelPlot : _keptPlot(l);
    if (kept.isNotEmpty) {
      for (final t in kept) {
        o.raw(t.code, t.value);
      }
    } else {
      _defaultPlotSettings(
        o,
        isModel,
        ok ? perMm : 1,
        l?.page,
        styles: _data.layoutPlots
            .where((p) => p.block == l?.source)
            .firstOrNull
            ?.tags
            .where((t) => t.code == 7)
            .firstOrNull,
      );
    }
    o
      ..raw(100, 'AcDbLayout')
      ..str(1, name)
      ..i(70, 1)
      ..i(71, tab)
      ..pt2(10, 0, 0)
      ..pt2(11, 420, 297)
      ..pt(12, CadVec3.zero)
      ..pt(14, CadVec3.zero)
      ..pt(15, CadVec3.zero)
      ..d(146, 0)
      ..pt(13, CadVec3.zero)
      ..pt(16, const CadVec3(1, 0, 0))
      ..pt(17, const CadVec3(0, 1, 0))
      ..i(76, 0)
      ..h(330, record);
  }

  /// The plot settings [l] was read with, or those of the layout it is a
  /// copy of. None when its paper or scale has changed since.
  List<DxfTag> _keptPlot(_LayoutOut l) {
    final same = _data.layoutPlots.where(
      (p) => identical(p.page, l.page) && p.unitsPerMm == l.unitsPerMm,
    );
    return (same.where((p) => p.block == l.source).firstOrNull ??
                same.where((p) => p.page != null).firstOrNull)
            ?.tags ??
        const [];
  }

  /// Plot settings for [page], turned the way it is read; an unnamed A3
  /// sheet when that isn't known. [styles] names the plot style table.
  void _defaultPlotSettings(
    _Out o,
    bool isModel,
    double perMm,
    CadPageSetup? page, {
    DxfTag? styles,
  }) {
    final p = page ?? const CadPageSetup(width: 420, height: 297);
    final w = p.width.toStringAsFixed(2), h = p.height.toStringAsFixed(2);
    final window = p.window;
    // 688: standard scale, plot styles, print lineweights, viewports first.
    // A window or extents plot at "standard scale 0" would be scaled to fit.
    var flags = isModel ? 1712 : 688;
    if (p.area != CadPlotArea.layout && !p.scaleToFit) flags &= ~16;
    if (p.centered) flags |= 4;
    o
      ..raw(1, '')
      ..raw(2, 'none_device')
      ..raw(4, page == null ? '' : 'User_(${w}_x_${h}_MM)')
      ..raw(6, '')
      ..d(40, p.left)
      ..d(41, p.bottom)
      ..d(42, p.right)
      ..d(43, p.top)
      ..d(44, p.width)
      ..d(45, p.height)
      ..d(46, p.offsetX)
      ..d(47, p.offsetY)
      ..d(48, window?.minX ?? 0)
      ..d(49, window?.minY ?? 0)
      ..d(140, window?.maxX ?? 0)
      ..d(141, window?.maxY ?? 0)
      ..d(142, 1)
      ..d(143, perMm)
      ..i(70, flags)
      ..i(72, 1)
      ..i(73, 0)
      ..i(
        74,
        isModel
            ? 0
            : switch (p.area) {
                CadPlotArea.layout => 5,
                CadPlotArea.window => 4,
                CadPlotArea.extents => 1,
              },
      )
      ..raw(7, styles?.value ?? '')
      ..i(75, 0)
      ..d(147, 1 / perMm)
      ..d(148, 0)
      ..d(149, 0);
  }
}
