import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'hatch_link.dart';
import 'viewport.dart';

/// [l] with some fields replaced.
CadLayout copyLayout(
  CadLayout l, {
  String? name,
  String? block,
  int? tabOrder,
  double? unitsPerMm,
  CadPageSetup? page,
}) => CadLayout(
  name ?? l.name,
  block: block ?? l.block,
  tabOrder: tabOrder ?? l.tabOrder,
  unitsPerMm: unitsPerMm ?? l.unitsPerMm,
  page: page ?? l.page,
);

/// Why a layout can't have a name.
enum CadLayoutNameProblem { empty, taken, invalid }

/// What is wrong with [name] for [layout] (a new one when null), or null.
/// Case doesn't tell names apart, and `Model` is model space's.
CadLayoutNameProblem? layoutNameProblem(
  CadDrawing d,
  String name, [
  CadLayout? layout,
]) {
  final n = name.trim();
  if (n.isEmpty) return CadLayoutNameProblem.empty;
  if (n.length > 255 || n.contains(RegExp(r'[<>/\\":;?*|,=`\x00-\x1f]'))) {
    return CadLayoutNameProblem.invalid;
  }
  final key = n.toUpperCase();
  return key == 'MODEL' ||
          d.layouts.any(
            (l) => !identical(l, layout) && l.name.toUpperCase() == key,
          )
      ? CadLayoutNameProblem.taken
      : null;
}

/// The first of `Layout1`, `Layout2`... that no layout has.
String newLayoutName(CadDrawing d) => _free(d, (i) => 'Layout${i + 1}');

String _free(CadDrawing d, String Function(int) name) {
  for (var i = 0; ; i++) {
    if (layoutNameProblem(d, name(i)) != CadLayoutNameProblem.taken) {
      return name(i);
    }
  }
}

String _freeBlock(CadDrawing d) {
  if (d.block('*Paper_Space') == null) return '*Paper_Space';
  var i = 0;
  while (d.block('*Paper_Space$i') != null) {
    i++;
  }
  return '*Paper_Space$i';
}

int _nextTab(CadDrawing d) =>
    1 + d.layouts.fold(0, (m, l) => l.tabOrder > m ? l.tabOrder : m);

/// Whether sheets of [d] are measured in inches when they don't say.
bool _isImperial(CadDrawing d) => switch (d.units) {
  CadUnits.inches || CadUnits.feet || CadUnits.miles => true,
  _ => false,
};

/// Drawing units per millimetre for a sheet that doesn't say: sheets are in
/// millimetres, or in inches when the drawing is imperial.
double sheetUnitsPerMm(CadDrawing d) => _isImperial(d) ? 1 / 25.4 : 1;

/// A new layout and its block, to add with `CadEditSession.changeLayouts`:
/// paper like the last layout's (else A3, or tabloid in imperial drawings)
/// with one viewport that shows [model], the extents of model space.
(CadLayout, CadBlock) makeLayout(
  CadDrawing d,
  CadBounds model, {
  String? name,
  CadEntityProps props = const CadEntityProps(),
}) {
  final like = d.layouts
      .where((l) => l.page != null && (l.unitsPerMm ?? 0) > 0)
      .lastOrNull;
  final page = pageWithPaper(
    like?.page,
    like?.page?.width ?? (_isImperial(d) ? 431.8 : 420),
    like?.page?.height ?? (_isImperial(d) ? 279.4 : 297),
  );
  final layout = CadLayout(
    name ?? newLayoutName(d),
    block: _freeBlock(d),
    tabOrder: _nextTab(d),
    unitsPerMm: like?.unitsPerMm ?? sheetUnitsPerMm(d),
    page: page,
  );
  final per = layout.unitsPerMm!;
  final room = CadBounds()
    ..add(0, 0)
    ..add(
      (page.width - page.left - page.right) * per,
      (page.height - page.bottom - page.top) * per,
    );
  return (
    layout,
    CadBlock(
      layout.block,
      entities: [
        sheetViewport(room),
        viewportShowing(props, room, model, fullSize: fullSizeScale(d, layout)),
      ],
    ),
  );
}

/// A copy of [layout] with everything on it, and its block, to add with
/// `CadEditSession.changeLayouts`. It is named after it: `Plan (2)`.
(CadLayout, CadBlock) duplicateLayout(CadDrawing d, CadLayout layout) {
  final base = layout.name.replaceFirst(RegExp(r' \(\d+\)$'), '');
  final copy = copyLayout(
    layout,
    name: _free(d, (i) => '$base (${i + 2})'),
    block: _freeBlock(d),
    tabOrder: _nextTab(d),
  );
  return (
    copy,
    CadBlock(
      copy.block,
      entities: transformEntities(
        d.block(layout.block)?.entities ?? const [],
        CadMatrix.identity,
      ),
    ),
  );
}

/// [page] on paper of [width] by [height] millimetres. A layout is plotted
/// from the corner of what the plotter can print, with margins as they were
/// (10 mm when there is no page yet).
CadPageSetup pageWithPaper(CadPageSetup? page, double width, double height) {
  const margin = 10.0;
  final p =
      page ??
      CadPageSetup(
        width: width,
        height: height,
        left: margin,
        bottom: margin,
        right: margin,
        top: margin,
      );
  // Margins that leave nothing to print on belong to other paper.
  final fits = p.left + p.right < width && p.bottom + p.top < height;
  return CadPageSetup(
    width: width,
    height: height,
    left: fits ? p.left : 0,
    bottom: fits ? p.bottom : 0,
    right: fits ? p.right : 0,
    top: fits ? p.top : 0,
    offsetX: p.offsetX,
    offsetY: p.offsetY,
    centered: p.centered,
    scaleToFit: p.scaleToFit,
    area: p.area,
    window: p.window,
  );
}
