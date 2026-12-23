import 'dart:async';

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';

import 'linked_files.dart';
import 'preferences.dart';
import 'recent_files.dart';

/// How a reference to another drawing is.
enum LinkState {
  loaded,

  /// Its file was written since it was read, or has turned up.
  changed,

  /// There is no such file where the drawing says.
  missing,

  /// It is in a folder that the person hasn't picked a file from, so it isn't
  /// looked for (see [LinkedFiles]).
  outside,

  /// The file is there, but can't be read as a drawing.
  unreadable,
}

/// Files the person picked where the app only gets what is in them, by name:
/// on the web and on phones.
class PickedFiles extends CadXrefReader {
  const PickedFiles(this.files);

  final Map<String, Uint8List> files;

  @override
  String? locate(String path, String? from) {
    final name = baseName(path).toLowerCase();
    return files.containsKey(name) ? name : null;
  }

  @override
  Uint8List? read(String file) => files[file];
}

/// The files that one drawing references, for all views of it: reads them
/// again, and finds out which have changed.
class DrawingLinks extends ChangeNotifier {
  DrawingLinks(
    this.controller, {
    required this.pathOf,
    required this.preferences,
    required this.recents,
    required this.find,
  }) {
    controller.session.addListener(notifyListeners);
  }

  static const _key = 'linkedFiles';

  /// How many picked files to remember.
  static const _most = 500;

  final CadViewController controller;

  /// Where the drawing is, when it is a file.
  final String? Function() pathOf;
  final Preferences preferences;
  final RecentFiles recents;

  /// Reads the pictures and fonts that referenced files show.
  final Future<CadReferenceLoader?> Function() find;

  final _picked = <String, Uint8List>{};
  final _states = <String, LinkState>{};
  final _problems = <String, String>{};

  /// How each file was when it was last read.
  final _stamps = <String, (DateTime, int)?>{};
  bool _closed = false;

  /// The files that the person picked for references, in any drawing. Their
  /// folders may be read.
  static List<String> allowed(Preferences preferences) =>
      switch (preferences.getJson(_key)) {
        final List<Object?> l => [...l.whereType<String>()],
        _ => const [],
      };

  /// Remembers that the person picked the file at [path].
  void allow(String path) {
    final all = allowed(preferences)
      ..remove(path)
      ..insert(0, path);
    preferences.setJson(_key, [...all.take(_most)]);
    recents.keep(path);
  }

  CadXrefReader get _reader => _picked.isNotEmpty || kIsWeb
      ? PickedFiles({..._picked})
      : LinkedFiles(pathOf(), allowed(preferences));

  List<CadBlock> get all => ownXrefs(controller.drawing);

  bool _isRead(CadBlock b) => controller.xrefs?.contentsOf(b) != null;

  LinkState stateOf(CadBlock b) =>
      _states[b.name] ?? (_isRead(b) ? LinkState.loaded : LinkState.missing);

  /// Why [b] is [LinkState.unreadable].
  String? problemOf(CadBlock b) => _problems[b.name];

  /// The file [b] shows, or null when it isn't there.
  String? fileOf(CadBlock b) =>
      controller.xrefs?.contentsOf(b)?.files.firstOrNull ??
      _reader.locate(b.xrefPath, null);

  /// Loads what couldn't be read when the drawing was opened, and remembers
  /// how the files are now.
  Future<void> start() async {
    if (kIsWeb || all.isEmpty) return;
    if (all.any((b) => !_isRead(b))) {
      // After a restart the system may only let us at files we ask for.
      await Future.wait([
        for (final f in allowed(preferences)) recents.restore(f),
      ]);
      if (_closed) return;
      await reload([
        for (final b in all)
          if (!_isRead(b)) b.name,
      ]);
    }
    await check();
  }

  Iterable<String> _filesOf(CadBlock b) {
    final files = controller.xrefs?.contentsOf(b)?.files ?? const {};
    return files.isNotEmpty ? files : [?_reader.locate(b.xrefPath, null)];
  }

  bool _checking = false;

  /// Looks at the files, and returns the references that have changed since
  /// the last look, by name.
  Future<List<String>> check() async {
    if (_closed || _checking || kIsWeb || _picked.isNotEmpty) return const [];
    _checking = true;
    final changed = <String>[];
    try {
      final now = <String, (DateTime, int)?>{};
      for (final b in all) {
        if (!_isRead(b)) {
          final here = _reader.locate(b.xrefPath, null) != null;
          // Said once, and not about one that can't be read anyway.
          if (here && stateOf(b) == LinkState.missing) {
            _states[b.name] = LinkState.changed;
            changed.add(b.name);
          }
          continue;
        }
        var other = false;
        for (final f in _filesOf(b)) {
          final stamp = now[f] ??= await stampOf(f);
          if (_closed) return const [];
          final known = _stamps.putIfAbsent(f, () => stamp);
          // One that is gone for now, as while it is being written, is no
          // news: what is shown stays.
          other |= stamp != null && stamp != known;
        }
        if (other && stateOf(b) == LinkState.loaded) {
          _states[b.name] = LinkState.changed;
          changed.add(b.name);
        }
      }
    } finally {
      _checking = false;
    }
    if (changed.isNotEmpty) notifyListeners();
    return changed;
  }

