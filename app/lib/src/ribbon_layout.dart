import '../l10n/app_localizations.dart';

/// A button of the ribbon: the command of a tool in `tools.dart`.
class RibbonItem {
  const RibbonItem(this.command, {this.large = false, this.more = const []});
  const RibbonItem.large(String command, {List<String> more = const []})
    : this(command, large: true, more: more);

  final String command;

  /// Fills the height of the ribbon, with a large icon. The others stand in
  /// threes, one above the other.
  final bool large;

  /// Tools like this one, in a menu beside it.
  final List<String> more;

  RibbonItem copyWith({bool? large, List<String>? more}) =>
      RibbonItem(command, large: large ?? this.large, more: more ?? this.more);
}

/// Tools that belong together, over their name.
class RibbonGroup {
  const RibbonGroup(this.id, this.label, this.items, {this.name});

  /// Tells it from every other group, also once it is in another tab.
  final String id;

  /// Null for one the user made, which has a [name].
  final String Function(AppLocalizations l)? label;
  final List<RibbonItem> items;

  /// What the user called it.
  final String? name;

  String labelIn(AppLocalizations l) => name ?? label?.call(l) ?? '';

  RibbonGroup copyWith({List<RibbonItem>? items, String? name}) =>
      RibbonGroup(id, label, items ?? this.items, name: name ?? this.name);
}

/// When a tab shows.
enum RibbonContext { always, layout, block }

class RibbonTab {
  const RibbonTab(
    this.id,
    this.label,
    this.groups, {
    this.context = .always,
    this.name,
    this.hidden = false,
  });

  final String id;

  /// Null for one the user made, which has a [name].
  final String Function(AppLocalizations l)? label;
  final List<RibbonGroup> groups;
  final RibbonContext context;

  /// What the user called it.
  final String? name;
  final bool hidden;

  /// Whether the user made it.
  bool get custom => label == null;

  String labelIn(AppLocalizations l) => name ?? label?.call(l) ?? '';

  RibbonTab copyWith({List<RibbonGroup>? groups, String? name, bool? hidden}) =>
      RibbonTab(
        id,
        label,
        groups ?? this.groups,
        context: context,
        name: name ?? this.name,
        hidden: hidden ?? this.hidden,
      );
}

const _large = RibbonItem.large;

List<RibbonItem> _small(String commands) => [
  for (final c in commands.split(' ')) RibbonItem(c),
];

