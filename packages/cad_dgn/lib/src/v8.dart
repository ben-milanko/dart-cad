import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart'
    show InputMemoryStream, OutputMemoryStream, ZLibDecoder, ZLibEncoder;
import 'package:cad_model/cad_model.dart';

import 'cfb.dart';
import 'cfb_writer.dart';
import 'complex.dart';
import 'curve.dart';
import 'default_colors.dart';
import 'v7.dart' show DgnFormatException;

part 'v8_writer.dart';

// MicroStation V8 design files, reverse engineered from sample files.
//
// There is no public specification. Everything here was worked out by
// comparing decoded values with PDF plots of the same drawings and with
// GDAL's reference output for its test file; the notes next to each offset
// say what was checked.
//
// Container: an OLE compound file. Non-model data (levels, colours, text
// styles, shared cell definitions) lives in `Dgn^Nm/$n`; each model has a
// folder `Dgn-Md/#nnnnnn` with a header stream `Dgn~Mh`, control elements
// in `Dgn^C/$n` and graphic elements in `Dgn^G/$n`. Element streams are a
// 16-byte header (u32 element count, ...) followed by zlib data; the
// inflated data holds elements back to back, each after a u32 of 0.
//
// Element layout (byte offsets from the element start, little-endian):
//
//     0  u32  type (low 8 bits) and flags: 0x20000000 complex header,
//             0x40000000 complex component
//     4  u32  words to follow: the element is 4 + 2 * words bytes
//     8  u32  attribute offset in words: linkages start at 2 * this
//    12  u32  level id (for table entries: the table id)
//    16  u64  element id
//    24  f64  last modified
//
// Graphic elements continue with a display header:
//
//    32  u32  graphic group
//    40  u16  properties; 0x0800 marks a 3D element
//    44  i32  line style (0x7FFFFFFF by level)
//    48  u32  weight (0xFFFFFFFF by level)
//    52  u32  colour (0xFFFFFFFF by level; > 255 is an extended colour, its
//             number from 1 above the closest index in the low byte)
//    56  6 x i64 range: low x, y, z then size x, y, z
//   104  type-specific data
//
// 2D and 3D elements can share a model; 3D elements store three
// coordinates and a quaternion or 3x3 matrix instead of an angle.

abstract final class _T {
  static const cellHeader = 2;
  static const line = 3;
  static const lineString = 4;
  static const colorTable = 5;
  static const shape = 6;
  static const textNode = 7;
  static const curve = 11;
  static const complexChain = 12;
  static const complexShape = 14;
  static const ellipse = 15;
  static const arc = 16;
  static const text = 17;
  static const bsplinePoles = 21;
  static const pointString = 22;
  static const bsplineKnots = 26;
  static const bsplineCurve = 27;
  static const bsplineWeights = 28;
  static const dimension = 33;
  static const sharedCellDef = 34;
  static const sharedCell = 35;
  static const multiline = 36;
  static const tag = 37;
  static const tableEntry = 95;
  static const referenceAttachment = 100;
}

class _El {
  _El(this.b, this.d, this.p, this.len);

  final Uint8List b;
  final ByteData d;
  final int p;
  final int len;
  final children = <_El>[];

  /// Path of the stream it is in.
  String? stream;

  int get _w0 => d.getUint32(p, Endian.little);
  int get type => _w0 & 0xFF;
  bool get isHeader => _w0 & 0x20000000 != 0;
  bool get isComponent => _w0 & 0x40000000 != 0;
  int get level => u32(12);
  int get id => u32(16);
  int get props => u16(40);
  bool get is3d => props & 0x0800 != 0;

  /// Property bit 0x0080: not displayed (template tags on the samples'
  /// title blocks, which the plots leave out). Same bit as in V7.
  bool get invisible => props & 0x0080 != 0;

  /// Element class in the low four bits of the properties (as in V7);
  /// 2 is construction geometry, which plots leave out (a box drawn
  /// around a sheet's location label in the samples).
  bool get construction => props & 0x000F == 2;

  /// Property bit 0x8000 (the H bit, as in V7): a closed element is a hole.
  bool get hole => props & 0x8000 != 0;

  /// Display priority: what has a higher one is drawn over the rest, and
  /// what has the same in the order of the file. Many elements have the
  /// lowest number there is for none. The parts of complex elements and
  /// text nodes can have one where the element itself doesn't.
  int get priority {
    if (is3d) return 0;
    final v = i32(36);
    if (v != 0 && v != -0x80000000) return v;
    return switch (type) {
      _T.complexChain ||
      _T.complexShape ||
      _T.textNode => children.firstOrNull?.priority ?? 0,
      _ => 0,
    };
  }

  int get style => i32(44);
  int get weight => u32(48);
  int get color => u32(52);

  /// Number of components of a complex header, those inside its components
  /// included: with that every header in the samples has as many as it says.
  int get componentCount => len >= 0x6C ? u32(0x68) : 0;

  int get linkageStart => (u32(8) * 2).clamp(0, len);

  bool has(int at, int n) => at >= 0 && at + n <= len;
  int u8(int at) => has(at, 1) ? b[p + at] : 0;
  int u16(int at) => has(at, 2) ? d.getUint16(p + at, Endian.little) : 0;
  int u32(int at) => has(at, 4) ? d.getUint32(p + at, Endian.little) : 0;
  int i64(int at) => has(at, 8) ? u32(at) + i32(at + 4) * 0x100000000 : 0;
  int i32(int at) => has(at, 4) ? d.getInt32(p + at, Endian.little) : 0;
  double f64(int at) => has(at, 8) ? d.getFloat64(p + at, Endian.little) : 0;

  /// Linkages as (header word, id, byte offset, byte length).
  /// (A list rather than a sync* generator, which is several times
  /// slower to iterate and this is asked of most elements.)
  List<({int id, int at, int length})> get linkages {
    final out = <({int id, int at, int length})>[];
    var at = linkageStart;
    while (at + 4 <= len) {
      final header = u16(at);
      if (header == 0) break;
      // Bit 12 set: the low byte is the size in words minus one.
      final words = header & 0x1000 != 0 ? (header & 0xFF) + 1 : 4;
      out.add((id: u16(at + 2), at: at, length: words * 2));
      at += words * 2;
    }
    return out;
  }

  /// A string linkage (id 0x56D2) of [subtype]: 1 is an element's name.
  String? stringLinkage(int subtype) {
    for (final l in linkages) {
      if (l.id != 0x56D2 || u32(l.at + 4) != subtype) continue;
      return _string(l.at + 12, u32(l.at + 8), l.at + l.length);
    }
    return null;
  }

  String name() => stringLinkage(1) ?? '';

  /// A string of [n] bytes at [at] (UTF-16 when it starts FF FE or FF FD),
  /// stopping at a terminator and at [end].
  String _string(int at, int n, [int? end]) {
    end = math.min(end ?? len, math.min(len, at + n));
    if (at >= end) return '';
    return decodeDgnString(Uint8List.sublistView(b, p + at, p + end));
  }
}

/// Decodes a DGN string: 8-bit, or UTF-16LE after an FF FE / FF FD marker.
String decodeDgnString(Uint8List raw) {
  var start = 0;
  if (raw.length >= 2 && raw[0] == 0xFF && (raw[1] == 0xFE || raw[1] == 0xFD)) {
    start = 2;
    // V8 text writes FF FE 01 00 then single-byte characters; plain UTF-16
    // follows FF FD.
    if (raw[1] == 0xFE && raw.length >= 4 && raw[2] == 1 && raw[3] == 0) {
      start = 4;
    } else {
      final units = <int>[];
      for (var i = start; i + 1 < raw.length; i += 2) {
        final u = raw[i] | (raw[i + 1] << 8);
        if (u == 0) break;
        units.add(u);
      }
      return String.fromCharCodes(units);
    }
  }
  var end = raw.indexOf(0, start);
  if (end < 0) end = raw.length;
  // Latin-1 (the V8 text in the samples is ANSI code page 1252).
  return String.fromCharCodes(raw, start, end);
}

/// What converting one element produced: ranges in the output, the skip
/// log and the diagnostics (see DgnV8Reader._convertAll).
typedef _Converted = ({
  int start,
  int end,
  int skipStart,
  int skipEnd,
  int diagStart,
  int diagEnd,
});

class _Level {
  _Level(this.id, this.name, this.colour, this.weight, this.style, this.on);
  final int id;
  final String name;
  final int colour;
  final int weight;
  final int style;
  final bool on;
}

/// How a reference shows a model: without the levels [hidden], when it is
/// the model's reference to itself, without such references in turn, when
/// [alone], without those shown on request only (see
/// [DgnV8Reader._nestedOnRequest]), and with notes that keep their size on
/// paper [notes] times larger.
typedef _View = ({Set<int> hidden, bool ofItself, bool alone, double notes});

class _Model {
  _Model(
    this.index,
    this.name,
    this.uorPerMaster,
    this.isSheet, [
    this.masterPerMm = 1,
  ]);
  final int index;
  final String name;
  final double uorPerMaster;
  final bool isSheet;

  /// Master units per millimetre, for sizing standard line styles.
  final double masterPerMm;
  final graphics = <_El>[];
  final control = <_El>[];

  /// Its storage in the file, when it is one of the file's own.
  String folder = '';
  String get blockName => blockNameOverride ?? '*Model_$name';

  /// Block name of a model read from a referenced file.
  String? blockNameOverride;

  /// The model as seen through a reference attachment, the [n]th (from 0)
  /// of the ways it is seen (see [_View]).
  String refBlockName(int n) =>
      '*Model_$name (reference${n == 0 ? '' : ' ${n + 1}'})';

  /// Levels that only hold frames references are cut to.
  Set<int> frameLevels = const {};

  /// Whether the block called [name] shows this model.
  bool isShownBy(String name) =>
      name == blockName || name.startsWith('$blockName (reference');
}

/// Reads a MicroStation V8 design file.
class DgnV8Reader {
  DgnV8Reader(
    this.bytes, {
    Map<String, Uint8List> references = const {},
    this._depth = 0,
    this._visiting = const {},
  }) : _references = {
         for (final e in references.entries) _fileKey(e.key): e.value,
       };

  final Uint8List bytes;

  /// Other design files by lower-case base name, for references to them.
  final Map<String, Uint8List> _references;
  final int _depth;
  final Set<String> _visiting;

  /// References deeper than this are not followed (MicroStation's default
  /// nesting depth is 1; cycles are cut by [_visiting] too).
  static const maxDepth = 3;

  /// Files referenced but not supplied, by the name the drawing uses.
  final missingReferences = <String>{};

  static String _fileKey(String name) =>
      name.split(RegExp(r'[\\/]')).last.toLowerCase();

  /// Names of the other design files a V8 file references (from its
  /// reference attachments' file name linkages), without reading its
  /// graphics.
  static List<String> referencedFiles(Uint8List bytes) {
    final r = DgnV8Reader(bytes);
    try {
      r._cfb = CfbFile.open(bytes);
    } on CfbFormatException {
      return const [];
    }
    final names = <String>{};
    for (final e in r._cfb.entries) {
      final m = RegExp(r'^(Dgn-Md/#[0-9A-Fa-f]+)/Dgn\^C$').firstMatch(e.path);
      if (m == null) continue;
      for (final el in r._elementsOf(e.path)) {
        if (el.type != _T.referenceAttachment) continue;
        final name = el.stringLinkage(3);
        if (name != null && name.isNotEmpty) names.add(name);
      }
    }
    return names.toList();
  }

