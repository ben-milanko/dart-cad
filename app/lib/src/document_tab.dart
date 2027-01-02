import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cad_dgn/cad_dgn.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dart_pdf_editor/dart_pdf_editor.dart' show PdfViewerController;
import 'package:dart_pdf_tabs/dart_pdf_tabs.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf_document/pdf_document.dart' show PdfDocument;

import 'assembly_model.dart';
import 'command_line.dart';
import 'drawing_links.dart';
import 'part_editing.dart';
import 'part_sketch.dart';
import 'parts.dart';
import 'sheet_metal_model.dart';
import 'solid_editing.dart';
import 'solid_model.dart';

/// A PDF open in a tab, to read, print and import from.
class OpenPdf {
  OpenPdf(this.document, this.bytes);

  final PdfDocument document;
  final Uint8List bytes;

  /// Where it is being read.
  final viewer = PdfViewerController();

  /// Round what shows it, to keep a picture of it.
  GlobalKey canvas = GlobalKey();
}

/// The file of a document, the same for each of its views.
class OpenFile {
  OpenFile(this.title, {this.path});

  String title;

  /// Where the document lives on disk (desktop/mobile), if anywhere.
  String? path;

  /// The opened DXF, while it still holds more than the drawing read from
  /// it, so that writing over it would lose something.
  String? lossyPath;

  /// The opened DGN, when it can be saved as DGN, and what the user has
  /// been told about writing over it.
  String? dgnPath;
  String? dgnWarned;

  /// Retain the source even after Save as DXF changes the tab's path.
  String? dwgSource;
  bool dwgWarned = false;

  /// Files of pictures imported from PDFs, by lower-case name, which have to
  /// be saved with the drawing.
  final newImages = <String>{};

  /// The files its drawing references, once it has been looked at.
  DrawingLinks? links;

  /// The tabs that show it, in any window.
  final views = <DocumentTab>[];
}

/// One open document and all that belongs to it, so that switching tabs
/// loses nothing: a drawing ([controller]), a PDF ([pdf]), or a file that is
/// read once its tab is first shown.
class DocumentTab with DocumentTabEntry {
  /// A file, to be got with [read] when it is first shown.
  DocumentTab.file(
    String name, {
    required Future<Uint8List> Function() this.read,
    String? path,
    this.opener,
    this.fromLastRun = false,
  }) : file = OpenFile(name, path: path) {
    file.views.add(this);
  }

  DocumentTab.drawing(String name, CadViewController this.controller)
    : file = OpenFile(name),
      fromLastRun = false {
    file.views.add(this);
  }

  /// Another view of the drawing in [other].
  DocumentTab.view(DocumentTab other, CadViewController this.controller)
    : file = other.file,
      fromLastRun = false {
    file.views.add(this);
  }

  OpenFile file;

  String? get path => file.path;

  /// What the tab is called: the file, with a number when it has several
  /// views.
  @override
  String get title => file.views.length > 1
      ? '${file.title} : ${file.views.indexOf(this) + 1}'
      : file.title;

  /// Gets the file's bytes. Null once it has been read.
  Future<Uint8List> Function()? read;

  /// Open in the last run: it stays when it can't be read just now.
  final bool fromLastRun;

  /// The tab to go back to when the file can't be opened.
  DocumentTab? opener;

  /// The file is being read.
  bool reading = false;

  /// The file couldn't be read. That is tried again when the tab is shown.
  bool failed = false;

  /// Name of what is being loaded into the tab, over what it shows.
  String? loading;

  /// What went wrong, shown until it is dismissed.
  String? error;

  CadViewController? controller;
  OpenPdf? pdf;

  /// The drawing this PDF was opened to import into.
  DocumentTab? importInto;

  /// The sheet metal part and the solids last worked on, to come back to.
  SheetMetalModel? part;

  /// The solid of another program that [part] was recognized in.
  RecognizedPart? recognized;
  SolidModel? solids;

  /// Model space turned in space, while that is shown over the plan.
  CadSceneController? scene;

  /// The last one of this drawing, to be turned again without gathering
  /// everything again.
  CadSceneController? lastScene;

  /// For putting parts together, while the panel for that is open.
  AssemblyModel? assembly;

  /// For changing a part in the 3D view, once that has been wanted.
  PartEditing? editing;

  /// The same for solids.
  SolidEditing? solidEditing;

  /// For drawing its sketches there, likewise.
  PartSketching? sketching;

  GlobalKey<CommandLineState> commandLine = GlobalKey();

  /// What the tab showed when it was last left.
  ui.Image? get preview => _preview;
  ui.Image? _preview;
  set preview(ui.Image? image) {
    _preview?.dispose();
    _preview = image;
  }

  @override
  bool get isPlaceholder => read != null;

  bool get isDirty => (controller?.session.dirty ?? false) || partDirty;

  /// A part of this view has edits that the drawing can't keep, or a sketch
  /// drawn over one that isn't in it yet.
  bool get partDirty =>
      (part?.dirty ?? false) ||
      (solids?.dirty ?? false) ||
      (sketching?.sketch?.model.dirty ?? false);

  /// Shows [next], read from [path] if from anywhere.
  void fill(CadViewController next) {
    final d = next.drawing;
    final lossy =
        d.format == CadFormat.dxf &&
        (d.omitted.isNotEmpty || d.simplified.isNotEmpty || damaged(d));
    controller = next;
    file
      ..dwgSource = d.format == CadFormat.dwg ? path : null
      ..lossyPath = lossy ? path : null
      ..dgnPath = canEncodeDgn(d) ? path : null;
  }

  /// Shows the drawing that [other] has open already.
  void share(DocumentTab other, CadViewController next) {
    file.views.remove(this);
    file = other.file..views.add(this);
    controller = next;
  }

  static bool damaged(CadDrawing d) =>
      d.diagnostics.any((x) => x.level != CadDiagnosticLevel.info);

  bool _handedOver = false;

  /// Another window is going to show this, so its tabs letting go of it must
  /// not end it.
  void handOver() {
    _handedOver = true;
    opener = null;
    commandLine = GlobalKey();
    pdf?.canvas = GlobalKey();
  }

  @override
  void dispose() {
    if (_handedOver) {
      _handedOver = false;
      return;
    }
    file.views.remove(this);
    if (file.views.isEmpty) {
      file.links?.dispose();
      file.links = null;
    }
    preview = null;
    assembly?.dispose();
    editing?.dispose();
    solidEditing?.dispose();
    sketching?.dispose();
    lastScene?.dispose();
    controller?.dispose();
    pdf?.viewer.dispose();
  }
}
