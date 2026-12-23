import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../l10n/app_l10n.dart';
import 'filter_dropdown.dart';
import 'part_widgets.dart' show PanelToggle;
import 'pdf_export.dart';
import 'preferences.dart';
import 'property_grid.dart';

/// What a workshop drawing shows and says besides the part.
class WorkshopOptions {
  const WorkshopOptions({
    this.block = const TitleBlock(),
    this.paper = 'A3',
    this.hidden = true,
    this.tangent = true,
    this.section = false,
    this.dimensions = true,
  });

  final TitleBlock block;

  /// One of [pdfPapers], used with the long side across.
  final String paper;
  final bool hidden, tangent, section, dimensions;
}

/// A part to be drawn, in [units].
class WorkshopPart {
  const WorkshopPart(
    this.mesh,
    this.units, {
    this.flat,
    this.rounds,
    this.threads = const [],
  });

  final TriMesh mesh;
  final CadUnits units;
  final FlatPattern? flat;

  /// The solids [mesh] is of, if it is.
  final RoundSides? rounds;

  /// Those on it.
  final List<PartThread> threads;
}

/// What was typed last, for the next drawing: most of it stays the same.
WorkshopOptions _last(Preferences p) {
  const first = WorkshopOptions();
  final json = p.getJson(_lastKey);
  if (json is! Map) return first;
  String text(String key) => switch (json[key]) {
    final String s => s,
    _ => '',
  };
  bool on(String key, bool first) => switch (json[key]) {
    final bool b => b,
    _ => first,
  };
  final paper = text('paper');
  return WorkshopOptions(
    block: TitleBlock(
      material: text('material'),
      finish: text('finish'),
      drawnBy: text('drawnBy'),
    ),
    paper: pdfPapers.containsKey(paper) ? paper : first.paper,
    hidden: on('hidden', first.hidden),
    tangent: on('tangent', first.tangent),
    section: on('section', first.section),
    dimensions: on('dimensions', first.dimensions),
  );
}

const _lastKey = 'workshopDrawing';

/// Asks what to put on a workshop drawing of a part called [name]. Null
/// when cancelled. The [material] of the part goes before the last one typed.
Future<WorkshopOptions?> askWorkshopDrawing(
  BuildContext context, {
  required String name,
  String material = '',
}) async {
  final options = await showDialog<WorkshopOptions>(
    context: context,
    builder: (context) => _WorkshopDialog(name: name, material: material),
  );
  if (options != null && context.mounted) {
    Preferences.of(context).setJson(_lastKey, {
      'material': options.block.material,
      'finish': options.block.finish,
      'drawnBy': options.block.drawnBy,
      'paper': options.paper,
      'hidden': options.hidden,
      'tangent': options.tangent,
      'section': options.section,
      'dimensions': options.dimensions,
    });
  }
  return options;
}

class _WorkshopDialog extends StatefulWidget {
  const _WorkshopDialog({required this.name, required this.material});

  final String name, material;

  @override
  State<_WorkshopDialog> createState() => _WorkshopDialogState();
}

class _WorkshopDialogState extends State<_WorkshopDialog> {
  late final _before = _last(Preferences.of(context));
  late final _title = TextEditingController(text: widget.name);
  final _number = TextEditingController();
  final _revision = TextEditingController();
  late final _material = TextEditingController(
    text: widget.material.isEmpty ? _before.block.material : widget.material,
  );
  late final _finish = TextEditingController(text: _before.block.finish);
  late final _drawnBy = TextEditingController(text: _before.block.drawnBy);
  final _date = TextEditingController();

  late String _paper = _before.paper;
  late bool _hidden = _before.hidden, _tangent = _before.tangent;
  late bool _section = _before.section, _dimensions = _before.dimensions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_date.text.isEmpty) {
      final locale = appL10n(context).localeName;
      _date.text = DateFormat.yMd(locale).format(DateTime.now());
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _number,
      _revision,
      _material,
      _finish,
      _drawnBy,
      _date,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => Navigator.pop(
    context,
    WorkshopOptions(
      block: TitleBlock(
        title: _title.text.trim(),
        number: _number.text.trim(),
        revision: _revision.text.trim(),
        material: _material.text.trim(),
        finish: _finish.text.trim(),
        drawnBy: _drawnBy.text.trim(),
        date: _date.text.trim(),
      ),
      paper: _paper,
      hidden: _hidden,
      tangent: _tangent,
      section: _section,
      dimensions: _dimensions,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = appL10n(context);
    Widget field(TextEditingController c, String label) => PropertyRow(
      label,
      TextField(
        controller: c,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: propertyField(context),
        textInputAction: TextInputAction.next,
      ),
    );
    Widget check(String label, bool value, ValueChanged<bool> set) =>
        PanelToggle(label, value, (v) => setState(() => set(v)), share: 0.4);
    return CadAlertDialog(
      title: Text(l.workshopDrawing),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field(_title, l.workshopTitle),
              field(_number, l.workshopNumber),
              field(_revision, l.workshopRevision),
              field(_material, l.workshopMaterial),
              field(_finish, l.workshopFinish),
              field(_drawnBy, l.workshopDrawnBy),
              field(_date, l.workshopDate),
              PropertyRow(
                l.pdfPaper,
                FilterDropdown<String>(
                  value: _paper,
                  choices: [
                    for (final name in pdfPapers.keys)
                      DropdownChoice(name, name),
                  ],
                  onChanged: (v) => setState(() => _paper = v),
                ),
              ),
              check(
                cadL10n(context).keywordDimensions,
                _dimensions,
                (v) => _dimensions = v,
              ),
              check(l.workshopHidden, _hidden, (v) => _hidden = v),
              check(l.workshopTangent, _tangent, (v) => _tangent = v),
              check(l.workshopSection, _section, (v) => _section = v),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.ok)),
      ],
    );
  }
}

