import 'package:cad_dgn/cad_dgn.dart' as dgn;
import 'package:cad_dwg/cad_dwg.dart';
import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart'
    show
        CadXrefFiles,
        XrefContents,
        XrefHost,
        attachXrefFiles,
        xrefFileName,
        xrefFiles;
import 'package:cad_graphics/cad_graphics.dart' show shxFontFiles;
import 'package:cad_model/cad_model.dart';
import 'package:flutter/foundation.dart';

import 'cad_scans.dart';

/// Thrown when bytes can't be opened as any supported drawing format.
class CadOpenException implements Exception {
  CadOpenException(this.message, {this.notCad = false});

  /// Why, in English (the readers' own wording).
  final String message;

  /// True when the bytes are no supported format at all, so a host can
  /// say so in the UI language.
  final bool notCad;

  @override
  String toString() => message;
}

/// Reads another drawing, or an image, by its file name (no folder), or
/// returns null when there is none.
typedef CadReferenceLoader = Uint8List? Function(String fileName);

/// Finds the drawings that another references, by the path it was saved with.
/// It must be able to move to another isolate.
abstract class CadXrefReader {
  const CadXrefReader();

  /// See [CadXrefFiles.locate].
  String? locate(String path, String? from);

  Uint8List? read(String file);
}

/// Finds them by their names alone.
class _XrefsByName extends CadXrefReader {
  const _XrefsByName(this.find);

  final CadReferenceLoader find;

  @override
  String? locate(String path, String? from) {
    final name = xrefFileName(path);
    return name.isEmpty ? null : name;
  }

  @override
  Uint8List? read(String file) => find(file);
}

class _Xrefs extends CadXrefFiles {
  _Xrefs(this.reader, [this.host]);

  final CadXrefReader reader;

  /// The drawing that has them, which can't be in itself.
  final Uint8List? host;
  final _drawings = <String, CadDrawing?>{};

  @override
  String? locate(String path, String? from) => reader.locate(path, from);

  // Kept, as several can show the same file.
  @override
  CadDrawing? read(String file) => _drawings.putIfAbsent(file, () {
    final data = reader.read(file);
    if (data == null) return null;
    if (host != null && listEquals(data, host)) {
      throw CadOpenException('it is this drawing itself');
    }
    return _read(data);
  });
}

/// Reads the files that [xrefs] of [drawing] stand for: what each holds, by
/// the name of the xref, and why others have nothing.
///
/// Files are read off the UI thread where the platform allows it, with
/// [reader]; [find] reads pictures and fonts, as in [openCadDrawing].
Future<({Map<String, XrefContents> read, Map<String, String> problems})>
openXrefs(
  CadDrawing drawing,
  List<CadBlock> xrefs,
  CadXrefReader reader, {
  CadReferenceLoader? find,
}) => compute(_parseXrefs, (
  XrefHost(drawing),
  [
    for (final b in xrefs)
      CadBlock(
        b.name,
        isXref: true,
        isOverlay: b.isOverlay,
        xrefPath: b.xrefPath,
      ),
  ],
  reader,
  find,
), debugLabel: 'openXrefs');

({Map<String, XrefContents> read, Map<String, String> problems}) _parseXrefs(
  (XrefHost, List<CadBlock>, CadXrefReader, CadReferenceLoader?) args,
) {
  final (host, xrefs, reader, find) = args;
  final files = _Xrefs(reader);
  final read = <String, XrefContents>{}, problems = <String, String>{};
  for (final b in xrefs) {
    final said = <CadDiagnostic>[];
    final contents = host.read(b, files, problems: said);
    if (contents == null) {
      problems[b.name] = said.map((d) => d.message).join(' ');
      continue;
    }
    final shown = CadDrawing(
      modelSpace: contents.entities,
      blocks: {for (final b in contents.define.blocks) b.name: b},
      textStyles: {for (final s in contents.define.textStyles) s.name: s},
    );
    Uint8List? beside(String name) =>
        find?.call(name) ??
        switch (reader.locate(name, contents.files.firstOrNull)) {
          final file? => reader.read(file),
          null => null,
        };
    _attachImages(shown, beside);
    addShxFonts(shown, beside);
    read[b.name] = contents.copyWith(images: shown.images, fonts: shown.fonts);
  }
  return (read: read, problems: problems);
}

/// Opens drawing bytes, detecting the format.
///
/// A drawing can show other files: DGN reference attachments, DWG and DXF
/// xrefs, images, 3D scans and SHX fonts. They come from [references], keyed by file name (any
/// case), and failing that from [loadReference]. Those not found are left
/// out, and an info diagnostic lists them. DWG and DXF xrefs come from
/// [xrefs] instead when that is given, which can tell folders apart.
///
/// Parsing runs off the UI thread where the platform allows it.
/// [loadReference] is called there too, so it must be able to move to
/// another isolate: a static or top-level function, or a closure over
/// plain values.
Future<CadDrawing> openCadDrawing(
  Uint8List bytes, {
  Map<String, Uint8List> references = const {},
  CadReferenceLoader? loadReference,
  CadXrefReader? xrefs,
}) => compute(_parse, (
  bytes,
  references,
  loadReference,
  xrefs,
), debugLabel: 'openCadDrawing');

