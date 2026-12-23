import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'clipboard.dart';
import 'edit_session.dart';
import 'xrefs.dart';

/// What a file holds, as it is shown in a drawing that references it: what
/// the xref draws, and the blocks, layers and styles that uses, called
/// `SITE|WALLS` after it.
class XrefContents {
  const XrefContents(
    this.entities,
    this.define, {
    this.units = CadUnits.unitless,
    this.images = const {},
    this.fonts = const {},
    this.diagnostics = const [],
    this.files = const {},
  });

  final List<CadEntity> entities;
  final CadDefinitions define;

  /// Those the file is drawn in.
  final CadUnits units;

  /// Pictures and SHX fonts it shows, like [CadDrawing.images] and
  /// [CadDrawing.fonts].
  final Map<String, Uint8List> images, fonts;

  /// What is wrong with it, or missing.
  final List<CadDiagnostic> diagnostics;

  /// The files it was read from, as [CadXrefFiles.locate] gives them: its own
  /// first, then those that one references. Empty when that isn't known.
  final Set<String> files;

  XrefContents copyWith({
    Map<String, Uint8List>? images,
    Map<String, Uint8List>? fonts,
  }) => XrefContents(
    entities,
    define,
    units: units,
    images: images ?? this.images,
    fonts: fonts ?? this.fonts,
    diagnostics: diagnostics,
    files: files,
  );
}

/// [files], remembering which were asked for.
class _Noted extends CadXrefFiles {
  _Noted(this.files);

  final CadXrefFiles files;
  final found = <String>{};

  @override
  String? locate(String path, String? from) {
    final file = files.locate(path, from);
    if (file != null) found.add(file);
    return file;
  }

  @override
  CadDrawing? read(String file) => files.read(file);
}

/// The names in a drawing that decide what is called what when a file is
/// referenced in it. Small, so that it can go to another isolate.
class XrefHost {
  XrefHost(CadDrawing drawing)
    : _blocks = {
        for (final b in drawing.blocks.values)
          if (!b.fromXref) b.name: b.isXref,
      };

  final Map<String, bool> _blocks;

  /// Reads the file that the xref [block] stands for. Null when it isn't
  /// there or can't be read; [problems] says why.
  XrefContents? read(
    CadBlock block,
    CadXrefFiles files, {
    List<CadDiagnostic>? problems,
  }) {
    final own = CadBlock(
      block.name,
      isXref: true,
      isOverlay: block.isOverlay,
      xrefPath: block.xrefPath,
    );
    final scratch = CadDrawing(
      blocks: {
        for (final MapEntry(key: name, value: isXref) in _blocks.entries)
          // Without a path it is left alone, but still has its name.
          name: CadBlock(name, isXref: isXref),
        own.name: own,
      },
    );
    final noted = _Noted(files);
    final from = attachXrefFiles(scratch, noted)[own.name];
    problems?.addAll(scratch.diagnostics);
    if (from == null) return null;
    return XrefContents(
      own.entities,
      CadDefinitions(
        blocks: [
          for (final b in scratch.blocks.values)
            if (b.fromXref) b,
        ],
        layers: [...scratch.layers.values],
        linetypes: [...scratch.linetypes.values],
        textStyles: [...scratch.textStyles.values],
      ),
      units: from.units,
      diagnostics: scratch.diagnostics,
      files: noted.found,
    );
  }
}

/// The xrefs that belong to [drawing] itself, not to a file it references,
/// by name.
List<CadBlock> ownXrefs(CadDrawing drawing) => [
  for (final b in drawing.blocks.values)
    if (b.isXref && !b.fromXref) b,
]..sort((a, b) => a.name.toUpperCase().compareTo(b.name.toUpperCase()));

/// Keeps what the referenced files hold in a drawing while xrefs are
/// attached, detached and loaded again. Steps only record the xrefs
/// themselves: what a file holds is as it was last read, also after undo,
/// because undoing something here doesn't change the file.
class XrefKeeper {
  XrefKeeper._(this._session) {
    _last = _own();
    for (final b in _last) {
      final found = _gather(b);
      if (found != null) _contents[_keyOf(b)] = found;
    }
    _session.fill = _fill;
  }

