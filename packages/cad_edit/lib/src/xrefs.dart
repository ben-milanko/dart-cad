import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';

/// The file name of an xref's path, which drawings store with either
/// slash, and without the extension when it is `.dwg`.
String xrefFileName(String path) {
  final name = path.split(RegExp(r'[/\\]')).last.trim();
  return name.isEmpty || name.contains('.') ? name : '$name.dwg';
}

/// The files [drawing]'s xrefs stand for, each once.
List<String> xrefFiles(CadDrawing drawing) {
  final files = <String, String>{};
  for (final b in drawing.blocks.values) {
    if (!b.isXref) continue;
    final file = xrefFileName(b.xrefPath);
    if (file.isNotEmpty) files.putIfAbsent(file.toLowerCase(), () => file);
  }
  return [...files.values];
}

/// Finds and reads the files that xrefs stand for.
abstract class CadXrefFiles {
  const CadXrefFiles();

  /// Which file an xref means that is saved with [path] in the file [from],
  /// or in the host when that is null: something that is the same for the
  /// same file however it is written. Null when there is none.
  String? locate(String path, String? from);

  /// Reads the file that [locate] found. Null when it isn't there after all;
  /// throws when it can't be read.
  CadDrawing? read(String file);
}

/// Knows files by their names alone, in any folder.
class _ByName extends CadXrefFiles {
  _ByName(this.load);

  final CadDrawing? Function(String file) load;
  final _names = <String, String>{};

  @override
  String? locate(String path, String? from) {
    final file = xrefFileName(path);
    if (file.isEmpty) return null;
    return _names.putIfAbsent(file.toLowerCase(), () => file);
  }

  @override
  CadDrawing? read(String file) => load(file);
}

/// Fills the xref blocks of [host] with the drawings they stand for, and
/// those drawings' own xrefs. [load] reads a file by name: it returns null
/// when there is no such file, and may throw when it can't be read. Either
/// way the xref stays empty and a diagnostic says so.
///
/// Names are AutoCAD's: layer WALLS of the xref SITE becomes `SITE|WALLS`,
/// likewise its blocks, linetypes and text styles, while layer 0 stays
/// layer 0. Everything added is marked [CadLayer.fromXref] (or the same on
/// the other types), so that it isn't saved with [host]. What [host] itself
/// says about a layer such as `SITE|WALLS` wins.
void attachXrefs(CadDrawing host, CadDrawing? Function(String file) load) =>
    attachXrefFiles(host, _ByName(load));

/// [attachXrefs] with files that are told apart by more than their names.
/// Returns the xrefs of [host] itself that were filled, by name, with the
/// drawing each shows.
Map<String, CadDrawing> attachXrefFiles(CadDrawing host, CadXrefFiles files) {
  final run = _Attach(host, files)..run();
  return run.filled;
}

class _Attach {
  _Attach(this.host, this.files);

  final CadDrawing host;
  final CadXrefFiles files;

  final _read = <String, CadDrawing?>{};
  final _missing = <String>{};
  final filled = <String, CadDrawing>{};

  /// Xrefs to fill, with the files they are nested in, the innermost last.
  final _pending = <(CadBlock, List<String>)>[];

  void run() {
    _pending.addAll([
      for (final b in host.blocks.values)
        if (b.isXref) (b, const []),
    ]);
    while (_pending.isNotEmpty) {
      final (block, within) = _pending.removeLast();
      final name = xrefFileName(block.xrefPath);
      if (name.isEmpty) continue;
      final file = files.locate(block.xrefPath, within.lastOrNull);
      if (file == null) {
        _missing.add(name);
        continue;
      }
      // A file that references itself, directly or not, is drawn once.
      if (within.contains(file)) continue;
      final drawing = _read.putIfAbsent(file, () => _load(file, name));
      if (drawing == null) continue;
      _fill(block, drawing, [...within, file]);
      if (within.isEmpty) filled[block.name] = drawing;
    }
    if (_missing.isEmpty) return;
    host.diagnostics.add(
      CadDiagnostic(
        CadDiagnosticLevel.info,
        'referenced files not supplied: '
        '${(_missing.toList()..sort()).join(', ')}',
      ),
    );
  }

  CadDrawing? _load(String file, String name) {
    try {
      final d = files.read(file);
      if (d == null) _missing.add(name);
      for (final x in d?.diagnostics ?? const <CadDiagnostic>[]) {
        if (x.level == CadDiagnosticLevel.info) continue;
        host.diagnostics.add(CadDiagnostic(x.level, '$name: ${x.message}'));
      }
      return d;
    } catch (e) {
      // Whatever is wrong with it, the drawing itself still opens.
      host.diagnostics.add(
        CadDiagnostic(
          CadDiagnosticLevel.warning,
          'reference $name not drawn: $e',
        ),
      );
      return null;
    }
  }

