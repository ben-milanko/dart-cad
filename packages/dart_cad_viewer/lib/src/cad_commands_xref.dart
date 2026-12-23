part of 'cad_commands.dart';

/// XATTACH once the host app has read the files: each follows the pointer
/// until a click places it, one after the other.
class XrefAttachCommand extends CadCommand {
  XrefAttachCommand(super.c, List<(CadBlock, XrefContents)> files)
    : _files = [...files];

  final List<(CadBlock, XrefContents)> _files;

  /// The option whose value is being typed: S or R.
  String? _typing;
  double _turn = 0;

  /// On top of what takes the file's units to those of the drawing.
  double _scale = 1;

  @override
  String get name => 'XATTACH';

  @override
  String get prompt => switch (_typing) {
    'S' => s.promptScaleFactor,
    'R' => s.promptRotationAngle,
    _ => s.promptXrefPlace(_files.firstOrNull?.$1.name ?? ''),
  };

  @override
  List<String> get keywords =>
      _typing == null ? const ['Scale', 'Rotate', 'Original'] : const [];

  @override
  double? get restHeight => 0;

  double get _whole {
    final from = _files.first.$2.units, to = c.drawing.units;
    if (from == CadUnits.unitless || to == CadUnits.unitless) return _scale;
    return _scale * unitsPerMm(to) / unitsPerMm(from);
  }

  CadInsert _insert(CadVec3 at) => CadInsert(
    c.newProps,
    block: _files.first.$1.name,
    position: at,
    rotation: _turn,
    scale: CadVec3(_whole, _whole, _whole),
  );

  (Object, double, double)? _drawnAs;
  CadGhost? _ghost;

  @override
  CadGhost? get ghost {
    if (_files.isEmpty) return null;
    final (block, contents) = _files.first;
    final as = (block, _whole, _turn);
    if (_ghost != null && _drawnAs == as) return _ghost;
    _drawnAs = as;
    final d = c.drawing, define = contents.define;
    return _ghost = CadGhost(
      CadDrawing(
        format: d.format,
        units: d.units,
        modelUnitsPerMm: d.modelUnitsPerMm,
        linetypeScale: d.linetypeScale,
        images: {...contents.images, ...d.images},
        fonts: {...contents.fonts, ...d.fonts},
        codePage: d.codePage,
        layers: {for (final l in define.layers) l.name: l, ...d.layers},
        linetypes: {
          for (final l in define.linetypes) l.name: l,
          ...d.linetypes,
        },
        textStyles: {
          for (final s in define.textStyles) s.name: s,
          ...d.textStyles,
        },
        dimStyles: d.dimStyles,
        blocks: {
          for (final b in define.blocks) b.name: b,
          block.name: CadBlock(block.name, entities: contents.entities),
        },
      ),
      [_insert(CadVec3.zero)],
    );
  }

  @override
  CadMatrix ghostMatrix(Offset cursor, double height) =>
      CadMatrix.translation(cursor.dx, cursor.dy, height);

  void _place(CadVec3 at) {
    final (block, contents) = _files.first;
    final insert = _insert(at);
    c.attachXref(block, contents, insert);
    _files.removeAt(0);
    if (_files.isEmpty) finish();
  }

  @override
  void point(Offset p) {
    if (_typing == null) _place(CadVec3(p.dx, p.dy, c.height));
  }

  @override
  bool keyword(String k) {
    if (_typing != null) return false;
    switch (k) {
      case 'S' || 'R':
        _typing = k;
      case 'O':
        _place(CadVec3.zero);
      default:
        return false;
    }
    return true;
  }

  @override
  bool value(double v) {
    switch (_typing) {
      case 'S' when v > 0:
        _scale = v;
      case 'R':
        _turn = v * math.pi / 180;
      default:
        return false;
    }
    _typing = null;
    return true;
  }

  @override
  void enter() => _typing == null ? finish() : _typing = null;
}

/// -XREF: loads references again, takes them out or makes them blocks of the
/// drawing, by typing.
class XrefCommand extends _NamedBlockCommand {
  XrefCommand(super.c);

  @override
  String get name => '-XREF';

  @override
  List<CadBlock> choices() => ownXrefs(c.drawing);

  @override
  String get namePrompt => s.promptXrefName;

  @override
  String get prompt => _blocks.isEmpty
      ? s.noteNoXrefs
      : _block == null
      ? s.promptXrefName
      : s.promptXrefAction(_block!.name);

  @override
  List<String> get keywords =>
      _block == null ? const [] : const ['Reload', 'Detach', 'Bind'];

  @override
  void started() => _takeSelected();

  @override
  bool keyword(String k) {
    final name = _block?.name;
    if (name == null) return false;
    switch (k) {
      case 'R':
        finish();
        c.reloadXrefs?.call([name]);
      case 'D':
        finish();
        c.detachXref(name);
      case 'B':
        finish();
        if (!c.bindXref(name)) c.note(s.noteXrefNotRead(name));
      default:
        return false;
    }
    return true;
  }
}
