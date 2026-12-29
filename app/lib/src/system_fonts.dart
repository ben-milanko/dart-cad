import 'dart:async';

import 'package:cad_edit/cad_edit.dart' show CadFontChoice;
import 'package:cad_graphics/cad_graphics.dart'
    show builtInShxFonts, resolveCadFont;
import 'package:cad_model/cad_model.dart' show CadTextStyle;
import 'package:cad_pdf/cad_pdf.dart' show extractFontFace, readFontFaces;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'device_fonts.dart';
import 'local_fonts.dart';
import 'shx_fonts.dart';

/// One face of a family and how to get at it.
class _Face {
  const _Face(this.file, this.read, {required this.bold, required this.italic});

  /// The file's name, by which text styles call it.
  final String file;
  final FutureOr<Uint8List?> Function() read;
  final bool bold, italic;
}

/// The fonts text can be put in: those of the computer, those the user has
/// added, and the CAD fonts.
class SystemFonts extends ChangeNotifier {
  SystemFonts(this.added, {this.folders});

  final ShxFonts added;

  /// Where to look instead of in [fontFolders].
  final List<String>? folders;

  /// By lower-case family.
  var _families = <String, List<_Face>>{};
  var _names = const <String>[];

  /// What the browser told of.
  var _local = const <LocalFont>[];

  /// Families, by alphabet. Empty until [load] is done.
  List<String> get families => _names;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// SHX files that text can be put in.
  List<String> get cadFonts => _cadFonts;
  List<String> _cadFonts = [...builtInShxFonts]..sort();

  /// Names that [prepare] has dealt with.
  final _prepared = <String>{};

  /// Families that were given to the engine.
  final _ready = <String>{};

  Future<void>? _loading;

  /// Finds the fonts, once.
  Future<void> load() => _loading ??= _load();

  /// Looks again, after fonts were added.
  Future<void> reload() {
    _prepared.clear();
    return _loading = _load();
  }

  Future<void> _load() async {
    final families = <String, List<_Face>>{};
    final names = <String, String>{};
    void add(String family, _Face face) {
      // Fonts the system keeps to itself.
      if (family.isEmpty || family.startsWith('.')) return;
      final key = family.toLowerCase();
      names[key] ??= family;
      final faces = families[key] ??= [];
      if (!faces.any((f) => f.bold == face.bold && f.italic == face.italic)) {
        faces.add(face);
      }
    }

    if (kIsWeb) {
      for (final (family, stem) in _hosted) {
        for (final (face, bold, italic) in const [
          ('Regular', false, false),
          ('Bold', true, false),
          ('Italic', false, true),
          ('BoldItalic', true, true),
        ]) {
          final file = '$stem-$face.ttf';
          add(
            family,
            _Face(file, () => readHostedFont(file), bold: bold, italic: italic),
          );
        }
      }
    } else {
      final own = await added.folder();
      final found = await compute(scanFonts, [
        ?own,
        ...folders ?? fontFolders(),
      ], debugLabel: 'scanFonts');
      for (final MapEntry(key: path, value: faces) in found.entries) {
        for (final face in faces) {
          add(
            face.name,
            _Face(
              _nameOf(path),
              () => compute(_readFace, (path, face.index)),
              bold: face.bold,
              italic: face.italic,
            ),
          );
        }
      }
    }
    for (final MapEntry(key: file, value: bytes) in added.outlines.entries) {
      for (final face in readFontFaces(_readerOf(bytes))) {
        add(
          face.name,
          _Face(
            file,
            () => face.index == null
                ? bytes
                : extractFontFace(bytes, face.index!),
            bold: face.bold,
            italic: face.italic,
          ),
        );
      }
    }
    for (final f in _local) {
      final style = f.style.toLowerCase();
      add(
        f.family,
        _Face(
          '${f.name}.ttf',
          f.read,
          bold: style.split(' ').contains('bold'),
          italic: style.contains('italic') || style.contains('oblique'),
        ),
      );
    }
    _families = families;
    _names = names.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    _cadFonts = {...builtInShxFonts, ...await added.names()}.toList()..sort();
    if (!_disposed) notifyListeners();
  }

  /// Fonts as wide as Arial, Times New Roman and Courier New, which the web
  /// version brings along as a browser has none to offer by itself.
  static const _hosted = [
    (standIn, 'LiberationSans'),
    ('Liberation Serif', 'LiberationSerif'),
    ('Liberation Mono', 'LiberationMono'),
  ];

