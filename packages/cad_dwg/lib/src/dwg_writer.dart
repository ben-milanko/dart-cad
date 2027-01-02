import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'bit_writer.dart';
import 'dwg_file.dart';
import 'dwg_reader.dart';
import 'entity_writer.dart';
import 'multilines.dart';
import 'objects.dart';
import 'part_record.dart';
import 'r2000_writer.dart';

part 'dwg_tables.dart';
part 'dwg_entities.dart';
part 'dwg_verify.dart';

/// A checked R2000 copy. These counts describe the export itself. Also
/// consult [CadDrawing.omitted] and [CadDrawing.simplified] for import loss.
class DwgSave {
  DwgSave._(this.bytes, this.unsaved, this.simplified);
  final Uint8List bytes;
  final Map<String, int> unsaved, simplified;
}

/// Encodes a whole AC1015 drawing in memory and verifies it on read-back.
/// Throws [StateError] rather than returning a copy that failed verification.
///
/// [modelView] and [xrefPaths] (keyed by block name) apply only to the
/// copy. The caller can resolve relative paths after choosing a destination.
DwgSave encodeDwg(
  CadDrawing drawing, {
  CadModelView? modelView,
  Map<String, String> xrefPaths = const {},
}) => _Writer(sheetViewsAsViewports(drawing), modelView, xrefPaths).write();

const _zero = CadVec3.zero, _x = CadVec3(1, 0), _y = CadVec3(0, 1);
const _defaultProps = CadEntityProps();
const _model = '*Model_Space', _paper = '*Paper_Space';
const _controls = [0x30, 0x32, 0x34, 0x38, 0x3c, 0x3e, 0x40, 0x42, 0x44, 0x46];
const _root = 11,
    _groups = 12,
    _mlines = 13,
    _layouts = 14,
    _settings = 15,
    _plots = 16,
    _standardMline = 17,
    _appId = 18,
    _active = 19,
    _normalPlot = 20;

bool _valid(double v) => v.abs() < 1e20;
bool _point(CadVec3 v) => _valid(v.x) && _valid(v.y) && _valid(v.z);
bool _direction(CadVec3 v) => _point(v) && v.length > 1e-15;
void _require(bool ok) {
  if (!ok) throw ArgumentError('Invalid DWG geometry');
}

class _Space {
  _Space(
    this.id,
    this.name,
    this.block, {
    this.sheet,
    this.layout = 0,
    this.picture = false,
  });
  final int id, layout;
  final String name;
  final CadBlock block;
  final CadLayout? sheet;
  final bool picture;
  final inserts = <int>[];
  final entities = <_Item>[];
  late int begin, end;
  int viewport = 0;
  bool measured = false;
  String? source;
  final box = _Box();
}

class _Item {
  _Item(this.id, this.entity, this.type, this.data);
  final int id, type;
  final CadEntity entity;
  final BitWriter data;
  final refs = BitWriter();
  final children = <_Item>[];
  _Space? picture;
  int seqEnd = 0;
}

class _Table<T> {
  _Table(this.writer);
  final _Writer writer;
  final names = CadTableNames();
  final ids = <String, int>{};
  final values = <String, T>{};
  final lookup = <String, String>{};
  String key(String s) => ids.containsKey(s) ? s : lookup[s.toUpperCase()] ?? s;
  int operator [](String s) => ids[key(s)]!;
  void add(String name, T value) {
    if (ids.containsKey(name)) return;
    final safe = ansi(name).length > 240 ? 'Record_${writer.next}' : null;
    final actual = names.add(name, fixed: safe);
    if (actual != name) writer.reduce('NAME');
    lookup.putIfAbsent(name.toUpperCase(), () => name);
    ids[name] = writer.next++;
    values[name] = value;
  }
}

class _Writer {
  _Writer(this.d, this.modelView, this.xrefPaths);
  final CadModelView? modelView;
  final Map<String, String> xrefPaths;
  final CadDrawing d;
  final unsaved = <String, int>{}, simplified = <String, int>{};
  void omit(String kind, [int n = 1]) {
    if (n > 0) unsaved[kind] = (unsaved[kind] ?? 0) + n;
  }