  /// The one of [session], for all views of the drawing.
  factory XrefKeeper.of(CadEditSession session) =>
      _all[session] ??= XrefKeeper._(session);

  static final _all = Expando<XrefKeeper>();

  final CadEditSession _session;
  final _contents = <String, XrefContents>{};
  List<CadBlock> _last = const [];

  CadDrawing get _drawing => _session.drawing;

  List<CadBlock> _own() => [
    for (final b in _drawing.blocks.values)
      if (b.isXref && !b.fromXref) b,
  ];

  static String _keyOf(CadBlock b) =>
      '${b.name.toUpperCase()}\n${b.isOverlay}\n${b.xrefPath}';

  /// What the file of [xref] holds, or null when it wasn't read.
  XrefContents? contentsOf(CadBlock xref) => _contents[_keyOf(xref)];

  /// What was read for [block] when the drawing was opened, or before it was
  /// pasted here.
  XrefContents? _gather(CadBlock block) {
    final blocks = <CadBlock>[];
    final prefixes = <String>{};
    void take(CadBlock x) {
      final prefix = '${x.name.toUpperCase()}|';
      if (!prefixes.add(prefix)) return;
      final inside = [
        for (final b in _drawing.blocks.values)
          if (b.fromXref && b.name.toUpperCase().startsWith(prefix)) b,
      ];
      blocks.addAll(inside);
      for (final list in [x.entities, for (final b in inside) b.entities]) {
        for (final e in list) {
          if (e is! CadInsert) continue;
          final b = _drawing.block(e.block);
          if (b == null || !b.isXref || !b.fromXref) continue;
          if (!blocks.contains(b)) blocks.add(b);
          take(b);
        }
      }
    }

    take(block);
    if (block.entities.isEmpty && blocks.isEmpty) return null;
    bool here(String name, bool fromXref) =>
        fromXref && prefixes.any(name.toUpperCase().startsWith);
    return XrefContents(
      block.entities,
      CadDefinitions(
        blocks: blocks,
        layers: [
          for (final l in _drawing.layers.values)
            if (here(l.name, l.fromXref)) l,
        ],
        linetypes: [
          for (final l in _drawing.linetypes.values)
            if (here(l.name, l.fromXref)) l,
        ],
        textStyles: [
          for (final s in _drawing.textStyles.values)
            if (here(s.name, s.fromXref)) s,
        ],
      ),
    );
  }

  bool _fill() {
    final own = _own();
    if (own.length == _last.length &&
        own.indexed.every((b) => identical(b.$2, _last[b.$1]))) {
      return false;
    }
    final d = _drawing;
    final blocks = <String, CadBlock>{};
    final layers = <String, CadLayer>{};
    final linetypes = <String, CadLinetype>{};
    final textStyles = <String, CadTextStyle>{};
    for (final b in own) {
      final key = _keyOf(b);
      final found = _contents[key] ?? _gather(b);
      if (found == null) continue;
      _contents[key] = found;
      if (!identical(b.entities, found.entities)) {
        d.blocks[b.name] = CadBlock(
          b.name,
          basePoint: b.basePoint,
          entities: found.entities,
          isXref: true,
          isOverlay: b.isOverlay,
          xrefPath: b.xrefPath,
        );
      }
      for (final b in found.define.blocks) {
        blocks[b.name] = b;
      }
      for (final l in found.define.layers) {
        layers[l.name] = l;
      }
      for (final l in found.define.linetypes) {
        linetypes[l.name] = l;
      }
      for (final s in found.define.textStyles) {
        textStyles[s.name] = s;
      }
      for (final MapEntry(:key, :value) in found.images.entries) {
        d.images.putIfAbsent(key, () => value);
      }
      if (found.fonts.isNotEmpty) d.fonts = {...found.fonts, ...d.fonts};
    }
    void put<T>(
      Map<String, T> table,
      bool Function(T) loaded,
      Map<String, T> by,
    ) {
      table.removeWhere((_, v) => loaded(v));
      final names = {for (final n in table.keys) n.toUpperCase()};
      by.forEach((name, v) {
        // What the drawing says itself wins.
        if (!names.contains(name.toUpperCase())) table[name] = v;
      });
    }

    put(d.blocks, (b) => b.fromXref, blocks);
    put(d.layers, (l) => l.fromXref, layers);
    put(d.linetypes, (l) => l.fromXref, linetypes);
    put(d.textStyles, (s) => s.fromXref, textStyles);
    d.invalidateIndexes();
    _last = _own();
    return true;
  }