  /// What the web version draws text in whose font isn't there.
  static const standIn = 'Liberation Sans';

  /// Whether [askBrowser] may bring more.
  bool get canAskBrowser => hasLocalFonts && _local.isEmpty;

  /// Asks for the computer's fonts where a browser is in between. Call it
  /// from a click.
  Future<bool> askBrowser() async {
    final found = await askLocalFonts();
    if (found.isEmpty) return false;
    _local = found;
    await reload();
    return true;
  }

  /// [name], a family or an SHX file, as a text style has it.
  CadFontChoice choice(String name, {bool bold = false, bool italic = false}) {
    if (name.toLowerCase().endsWith('.shx')) return CadFontChoice(name);
    final faces = _families[name.toLowerCase()] ?? const [];
    int misses(_Face f) =>
        (f.bold == bold ? 0 : 2) + (f.italic == italic ? 0 : 1);
    final file = faces.isEmpty
        ? '$name.ttf'
        : faces.reduce((a, b) => misses(b) < misses(a) ? b : a).file;
    return CadFontChoice(file, typeface: name, bold: bold, italic: italic);
  }

  /// The one of [families] or [cadFonts] that [style] is in, or what it names
  /// when that is neither. Empty for the default font.
  String nameOf(CadTextStyle style) {
    final file = style.font.split(RegExp(r'[\\/]')).last.toLowerCase();
    if (style.typeface.isEmpty) {
      if (file.endsWith('.shx')) return file;
      if (_cadFonts.contains('$file.shx')) return '$file.shx';
    }
    final family = resolveCadFont(style.shownFont).family;
    if (family == null) return '';
    if (_names.where((n) => n.toLowerCase() == family.toLowerCase())
        case Iterable(:final firstOrNull?)) {
      return firstOrNull;
    }
    // A file whose family has another name.
    for (final name in _names) {
      if (_families[name.toLowerCase()]!.any(
        (f) => f.file.toLowerCase() == file,
      )) {
        return name;
      }
    }
    return family;
  }

  /// Gets the fonts called [names] (see `outlineFontsOf`) ready to draw in,
  /// where the platform doesn't find them by itself: one that the user has
  /// added, one that a drawing names by its file, or any in a browser.
  Future<void> prepare(Iterable<String> names) async {
    for (final name in {...names, if (kIsWeb) standIn}) {
      if (_disposed) return;
      if (_prepared.contains(name.toLowerCase())) continue;
      final font = resolveCadFont(name);
      // The first that is there, as the text is drawn in that.
      for (final own in [
        name,
        ...font.fallback,
        // Squeezed, it stands in for the narrow one.
        if (font.condensed) ...['Arial', ...resolveCadFont('Arial').fallback],
      ]) {
        if (_disposed) return;
        if (await _prepare(own)) break;
      }
      _prepared.add(name.toLowerCase());
    }
  }

  /// Whether text can be drawn in [name] now.
  Future<bool> _prepare(String name) async {
    if (_disposed) return false;
    if (CadTextLayout.hasFontFamily(name)) return true;
    await load();
    if (_disposed) return false;
    final key = name.toLowerCase();
    if (_ready.contains(key)) return true;
    final faces =
        _families[key] ??
        [
          for (final all in _families.values)
            for (final f in all)
              if (f.file.toLowerCase().replaceFirst(_extension, '') == key) f,
        ];
    final loader = FontLoader(name);
    var any = false;
    for (final f in faces) {
      if (_disposed) return false;
      try {
        final bytes = await f.read();
        if (bytes == null) continue;
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        any = true;
      } catch (_) {
        // Gone or damaged; the text stays in a similar font.
      }
    }
    try {
      if (!any || _disposed) return false;
      await loader.load();
    } catch (_) {
      return false; // Not a font the engine takes.
    }
    _ready.add(key);
    return true;
  }

  static final _extension = RegExp(r'\.\w+$');

  static String _nameOf(String path) => path.split(RegExp(r'[\\/]')).last;

  static Uint8List? _readFace((String, int?) face) {
    final bytes = readFontFile(face.$1);
    return bytes == null || face.$2 == null
        ? bytes
        : extractFontFace(bytes, face.$2!);
  }

  static Uint8List Function(int, int) _readerOf(Uint8List bytes) =>
      (offset, length) => Uint8List.sublistView(bytes, offset, offset + length);
}