CadDrawing _parse(
  (Uint8List, Map<String, Uint8List>, CadReferenceLoader?, CadXrefReader?) args,
) => parseCadDrawing(
  args.$1,
  references: args.$2,
  loadReference: args.$3,
  xrefs: args.$4,
);

/// File names of other drawings [bytes] references (not images), for a host
/// that has to fetch them before [openCadDrawing]. For a DWG or DXF this takes as long
/// as opening it. Files those drawings reference in turn aren't included.
List<String> cadReferencedFiles(Uint8List bytes) {
  switch (sniffCadFormat(bytes)) {
    case CadFormat.dwg || CadFormat.dxf:
      try {
        return xrefFiles(_read(bytes));
      } catch (_) {
        return const []; // Opening it reports what is wrong.
      }
    default:
      return dgn.dgnReferencedFiles(bytes);
  }
}

/// Synchronous version of [openCadDrawing].
CadDrawing parseCadDrawing(
  Uint8List bytes, {
  Map<String, Uint8List> references = const {},
  CadReferenceLoader? loadReference,
  CadXrefReader? xrefs,
}) {
  final supplied = {
    for (final e in references.entries) e.key.toLowerCase(): e.value,
  };
  Uint8List? find(String file) =>
      supplied[file.toLowerCase()] ?? loadReference?.call(file);

  switch (sniffCadFormat(bytes)) {
    case CadFormat.dgnV7 || CadFormat.dgnV8:
      final drawing = dgn.readDgn(
        bytes,
        references: {
          ...references,
          if (loadReference != null)
            for (final file in dgn.dgnReferencedFiles(bytes))
              if (!supplied.containsKey(file.toLowerCase()))
                file: ?loadReference(file.split(RegExp(r'[/\\]')).last),
        },
      );
      addShxFonts(drawing, find);
      return drawing;
    default:
      final drawing = _read(bytes);
      attachXrefFiles(drawing, _Xrefs(xrefs ?? _XrefsByName(find), bytes));
      _attachImages(drawing, find);
      attachScans(drawing, find);
      addShxFonts(drawing, find);
      return drawing;
  }
}

/// Fills [CadDrawing.fonts] with those SHX fonts the drawing names that it
/// doesn't have yet and [find] does. Returns how many.
int addShxFonts(CadDrawing drawing, CadReferenceLoader find) {
  final found = {
    for (final file in shxFontFiles(drawing))
      if (!drawing.fonts.containsKey(file)) file: ?find(file),
  };
  if (found.isNotEmpty) drawing.fonts = {...drawing.fonts, ...found};
  const note = 'SHX fonts not found, drawn in similar ones: ';
  final missing = [
    for (final file in shxFontFiles(drawing, inUse: true))
      if (!drawing.fonts.containsKey(file)) file,
  ]..sort();
  drawing.diagnostics.removeWhere((d) => d.message.startsWith(note));
  if (missing.isNotEmpty) {
    drawing.diagnostics.add(
      CadDiagnostic(CadDiagnosticLevel.info, '$note${missing.join(', ')}'),
    );
  }
  return found.length;
}

/// Fills [CadDrawing.images] from [find], xrefs' images included.
void _attachImages(CadDrawing drawing, CadReferenceLoader find) {
  final missing = <String>{};
  for (final list in [
    drawing.modelSpace,
    for (final b in drawing.blocks.values) b.entities,
  ]) {
    for (final e in list.whereType<CadImage>()) {
      final file = e.fileName, key = file.toLowerCase();
      if (file.isEmpty || drawing.images.containsKey(key)) continue;
      if (missing.contains(file)) continue;
      final data = find(file);
      if (data == null) {
        missing.add(file);
      } else {
        drawing.images[key] = data;
      }
    }
  }
  if (missing.isEmpty) return;
  drawing.diagnostics.add(
    CadDiagnostic(
      CadDiagnosticLevel.info,
      'image files not supplied: ${(missing.toList()..sort()).join(', ')}',
    ),
  );
}

/// Reads one file, without what it references.
CadDrawing _read(Uint8List bytes) {
  switch (sniffCadFormat(bytes)) {
    case CadFormat.dwg:
      try {
        return readDwg(bytes);
      } on DwgUnsupportedException catch (e) {
        throw CadOpenException(e.message);
      }
    case CadFormat.dgnV7 || CadFormat.dgnV8:
      return dgn.readDgn(bytes);
    case CadFormat.dxf:
      return readDxf(bytes);
    case CadFormat.unknown:
      throw CadOpenException('Not a DWG, DXF or DGN file', notCad: true);
  }
}
