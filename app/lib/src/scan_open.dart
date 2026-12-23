import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_scan/cad_scan.dart';
import 'package:cad_solid/cad_solid.dart' show OrbitCamera, unitsPerMm;
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';

/// Files of 3D scans by their endings, to offer in a file dialog.
final scanExtensions = [...CadScanFormat.extensions.keys];

/// Reads the 3D scan [name] and asks what its numbers mean. Gives a drawing
/// that shows it, or null when that was cancelled. Throws a
/// [CadOpenException] saying why when it can't be read.
Future<CadDrawing?> openScanDrawing(
  BuildContext context,
  String name,
  Uint8List bytes,
) async {
  final l = appL10n(context);
  final CadScan scan;
  try {
    scan = await openCadScan(name, bytes);
  } on ScanException catch (e) {
    throw CadOpenException(switch (e.problem) {
      ScanProblem.compressed => l.scanCompressed,
      ScanProblem.empty => l.scanEmpty,
      ScanProblem.unknown => l.scanUnreadable,
    });
  }
  if (!context.mounted) return null;
  final setup = await showDialog<CadScanSetup>(
    context: context,
    builder: (context) => ScanSetupDialog(
      name: name,
      scan: scan,
      guess: CadScanSetup.guess(scanFormatOf(name)!, scan),
    ),
  );
  return setup == null ? null : scanDrawing(name, scan, setup);
}

/// The files of the scans [drawing] shows that aren't in the folder of
/// [path], where it was saved; all of them when that is null.
List<String> scansNotBeside(CadDrawing drawing, String? path) => [
  for (final b in drawing.blocks.values)
    if (scanFileOf(b) case final file?)
      if (path == null || !File('${File(path).parent.path}/$file').existsSync())
        file,
];

/// Asks for the units of a scan and which way is up, showing what that
/// makes of it.
class ScanSetupDialog extends StatefulWidget {
  const ScanSetupDialog({
    super.key,
    required this.name,
    required this.scan,
    required this.guess,
  });

  final String name;
  final CadScan scan;
  final CadScanSetup guess;

  @override
  State<ScanSetupDialog> createState() => _ScanSetupDialogState();
}

class _ScanSetupDialogState extends State<ScanSetupDialog> {
  late CadScanSetup _setup = widget.guess;
  ui.Image? _picture;
  bool? _pictured;

  static const _size = Size(300, 200);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _draw();
  }

  @override
  void dispose() {
    _picture?.dispose();
    super.dispose();
  }

  /// Draws the scan with what is up at the top.
  void _draw() {
    final yUp = _setup.yUp;
    if (_pictured == yUp) return;
    _pictured = yUp;
    final ratio = math.max(2.0, MediaQuery.devicePixelRatioOf(context));
    final w = (_size.width * ratio).round(), h = (_size.height * ratio).round();
    final scene = CadScene.of(
      scanDrawing(
        widget.name,
        widget.scan,
        CadScanSetup(units: CadUnits.millimeters, yUp: yUp),
      ),
    );
    final (low, high) = scene.items.single.box;
    final middle = (low + high) * 0.5, half = (high - low) * 0.5;
    const camera = OrbitCamera(yaw: -3 * math.pi / 4, pitch: math.pi / 6);
    final (r, u, b) = (camera.rightAxis, camera.upAxis, camera.backAxis);
    double reach(CadVec3 d) =>
        half.x * d.x.abs() + half.y * d.y.abs() + half.z * d.z.abs();
    final s =
        0.46 *
        math.min(w / math.max(reach(r), 1e-9), h / math.max(reach(u), 1e-9));
    final image = CadSceneRenderer(scene).render(
      CadMatrix(
        r.x * s,
        r.y * s,
        r.z * s,
        w / 2 - middle.dot(r) * s,
        -u.x * s,
        -u.y * s,
        -u.z * s,
        h / 2 + middle.dot(u) * s,
        b.x * s,
        b.y * s,
        b.z * s,
        -middle.dot(b) * s,
      ),
      w,
      h,
      lineWidth: ratio.round(),
      mostOfScans: 500000,
    );
    ui.decodeImageFromPixels(image.pixels, w, h, ui.PixelFormat.rgba8888, (p) {
      if (!mounted || _pictured != yUp) return p.dispose();
      setState(() {
        _picture?.dispose();
        _picture = p;
      });
    });
  }

  void _change(CadScanSetup setup) {
    setState(() => _setup = setup);
    _draw();
  }

  String _sizes(NumberFormat format) {
    final (low, high) = widget.scan.box;
    var d = (high - low) * (1 / unitsPerMm(_setup.units));
    if (_setup.yUp) d = CadVec3(d.x, d.z, d.y);
    final large = math.max(d.x, math.max(d.y, d.z)) >= 1000;
    if (large) d = d * 0.001;
    return '${[d.x, d.y, d.z].map(format.format).join(' × ')} '
        '${large ? 'm' : 'mm'}';
  }

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    final sizes = CadDensity.of(context);
    final scan = widget.scan;
    final small = Theme.of(context).textTheme.bodySmall;
    void open() => Navigator.pop(context, _setup);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.enter): open},
      child: CadAlertDialog(
        title: Text(widget.name),
        content: SizedBox(
          width: _size.width,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _size.height,
                  child: RawImage(image: _picture),
                ),
                SizedBox(height: sizes.gap),
                Text(
                  scan.triangleCount > 0
                      ? l.scanTriangles(scan.triangleCount)
                      : l.scanPoints(scan.pointCount),
                  style: small,
                ),
                if (scan.thinnedBy > 1)
                  Text(l.scanThinned(scan.thinnedBy), style: small),
                SizedBox(height: sizes.padding),
                FilterDropdown<CadUnits>(
                  decoration: InputDecoration(labelText: l.scanUnits),
                  value: _setup.units,
                  choices: [
                    for (final u in const [
                      CadUnits.millimeters,
                      CadUnits.centimeters,
                      CadUnits.meters,
                      CadUnits.inches,
                      CadUnits.feet,
                    ])
                      DropdownChoice(u, l.unitName(u.name)),
                  ],
                  onChanged: (u) => _change(_setup.copyWith(units: u)),
                ),
                SizedBox(height: sizes.padding),
                FilterDropdown<bool>(
                  decoration: InputDecoration(labelText: l.scanUp),
                  value: _setup.yUp,
                  choices: const [
                    DropdownChoice(false, 'Z'),
                    DropdownChoice(true, 'Y'),
                  ],
                  onChanged: (y) => _change(_setup.copyWith(yUp: y)),
                ),
                SizedBox(height: sizes.padding),
                Text(
                  l.scanSize(_sizes(NumberFormat('#,##0.##', l.localeName))),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            autofocus: true,
            onPressed: open,
            child: Text(l.scanOpen),
          ),
        ],
      ),
    );
  }
}