/// The words on the drawing, in capitals as is usual there.
SheetWords _words(BuildContext context) {
  final l = appL10n(context);
  final turkish = l.localeName.startsWith('tr');
  String up(String s) =>
      (turkish ? s.replaceAll('i', '\u0130') : s).toUpperCase();
  return SheetWords(
    front: up(l.sheetViewFront),
    top: up(l.sheetViewTop),
    right: up(l.sheetViewRight),
    section: up(l.workshopSectionName('A-A')),
    isometric: up(l.workshopIsometric),
    flat: up(l.sheetFlatPattern),
    bend: up(l.workshopBend),
    angle: up(l.propAngle),
    direction: up(l.sheetDirection),
    up: up(l.sheetUp),
    down: up(l.sheetDown),
    radius: up(l.sheetBendRadius),
    length: up(l.propLength),
    allowance: up(l.sheetAllowance),
    title: up(l.workshopTitle),
    number: up(l.workshopNumber),
    revision: up(l.workshopRevision),
    material: up(l.workshopMaterial),
    finish: up(l.workshopFinish),
    thickness: up(l.sheetThickness),
    drawnBy: up(l.workshopDrawnBy),
    date: up(l.workshopDate),
    scale: up(l.propScale),
    sheet: up(l.workshopSheet),
  );
}

/// Adds a layout with a workshop drawing of [part] to the drawing of [c],
/// as one step to undo, and goes there. It is drawn again whenever the part
/// of that drawing with the id [follow] changes.
void addWorkshopDrawing(
  BuildContext context,
  CadViewController c,
  WorkshopPart part,
  WorkshopOptions options, {
  String? follow,
}) {
  final d = c.drawing;
  final paper = pdfPapers[options.paper]!;
  final width = paper.height, height = paper.width;
  final per = sheetUnitsPerMm(d);
  final sheet = WorkshopSheet(
    mesh: part.mesh,
    rounds: part.rounds,
    threads: part.threads,
    flat: part.flat,
    unitsPerMm: unitsPerMm(part.units),
    sheetUnitsPerMm: per,
    width: width,
    height: height,
    hidden: options.hidden,
    tangent: options.tangent,
    section: options.section,
    dimensions: options.dimensions,
    titleBlock: options.block,
    words: _words(context),
  );

  final blocks = [...sheet.views, ...sheet.notes];

  // Named after the part, without what a name can't have.
  final title = options.block.title
      .replaceAll(RegExp(r'[<>/\\":;?*|,=`]'), ' ')
      .trim();
  String free(String base, bool Function(String) ok) {
    for (var i = 1; ; i++) {
      final name = i == 1 ? base : '$base ($i)';
      if (ok(name)) return name;
    }
  }

  final name = title.isEmpty
      ? null
      : free(
          title,
          (n) => layoutNameProblem(d, n) != CadLayoutNameProblem.taken,
        );
  final prefix = free(
    title.isEmpty ? 'Part' : title,
    (n) => blocks.every((v) => d.block('$n - ${v.name}') == null),
  );
  final (made, _) = makeLayout(
    d,
    CadBounds()
      ..add(0, 0)
      ..add(1, 1),
    name: name,
  );
  final layout = copyLayout(
    made,
    page: CadPageSetup(width: width, height: height),
    unitsPerMm: per,
  );
  c.addLayout(
    (
      layout,
      CadBlock(
        layout.block,
        entities: [
          sheetViewport(
            CadBounds()
              ..add(0, 0)
              ..add(width * per, height * per),
          ),
          ...sheet.entities,
          for (final v in blocks)
            CadInsert(
              const CadEntityProps(),
              block: '$prefix - ${v.name}',
              position: v.position,
              scale: CadVec3(v.scale, v.scale, v.scale),
            ),
        ],
      ),
    ),
    label: appL10n(context).workshopDrawing,
    define: CadDefinitions(
      blocks: [
        for (final v in blocks)
          CadBlock(
            '$prefix - ${v.name}',
            entities: v.entities,
            source: follow == null
                ? null
                : v.source(follow, part.units).encode(),
          ),
      ],
      layers: [
        for (final l in WorkshopSheet.layers)
          if (d.layer(l.name) == null) l,
      ],
      linetypes: [
        for (final t in [FlatPattern.dashed(per), DrawingView.dashes(per)])
          if (!d.linetypes.keys.any(
            (n) => n.toUpperCase() == t.name.toUpperCase(),
          ))
            t,
      ],
      dimStyles: [
        if (!d.dimStyles.containsKey(sheet.dimStyle.name)) sheet.dimStyle,
      ],
    ),
  );
}