  Future<({Map<String, XrefContents> read, Map<String, String> problems})>
  _read(List<CadBlock> blocks) async =>
      openXrefs(controller.drawing, blocks, _reader, find: await find());

  Future<void> _stamp(Iterable<XrefContents> read, DateTime since) async {
    for (final f in {for (final r in read) ...r.files}) {
      final stamp = await stampOf(f);
      // Written while it was being read: that will be seen as a change.
      _stamps[f] = stamp != null && stamp.$1.isAfter(since)
          ? (since, -1)
          : stamp;
    }
  }

  /// Reads the references called [names] again, or all of them. Returns those
  /// that couldn't be read.
  Future<List<String>> reload([List<String>? names]) async {
    final blocks = [
      for (final b in all)
        if (names == null || names.contains(b.name)) b,
    ];
    if (blocks.isEmpty) return const [];
    final since = DateTime.now();
    final (:read, :problems) = await _read(blocks);
    if (_closed) return const [];
    if (!kIsWeb) await _stamp(read.values, since);
    if (_closed) return const [];
    for (final b in blocks) {
      _problems.remove(b.name);
      if (read.containsKey(b.name)) {
        _states[b.name] = LinkState.loaded;
        continue;
      }
      _states[b.name] = _reader.locate(b.xrefPath, null) != null
          ? LinkState.unreadable
          : switch (_reader) {
              final LinkedFiles f when f.isOutside(b.xrefPath) =>
                LinkState.outside,
              _ => LinkState.missing,
            };
      _problems[b.name] = problems[b.name] ?? '';
    }
    controller.showXrefs(read);
    notifyListeners();
    return [...problems.keys];
  }

  /// Takes in a file that the person picked, at [path], or with these
  /// [bytes] where files have no path.
  void pick(String name, {String? path, Uint8List? bytes}) {
    if (path != null) allow(path);
    if (bytes != null) _picked[name.toLowerCase()] = bytes;
  }

  /// A new xref for the file that was picked, with what is in it. Throws a
  /// [CadOpenException] when it can't be read.
  Future<(CadBlock, XrefContents)> open(
    String name,
    String? path, {
    Set<String> taken = const {},
  }) async {
    final d = controller.drawing;
    final stem =
        blockNameOf(
          baseNameWithoutExtension(name).replaceAll(RegExp('[|,=`;]'), '_'),
        ) ??
        'XREF';
    var as = stem;
    for (var i = 2; d.block(as) != null || taken.contains(as); i++) {
      as = '${stem}_$i';
    }
    final block = CadBlock(
      as,
      isXref: true,
      xrefPath: path == null ? name : linkPath(pathOf(), path),
    );
    final since = DateTime.now();
    final (:read, :problems) = await _read([block]);
    final contents = read[as];
    if (contents == null) throw CadOpenException(problems[as] ?? '');
    if (path != null) await _stamp([contents], since);
    _states[as] = LinkState.loaded;
    return (block, contents);
  }

  /// Has the reference [name] show the picked file from now on. Throws a
  /// [CadOpenException] when it can't be read.
  Future<void> relink(String name, String file, String? path) async {
    final old = controller.drawing.block(name);
    if (old == null) return;
    final next = CadBlock(
      old.name,
      isXref: true,
      isOverlay: old.isOverlay,
      xrefPath: path == null ? file : linkPath(pathOf(), path),
    );
    final since = DateTime.now();
    final (:read, :problems) = await _read([next]);
    final contents = read[old.name];
    if (contents == null) throw CadOpenException(problems[old.name] ?? '');
    if (path != null) await _stamp([contents], since);
    if (_closed || !identical(controller.drawing.block(name), old)) return;
    _states[old.name] = LinkState.loaded;
    _problems.remove(old.name);
    controller.linkXref(old.name, next.xrefPath, contents);
    notifyListeners();
  }

  /// Names the files as they are seen from [path], where the drawing is about
  /// to be saved.
  void moveTo(String path) {
    final from = pathOf();
    final moves = {
      for (final b in all)
        if (fileOf(b) case final file? when _picked.isEmpty && !kIsWeb)
          if (from == null || !isWholePath(b.xrefPath))
            if (linkPath(path, file) case final now
                when linkPath(from, file) != now)
              b.name: now,
    };
    if (moves.isNotEmpty) controller.xrefs?.movePaths(moves);
  }

  @override
  void dispose() {
    _closed = true;
    controller.session.removeListener(notifyListeners);
    super.dispose();
  }
}