/// Where each tool is, until the user moves it. In a narrow window the last groups give up their
/// labels first, and then become a button each.
final List<RibbonTab> ribbonTabs = [
  RibbonTab('home', (l) => l.ribbonHome, [
    RibbonGroup('home.draw', (l) => l.paletteDraw, [
      _large('LINE', more: ['XLINE', 'RAY']),
      _large('PLINE'),
      _large('CIRCLE'),
      _large('ARC'),
      ..._small('RECTANG ELLIPSE POLYGON HATCH SPLINE REVCLOUD'),
      const RibbonItem('POINT', more: ['DIVIDE', 'MEASURE']),
      const RibbonItem('DONUT'),
    ]),
    RibbonGroup('home.modify', (l) => l.paletteModify, [
      ..._small('MOVE COPY ROTATE MIRROR SCALE STRETCH TRIM EXTEND OFFSET'),
      ..._small('FILLET CHAMFER'),
      const RibbonItem('ARRAY', more: ['ARRAYPOLAR']),
      ..._small('ERASE EXPLODE JOIN BREAK LENGTHEN ALIGN PEDIT MATCHPROP'),
      const RibbonItem('OVERKILL', more: ['PURGE']),
    ]),
    RibbonGroup('home.annotate', (l) => l.ribbonAnnotate, [
      _large('TEXT', more: ['MTEXT']),
      _large(
        'DIMLINEAR',
        more: [
          'DIMALIGNED',
          'DIMRADIUS',
          'DIMDIAMETER',
          'DIMANGULAR',
          'DIMORDINATE',
          'DIMCONTINUE',
          'DIMBASELINE',
        ],
      ),
      _large('LEADER'),
    ]),
    RibbonGroup('home.blocks', (l) => l.infoBlocks, [
      _large('INSERT'),
      ..._small('BLOCK BEDIT ATTDEF'),
    ]),
    RibbonGroup(
      'home.layers',
      (l) => l.layersTab,
      _small(
        'LAYMCUR LAYCUR LAYISO LAYUNISO LAYOFF LAYON '
        'LAYFRZ LAYTHW LAYLCK LAYULK',
      ),
    ),
    RibbonGroup(
      'home.selection',
      (l) => l.ribbonSelection,
      _small(
        '_select _selectAll SELECTSIMILAR '
        'ISOLATEOBJECTS HIDEOBJECTS UNISOLATEOBJECTS',
      ),
    ),
    RibbonGroup(
      'home.utilities',
      (l) => l.ribbonUtilities,
      _small('_measure AREA LIST ID CAL _find'),
    ),
    RibbonGroup('home.clipboard', (l) => l.ribbonClipboard, [
      _large('_paste'),
      ..._small('_cut _copy COPYBASE PASTEORIG'),
    ]),
  ]),
  RibbonTab('insert', (l) => l.ribbonInsert, [
    RibbonGroup('insert.blocks', (l) => l.infoBlocks, [
      _large('INSERT'),
      _large('BLOCK'),
      _large('BEDIT'),
      _large('BLOCKS'),
    ]),
    RibbonGroup('insert.links', (l) => l.linksTitle, [
      _large('XATTACH'),
      _large('XREF'),
    ]),
    RibbonGroup(
      'insert.attributes',
      (l) => l.sectionAttributes,
      _small('ATTDEF ATTEDIT ATTSYNC'),
    ),
    RibbonGroup('insert.import', (l) => l.importButton, [
      _large('PDFIMPORT'),
      _large('PHOTOTRACE'),
      _large('PAPERTRACE'),
      _large('STEPIMPORT'),
      _large('SCANATTACH'),
      _large('_fonts'),
    ]),
  ]),
  RibbonTab('annotate', (l) => l.ribbonAnnotate, [
    RibbonGroup('annotate.text', (l) => l.importPdfText, [
      _large('TEXT'),
      _large('MTEXT'),
      _large('STYLE'),
      _large('_find'),
    ]),
    RibbonGroup('annotate.dimensions', (l) => l.sketchDimensions, [
      _large('DIMLINEAR'),
      _large('DIMALIGNED'),
      ..._small('DIMRADIUS DIMDIAMETER DIMANGULAR'),
      ..._small('DIMORDINATE DIMCONTINUE DIMBASELINE'),
      _large('DIMSTYLE'),
    ]),
    RibbonGroup('annotate.markup', (l) => l.ribbonMarkup, [
      _large('LEADER'),
      _large('REVCLOUD'),
      _large('HATCH'),
    ]),
  ]),
  RibbonTab('3d', (l) => l.sheetView3d, [
    RibbonGroup('3d.solids', (l) => l.solids, [
      _large('SOLIDS'),
      _large('BOX'),
      _large('CYLINDER'),
      ..._small('WEDGE CONE SPHERE TORUS'),
    ]),
    RibbonGroup('3d.modify', (l) => l.ribbonModify3d, [
      _large('3DMOVE'),
      _large('3DROTATE'),
      ..._small('3DSCALE MIRROR3D 3DARRAY ROTATE3D ALIGN'),
    ]),
    RibbonGroup('3d.sketch', (l) => l.sketch, [
      _large('SKETCH'),
      _large('EXTRUDE'),
      _large('REVOLVE'),
      _large('SWEEP'),
      _large('LOFT'),
      _large('PRESSPULL'),
      ..._small('HELIX'),
    ]),
    RibbonGroup(
      '3d.combine',
      (l) => l.ribbonCombine,
      _small('UNION SUBTRACT INTERSECT'),
    ),
    RibbonGroup(
      '3d.edges',
      (l) => l.ribbonEdges,
      _small('FILLETEDGE CHAMFEREDGE THREAD SHELL'),
    ),
    RibbonGroup(
      '3d.assembly',
      (l) => l.assembly,
      _small('ASSEMBLY ASSEMBLYMOVE INTERFERE MATERIAL'),
    ),
    RibbonGroup('3d.views', (l) => l.ribbonViews2d, [
      _large('VIEWBASE'),
      ..._small(
        'VIEWPROJ VIEWSECTION VIEWDETAIL VIEWBREAK VIEWEDIT VIEWUPDATE FLATSHOT',
      ),
    ]),
    RibbonGroup('3d.scan', (l) => l.ribbonScans, [
      _large('SCANATTACH'),
      _large('SCANALIGN'),
      _large('SCANSLICE'),
      _large('SCANFIT'),
      _large('SCANCOMPARE'),
    ]),
    RibbonGroup('3d.navigate', (l) => l.ribbonNavigate, [
      _large('3DORBIT'),
      _large('PLAN'),
      _large('3DHISTORY'),
    ]),
  ]),
  RibbonTab('sheet', (l) => l.sheetMetal, [
    RibbonGroup('sheet.part', (l) => l.sheetPart, [
      _large('SHEETMETAL'),
      _large('SMRULED'),
      ..._small('SMNEW SKETCH SMSKETCH'),
    ]),
    RibbonGroup('sheet.bends', (l) => l.ribbonBends, [
      _large('SMFLANGE'),
      _large('SMHEM'),
      _large('SMJOG'),
      _large('SMBEND'),
      _large('SMSTIFFENER'),
      ..._small('SMADDEDGE SMCORNERS'),
    ]),
    RibbonGroup('sheet.cutouts', (l) => l.ribbonCutouts, [
      _large('SMHOLE'),
      _large('SMCUTOUT'),
      ..._small('SMSTAMP SMSTAMPRECT SMLOUVRE SMBEAD'),
    ]),
    RibbonGroup('sheet.output', (l) => l.ribbonOutput, [
      _large('SMFLAT'),
      _large('SMDRAWING'),
      _large('LASERCUT'),
      _large('SMEXPORT'),
      ..._small('3DHISTORY'),
    ]),
  ]),
  RibbonTab('view', (l) => l.ribbonView, [
    RibbonGroup('view.navigate', (l) => l.ribbonNavigate, [
      _large('_zoomExtents'),
      ..._small(
        '_zoomWindow _zoomSelection _zoomIn _zoomOut _select _pan _measure',
      ),
      _large('3DORBIT'),
      _large('PLAN'),
    ]),
    RibbonGroup(
      'view.from',
      (l) => l.viewFrom,
      _small(
        'TOP BOTTOM FRONT BACK LEFT RIGHT '
        'SWISO SEISO NEISO NWISO PERSPECTIVE',
      ),
    ),
    RibbonGroup('view.style', (l) => l.visualStyle, [
      _large('VSWIREFRAME'),
      _large('VSHIDDEN'),
      _large('VSSHADED'),
      _large('VSSHADEDEDGES'),
      _large('3DCLIP'),
      _large('LIGHT'),
      ..._small('VSREALISTIC VSCONCEPTUAL VSGRAY VSXRAY VSSKETCHY'),
    ]),
    RibbonGroup('view.display', (l) => l.displayMenu, [
      ..._small('_lineweights _dark BACKGROUND NEWVIEW'),
      const RibbonItem(
        '_panel',
        more: [
          '_properties',
          '_layers',
          '3DHISTORY',
          'VIEWPORTS',
          'BLOCKS',
          'XREF',
          '_commandLine',
          'DEVTOOLS',
          '_resetPanels',
        ],
      ),
    ]),
  ]),
  RibbonTab('output', (l) => l.ribbonOutput, [
    RibbonGroup('output.print', (l) => l.printTitle, [
      _large('PLOT'),
      _large('EXPORTPDF'),
    ]),
    RibbonGroup('output.files', (l) => l.fileMenu, [
      _large('_save'),
      ..._small('_saveDxf _new _open _sample'),
    ]),
    RibbonGroup('output.info', (l) => l.info, [_large('_info')]),
    RibbonGroup('output.layouts', (l) => l.infoLayouts, [_large('_newLayout')]),
  ]),
  RibbonTab('layout', (l) => l.ribbonLayout, context: .layout, [
    RibbonGroup('layout.layouts', (l) => l.infoLayouts, [_large('_newLayout')]),
    RibbonGroup('layout.viewports', (l) => l.ribbonViewports, [
      _large('MVIEW'),
      _large('VPORTS'),
      _large('VIEWPORTS'),
      ..._small('VPSET VPLAYER VPALIGN VPCLIP MSPACE PSPACE'),
    ]),
    RibbonGroup('layout.views', (l) => l.ribbonViews2d, [
      _large('VIEWBASE'),
      _large('VIEWPROJ'),
      _large('VIEWSECTION'),
      _large('VIEWDETAIL'),
      _large('VIEWBREAK'),
      _large('VIEWEDIT'),
      _large('VIEWUPDATE'),
    ]),
    RibbonGroup('layout.print', (l) => l.printTitle, [
      _large('PLOT'),
      _large('EXPORTPDF'),
    ]),
  ]),
  RibbonTab('block', (l) => l.ribbonBlock, context: .block, [
    RibbonGroup('block.attributes', (l) => l.sectionAttributes, [
      _large('ATTDEF'),
      _large('ATTSYNC'),
    ]),
    RibbonGroup('block.close', (l) => l.close, [_large('BCLOSE')]),
  ]),
];