  late List<_Model> _models;

  /// Everything outside the models.
  late List<_El> _tables;

  /// The element each entity came from, noted when saving.
  Map<CadEntity, _El>? _origin;
  final _diag = <CadDiagnostic>[];
  final _skipped = <String, int>{};
  late final CfbFile _cfb;

  List<int> _colors = defaultDgnColors;
  final _levels = <int, _Level>{};

  /// Whether the first table in the file with a level has it on.
  final _levelShown = <int, bool>{};
  final _usedLevels = <int>{};
  final _blocks = <String, CadBlock>{};
  final _sharedDefs = <String, _El>{};

  /// Custom line styles by (negative) style id: name and definition
  /// element id, and line style components (table 8) by element id.
  final _styleNames = <int, (String, int)>{};
  final _styleComponents = <int, _El>{};
  final _customLinetypes = <String, CadLinetype>{};
  final _sharedDefsById = <int, String>{};

  /// Levels not to convert (reference boundary levels, see [read]).
  Set<int> _skipLevels = const {};

  /// UORs per master unit of the model being converted.
  double _scale = 1;

  /// Linetype scale for standard line styles in the model being converted.
  double _ltScale = 1;

  CadDrawing read() {
    try {
      _cfb = CfbFile.open(bytes);
    } on CfbFormatException catch (e) {
      throw DgnFormatException(e.message);
    }

    _tables = _elementsOf('Dgn^Nm');
    _readTables(_tables);

    final models = _models = _readModels();
    if (models.isEmpty) throw DgnFormatException('no models');

    // Shared cell definitions are in the UORs of whichever model places
    // them (a METRO logo defined 11 units wide is placed with a matrix of
    // 40 on a 10 UOR/mm sheet), so their blocks stay in raw UORs and each
    // insert divides by its model's scale.
    _scale = 1;
    for (final def in _sharedDefs.entries) {
      _blocks[_sharedBlockName(def.key)] = CadBlock(
        _sharedBlockName(def.key),
        basePoint: _defOrigin(def.value),
        entities: _inOrder(_convertAll(def.value.children)),
      );
    }

    // Shapes that bound a reference (named through dependency records,
    // see _attachment) are not drawn through references, nor is anything
    // else on their levels: the plots of sheets show none of the sheet
    // frames drawn on the design model's boundary level. A boundary drawn
    // on the level of the design itself doesn't hide that (also as plotted).
    final boundaries = <int>{};
    for (final m in models) {
      final attachments = {
        for (final e in m.control)
          if (e.type == _T.referenceAttachment) e.id,
      };
      for (final dep in m.control) {
        if (dep.type == 66 && attachments.contains(dep.u32(0x46))) {
          boundaries.add(dep.u32(0x3E));
        }
      }
    }
    final spaces = <_Model, List<CadEntity>>{};
    final own = <_Model, List<CadEntity>>{};
    final records = <_Model, List<_Converted>>{};
    for (final m in models) {
      _scale = m.uorPerMaster;
      // Paper-like models (mm, cm) get plot-sized dashes; for models in
      // metres or larger, a unit stands in for a plotted millimetre.
      _ltScale = m.masterPerMm >= 0.1 ? m.masterPerMm : 1;
      own[m] = _convertAll(m.graphics, records[m] = []);
      spaces[m] = [..._inOrder(own[m]!)];
      m.frameLevels = {
        for (final id in boundaries) ?_find(m.graphics, id)?.level,
      }..removeWhere((l) => _holdsMost(own[m]!, _levelName(l)));
    }
    // Reference attachments to other models of the same file become block
    // inserts, so a sheet shows the design it references.
    final views = <_Model, List<_View>>{};
    final onRequest = Set<CadEntity>.identity();
    for (final m in models) {
      _scale = m.uorPerMaster;
      for (final (i, e) in m.control.indexed) {
        if (e.type != _T.referenceAttachment) continue;
        var ins = _attachment(e, m, models);
        if (ins == null) continue;
        final target = models
            .where((t) => t.blockName == ins!.block)
            .firstOrNull;
        final hidden = {
          ...?target?.frameLevels,
          ..._hiddenLevels(m.control, i),
        };
        final ofItself = identical(target, m);
        final alone =
            _withoutNested(e) &&
            (target?.control.any(_nestedOnRequest) ?? false);
        final notes = own[target]?.any(_anchors.containsKey) ?? false
            ? _noteScale(e)
            : 1.0;
        if (target != null &&
            (hidden.isNotEmpty || ofItself || alone || notes != 1)) {
          final known = views[target] ??= [];
          var n = known.indexWhere(
            (v) =>
                v.ofItself == ofItself &&
                v.alone == alone &&
                v.notes == notes &&
                v.hidden.length == hidden.length &&
                v.hidden.containsAll(hidden),
          );
          if (n < 0) {
            n = known.length;
            known.add((
              hidden: hidden,
              ofItself: ofItself,
              alone: alone,
              notes: notes,
            ));
          }
          ins = CadInsert(
            ins.props,
            block: target.refBlockName(n),
            position: ins.position,
            scale: ins.scale,
            rotation: ins.rotation,
            clip: ins.clip,
          );
        }
        spaces[m]!.insert(0, ins);
        if (_nestedOnRequest(e)) onRequest.add(ins);
      }
    }
    for (final m in models) {
      _blocks[m.blockName] = CadBlock(m.blockName, entities: spaces[m]);
      final converted = own[m]!;
      for (final (n, view) in (views[m] ?? const <_View>[]).indexed) {
        _scale = m.uorPerMaster;
        _ltScale = m.masterPerMm >= 0.1 ? m.masterPerMm : 1;
        _skipLevels = view.hidden;
        final standIns = Map<CadEntity, CadEntity>.identity();
        final ref = [
          ..._inOrder(
            _convertAllAgain(
              m.graphics,
              converted,
              records[m]!,
              notes: view.notes,
              standIns: standIns,
            ),
          ),
        ];
        _skipLevels = const {};
        // Shares the references the model itself holds.
        final refs = spaces[m]!.take(spaces[m]!.length - converted.length);
        ref.insertAll(
          0,
          refs.cast<CadInsert>().where(
            (i) =>
                i.block.startsWith('*Model_') &&
                !(view.alone && onRequest.contains(i)) &&
                !(view.ofItself && m.isShownBy(i.block)),
          ),
        );
        _blocks[m.refBlockName(n)] = CadBlock(
          m.refBlockName(n),
          entities: ref,
          viewOf: m.blockName,
          hiddenLayers: {for (final id in view.hidden) _levelName(id)},
          standIns: standIns,
        );
      }
    }

    final design = models.firstWhere(
      (m) => !m.isSheet,
      orElse: () => models.first,
    );
    final layouts = <CadLayout>[
      for (final m in models)
        if (!identical(m, design))
          CadLayout(
            m.name,
            block: m.blockName,
            tabOrder: m.index,
            unitsPerMm: m.masterPerMm,
          ),
    ];

    if (_skipped.isNotEmpty) {
      final list = _skipped.entries.map((e) => '${e.key} x${e.value}');
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'element types not drawn yet: ${list.join(', ')}',
        ),
      );
    }

    final layers = <String, CadLayer>{};
    for (final id in _usedLevels.toList()..sort()) {
      final l = _levels[id];
      final name = _levelName(id);
      layers[name] = CadLayer(
        name,
        color: l == null ? const CadIndexColor(7) : _rgb(l.colour),
        lineweight: l == null ? CadLineweight.byDefault : _lineweight(l.weight),
        linetype: l == null ? 'Continuous' : _styleName(l.style),
        on: l?.on ?? true,
      );
    }
    // Levels of referenced files (ours win on a name clash).
    for (final l in _referenceLayers.values) {
      layers.putIfAbsent(l.name, () => l);
    }
    if (missingReferences.isNotEmpty && _depth == 0) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.info,
          'referenced files not supplied: '
          '${(missingReferences.toList()..sort()).join(', ')}',
        ),
      );
    }

    return CadDrawing(
      format: CadFormat.dgnV8,
      version: 'V8',
      layers: layers,
      linetypes: {
        ..._referenceLinetypes,
        ...dgnStandardLinetypes,
        ..._customLinetypes,
      },
      textStyles: {..._referenceTextStyles, ..._textStyles},
      blocks: _blocks,
      modelSpace: spaces[design],
      layouts: layouts,
      diagnostics: _diag,
      units: CadUnits.unitless,
      // Sheets are what these files are plotted from; open the first by
      // name ("Sheet 01 Key Plan" before "Sheet 02", whatever the model
      // order).
      modelUnitsPerMm: design.masterPerMm,
      initialLayout:
          (models
                  .where((m) => m.isSheet && !identical(m, design))
                  .map((m) => m.name)
                  .toList()
                ..sort())
              .firstOrNull,
      formatData: _depth > 0 || _origin != null
          ? null
          : DgnV8Data(
              bytes,
              _references,
              {
                for (final m in models)
                  m.blockName: List.of(spaces[m]!, growable: false),
                for (final name in _sharedDefs.keys)
                  _sharedBlockName(name): List.of(
                    _blocks[_sharedBlockName(name)]!.entities,
                    growable: false,
                  ),
              },
              Map.of(layers),
              List.of(layouts, growable: false),
            ),
    );
  }

  // --- container ---

  /// Inflates an element stream (16-byte header then zlib), or a stream
  /// that is zlib from the start.
  Uint8List _inflate(Uint8List raw, [int? start]) {
    if (start != null) {
      // Known.
    } else if (raw.length > 18 && raw[16] == 0x78) {
      start = 16;
    } else if (raw.length > 2 && raw[0] == 0x78) {
      start = 0;
    }
    if (start == null) return Uint8List(0);
    try {
      // Into a buffer sized for the usual 6-8x ratio, which saves the
      // decoder growing one from the input size by doubling.
      final input = Uint8List.sublistView(raw, start);
      final out = OutputMemoryStream(size: input.length * 8 + 1024);
      const ZLibDecoder().decodeStream(
        InputMemoryStream(input),
        out,
        verify: false,
      );
      final bytes = out.getBytes();
      return bytes.length < bytes.buffer.lengthInBytes >> 1
          ? Uint8List.fromList(bytes)
          : bytes;
    } catch (e) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'could not inflate a stream: $e',
        ),
      );
      return Uint8List(0);
    }
  }

  /// The numbered streams `$1`, `$2`, ... under [folder], in order.
  List<CfbEntry> _numbered(String folder) {
    final out = <(int, CfbEntry)>[];
    final prefix = '$folder/\$';
    for (final e in _cfb.streams) {
      if (!e.path.startsWith(prefix)) continue;
      final n = int.tryParse(e.path.substring(folder.length + 2));
      if (n != null) out.add((n, e));
    }
    out.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final e in out) e.$2];
  }

  List<_El> _elementsOf(String folder) {
    final flat = <_El>[];
    for (final s in _numbered(folder)) {
      final data = _inflate(_cfb.read(s));
      final first = flat.length;
      _split(data, 4, flat);
      for (var i = first; i < flat.length; i++) {
        flat[i].stream = s.path;
      }
    }
    return _tree(flat);
  }

  void _split(Uint8List data, int start, List<_El> out) {
    final d = ByteData.sublistView(data);
    var p = start;
    while (p + 12 <= data.length) {
      final len = d.getUint32(p + 4, Endian.little) * 2;
      if (len < 8) break;
      out.add(_El(data, d, p, math.min(len, data.length - p)));
      p += len + 4;
    }
  }

  /// Nests the components of complex headers under them. A count takes in
  /// what is inside the components too (a spline in a shape is three).
  List<_El> _tree(List<_El> flat) {
    final top = <_El>[];
    var i = 0;
    late _El Function() take;
    take = () {
      final e = flat[i++];
      if (e.isHeader && e.type < 90) {
        final end = i + e.componentCount;
        while (i < end && i < flat.length) {
          if (!flat[i].isComponent) break;
          e.children.add(take());
        }
      }
      return e;
    };
    while (i < flat.length) {
      top.add(take());
    }
    return top;
  }

  List<_Model> _readModels() {
    final folders = <String>{};
    for (final e in _cfb.entries) {
      final m = RegExp(r'^(Dgn-Md/#[0-9A-Fa-f]+)').firstMatch(e.path);
      if (m != null) folders.add(m.group(1)!);
    }
    final models = <_Model>[];
    for (final folder in folders.toList()..sort()) {
      final i = int.parse(folder.substring(folder.indexOf('#') + 1), radix: 16);
      final header = _cfb.entry('$folder/Dgn~Mh');
      var name = 'Model $i';
      var uorPerMaster = 1.0;
      var masterPerMm = 1.0;
      var isSheet = false;
      if (header != null) {
        final data = _inflate(_cfb.read(header));
        final els = <_El>[];
        // The model header element follows a 4096-byte block.
        if (data.length > 0x1010) _split(data, 0x1004, els);
        if (els.isNotEmpty) {
          final h = els.first;
          name = h.name().isEmpty ? name : h.name();
          uorPerMaster = _uorPerMaster(h);
          final num = h.f64(0x50), den = h.f64(0x58);
          if (num > 0 && den > 0) masterPerMm = num / den / 1000;
          // Sheet models carry a second string linkage naming the paper
          // size (subtype 0x35 in the samples: "ISO A3").
          isSheet = h.stringLinkage(0x35) != null;
        }
      }
      final model = _Model(i, name, uorPerMaster, isSheet, masterPerMm)
        ..folder = folder;
      model.graphics.addAll(_elementsOf('$folder/Dgn^G'));
      model.control.addAll(_elementsOf('$folder/Dgn^C'));
      models.add(model);
    }
    // Unique names for the block table.
    final seen = <String, int>{};
    return [
      for (final m in models)
        if ((seen[m.name] = (seen[m.name] ?? 0) + 1) == 1)
          m
        else
          _Model(
              m.index,
              '${m.name} (${seen[m.name]})',
              m.uorPerMaster,
              m.isSheet,
              m.masterPerMm,
            )
            ..folder = m.folder
            ..graphics.addAll(m.graphics)
            ..control.addAll(m.control),
    ];
  }

  /// Storage resolution from the model header element.
  ///
  /// Checked on three models: 0x50/0x58 are the master unit as a ratio
  /// per metre (1000/1 for mm), 0xE0 the storage unit per metre and 0xE8
  /// the UORs per storage unit. A sheet in 0.1 mm storage units (10000/m,
  /// 1 UOR each) and a design in mm (1000/m, 1000 UOR each) then give 10
  /// and 1000 UOR per mm, matching their A3 extents; GDAL's test file
  /// gives 10000 UOR per metre, matching its reference coordinates.
  double _uorPerMaster(_El h) {
    final masterNum = h.f64(0x50), masterDen = h.f64(0x58);
    final storagePerMetre = h.f64(0xE0);
    final uorPerStorage = h.f64(0xE8);
    if (masterNum <= 0 ||
        masterDen <= 0 ||
        storagePerMetre <= 0 ||
        uorPerStorage <= 0) {
      return 1;
    }
    final uorPerMetre = storagePerMetre * uorPerStorage;
    final masterPerMetre = masterNum / masterDen;
    return uorPerMetre / masterPerMetre;
  }

  // --- tables ---

  void _readTables(List<_El> nonModel) {
    // A file can hold more level tables than its own, for references with
    // their own settings and often written before it. The header (type 96)
    // has the attachment's id at 0x28, 0 for the drawing's own table.
    final others = <_El>[];
    var own = true;
    for (final e in nonModel) {
      if (e.type == 96 && e.level == 1) own = e.u32(0x28) == 0;
      if (e.type == _T.colorTable && e.level == 1) _readColorTable(e);
      if (e.type == _T.tableEntry && e.level == 1) {
        _levelShown.putIfAbsent(e.u32(0x20), () => e.u16(0x2A) & 0x60 == 0x60);
        if (own) _ownLevels[e.id] = e.u32(0x20);
        own ? _readLevel(e) : others.add(e);
      }
      if (e.type == _T.tableEntry && e.level == 2) _readFont(e);
      if (e.type == _T.tableEntry && e.level == 7) {
        // Line style names: the style id elements use at 0x5C, a UTF-16
        // name from 0x60, the definition's element id at 0x50 (0 when
        // the style lives in an external resource file).
        final units = <int>[];
        for (var at = 0x60; at + 1 < e.len; at += 2) {
          final u = e.u16(at);
          if (u == 0) break;
          units.add(u);
        }
        _styleNames[e.i32(0x5C)] = (String.fromCharCodes(units), e.u32(0x50));
      }
      if (e.type == _T.tableEntry && e.level == 8) _styleComponents[e.id] = e;
      if (e.type == _T.sharedCellDef) {
        final name = e.name();
        if (name.isEmpty) continue;
        _sharedDefs[name] = e;
        _sharedDefsById[e.id] = name;
      }
    }
    others.forEach(_readLevel);
  }

  /// The levels of the drawing's own table, by element id.
  final _ownLevels = <int, int>{};

  void _readColorTable(_El e) {
    // As in V7: the background colour, then 255 RGB triples for indexes
    // 0..254 (the default palette starts white, blue, green, red, yellow).
    if (!e.has(0x22, 768)) return;
    final c = List<int>.filled(256, 0);
    int rgb(int at) => (e.u8(at) << 16) | (e.u8(at + 1) << 8) | e.u8(at + 2);
    c[255] = rgb(0x22);
    for (var i = 0; i < 255; i++) {
      c[i] = rgb(0x25 + i * 3);
    }
    _colors = c;
  }

  void _readLevel(_El e) {
    final id = e.u32(0x20);
    if (_levels.containsKey(id)) return;
    final name = e.name();
    // Symbology in the same order as an element's: style at 0x40, weight
    // at 0x44, colour at 0x48 (0x5C is the level code).
    //
    // Bits 0x20 and
    // 0x40 of the flags at 0x2A are both set on displayed levels; the
    // levels the plots leave out ("X-VIEWPORT-HIDDEN", "CONSTRUCTION
    // ONLY") have one of them clear. For that the first table in the file
    // counts, whosever it is: the drawing's own can have such a level on
    // while an older reference's has it off, as the plots do.
    _levels[id] = _Level(
      id,
      name.isEmpty ? 'Level $id' : name,
      e.u32(0x48),
      e.u32(0x44),
      e.i32(0x40),
      _levelShown[id]!,
    );
  }

  /// Standard styles 1-7 have dash patterns; custom (negative) styles use
  /// the dash pattern of their definition when it is in the file; others
  /// draw solid.
  String _styleName(int s) {
    if (s >= 1 && s <= 7) return _standardStyleNames[s - 1];
    final custom = _styleNames[s];
    if (s < 0 && custom != null) {
      final name = custom.$1;
      if (_customLinetypes.containsKey(name)) return name;
      final pattern = _linePattern(custom.$2);
      if (pattern != null) {
        _customLinetypes[name] = CadLinetype(name, pattern: pattern);
        return name;
      }
    }
    return 'Continuous';
  }

  /// The dash pattern of a line style definition (table 8): the strokes
  /// of the first line code (component kind 3 at 0x42) reachable from
  /// [id] through compound and point components, which list their
  /// components' element ids in their bodies. A line code holds a stroke
  /// count at 0x198 and 0x30-byte strokes from 0x19C: the length first,
  /// flags at +0x2C with bit 0 set on dashes. Point symbols along the line
  /// aren't drawn. Checked on a track plan's fence and cable route styles.
  List<double>? _linePattern(int id) {
    final seen = <int>{};
    final queue = [id];
    while (queue.isNotEmpty) {
      final c = _styleComponents[queue.removeAt(0)];
      if (c == null || !seen.add(c.id)) continue;
      if (c.u16(0x42) == 3) {
        final n = c.u32(0x198);
        final pattern = <double>[];
        for (var i = 0; i < n && c.has(0x19C + i * 0x30, 0x30); i++) {
          final length = c.f64(0x19C + i * 0x30).abs();
          final dash = c.u32(0x19C + i * 0x30 + 0x2C) & 1 != 0;
          pattern.add(dash ? length : -length);
        }
        if (pattern.length >= 2 && pattern.any((d) => d < 0)) return pattern;
        continue;
      }
      for (var at = 0xC0; at + 4 <= c.len; at += 4) {
        final ref = c.u32(at);
        if (_styleComponents.containsKey(ref)) queue.add(ref);
      }
    }
    return null;
  }

  /// Line style scale from linkage 0x79F9 (flags at +4, bit 0: a scale
  /// double follows at +8), or 1.
  static double _styleScale(_El e) {
    for (final l in e.linkages) {
      if (l.id == 0x79F9 && e.u32(l.at + 4) & 1 != 0) {
        final s = e.f64(l.at + 8);
        if (s > 0 && s.isFinite) return s;
      }
    }
    return 1;
  }

  String _levelName(int id) =>
      _levels[id]?.name ?? (_unknownLevelNames[id] ??= 'Level $id');

  /// Names made up for elements on levels missing from the level table.
  final _unknownLevelNames = <int, String>{};

  /// Gives level [id] another name, or makes it known.
  void _renameLevel(int id, String name) {
    final l = _levels[id];
    _levels[id] = l == null
        ? _Level(id, name, 0, 0, 0, true)
        : _Level(id, name, l.colour, l.weight, l.style, l.on);
  }

  static const _standardStyleNames = [
    'DGN_STYLE_1',
    'DGN_STYLE_2',
    'DGN_STYLE_3',
    'DGN_STYLE_4',
    'DGN_STYLE_5',
    'DGN_STYLE_6',
    'DGN_STYLE_7',
  ];

  String _sharedBlockName(String name) => '*Shared_$name';

  /// Text style name for font number [n] (0-255), formatted once.
  /// The text style for a font: its name when the file's font table has it,
  /// which only the TrueType ones (kind 4) can be drawn from. [n] is the
  /// font number in the low byte and its kind in the high one.
  String _fontStyle(int n) => _fontStyles[n] ??= 'font ${n & 0xFF}';
  final _fontStyles = <int, String>{};
  final _textStyles = <String, CadTextStyle>{};

  /// Bold styles by the style of the same font that isn't.
  final _boldStyles = <String, String>{};

  /// The bold style of the font of [style], or [style] itself for a font
  /// whose bold file isn't known.
  String _boldStyle(String style) {
    final file = _boldFiles[style.toLowerCase()];
    if (file == null || !_textStyles.containsKey(style)) return style;
    return _boldStyles.putIfAbsent(style, () {
      final name = '$style Bold';
      _textStyles[name] ??= CadTextStyle(name, font: file);
      return name;
    });
  }

  static const _boldFiles = {
    'arial': 'arialbd.ttf',
    'arial narrow': 'arialnb.ttf',
    'calibri': 'calibrib.ttf',
    'courier new': 'courbd.ttf',
    'tahoma': 'tahomabd.ttf',
    'times new roman': 'timesbd.ttf',
    'verdana': 'verdanab.ttf',
  };

  /// A font: number and kind at 0x28, name length in bytes at 0x2C, then
  /// the name in UTF-16.
  void _readFont(_El e) {
    final n = e.u16(0x28);
    final length = e.u16(0x2C);
    if (n >> 8 != 4 || length == 0 || !e.has(0x2E, length)) return;
    final name = String.fromCharCodes([
      for (var i = 0; i + 1 < length; i += 2) e.u16(0x2E + i),
    ]);
    _fontStyles[n] = name;
    _textStyles[name] = CadTextStyle(name, font: name);
  }

  // --- conversion ---

  /// Converts [els]. With [record], notes per element which entities,
  /// skip counts and diagnostics it produced, for [_convertAllAgain].
  List<CadEntity> _convertAll(List<_El> els, [List<_Converted>? record]) {
    final out = <CadEntity>[];
    for (final e in els) {
      final start = out.length, skips = _skipLog.length, diags = _diag.length;
      if (record != null) _logSkips = true;
      _convertOne(e, out);
      if (record != null) {
        _logSkips = false;
        record.add((
          start: start,
          end: out.length,
          skipStart: skips,
          skipEnd: _skipLog.length,
          diagStart: diags,
          diagEnd: _diag.length,
        ));
      }
    }
    return out;
  }

  /// Priorities of the entities that have one, see [_El.priority].
  final _priorities = Map<CadEntity, int>.identity();

  /// [entities] in the order they are drawn in. Of those that share a
  /// priority, text goes over the rest wherever it is in the file: the
  /// numbers of a panel's buttons plot on top of the filled circles that
  /// follow them. Without a priority the order of the file stands.
  List<CadEntity> _inOrder(List<CadEntity> entities) {
    if (!entities.any(_priorities.containsKey)) return entities;
    final out = [...entities];
    sortByDrawOrder(out, (e) {
      final priority = _priorities[e] ?? 0;
      return priority * 2 + (priority != 0 && e is CadText ? 1 : 0);
    });
    return out;
  }

  void _convertOne(_El e, List<CadEntity> out) {
    try {
      final made = _convert(e);
      if (_origin case final origin?) {
        // A complex element is one object, whatever it is made of.
        final whole = e.type == _T.complexChain || e.type == _T.complexShape;
        for (final x in made) {
          if (whole) origin[x] = e;
          origin.putIfAbsent(x, () => e);
        }
      }
      out.addAll(made);
    } catch (err) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'element ${e.id} (type ${e.type}): $err',
        ),
      );
    }
  }

  /// Converts [els] again with [_skipLevels] set, as [_convertAll] would,
  /// reusing [first] (converted from the same elements with nothing
  /// skipped, see [record]) for elements with nothing on a skipped level:
  /// their conversion can't differ. Their skip counts and diagnostics are
  /// repeated as a fresh conversion would add them.
  ///
  /// Notes that keep their size on paper come out [notes] times larger, and
  /// are listed in [standIns] by what they were.
  List<CadEntity> _convertAllAgain(
    List<_El> els,
    List<CadEntity> first,
    List<_Converted> record, {
    required double notes,
    required Map<CadEntity, CadEntity> standIns,
  }) {
    final out = <CadEntity>[];
    final hidden = {for (final id in _skipLevels) _levelName(id)};
    var from = 0;
    void resize() {
      for (; from < out.length; from++) {
        final was = out[from];
        final anchor = notes == 1 ? null : _anchors[was];
        if (was is! CadText || anchor == null) continue;
        out[from] = standIns[was] = _resized(was, anchor, notes);
        if (_priorities[was] case final p?) _priorities[out[from]] = p;
      }
    }

    for (var i = 0; i < els.length; i++) {
      final e = els[i];
      if (_onLevels(e, _skipLevels)) {
        final start = out.length;
        _convertOne(e, out);
        if (_splitsByLayer(e)) {
          // Keep the first conversion's objects where only whole ones were
          // skipped: an edit finds them in both lists by identity.
          final r = record[i];
          final kept = [
            for (final x in first.getRange(r.start, r.end))
              if (!hidden.contains(x.props.layer)) x,
          ];
          if (kept.length == out.length - start) {
            out.replaceRange(start, out.length, kept);
          }
        }
        resize();
        continue;
      }
      final r = record[i];
      out.addAll(first.getRange(r.start, r.end));
      resize();
      for (var k = r.skipStart; k < r.skipEnd; k++) {
        _skip(_skipLog[k]);
      }
      _diag.addAll(_diag.getRange(r.diagStart, r.diagEnd).toList());
    }
    return out;
  }

  /// Texts of notes that keep their size on paper, and where they grow from.
  final _anchors = Map<CadEntity, CadVec3>.identity();

  /// Whether [e] is a note with a size of its own on paper: a text node with
  /// linkage 0x56F3, which has the annotation scale it was written for at
  /// +8 (1 in every sample). Lone texts and 3D notes with one weren't seen,
  /// so what they would grow from isn't known.
  static bool _keepsSize(_El e) =>
      e.type == _T.textNode &&
      !e.is3d &&
      e.linkages.any((l) => l.id == 0x56F3 && e.f64(l.at + 8) == 1);

  /// Whether reference attachment [e] leaves out references of the model it
  /// shows that are [_nestedOnRequest]: flags 0x0024 at 0x3A.
  ///
  /// Which of the two bits says so isn't known, they were only seen together.
  /// Checked on two panel drawings whose design model shows a part of itself
  /// moved aside. Their key plans have the flags. One plots without that
  /// part (another attachment adds it); the other plots with it, and there
  /// the model's own attachment has bit 0x0001 at 0x38.
  static bool _withoutNested(_El e) => e.u16(0x3A) & 0x0024 == 0x0024;

  /// Whether [e] is a reference attachment that others show only when they
  /// ask for nested ones, see [_withoutNested].
  static bool _nestedOnRequest(_El e) =>
      e.type == _T.referenceAttachment && e.u16(0x38) & 0x0001 == 0;

  /// How much larger reference attachment [e] shows notes that keep their
  /// size: enough to undo its scale when flag 0x0800 at 0x3A is set.
  ///
  /// Checked on a panel drawing: its notes plot in one size on sheets at
  /// 0.667 and 1.007, which have the flag, and at 0.284 of that size on a
  /// key plan at 0.284, which hasn't.
  static double _noteScale(_El e) {
    final scale = e.f64(0x120);
    return e.u16(0x3A) & 0x0800 != 0 && scale.isFinite && scale > 0
        ? 1 / scale
        : 1;
  }

  /// [t] made [by] times larger from [origin].
  static CadText _resized(CadText t, CadVec3 origin, double by) => CadText(
    t.props,
    text: t.text,
    position: origin + (t.position - origin) * by,
    height: t.height * by,
    rotation: t.rotation,
    widthFactor: t.widthFactor,
    oblique: t.oblique,
    style: t.style,
  );

  /// Whether skipping levels inside [e] leaves out whole objects, rather
  /// than changing one made of several elements (a complex chain).
  bool _splitsByLayer(_El e) => switch (e.type) {
    _ when _skipLevels.contains(e.level) => true,
    _T.cellHeader || _T.textNode => e.children.every(_splitsByLayer),
    _ => !_onLevels(e, _skipLevels),
  };

  /// Whether over half of [entities], closed outlines aside, is on [layer].
  static bool _holdsMost(List<CadEntity> entities, String layer) {
    var on = 0, all = 0;
    for (final e in entities) {
      if (e is CadPolyline && e.closed) continue;
      all++;
      if (e.props.layer == layer) on++;
    }
    return on * 2 > all;
  }

  /// The levels the first view leaves out of the attachment at [index] of
  /// [control].
  ///
  /// An attachment is followed by an element of type 99 for each view (its
  /// number at 0x26) with a level mask in linkage 0x5710: bits per level
  /// (u32, 2) at +8, a number of slots and of u16 words, then the slots,
  /// lowest bits first. 0 is a hidden level, 1 a shown one and 2 a slot not
  /// in use. The used ones are the levels of the drawing's own table in the
  /// order they were made. Checked on a panel drawing with eight
  /// attachments of one model, dimensions shown in some of them only.
  Set<int> _hiddenLevels(List<_El> control, int index) {
    for (final e in control.skip(index + 1)) {
      if (e.type != 99) break;
      if (e.u16(0x26) != 0) continue;
      for (final l in e.linkages) {
        if (l.id != 0x5710 || e.u32(l.at + 8) != 2) continue;
        final slots = e.u32(l.at + 12);
        final used = <int>[];
        for (var i = 0; i < slots && e.has(l.at + 20 + i ~/ 4, 1); i++) {
          final v = e.u8(l.at + 20 + i ~/ 4) >> i % 4 * 2 & 3;
          if (v < 2) used.add(v);
        }
        if (used.length != _ownLevels.length) return const {};
        final byAge = _ownLevels.keys.toList()..sort();
        return {
          for (final (i, id) in byAge.indexed)
            if (used[i] == 0) _ownLevels[id]!,
        };
      }
    }
    return const {};
  }

  /// Whether [e] or any element nested in it is on one of [levels].
  static bool _onLevels(_El e, Set<int> levels) {
    if (levels.contains(e.level)) return true;
    for (final c in e.children) {
      if (_onLevels(c, levels)) return true;
    }
    return false;
  }

  /// Counts an element not drawn under [name] (logged while recording).
  void _skip(String name) {
    _skipped[name] = (_skipped[name] ?? 0) + 1;
    if (_logSkips) _skipLog.add(name);
  }

  final _skipLog = <String>[];
  bool _logSkips = false;

  /// True colours outside the colour table, numbered from 1.
  late final List<int> _extendedColors = _readExtendedColors();

  /// They are XML in an attachment to the tables, as UTF-16:
  /// `<ExtendedColors><Entry Color="(0,115,207)" .../>...`. An attachment's
  /// data follows its length before compression (u32), a 3 (u32, when it
  /// is compressed) and, 18 bytes further back, what it is for (u16).
  List<int> _readExtendedColors() {
    for (final s in _numbered('Dgn^NmA')) {
      final raw = _inflate(_cfb.read(s));
      for (var i = 24; i + 2 < raw.length; i++) {
        if (raw[i] != 0x78 ||
            raw[i - 22] != 0x09 ||
            raw[i - 21] != 0x57 ||
            raw[i - 8] != 3) {
          continue;
        }
        final data = _inflate(raw, i);
        final text = String.fromCharCodes([
          for (var k = 0; k + 1 < data.length; k += 2)
            data[k] | data[k + 1] << 8,
        ]);
        if (!text.startsWith('<ExtendedColors')) continue;
        return [
          for (final m in _extendedColor.allMatches(text))
            [for (var k = 1; k <= 3; k++) int.parse(m[k]!) & 0xFF]
                .fold(0, (rgb, part) => rgb << 8 | part),
        ];
      }
    }
    return const [];
  }

  static final _extendedColor = RegExp(
    r'<Entry\b[^>]*?\bColor="\((\d{1,3}),(\d{1,3}),(\d{1,3})\)"',
  );

  CadColor _rgb(int index) {
    if (index <= 0xFF || index > 0xFFFFFF) return dgnColor(_colors, index);
    final n = (index >> 8) - 1;
    return n < _extendedColors.length
        ? CadTrueColor(_extendedColors[n])
        : dgnColor(_colors, index & 0xFF);
  }

  static int _lineweight(int w) => dgnLineweight(w);

  /// The style, weight and colour at [at] (an element's own, or those of a
  /// pattern on it) with the element's level.
  CadEntityProps _props(_El e, [int at = 44]) {
    _usedLevels.add(e.level);
    final s = e.i32(at);
    final w = e.u32(at + 4);
    final c = e.u32(at + 8);
    return CadEntityProps(
      layer: _levelName(e.level),
      color: c == 0xFFFFFFFF ? CadColor.byLayer : _rgb(c),
      linetype: s == 0x7FFFFFFF
          ? CadLinetypeRef.byLayer
          : CadLinetypeRef.named(_styleName(s)),
      // Custom line style lengths are stored in UORs; standard styles are
      // in plotted mm.
      linetypeScale: s < 0 && _styleNames.containsKey(s)
          ? _styleScale(e) / _scale
          : _ltScale,
      lineweight: w == 0xFFFFFFFF ? CadLineweight.byLayer : _lineweight(w),
      opacity: _opacity(e),
    );
  }

  /// From linkage 0x0041 with 0x10009 at +4: how clear the element is, from
  /// 0 to 1, at +8. Checked on a panel's tinted areas, 0.85 clear, which
  /// plot as a sixth of their colour.
  static int _opacity(_El e) {
    for (final l in e.linkages) {
      if (l.id != 0x0041 || e.u32(l.at + 4) != 0x10009) continue;
      final clear = e.f64(l.at + 8);
      if (clear > 0 && clear <= 1) {
        return ((1 - clear) * CadOpacity.opaque).round();
      }
    }
    return CadOpacity.byLayer;
  }

  CadVec3 _pt(_El e, int at, bool is3d) => CadVec3(
    e.f64(at) / _scale,
    e.f64(at + 8) / _scale,
    is3d ? e.f64(at + 16) / _scale : 0,
  );

  List<CadVec3> _points(_El e, int countAt, int at) {
    final is3d = e.is3d;
    final size = is3d ? 24 : 16;
    final n = e.u32(countAt);
    return [
      for (var i = 0; i < n && e.has(at + i * size, size); i++)
        _pt(e, at + i * size, is3d),
    ];
  }

  CadPolyline _poly(
    CadEntityProps p,
    List<CadVec3> pts, {
    bool closed = false,
  }) {
    if (closed && pts.length > 1 && pts.first == pts.last) {
      pts = pts.sublist(0, pts.length - 1);
    }
    return CadPolyline(
      p,
      vertices: [for (final v in pts) CadPolylineVertex(v.x, v.y, z: v.z)],
      closed: closed,
      is3d: true,
    );
  }

  List<CadEntity> _convert(_El e) {
    final made = _convertAnyOrder(e);
    final priority = e.priority;
    if (priority != 0 && e.type != _T.cellHeader) {
      for (final x in made) {
        _priorities[x] ??= priority;
      }
    }
    return made;
  }

  List<CadEntity> _convertAnyOrder(_El e) {
    if (e.invisible || e.construction || _skipLevels.contains(e.level)) {
      return const [];
    }
    switch (e.type) {
      case _T.cellHeader:
        return _cell(e);
      case _T.textNode:
        // Components are stored in design coordinates.
        final made = _convertAll(e.children);
        if (_keepsSize(e)) {
          final anchor = _pt(e, 0x98, false);
          for (final x in made) {
            _anchors[x] = anchor;
          }
        }
        return made;
      case _T.complexChain:
      case _T.complexShape:
        return _complex(e);
      case _T.sharedCellDef:
        return const [];
      case _T.bsplineCurve:
        final c = _bspline(e);
        return c == null ? const [] : [c];
      case _T.sharedCell:
        final ins = _sharedCell(e);
        return ins == null ? const [] : [ins];
    }
    final p = _props(e);
    switch (e.type) {
      case _T.line:
        final a = _pt(e, 0x68, e.is3d);
        final b = _pt(e, e.is3d ? 0x80 : 0x78, e.is3d);
        if (a == b) return [CadPoint(p, position: a)];
        return [CadLine(p, start: a, end: b)];
      case _T.lineString:
      case _T.pointString:
        final pts = _points(e, 0x68, 0x70);
        if (pts.isEmpty) return const [];
        if (e.type == _T.pointString) {
          return [for (final v in pts) CadPoint(p, position: v)];
        }
        if (pts.length == 1) return [CadPoint(p, position: pts.first)];
        return [_poly(p, pts)];
      case _T.shape:
        final pts = _points(e, 0x68, 0x70);
        if (pts.length < 2) return const [];
        return _closed(e, p, pts);
      case _T.curve:
        final pts = _points(e, 0x68, 0x70);
        // The first two and last two points only set end tangents.
        if (pts.length < 6) return pts.length >= 2 ? [_poly(p, pts)] : const [];
        return [dgnCurve(p, pts)];
      case _T.ellipse:
        final el = _ellipse(e, p);
        if (e.is3d) return [el];
        // Filled circles (terminal dots) carry a fill linkage.
        final pts = [
          for (var i = 0; i < 48; i++)
            () {
              final t = i / 48 * 2 * math.pi;
              final a = el.majorAxis;
              final b = el.normal.cross(a) * el.ratio;
              return el.center + a * math.cos(t) + b * math.sin(t);
            }(),
        ];
        return [..._fills(e, p, _loop(pts)), el];
      case _T.arc:
        return [_arc(e, p)];
      case _T.text:
        final t = _text(e, p);
        return t == null ? const [] : [t];
      case _T.tag:
        final t = _tag(e, p);
        return t == null ? const [] : [t];
      case _T.multiline:
        return _multiline(e, p);
      case _T.dimension:
        final d = _dimension(e, p);
        if (d != null) return d;
    }
    final name = 'type ${e.type}';
    _skip(name);
    return const [];
  }

  /// A closed outline, on top of what fills it.
  List<CadEntity> _closed(_El e, CadEntityProps p, List<CadVec3> pts) {
    final outline = _poly(p, pts, closed: true);
    return [..._fills(e, p, _loop(pts)), outline];
  }

  /// What fills a closed element: a solid fill from a fill linkage (id
  /// 0x0041: 8 at +4 then the fill colour at +8, 0xFFFFFFFF meaning the
  /// element's own colour), then hatching from a pattern linkage. A hole is
  /// only one inside a cell: free-standing shapes marked so plot filled, and
  /// so do those in a cell with nothing to be cut from (see [_cell]).
  List<CadHatch> _fills(_El e, CadEntityProps p, List<CadPolylineVertex> loop) {
    if (loop.isEmpty || e.hole && e.isComponent && !identical(e, _uncut)) {
      return const [];
    }
    CadHatch? solid, pattern;
    for (final l in e.linkages) {
      switch (l.id) {
        case 0x0041 when e.u32(l.at + 4) == 8:
          final fill = e.u32(l.at + 8);
          solid = CadHatch(
            CadEntityProps(
              layer: p.layer,
              color: fill == 0xFFFFFFFF ? p.color : _rgb(fill),
              opacity: p.opacity,
            ),
            loops: [loop],
            solid: true,
            elevation: loop.first.z,
          );
        case 0x7D28:
          pattern = _hatching(e, l.at, l.length, loop);
          if (pattern == null) _skip('area pattern');
      }
    }
    return [?solid, ?pattern];
  }

  /// Parallel lines across a closed 2D element, from its pattern linkage
  /// (id 0x7D28), worked out from the samples and their plots:
  ///
  ///   0x04  u32  flags; bit 0x0400 is a repeated cell (its scale is at 0x08)
  ///   0x08  f64  distance between lines, UORs
  ///   0x10  f64  angle, radians
  ///   0x18  i32  line style, then u32 weight and u32 colour, as in elements
  ///   0x24  f64  2 x 2 matrix the angle is measured in
  ///   0x44  f64  a point on a line: x and y from a shape's first point, but
  ///              from the low corner of a complex shape's range
  ///
  /// Null for anything else: no sample has cross-hatching or a 3D pattern.
  CadHatch? _hatching(_El e, int at, int length, List<CadPolylineVertex> loop) {
    final spacing = e.f64(at + 0x08) / _scale;
    if (e.is3d ||
        length < 0x54 ||
        e.u32(at + 4) & 0x0400 != 0 ||
        !(spacing > 0 && spacing.isFinite)) {
      return null;
    }
    final c = math.cos(e.f64(at + 0x10));
    final s = math.sin(e.f64(at + 0x10));
    final dir = CadVec3(
      e.f64(at + 0x24) * c + e.f64(at + 0x2C) * s,
      e.f64(at + 0x34) * c + e.f64(at + 0x3C) * s,
      0,
    ).normalized();
    final first = loop.first;
    final from = e.type == _T.complexShape
        ? CadVec3(e.i64(56) / _scale, e.i64(64) / _scale, 0)
        : CadVec3(first.x, first.y, 0);
    return CadHatch(
      _props(e, at + 0x18),
      loops: [loop],
      patternLines: [
        CadHatchLine(
          angle: math.atan2(dir.y, dir.x),
          base: from + _pt(e, at + 0x44, false),
          offset: CadVec3(-dir.y, dir.x, 0) * spacing,
        ),
      ],
      elevation: first.z,
    );
  }

  /// A fill boundary; empty for fewer than three points.
  static List<CadPolylineVertex> _loop(List<CadVec3> pts) => pts.length < 3
      ? const []
      : [for (final v in pts) CadPolylineVertex(v.x, v.y, z: v.z)];

  /// The hole being converted that is filled all the same, see [_cell].
  _El? _uncut;

  /// The components of a cell. Closed elements marked as holes are cut out
  /// of the filled one right before them, as in V7's grouped holes; in the
  /// samples such a cell can go on with separate outlines (the logos of a
  /// title block: a filled ring, then its two circles). One with
  /// nothing filled before it in its cell has nothing to be cut from, and it
  /// plots filled (the buttons of a panel, which cover what is under them).
  List<CadEntity> _cell(_El cell) {
    final out = <CadEntity>[];
    // Where the fills that holes are cut from are in [out].
    var from = 0, to = 0;
    var filled = false;
    for (final e in cell.children) {
      final closed =
          e.type == _T.shape ||
          e.type == _T.complexShape ||
          e.type == _T.ellipse;
      final uncut = closed && e.hole && !filled;
      if (uncut) _uncut = e;
      final ents = _convertAll([e]);
      _uncut = null;
      filled |= closed && ents.any((e) => e is CadHatch);
      if (!closed || !e.hole || uncut) {
        from = to = out.length;
        if (closed) to += ents.takeWhile((e) => e is CadHatch).length;
      } else if (from < to) {
        final hole = (DgnPath()..addAll(ents)).loop();
        for (var i = from; i < to; i++) {
          final fill = out[i] as CadHatch;
          out[i] = CadHatch(
            fill.props,
            loops: [...fill.loops, if (hole.isNotEmpty) hole],
            solid: fill.solid,
            patternLines: fill.patternLines,
            elevation: fill.elevation,
          );
          if (_origin?[fill] case final from?) _origin![out[i]] = from;
          if (_priorities[fill] case final n?) _priorities[out[i]] = n;
        }
      }
      out.addAll(ents);
    }
    return out;
  }

  /// A complex chain or shape: its components are the edges of one path.
  ///
  /// A component that is closed or isn't an edge at all (a letter inside a
  /// logo) draws on its own: joining it to the path would run stray lines
  /// from one component to the next.
  List<CadEntity> _complex(_El header) {
    final p = _props(header);
    final path = DgnPath();
    final other = <CadEntity>[];
    final only = header.children.length == 1;
    for (final child in header.children) {
      final edge = switch (child.type) {
        _T.line ||
        _T.lineString ||
        _T.curve ||
        _T.arc ||
        _T.bsplineCurve ||
        _T.complexChain => true,
        _T.shape || _T.ellipse => only,
        _ => false,
      };
      for (final ent in _convertAll([child])) {
        if (!edge || !path.add(ent)) other.add(ent);
      }
    }
    final closed = header.type == _T.complexShape;
    return [
      if (closed) ..._fills(header, p, path.loop()),
      ...path.outline(p, closed: closed),
      ...other,
    ];
  }

  /// A B-spline curve: a header (type 27) with its poles (21) and
  /// optionally knots (26) and weights (28) as components.
  ///
  /// Header, checked against GDAL's test file and splines in the samples:
  /// 0x6C low nibble is the order minus 2 and bit 0x80 marks a rational
  /// curve; bit 0x01 of 0x6D a closed (periodic) curve; bit 0x08 of 0x6F
  /// says the knots element holds the full knot vector (otherwise only
  /// interior knots, ends clamped); 0x70 is the pole count and 0x74 the
  /// knot count (0 for uniform knots). Knot and weight elements hold plain
  /// doubles from 0x20.
  CadSpline? _bspline(_El h) {
    final order = (h.u8(0x6C) & 0x0F) + 2;
    final degree = order - 1;
    final closed = h.u8(0x6D) & 0x01 != 0;
    final rational = h.u8(0x6C) & 0x80 != 0;
    final fullKnots = h.u8(0x6F) & 0x08 != 0;
    final nKnots = h.u32(0x74);
    _El? poles, knotsEl, weightsEl;
    for (final c in h.children) {
      switch (c.type) {
        case _T.bsplinePoles:
          poles = c;
        case _T.bsplineKnots:
          knotsEl = c;
        case _T.bsplineWeights:
          weightsEl = c;
      }
    }
    if (poles == null) return null;
    var ctrl = _points(poles, 0x68, 0x70);
    final n = ctrl.length;
    if (n < 2 || order > n + (closed ? 1 : 0)) {
      return null;
    }
    var weights = <double>[];
    if (rational && weightsEl != null) {
      weights = [
        for (var i = 0; i < n && weightsEl.has(0x20 + i * 8, 8); i++)
          weightsEl.f64(0x20 + i * 8),
      ];
      if (weights.length != n) weights = [];
    }
    List<double> knots;
    if (closed) {
      // Periodic: wrap the first `degree` poles, uniform knots.
      ctrl = [...ctrl, ...ctrl.take(degree)];
      if (weights.isNotEmpty) weights = [...weights, ...weights.take(degree)];
      knots = [for (var i = 0; i < ctrl.length + order; i++) i.toDouble()];
    } else {
      final stored = <double>[
        if (knotsEl != null)
          for (var i = 0; i < nKnots && knotsEl.has(0x20 + i * 8, 8); i++)
            knotsEl.f64(0x20 + i * 8),
      ];
      if (fullKnots && stored.length == n + order) {
        knots = stored;
      } else {
        final interior = stored.length == n - order
            ? stored
            : [for (var i = 1; i <= n - order; i++) i / (n - order + 1)];
        knots = [
          for (var i = 0; i < order; i++) 0.0,
          ...interior,
          for (var i = 0; i < order; i++) 1.0,
        ];
      }
    }
    return CadSpline(
      _props(h),
      degree: degree,
      controlPoints: ctrl,
      knots: knots,
      weights: weights,
      closed: false,
    );
  }

  /// Rotation matrix columns (x axis, y axis, normal) from a quaternion
  /// stored w, x, y, z (identity is 1, 0, 0, 0 in GDAL's test file). It
  /// holds the inverse rotation, from design to element axes: only then do
  /// the arcs in the samples' title block logos meet the lines next to them.
  static (CadVec3, CadVec3, CadVec3) _quat(_El e, int at) {
    final w = e.f64(at), x = -e.f64(at + 8), y = -e.f64(at + 16);
    final z = -e.f64(at + 24);
    final ax = CadVec3(
      1 - 2 * (y * y + z * z),
      2 * (x * y + w * z),
      2 * (x * z - w * y),
    );
    final ay = CadVec3(
      2 * (x * y - w * z),
      1 - 2 * (x * x + z * z),
      2 * (y * z + w * x),
    );
    final az = CadVec3(
      2 * (x * z + w * y),
      2 * (y * z - w * x),
      1 - 2 * (x * x + y * y),
    );
    return (ax, ay, az);
  }

  CadEllipse _ellipse(_El e, CadEntityProps p) {
    // 2D: primary, secondary, rotation (radians), centre x, y.
    // 3D: primary, secondary, quaternion, centre x, y, z.
    final primary = e.f64(0x68) / _scale;
    final secondary = e.f64(0x70) / _scale;
    return _conic(e, p, primary, secondary, 0x78, 0, 2 * math.pi);
  }

  CadEllipse _arc(_El e, CadEntityProps p) {
    // Start and sweep in radians, then as an ellipse.
    final start = e.f64(0x68);
    var sweep = e.f64(0x70);
    if (sweep == 0) sweep = 2 * math.pi;
    final primary = e.f64(0x78) / _scale;
    final secondary = e.f64(0x80) / _scale;
    var a0 = start, a1 = start + sweep;
    if (sweep < 0) {
      a0 = start + sweep;
      a1 = start;
    }
    return _conic(e, p, primary, secondary, 0x88, a0, a1);
  }

  CadEllipse _conic(
    _El e,
    CadEntityProps p,
    double primary,
    double secondary,
    int rotAt,
    double t0,
    double t1,
  ) {
    CadVec3 axisX, normal;
    CadVec3 center;
    if (e.is3d) {
      final (ax, _, az) = _quat(e, rotAt);
      axisX = ax;
      normal = az;
      center = _pt(e, rotAt + 32, true);
    } else {
      final rot = e.f64(rotAt);
      axisX = CadVec3(math.cos(rot), math.sin(rot));
      normal = CadVec3.unitZ;
      center = _pt(e, rotAt + 8, false);
    }
    // Negative radii flip the axis.
    if (primary < 0) {
      primary = -primary;
      axisX = axisX * -1;
    }
    secondary = secondary.abs();
    final ratio = primary == 0 ? 1.0 : secondary / primary;
    if (ratio > 1) {
      // CadEllipse wants the major axis; swap axes and shift parameters.
      final minorDir = normal.cross(axisX);
      return CadEllipse(
        p,
        center: center,
        majorAxis: minorDir * secondary,
        ratio: primary / secondary,
        startParam: t0 - math.pi / 2,
        endParam: t1 - math.pi / 2,
        normal: normal,
      );
    }
    return CadEllipse(
      p,
      center: center,
      majorAxis: axisX * primary,
      ratio: ratio,
      startParam: t0,
      endParam: t1,
      normal: normal,
    );
  }

  /// Text sizes are stored like V7's "multipliers": UORs * 1000 / 6.
  static const _textUnit = 6 / 1000;

  CadText? _text(_El e, CadEntityProps p) {
    // 0x68 font, 0x6C justification, 0x6E byte count, 0x70 width and 0x78
    // height multipliers, 0x80/0x88 the laid-out size in UORs; then the
    // rotation (radians) and lower-left origin (2D) or a quaternion and
    // origin (3D); a u16 and the string.
    final n = e.u16(0x6E);
    final width = e.f64(0x70) * _textUnit / _scale;
    final height = e.f64(0x78) * _textUnit / _scale;
    double rotation;
    CadVec3 origin;
    int strAt;
    CadVec3 normal = CadVec3.unitZ;
    if (e.is3d) {
      final (ax, _, az) = _quat(e, 0x90);
      rotation = math.atan2(ax.y, ax.x);
      normal = az;
      origin = _pt(e, 0xB0, true);
      strAt = 0xCA;
    } else {
      rotation = e.f64(0x90);
      origin = _pt(e, 0x98, false);
      strAt = 0xAA;
    }
    // Mirrored both ways is half a turn (a relay label in one sample).
    if (width < 0 && height < 0) rotation += math.pi;
    var text = e._string(strAt, n);
    if (text.trim().isEmpty) return null;
    // Text settings (id 0x80D4): flags at 0x04, of which 0x0004 underlines
    // (every heading that is underlined in the plots) and 0x0008 slants, by
    // the angle at 0x0C (15 degrees in every sample). Of those at 0x08,
    // 0x8000 is bold (six headings of a panel drawing, and nothing else).
    var slant = 0.0;
    var style = _fontStyle(e.u16(0x68));
    for (final l in e.linkages) {
      if (l.id != 0x80D4) continue;
      final flags = e.u16(l.at + 4);
      if (flags & 0x0004 != 0) text = '%%u$text';
      if (flags & 0x0008 != 0 && l.length >= 0x14) slant = e.f64(l.at + 0x0C);
      if (l.length >= 0x0C && e.u16(l.at + 8) & 0x8000 != 0) {
        style = _boldStyle(style);
      }
    }
    // The origin is the lower-left corner whatever the justification.
    return CadText(
      p,
      text: text,
      position: origin,
      height: height.abs(),
      rotation: rotation,
      widthFactor: height == 0 ? 1 : (width / height).abs().clamp(0.05, 20.0),
      oblique: slant.abs() < math.pi / 2 ? slant : 0,
      style: style,
      normal: normal.isUnitZ ? CadVec3.unitZ : normal,
    );
  }

  /// Note leaders and linear dimensions.
  ///
  /// 0x84 is 8, 9 or 11, by the version that wrote the element, and 0x85
  /// the dimension type: 0x35 a note's leader, 0x01 a linear dimension.
  /// Other types are not drawn yet. 0x87 is the point count, and 48-byte
  /// point records follow from 0x130 (x, y, z, then see [_linearDimension];
  /// at 0x28 a text index, FFFF for none, and flags).
  List<CadEntity>? _dimension(_El e, CadEntityProps p) {
    final version = e.u8(0x84);
    if (version != 8 && version != 9 && version != 11) return null;
    final n = e.u8(0x87);
    if (n < 2 || !e.has(0x130, n * 48) || e.u16(0x158) != 0xFFFF) return null;
    final points = [for (var i = 0; i < n; i++) _pt(e, 0x130 + i * 48, e.is3d)];
    if (points.any((v) => !v.length.isFinite)) return null;
    return switch (e.u8(0x85)) {
      0x35 => _noteLeader(e, p, points),
      // How a 3D dimension stores its axes isn't known.
      0x01 when !e.is3d => _linearDimension(e, p, points),
      _ => null,
    };
  }

  /// A note's leader: [points] from the arrow tip to the note.
  List<CadEntity>? _noteLeader(_El e, CadEntityProps p, List<CadVec3> points) {
    final leader = points[1] - points[0];
    final length = leader.length;
    if (length == 0) return null;
    return [
      ?_arrowhead(e, p, points[0], leader * (1 / length)),
      if (points.length == 2)
        CadLine(p, start: points[0], end: points[1])
      else
        _poly(p, points),
    ];
  }

  /// The filled arrowhead of dimension [e] with its [tip] at one end and
  /// its body towards the unit vector [dir].
  ///
  /// The size is stored, whatever the length of the line it ends: 0xE8 its
  /// length and 0xF0 its full width, in UORs. Measured on the plots of
  /// leaders from 1.6 to 22 mm long: 1800 by 900 plots as 1.8 by 0.9 mm
  /// and 2500 by 833 as 2.5 by 0.83 mm.
  CadHatch? _arrowhead(_El e, CadEntityProps p, CadVec3 tip, CadVec3 dir) {
    final length = e.f64(0xE8) / _scale;
    final width = e.f64(0xF0) / _scale;
    if (!length.isFinite || !width.isFinite || length <= 0 || width <= 0) {
      return null;
    }
    final base = tip + dir * length;
    final side = CadVec3(-dir.y, dir.x) * (width / 2);
    final a = base + side, b = base - side;
    return CadHatch(
      p,
      loops: [
        [
          CadPolylineVertex(tip.x, tip.y),
          CadPolylineVertex(a.x, a.y),
          CadPolylineVertex(b.x, b.y),
        ],
      ],
      solid: true,
      elevation: tip.z,
    );
  }

  /// A linear dimension, or a chain of them, measuring between successive
  /// [points]: one [CadDimension] each, all with their own witness lines.
  ///
  /// Checked against the plots of three drawings: 0x78 the scale from
  /// drawing to measured lengths; 0x98 and 0xA0 the text's width and
  /// height; 0xC0 and 0xC8 the witness lines' gap and overshoot (always
  /// equal, so which is which is a guess), 0xD0 and 0xD8 the text's margins
  /// (likewise), 0xE0 the length of a line outside the witness lines;
  /// 0x110-0x128 a 2x2 matrix with the measured direction and the direction
  /// towards the dimension line as its columns. A point record has at 0x18
  /// the first point's distance to the dimension line, and for later points
  /// the place of the text (see below).
  List<CadEntity>? _linearDimension(
    _El e,
    CadEntityProps p,
    List<CadVec3> points,
  ) {
    final along = CadVec3(e.f64(0x110), e.f64(0x120));
    final away = CadVec3(e.f64(0x118), e.f64(0x128));
    final offset = e.f64(0x148) / _scale;
    if ((along.length - 1).abs() > 1e-3 ||
        (away.length - 1).abs() > 1e-3 ||
        !offset.isFinite) {
      return null;
    }
    double size(int at) {
      final v = e.f64(at) / _scale;
      return v.isFinite && v > 0 ? v : 0;
    }

    final gap = size(0xC0), overshoot = size(0xC8);
    final margin = size(0xD0), outside = size(0xE0);
    final textWidth = size(0x98), textHeight = size(0xA0);

    // Each point carried to the dimension line.
    final onLine = [
      for (final v in points)
        v + away * (offset - (v - points.first).dot(away)),
    ];
    CadLine witness(int i, CadEntityProps p) {
      final v = points[i];
      final distance = (onLine[i] - v).dot(away);
      final dir = away * (distance < 0 ? -1.0 : 1.0);
      return CadLine(p, start: v + dir * gap, end: onLine[i] + dir * overshoot);
    }

    final out = <CadEntity>[];
    // Layer 0 and ByBlock are those of the dimension.
    final part = CadEntityProps(
      linetypeScale: p.linetypeScale,
      color: CadColor.byBlock,
      linetype: CadLinetypeRef.byBlock,
      lineweight: CadLineweight.byBlock,
    );
    final style = _dimensionStyle(e, points.length, {
      CadDimVar.arrowSize: size(0xE8),
      CadDimVar.extensionOffset: gap,
      CadDimVar.extensionPast: overshoot,
      CadDimVar.gap: margin,
      CadDimVar.textHeight: textHeight,
    }, textHeight == 0 ? 1 : textWidth / textHeight);

    // Text reads left to right, or bottom to top.
    var angle = math.atan2(along.y, along.x);
    final flipped = angle > math.pi / 2 + 1e-6 || angle <= -math.pi / 2 + 1e-6;
    if (flipped) angle += angle > 0 ? -math.pi : math.pi;
    final up = CadVec3(-math.sin(angle), math.cos(angle));

    for (var i = 1; i < points.length; i++) {
      final a = onLine[i - 1], b = onLine[i];
      final measured = (b - a).dot(along);
      final length = measured.abs();
      if (length == 0) {
        // Nothing to measure, so only what shows.
        out.addAll([witness(i - 1, p), witness(i, p)]);
        continue;
      }
      final dir = along * measured.sign;
      final record = 0x130 + i * 48;
      final dimension = CadDimension(
        p,
        kind: CadDimensionKind.linear,
        points: [points[i - 1], points[i], b],
        angle: math.atan2(along.y, along.x),
        text: _dimensionText(e, points.length, e.u16(record + 0x28)),
        style: style,
      );
      final label = dimension.label ?? '';
      final picture = <CadEntity>[witness(i - 1, part), witness(i, part)];

      // Arrowheads go outside when the element says so, or when they and
      // the text don't fit. Digits in the plots are 0.74 of the text width.
      final forced = e.u8(0x10B) & 0x80 != 0;
      final fits = length >= 2 * outside + label.length * textWidth * 0.74;
      final inside = !forced && fits;
      final reach = inside ? CadVec3.zero : dir * outside;
      picture
        ..add(CadLine(part, start: a - reach, end: b + reach))
        ..addAll([
          ?_arrowhead(e, part, a, inside ? dir : dir * -1),
          ?_arrowhead(e, part, b, inside ? dir * -1 : dir),
        ]);

      // Above the middle of the line, unless bit 0x80 of the flags is
      // clear: then the text was moved, and starts a margin past the
      // stored distance from the first point.
      final centred = e.u8(record + 0x2A) & 0x80 != 0;
      final moved = e.f64(record + 0x18) / _scale + margin;
      if (label.isEmpty ||
          textHeight == 0 ||
          textWidth == 0 ||
          (!centred && !moved.isFinite)) {
        out.add(dimension.copyWith(picture: picture));
        continue;
      }
      final at = (centred ? (a + b) * 0.5 : a + along * moved) + up * margin;
      picture.add(
        CadText(
          part,
          text: label,
          position: at,
          alignPoint: at,
          height: textHeight,
          rotation: angle,
          widthFactor: (textWidth / textHeight).clamp(0.05, 20.0),
          hAlign: centred
              ? CadTextHAlign.center
              : flipped
              ? CadTextHAlign.right
              : CadTextHAlign.left,
        ),
      );
      final half = label.length * textWidth * 0.74 / 2;
      out.add(
        dimension.copyWith(
          picture: picture,
          textMoved: !centred,
          textPosition:
              at + up * (textHeight / 2) + along * (centred ? 0 : half),
        ),
      );
    }
    return out;
  }

  /// The style of a linear dimension of [n] points with the [sizes] it
  /// stores, for drawing it again after an edit. [textWidth] is relative to
  /// the text's height.
  CadDimStyle _dimensionStyle(
    _El e,
    int n,
    Map<int, Object> sizes,
    double textWidth,
  ) {
    final width = textWidth.clamp(0.05, 20.0);
    final text = 'DGN dimension ${width.toStringAsFixed(3)}';
    _textStyles[text] ??= CadTextStyle(text, widthFactor: width);
    final scale = e.f64(0x78);
    final (:decimals, :trims) = _dimensionFormat(e, n);
    return CadDimStyle('DGN', {
      ...sizes,
      CadDimVar.textStyle: text,
      if (scale.isFinite && scale > 0) CadDimVar.lengthFactor: scale,
      CadDimVar.decimals: decimals,
      CadDimVar.zeros: trims ? 8 : 0,
      // Text above the line and along it, always between the witness lines
      // with the line under it. Moved, it has no leader.
      CadDimVar.textAbove: 1,
      CadDimVar.levelInside: 0,
      CadDimVar.levelOutside: 0,
      CadDimVar.textInside: 1,
      CadDimVar.lineInside: 1,
      CadDimVar.textMove: 2,
    });
  }

  /// The decimals dimension [e] of [n] points is labelled with, and whether
  /// zeros at the end are left out.
  ///
  /// The low half of the byte at 0xB4 (with 0x40 set in all samples) is the
  /// number of decimals, and 0x81 in the one at 0xB9 keeps the zeros; which
  /// of the two bits isn't known. Checked on all dimensions of two panel
  /// drawings, over a hundred: 22 plots as 22.0 with the bits and 350 as 350
  /// without. Only 0 and 1 were seen, so more isn't taken for granted.
  ({int decimals, bool trims}) _dimensionFormat(_El e, int n) {
    final format = e.u8(0xB4), decimals = format & 0x0F;
    if (format & 0x40 != 0 && decimals <= 1) {
      return (decimals: decimals, trims: e.u8(0xB9) & 0x81 == 0);
    }
    // Otherwise from the records that follow the points, each starting with
    // its size in words and its kind. Kind 9 with 0x11 in it is on most
    // dimensions labelled in whole units, though on others too. It mostly
    // comes second, after 40 bytes.
    var whole = e.u32(0x130 + n * 48 + 0x2C) == 0x11;
    for (var at = 0x130 + n * 48; at + 8 <= e.linkageStart;) {
      final kind = e.u8(at + 1), size = e.u8(at) * 2;
      if (size < 8 || kind == 0 || kind > 0x0F) break;
      if (kind == 9 && e.u32(at + 4) == 0x11) whole = true;
      at += size;
    }
    return (decimals: whole ? 0 : 1, trims: whole);
  }

  /// What was typed in place of a measurement, with `<>` where the element
  /// has `*` for it; empty for the measurement, a space for no text.
  ///
  /// A typed text is at 0x60 past the [n] point records. Only elements with
  /// one were seen (index 0), so others are left out rather than guessed.
  String _dimensionText(_El e, int n, int textIndex) {
    final scale = e.f64(0x78);
    final measures = scale.isFinite && scale > 0;
    if (textIndex == 0xFFFF) return measures ? '' : ' ';
    if (textIndex != 0) return ' ';
    final at = 0x130 + n * 48 + 0x60;
    final typed = e
        ._string(at, e.linkageStart - at)
        .trim()
        .replaceAll('*', measures ? '<>' : '');
    return typed.isEmpty ? ' ' : typed;
  }

  /// A multiline, drawn as its work line (the offset lines of its profile
  /// aren't drawn yet).
  ///
  /// The only sample (GDAL's test file, one point, reported by GDAL as a
  /// single point) gives: 0x7C the point count, 0x7E the line (profile)
  /// count, 44-byte profiles from 0x80, then 40-byte point records whose
  /// first 24 bytes are x, y, z. 2D multilines are assumed to use 32-byte
  /// records.
  List<CadEntity> _multiline(_El e, CadEntityProps p) {
    final n = e.u16(0x7C);
    final lines = e.u16(0x7E);
    final size = e.is3d ? 40 : 32;
    final start = 0x80 + lines * 44;
    final pts = [
      for (var i = 0; i < n && e.has(start + i * size, e.is3d ? 24 : 16); i++)
        _pt(e, start + i * size, e.is3d),
    ];
    if (pts.isEmpty) return const [];
    if (pts.length == 1) return [CadPoint(p, position: pts.first)];
    return [_poly(p, pts)];
  }

  /// A tag (attribute value) displayed as text.
  CadText? _tag(_El e, CadEntityProps p) {
    if (e.is3d) {
      _skip('3D tag');
      return null;
    }
    // Checked against the title block of a sheet: 0xA0 the tag origin,
    // 0xB8 the offset of the justification point from it, 0xF0/0xF8 width
    // and height multipliers, 0x100 the angle, 0x130 the justification, 0x138 the value's
    // byte length and 0x140 the value.
    final flags = e.u16(0x9A);
    // Bit 0x0001 of the flags: displayed. Hidden tags hold data only.
    if (flags & 0x0001 == 0) return null;
    final origin = _pt(e, 0xA0, false);
    final offset = _pt(e, 0xB8, false);
    final width = e.f64(0xF0) * _textUnit / _scale;
    final height = e.f64(0xF8) * _textUnit / _scale;
    final just = e.u32(0x130);
    final n = e.u32(0x138);
    final text = e._string(0x140, n);
    if (text.trim().isEmpty) return null;
    final at = origin + offset;
    final (h, v) = _justification(just);
    return CadText(
      p,
      text: text,
      position: at,
      alignPoint: at,
      rotation: e.f64(0x100),
      height: height.abs(),
      widthFactor: height == 0 ? 1 : (width / height).abs().clamp(0.05, 20.0),
      hAlign: h,
      vAlign: v,
      style: _fontStyle(e.u16(0x12C)),
    );
  }

  /// DGN justification codes: 0-2 left top/centre/bottom, 6-8 centre,
  /// 12-14 right.
  static (CadTextHAlign, CadTextVAlign) _justification(int j) {
    final h = switch (j ~/ 6) {
      0 => CadTextHAlign.left,
      1 => CadTextHAlign.center,
      _ => CadTextHAlign.right,
    };
    final v = switch (j % 6) {
      0 => CadTextVAlign.top,
      1 => CadTextVAlign.middle,
      _ => CadTextVAlign.bottom,
    };
    return (h, v);
  }

  /// Reads a referenced file and adds its models' content as blocks
  /// prefixed with the file name. Returns the target model, or null when
  /// the file wasn't supplied or can't be read.
  final _referenceSpelling = <String, String>{};

  _Model? _external(String file, String? modelName) {
    final key = _fileKey(file);
    final data = _references[key];
    if (data == null) {
      missingReferences.add(file);
      return null;
    }
    if (_depth >= maxDepth || _visiting.contains(key)) return null;
    if (sniffCadFormat(data) != CadFormat.dgnV8) {
      _diag.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'reference $file is not a V8 design file; not drawn',
        ),
      );
      return null;
    }
    // Named after the first spelling seen, so a file attached again as
    // `other.DGN` finds the blocks loaded for `Other.dgn`.
    final prefix = '*Ref[${_referenceSpelling.putIfAbsent(key, () => file)}]';
    final loaded = _loadedReferences[key];
    final (DgnV8Reader reader, CadDrawing drawing) =
        loaded ??
        () {
          final r = DgnV8Reader(
            data,
            references: _references,
            depth: _depth + 1,
            visiting: {..._visiting, key},
          );
          final d = r.read();
          missingReferences.addAll(r.missingReferences);
          // Its blocks, renamed so they can't collide with ours.
          String rename(String b) => '$prefix$b';
          for (final b in d.blocks.values) {
            _blocks[rename(b.name)] = CadBlock(
              rename(b.name),
              basePoint: b.basePoint,
              entities: [
                for (final e in b.entities)
                  e is CadInsert
                      ? CadInsert(
                          e.props,
                          block: rename(e.block),
                          position: e.position,
                          scale: e.scale,
                          rotation: e.rotation,
                          columns: e.columns,
                          rows: e.rows,
                          columnSpacing: e.columnSpacing,
                          rowSpacing: e.rowSpacing,
                          attributes: e.attributes,
                          normal: e.normal,
                          clip: e.clip,
                        )
                      : e,
              ],
            );
          }
          for (final l in d.layers.values) {
            _referenceLayers.putIfAbsent(l.name, () => l);
          }
          _referenceLinetypes.addAll(d.linetypes);
          _referenceTextStyles.addAll(d.textStyles);
          final pair = (r, d);
          _loadedReferences[key] = pair;
          return pair;
        }();
    final target = modelName == null
        ? reader._models.first
        : reader._models.where((m) => m.name == modelName).firstOrNull;
    if (target == null) return null;
    return _Model(
        target.index,
        '',
        target.uorPerMaster,
        target.isSheet,
        target.masterPerMm,
      )
      ..blockNameOverride = '$prefix${target.blockName}'
      ..graphics.addAll(target.graphics);
  }

  final _loadedReferences = <String, (DgnV8Reader, CadDrawing)>{};
  final _referenceLayers = <String, CadLayer>{};
  final _referenceLinetypes = <String, CadLinetype>{};
  final _referenceTextStyles = <String, CadTextStyle>{};

  static _El? _find(List<_El> els, int id) {
    for (final e in els) {
      if (e.id == id) return e;
      final inner = _find(e.children, id);
      if (inner != null) return inner;
    }
    return null;
  }

  CadVec3 _defOrigin(_El def) => _pt(def, 0xE8, def.is3d);

  CadInsert? _sharedCell(_El e) {
    // Same layout as the definition: range at 0x70, a 3x3 matrix
    // (row-major) at 0xA0 and the origin at 0xE8. The definition is found
    // by the instance's name.
    final name = e.name();
    if (!_sharedDefs.containsKey(name)) {
      _skip('shared cell without definition');
      return null;
    }
    final m = [for (var i = 0; i < 9; i++) e.f64(0xA0 + i * 8) / _scale];
    final origin = _pt(e, 0xE8, e.is3d);
    return _insert(_props(e), _sharedBlockName(name), m, origin);
  }

  /// A block insert from a row-major 3x3 matrix [m] (columns are the
  /// block's axes) placing the block's base point at [origin].
  CadInsert _insert(
    CadEntityProps p,
    String block,
    List<double> m,
    CadVec3 origin,
  ) {
    final sx = math.sqrt(m[0] * m[0] + m[3] * m[3]);
    var sy = math.sqrt(m[1] * m[1] + m[4] * m[4]);
    final det = m[0] * m[4] - m[1] * m[3];
    if (det < 0) sy = -sy;
    final sz = m[8] == 0 ? 1.0 : m[8];
    return CadInsert(
      p,
      block: block,
      position: origin,
      scale: CadVec3(sx, sy, sz),
      rotation: math.atan2(m[3], m[0]),
    );
  }

  /// What bounds other attachments in place of the shape [id], which is no
  /// longer in [target]: drawing a frame again leaves the old one's records
  /// behind, and only the attachments that were cut to it since name the new
  /// one. Checked on a key plan that shows a sheet whose frame was redrawn.
  _El? _replacement(int id, _Model target, List<_Model> models) {
    for (final m in models) {
      final cut = <int>{};
      for (final dep in m.control) {
        if (dep.type != 66) continue;
        final attachment = dep.u32(0x46), shape = dep.u32(0x3E);
        if (shape == id) {
          cut.add(attachment);
        } else if (cut.contains(attachment)) {
          if (_find(target.graphics, shape) case final found?) return found;
        }
      }
    }
    return null;
  }

  CadInsert? _attachment(_El e, _Model host, List<_Model> models) {
    // Reference attachment (checked on sheets that reference their design
    // model): 0xA8 the reference origin in the referenced model's UORs,
    // 0xC0 where it lands in this model's UORs, a 3x3 matrix at 0xD8 and
    // the scale at 0x120. The target model is named by string linkage 0x15
    // ("Sheet 03"); without one it is the default model. Another file is
    // named by string linkage 3 (its base name; 0x1F holds the path it had
    // on the author's machine) and must be supplied to the reader.
    final targetName = e.stringLinkage(0x15);
    final file = e.stringLinkage(3);
    _Model? target;
    if (file != null && file.isNotEmpty) {
      target = _external(file, targetName);
      if (target == null) return null;
    } else {
      target = targetName == null
          ? models.first
          : models.where((m) => m.name == targetName).firstOrNull;
      if (target == null) return null;
    }
    final refOrigin =
        CadVec3(e.f64(0xA8), e.f64(0xB0), e.f64(0xB8)) *
        (1 / target.uorPerMaster);
    final masterOrigin =
        CadVec3(e.f64(0xC0), e.f64(0xC8), e.f64(0xD0)) *
        (1 / host.uorPerMaster);
    var scale = e.f64(0x120);
    if (scale == 0) scale = 1;
    // The scale is between master units ("1:500" from a design in metres
    // to a sheet in mm is 0.002), so convert the referenced model's
    // master units to this model's too.
    scale *= host.masterPerMm / target.masterPerMm;
    final m = [for (var i = 0; i < 9; i++) e.f64(0xD8 + i * 8) * scale];
    // Place the referenced model's (0,0,0) so that refOrigin lands on
    // masterOrigin.
    final mapped = CadVec3(
      m[0] * refOrigin.x + m[1] * refOrigin.y + m[2] * refOrigin.z,
      m[3] * refOrigin.x + m[4] * refOrigin.y + m[5] * refOrigin.z,
      m[6] * refOrigin.x + m[7] * refOrigin.y + m[8] * refOrigin.z,
    );
    // Clip boundary: a point count at 0x16E and 2D points from 0x170, in
    // this model's UORs relative to the master origin.
    final clip = <CadVec3>[];
    final n = e.u16(0x16E);
    for (var i = 0; i < n && e.has(0x170 + i * 16, 16); i++) {
      clip.add(
        masterOrigin +
            CadVec3(e.f64(0x170 + i * 16), e.f64(0x178 + i * 16)) *
                (1 / host.uorPerMaster),
      );
    }
    final position = masterOrigin - mapped;
    if (clip.isEmpty) {
      // Linkage 0x56D0 has the id of the boundary at 0x0C. That can be a
      // shape drawn in this model itself, around the reference (checked on
      // a key plan that shows part of a panel).
      for (final l in e.linkages) {
        if (l.id != 0x56D0 || l.length < 0x10) continue;
        final shape = _find(host.graphics, e.u32(l.at + 0x0C));
        if (shape?.type == _T.shape) clip.addAll(_points(shape!, 0x68, 0x70));
      }
    }
    if (clip.isEmpty) {
      // Otherwise the boundary is a shape in the referenced model, named
      // by a dependency record (type 66) in this model's control
      // elements: 0x46 holds the attachment's id, 0x3E the shape's.
      // Checked on a key plan whose two attachments of the design model
      // are each cut to one sheet frame. A boundary that was changed
      // leaves its old record behind, so the last one counts: drawing
      // them all puts one frame's content on top of another's.
      for (final dep in host.control) {
        if (dep.type != 66 || dep.u32(0x46) != e.id) continue;
        final id = dep.u32(0x3E);
        final shape =
            _find(target.graphics, id) ?? _replacement(id, target, models);
        if (shape == null || shape.type != _T.shape) continue;
        final saved = _scale;
        _scale = target.uorPerMaster;
        final pts = _points(shape, 0x68, 0x70);
        _scale = saved;
        clip.clear();
        for (final q in pts) {
          clip.add(
            position +
                CadVec3(
                  m[0] * q.x + m[1] * q.y + m[2] * q.z,
                  m[3] * q.x + m[4] * q.y + m[5] * q.z,
                  0,
                ),
          );
        }
      }
    }
    final ins = _insert(
      const CadEntityProps(layer: '0'),
      target.blockName,
      m,
      position,
    );
    if (clip.length < 3) return ins;
    return CadInsert(
      ins.props,
      block: ins.block,
      position: ins.position,
      scale: ins.scale,
      rotation: ins.rotation,
      clip: clip,
    );
  }
}