  void reduce(String kind) => simplified[kind] = (simplified[kind] ?? 0) + 1;
  int next = 21;
  final objects = <int, Uint8List>{};
  void put(R15Object o) => objects[o.id] = o.finish();
  late final layers = _Table<CadLayer>(this),
      types = _Table<CadLinetype>(this),
      styles = _Table<CadTextStyle>(this),
      dims = _Table<CadDimStyle>(this);
  final spaces = <_Space>[];
  final blocks = <String, _Space>{}, folded = <String, _Space>{};
  final mlineStyles = <CadMLineStyle, int>{
    const CadMLineStyle('Standard'): _standardMline,
  };
  final vx = <int>[];
  late final _Space model, paper;
  late double scale;
  late CadModelView view;
  final _names = CadTableNames(allowStar: true);
  final _sheets = CadTableNames()..add('\x00', fixed: 'Model');
  final _anonymous = <String, int>{};

  DwgSave write() {
    _plan();
    // A dimension can add a picture block while we walk a space.
    for (var i = 0; i < spaces.length; i++) {
      final space = spaces[i];
      space.begin = next++;
      for (final e in space.block.entities) {
        try {
          final item = prepare(e, space);
          space.entities.add(item);
          if (e is CadViewport && space.viewport == 0) space.viewport = item.id;
        } on ArgumentError {
          omit(_kind(e));
          if (e is CadInsert) omit('ATTRIB', e.attributes.length);
          if (e is CadDimension) {
            for (final child in e.picture) {
              omit(_kind(child));
            }
          }
        }
      }
      space.end = next++;
    }
    for (final space in spaces) {
      bounds(space, {});
    }
    for (final space in spaces) {
      writeSpace(space);
    }
    tables();
    final bytes = r15File(header(), objects, [
      next,
      for (var i = 1; i <= 10; i++) i,
      _root,
      _standardMline,
      _groups,
    ], d.units.index >= 4);
    verify(readDwg(bytes));
    return DwgSave._(bytes, unsaved, simplified);
  }

  // Xref tables in a DWG can be qualified even before the application
  // loads the reference and marks its records as coming from an xref.
  bool _dependent(String name) {
    final bar = name.indexOf('|');
    return bar > 0 && d.block(name.substring(0, bar))?.isXref == true;
  }