  void _fill(CadBlock xref, CadDrawing from, List<String> within) {
    // An xref nested in this one keeps its name, as in AutoCAD, and shares
    // the block with an xref of that name in the host.
    String nested(String name) {
      final own = host.block(name);
      return own == null || own.isXref ? name : '${xref.name}|$name';
    }

    CadBlock? xrefOf(String name) {
      final bar = name.indexOf('|');
      final b = bar > 0 ? from.block(name.substring(0, bar)) : null;
      return b != null && b.isXref ? b : null;
    }

    String rename(String name) {
      final b = xrefOf(name);
      return b == null
          ? '${xref.name}|$name'
          : '${nested(b.name)}${name.substring(name.indexOf('|'))}';
    }

    String layer(String name) => name == '0' ? name : rename(name);
    String linetype(String name) => switch (name.toUpperCase()) {
      'CONTINUOUS' || 'BYLAYER' || 'BYBLOCK' => name,
      _ => rename(name),
    };
    String block(String name) =>
        from.block(name)?.isXref ?? false ? nested(name) : rename(name);

    List<CadEntity> bring(List<CadEntity> entities) => [
      for (final e in entities)
        // Viewports are a layout's; an overlay is for its own drawing only.
        if (e is! CadViewport &&
            !(e is CadInsert && (from.block(e.block)?.isOverlay ?? false)))
          _renamed(e, layer, linetype, rename, block),
    ];

    // An overlay isn't shown, so its layers and styles aren't either.
    bool shown(String name) => !(xrefOf(name)?.isOverlay ?? false);

    for (final l in from.linetypes.values) {
      final name = linetype(l.name);
      if (name == l.name || !shown(l.name)) continue;
      host.linetypes.putIfAbsent(
        name,
        () => CadLinetype(
          name,
          description: l.description,
          pattern: l.pattern,
          fromXref: true,
        ),
      );
    }
    for (final s in from.textStyles.values) {
      final name = rename(s.name);
      if (!shown(s.name)) continue;
      host.textStyles.putIfAbsent(
        name,
        () => CadTextStyle(
          name,
          font: s.font,
          bigFont: s.bigFont,
          height: s.height,
          widthFactor: s.widthFactor,
          oblique: s.oblique,
          fromXref: true,
        ),
      );
    }
    for (final l in from.layers.values) {
      final name = layer(l.name);
      if (name == '0' || host.layer(name) != null || !shown(l.name)) continue;
      host.layers[name] = CadLayer(
        name,
        color: l.color,
        linetype: linetype(l.linetype),
        lineweight: l.lineweight,
        opacity: l.opacity,
        on: l.on,
        frozen: l.frozen,
        locked: l.locked,
        plottable: l.plottable,
        fromXref: true,
      );
    }
    for (final b in from.blocks.values) {
      if (b.isOverlay || b.name.toUpperCase().startsWith('*PAPER_SPACE')) {
        continue;
      }
      final name = block(b.name);
      if (b.isXref && host.block(name) != null) continue;
      final copy = CadBlock(
        name,
        basePoint: b.basePoint,
        entities: b.isXref ? null : bring(b.entities),
        isXref: b.isXref,
        xrefPath: b.xrefPath,
        fromXref: true,
        readSurfaces: b.readSurfaces,
        readHistory: b.readHistory,
        source: b.source,
        scan: b.scan,
      );
      // Replaces the empty block some files keep under this name.
      if (host.block(name) case final old?) host.blocks.remove(old.name);
      host.blocks[name] = copy;
      if (b.isXref) _pending.add((copy, within));
    }
    host.invalidateIndexes();
    xref.entities
      ..clear()
      ..addAll(bring(from.modelSpace));
  }
}

typedef _Rename = String Function(String name);

/// [e] with every name it uses changed.
CadEntity _renamed(
  CadEntity e,
  _Rename layer,
  _Rename linetype,
  _Rename style,
  _Rename block,
) {
  CadEntityProps props(CadEntityProps p) => p.copyWith(
    layer: layer(p.layer),
    linetype: switch (p.linetype.name) {
      final n? => CadLinetypeRef.named(linetype(n)),
      null => p.linetype,
    },
  );
  CadText text(CadText t) =>
      copyText(t, props: props(t.props), style: style(t.style));

  final p = props(e.props);
  return switch (e) {
    CadText() => text(e),
    CadMText() => CadMText(
      p,
      text: e.text,
      position: e.position,
      height: e.height,
      xAxis: e.xAxis,
      width: e.width,
      attachment: e.attachment,
      style: style(e.style),
      normal: e.normal,
    ),
    CadInsert() => CadInsert(
      p,
      block: block(e.block),
      position: e.position,
      scale: e.scale,
      rotation: e.rotation,
      columns: e.columns,
      rows: e.rows,
      columnSpacing: e.columnSpacing,
      rowSpacing: e.rowSpacing,
      attributes: [for (final a in e.attributes) text(a)],
      normal: e.normal,
      clip: e.clip,
    ),
    CadDimension() => e.copyWith(
      props: p,
      style: CadDimStyle(style(e.style.name), {
        for (final MapEntry(key: code, :value) in e.style.values.entries)
          code: switch (value) {
            final String s when code == CadDimVar.textStyle => style(s),
            final String s when code > CadDimVar.textStyle && s != '' => block(
              s,
            ),
            _ => value,
          },
      }),
      picture: [
        for (final part in e.picture)
          _renamed(part, layer, linetype, style, block),
      ],
    ),
    CadMLine() => copyMLine(
      e,
      props: p,
      style: e.style.copyWith(
        name: style(e.style.name),
        elements: [
          for (final l in e.style.elements)
            CadMLineElement(
              offset: l.offset,
              color: l.color,
              linetype: switch (l.linetype.name) {
                final n? => CadLinetypeRef.named(linetype(n)),
                null => l.linetype,
              },
            ),
        ],
      ),
    ),
    CadTolerance() => toleranceWithTextStyle(e, p, style(e.textStyle)),
    _ => withProps(e, p),
  };
}

/// [e] with every layer, linetype, style and block it uses called what
/// [rename] makes of its name, or [block] for a block's.
CadEntity withNames(
  CadEntity e,
  String Function(String name) rename, {
  String Function(String name)? block,
}) => _renamed(e, rename, rename, rename, block ?? rename);