  /// Attaches [block], an xref whose file holds [contents], and adds
  /// [inserts] of it to [list], as one step.
  void attach(
    List<CadEntity> list,
    CadBlock block,
    XrefContents contents, {
    required List<CadInsert> inserts,
    String label = 'Attach reference',
  }) {
    _contents[_keyOf(block)] = contents;
    _session.change(
      list,
      add: inserts,
      define: CadDefinitions(blocks: [block]),
      label: label,
    );
  }

  /// Shows [read] in the xrefs it has by name, read from their files again.
  /// No step to undo, but for dimensions on sheets that go along.
  void reload(Map<String, XrefContents> read, {String label = 'Reload'}) {
    final blocks = <CadBlock>[];
    final next = <String, XrefContents>{};
    for (final MapEntry(key: name, value: contents) in read.entries) {
      final b = _drawing.block(name);
      if (b == null || !b.isXref || b.fromXref) continue;
      next[_keyOf(b)] = contents;
      blocks
        ..add(
          CadBlock(
            b.name,
            basePoint: b.basePoint,
            entities: contents.entities,
            isXref: true,
            isOverlay: b.isOverlay,
            xrefPath: b.xrefPath,
          ),
        )
        ..addAll(contents.define.blocks);
    }
    if (next.isEmpty) return;
    _session.refill(blocks, () {
      _contents.addAll(next);
      _last = const [];
    }, label: label);
  }

  /// Saves the xref [name] with [path], where its file holds [contents].
  void setPath(
    String name,
    String path,
    XrefContents contents, {
    bool? overlay,
    String label = 'Reference path',
  }) {
    final b = _drawing.block(name);
    if (b == null || !b.isXref) return;
    final next = CadBlock(
      b.name,
      basePoint: b.basePoint,
      entities: contents.entities,
      isXref: true,
      isOverlay: overlay ?? b.isOverlay,
      xrefPath: path,
    );
    _contents[_keyOf(next)] = contents;
    _session.redefine([next], label: label);
  }

  /// Saves the xrefs that [paths] has by name with those paths, for the same
  /// files, as one step.
  void movePaths(Map<String, String> paths, {String label = 'Reference path'}) {
    final next = <CadBlock>[];
    for (final MapEntry(key: name, value: path) in paths.entries) {
      final b = _drawing.block(name);
      if (b == null || !b.isXref || b.fromXref || b.xrefPath == path) continue;
      final moved = CadBlock(
        b.name,
        basePoint: b.basePoint,
        entities: b.entities,
        isXref: true,
        isOverlay: b.isOverlay,
        xrefPath: path,
      );
      if (contentsOf(b) case final found?) _contents[_keyOf(moved)] = found;
      next.add(moved);
    }
    _session.redefine(next, label: label);
  }

  /// What [drawing] itself says about the layers and so on of the xref
  /// [name], such as that one is off.
  CadDefinitions _saidAbout(String name) {
    final prefix = '${name.toUpperCase()}|';
    bool own(String name, bool fromXref) =>
        !fromXref && name.toUpperCase().startsWith(prefix);
    return CadDefinitions(
      layers: [
        for (final l in _drawing.layers.values)
          if (own(l.name, l.fromXref)) l,
      ],
      linetypes: [
        for (final l in _drawing.linetypes.values)
          if (own(l.name, l.fromXref)) l,
      ],
      textStyles: [
        for (final s in _drawing.textStyles.values)
          if (own(s.name, s.fromXref)) s,
      ],
    );
  }