  void _plan() {
    scale = d.linetypeScale;
    if (!(scale > 1e-9 && scale < 1e9)) {
      scale = 1;
      reduce('LTSCALE');
    }
    if (d.initialLayout != null) reduce('CTAB');
    if (d.modelUnitsPerMm != null) omit('MODEL SCALE');
    for (final t in d.linetypes.values) {
      if (t.fromXref && _dependent(t.name)) continue;
      if (t.fromXref || _dependent(t.name)) {
        omit('LTYPE');
        continue;
      }
      types.add(t.name, t);
    }
    for (final name in ['ByLayer', 'ByBlock', 'Continuous']) {
      if (!types.ids.containsKey(types.key(name))) {
        types.add(name, CadLinetype(name));
      }
    }
    for (final l in d.layers.values) {
      if (l.fromXref && _dependent(l.name)) continue;
      if (l.fromXref || _dependent(l.name)) {
        omit('LAYER');
        continue;
      }
      layers.add(l.name, l);
    }
    layers.add('0', const CadLayer('0'));
    for (final s in d.textStyles.values) {
      if (s.fromXref && _dependent(s.name)) continue;
      if (s.fromXref || _dependent(s.name)) {
        omit('STYLE');
        continue;
      }
      styles.add(s.name, s);
    }
    if (!styles.ids.containsKey(styles.key('Standard'))) {
      styles.add('Standard', const CadTextStyle('Standard'));
    }
    for (final s in d.dimStyles.values) {
      if (_dependent(s.name)) {
        omit('DIMSTYLE');
        continue;
      }
      dims.add(s.name, s);
    }
    if (!dims.ids.containsKey(dims.key('Standard'))) {
      dims.add('Standard', const CadDimStyle('Standard'));
    }

    model = _Space(
      next++,
      _model,
      CadBlock(_model, entities: d.modelSpace),
      layout: next++,
    );
    spaces.add(model);
    _names.add('\x00', fixed: _model);
    final sheets = <CadBlock>{};
    void addSheet(CadLayout l, CadBlock b) {
      final i = sheets.length;
      if (!sheets.add(b)) {
        omit('LAYOUT');
        return;
      }
      final name = i == 0 ? _paper : '$_paper${i - 1}';
      final title = _sheets.add(
        '$i',
        fixed: CadTableNames().add(
          ansi(l.name).length > 240 ? 'Layout${i + 1}' : l.name,
        ),
      );
      if (title != l.name) reduce('NAME');
      final page = _page(l.page);
      var units = l.unitsPerMm;
      if (units != null &&
          (!(_valid(units) && units > 0 && _valid(1 / units)) ||
              page == null)) {
        reduce('PLOT SCALE');
        units = null;
      }
      final sheet = CadLayout(
        title,
        block: name,
        tabOrder: i + 1,
        page: page,
        unitsPerMm: units,
      );
      spaces.add(
        _Space(
          next++,
          _names.add(b.name, fixed: name),
          b,
          sheet: sheet,
          layout: next++,
        ),
      );
    }

    for (final l in d.layouts) {
      final b = d.block(l.block);
      if (b == null || b.isXref || b.fromXref || !_point(b.basePoint)) {
        omit('LAYOUT');
        continue;
      }
      addSheet(l, b);
    }
    CadBlock suitablePaperBlock() {
      final b = d.block(_paper);
      return b != null && !b.isXref && !b.fromXref && _point(b.basePoint)
          ? b
          : CadBlock(_paper);
    }

    if (sheets.isEmpty) {
      addSheet(const CadLayout('Layout1', block: _paper), suitablePaperBlock());
    }
    paper = spaces[1];
    for (final b in d.blocks.values) {
      if (b.fromXref && _dependent(b.name)) continue;
      final path = xrefPaths[b.name] ?? b.xrefPath;
      if (b.fromXref ||
          _dependent(b.name) ||
          b.isXref &&
              (path.trim().isEmpty ||
                  path.contains('\x00') ||
                  ansi(path).length > 32766 ||
                  !_point(b.basePoint))) {
        omit('XREF');
        continue;
      }
      if (!sheets.contains(b)) {
        if (!_point(b.basePoint)) {
          omit('BLOCK');
          for (final e in b.entities) {
            omit(_kind(e));
          }
          continue;
        }
        final anonymous = RegExp(r'^\*[a-zA-Z]\d*$').hasMatch(b.name);
        final name = anonymous
            ? _anon(b.name.substring(0, 2))
            : _names.add(
                b.name,
                fixed: ansi(b.name).length > 240 || b.name.startsWith('*')
                    ? 'Block_$next'
                    : null,
              );
        if (name != b.name) reduce('NAME');
        // Only the reference belongs to this drawing. Never traverse a
        // cached copy, even for bounds, nested inserts or part records.
        final definition = b.isXref
            ? CadBlock(
                b.name,
                basePoint: b.basePoint,
                isXref: true,
                isOverlay: b.isOverlay,
                xrefPath: path,
              )
            : b;
        final space = _Space(next++, name, definition);
        blocks[b.name] = space;
        folded.putIfAbsent(b.name.toUpperCase(), () => space);
        spaces.add(space);
      }
      if (b.isXref) continue;
      if (b.hasSurfaces) omit('SURFACE');
      if (b.readHistory != null) omit('HISTORY');
      if (b.readView != null || b.viewOf != null) reduce('VIEW');
      if (b.scan != null) omit('SCAN');
    }
  }

  String _anon(String prefix) {
    final n = (_anonymous[prefix.toUpperCase()] ?? 0) + 1;
    _anonymous[prefix.toUpperCase()] = n;
    return '$prefix$n';
  }

  CadPageSetup? _page(CadPageSetup? p) {
    if (p == null) return null;
    if (p.width <= 0 ||
        p.height <= 0 ||
        p.width >= 100000 ||
        p.height >= 100000 ||
        ![
          p.width,
          p.height,
          p.left,
          p.bottom,
          p.right,
          p.top,
          p.offsetX,
          p.offsetY,
          if (p.window case final w?) ...[w.minX, w.minY, w.maxX, w.maxY],
        ].every(_valid) ||
        p.area == CadPlotArea.window &&
            (p.window == null ||
                p.window!.width <= 0 ||
                p.window!.height <= 0)) {
      omit('PAGE');
      return null;
    }
    return p;
  }
}