  /// Takes the xref [name] out of the drawing wherever it is shown.
  void detach(String name, {String label = 'Detach reference'}) {
    final b = _drawing.block(name);
    if (b == null || !b.isXref || b.fromXref) return;
    _session.removeBlock(b.name, also: _saidAbout(b.name), label: label);
  }

  /// Makes the xref [name] a block of this drawing, which no longer changes
  /// with the file. What was `SITE|WALLS` becomes `SITE$0$WALLS`, as in
  /// AutoCAD. False when its file wasn't read.
  ///
  /// [designs] gives parts an identity of their own where the drawing has one
  /// already.
  bool bind(
    String name, {
    CadDesigns? designs,
    String label = 'Bind reference',
  }) {
    final block = _drawing.block(name);
    if (block == null || !block.isXref || block.fromXref) return false;
    final found = contentsOf(block);
    if (found == null) return false;
    final d = _drawing;
    final said = _saidAbout(block.name);
    final taken = {
      for (final names in [
        d.blocks.keys,
        d.layers.keys,
        d.linetypes.keys,
        d.textStyles.keys,
      ])
        for (final n in names) n.toUpperCase(),
    };
    final brought = {
      for (final b in found.define.blocks) b.name,
      for (final l in found.define.layers) l.name,
      for (final l in found.define.linetypes) l.name,
      for (final s in found.define.textStyles) s.name,
    };
    String as(String name, int n) => name.replaceAll('|', '\$$n\$');
    var n = 0;
    while (brought.any(
      (b) => b.contains('|') && taken.contains(as(b, n).toUpperCase()),
    )) {
      n++;
    }
    String own(String name) => as(name, n);

    final ids = <String, String>{};
    if (designs != null) {
      final known = {
        for (final b in d.blocks.values)
          if (!b.fromXref)
            if (b.source case final s?) ?designs.idOf(s),
      };
      for (final b in found.define.blocks) {
        if (b.source case final s?) {
          final id = designs.idOf(s);
          if (known.contains(id)) ids[id!] ??= designs.newId();
        }
      }
    }
    String? source(String? s) =>
        s == null || ids.isEmpty ? s : designs!.withIds(s, ids);
    List<CadEntity> entities(List<CadEntity> es) => [
      for (final e in es) withNames(e, own),
    ];
    // Another xref may show the same nested file, whose block then stays.
    final nested = {
      for (final b in found.define.blocks)
        if (b.isXref) b.name.toUpperCase(): own('${block.name}|${b.name}'),
    };
    String blockName(String name) => nested[name.toUpperCase()] ?? own(name);
    List<CadEntity> bound(List<CadEntity> es) => nested.isEmpty
        ? entities(es)
        : [for (final e in es) withNames(e, own, block: blockName)];

    _session.define(
      CadDefinitions(
        blocks: [
          CadBlock(
            block.name,
            basePoint: block.basePoint,
            entities: bound(found.entities),
          ),
          for (final b in found.define.blocks)
            CadBlock(
              blockName(b.name),
              basePoint: b.basePoint,
              entities: bound(b.entities),
              readSurfaces: b.readSurfaces,
              readHistory: b.readHistory,
              source: source(b.source),
              scan: b.scan,
            ),
        ],
        layers: [
          for (final l in found.define.layers)
            () {
              final now = d.layer(l.name) ?? l;
              return CadLayer(
                own(l.name),
                color: now.color,
                linetype: own(now.linetype),
                lineweight: now.lineweight,
                opacity: now.opacity,
                on: now.on,
                frozen: now.frozen,
                locked: now.locked,
                plottable: now.plottable,
              );
            }(),
        ],
        linetypes: [
          for (final l in found.define.linetypes)
            CadLinetype(
              own(l.name),
              description: l.description,
              pattern: l.pattern,
            ),
        ],
        textStyles: [
          for (final s in found.define.textStyles)
            CadTextStyle(
              own(s.name),
              font: s.font,
              bigFont: s.bigFont,
              height: s.height,
              widthFactor: s.widthFactor,
              oblique: s.oblique,
            ),
        ],
      ),
      remove: said,
      label: label,
    );
    return true;
  }
}
