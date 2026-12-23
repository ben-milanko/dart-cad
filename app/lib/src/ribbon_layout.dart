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
}

/// Tools that belong together, over their name.
class RibbonGroup {
  const RibbonGroup(this.label, this.items);

  final String Function(AppLocalizations l) label;
  final List<RibbonItem> items;
}

/// When a tab shows.
enum RibbonContext { always, layout, block }

class RibbonTab {
  const RibbonTab(this.label, this.groups, {this.context = .always});

  final String Function(AppLocalizations l) label;
  final List<RibbonGroup> groups;
  final RibbonContext context;
}

const _large = RibbonItem.large;

List<RibbonItem> _small(String commands) => [
  for (final c in commands.split(' ')) RibbonItem(c),
];

/// Where each tool is. In a narrow window the last groups give up their
/// labels first, and then become a button each.
final List<RibbonTab> ribbonTabs = [
  RibbonTab((l) => l.ribbonHome, [
    RibbonGroup((l) => l.paletteDraw, [
      _large('LINE', more: ['XLINE', 'RAY']),
      _large('PLINE'),
      _large('CIRCLE'),
      _large('ARC'),
      ..._small('RECTANG ELLIPSE POLYGON HATCH SPLINE REVCLOUD'),
      const RibbonItem('POINT', more: ['DIVIDE', 'MEASURE']),
      const RibbonItem('DONUT'),
    ]),
    RibbonGroup((l) => l.paletteModify, [
      ..._small('MOVE COPY ROTATE MIRROR SCALE STRETCH TRIM EXTEND OFFSET'),
      ..._small('FILLET CHAMFER'),
      const RibbonItem('ARRAY', more: ['ARRAYPOLAR']),
      ..._small('ERASE EXPLODE JOIN BREAK LENGTHEN ALIGN PEDIT MATCHPROP'),
      const RibbonItem('OVERKILL', more: ['PURGE']),
    ]),
    RibbonGroup((l) => l.ribbonAnnotate, [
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
    RibbonGroup((l) => l.infoBlocks, [
      _large('INSERT'),
      ..._small('BLOCK BEDIT ATTDEF'),
    ]),
    RibbonGroup((l) => l.layersTab, _small('LAYISO LAYUNISO LAYOFF')),
    RibbonGroup(
      (l) => l.ribbonSelection,
      _small(
        '_select _selectAll SELECTSIMILAR '
        'ISOLATEOBJECTS HIDEOBJECTS UNISOLATEOBJECTS',
      ),
    ),
    RibbonGroup(
      (l) => l.ribbonUtilities,
      _small('_measure AREA LIST ID _find'),
    ),
    RibbonGroup((l) => l.ribbonClipboard, [
      _large('_paste'),
      ..._small('_cut _copy'),
    ]),
  ]),
  RibbonTab((l) => l.ribbonInsert, [
    RibbonGroup((l) => l.infoBlocks, [
      _large('INSERT'),
      _large('BLOCK'),
      _large('BEDIT'),
    ]),
    RibbonGroup((l) => l.sectionAttributes, _small('ATTDEF ATTEDIT ATTSYNC')),
    RibbonGroup((l) => l.importButton, [_large('PDFIMPORT'), _large('_fonts')]),
  ]),
  RibbonTab((l) => l.ribbonAnnotate, [
    RibbonGroup((l) => l.importPdfText, [
      _large('TEXT'),
      _large('MTEXT'),
      _large('_find'),
    ]),
    RibbonGroup((l) => l.sketchDimensions, [
      _large('DIMLINEAR'),
      _large('DIMALIGNED'),
      ..._small('DIMRADIUS DIMDIAMETER DIMANGULAR'),
      ..._small('DIMORDINATE DIMCONTINUE DIMBASELINE'),
      _large('DIMSTYLE'),
    ]),
    RibbonGroup((l) => l.ribbonMarkup, [
      _large('LEADER'),
      _large('REVCLOUD'),
      _large('HATCH'),
    ]),
  ]),
  RibbonTab((l) => l.sheetView3d, [
    RibbonGroup((l) => l.solids, [
      _large('SOLIDS'),
      _large('BOX'),
      _large('CYLINDER'),
      ..._small('WEDGE CONE SPHERE TORUS'),
    ]),
    RibbonGroup((l) => l.sketch, [
      _large('SKETCH'),
      _large('EXTRUDE'),
      _large('REVOLVE'),
      _large('SWEEP'),
      _large('LOFT'),
    ]),
    RibbonGroup((l) => l.ribbonCombine, _small('UNION SUBTRACT INTERSECT')),
    RibbonGroup((l) => l.ribbonEdges, _small('FILLETEDGE CHAMFEREDGE')),
    RibbonGroup((l) => l.assembly, _small('ASSEMBLY 3DMOVE INTERFERE')),
    RibbonGroup((l) => l.ribbonNavigate, [_large('3DORBIT'), _large('PLAN')]),
  ]),
  RibbonTab((l) => l.sheetMetal, [
    RibbonGroup((l) => l.sheetPart, [
      _large('SHEETMETAL'),
      ..._small('SMNEW SKETCH SMSKETCH'),
    ]),
    RibbonGroup((l) => l.ribbonBends, [
      _large('SMFLANGE'),
      _large('SMHEM'),
      _large('SMJOG'),
      _large('SMCORNERS'),
    ]),
    RibbonGroup((l) => l.ribbonCutouts, [
      _large('SMHOLE'),
      _large('SMCUTOUT'),
      ..._small('SMSTAMP SMSTAMPRECT SMLOUVRE'),
    ]),
    RibbonGroup((l) => l.ribbonOutput, [
      _large('SMFLAT'),
      _large('SMDRAWING'),
      _large('LASERCUT'),
      _large('SMEXPORT'),
    ]),
  ]),
  RibbonTab((l) => l.ribbonView, [
    RibbonGroup((l) => l.ribbonNavigate, [
      _large('_zoomExtents'),
      ..._small('_zoomWindow _zoomIn _zoomOut _select _pan _measure'),
      _large('3DORBIT'),
      _large('PLAN'),
    ]),
    RibbonGroup(
      (l) => l.viewFrom,
      _small(
        'TOP BOTTOM FRONT BACK LEFT RIGHT '
        'SWISO SEISO NEISO NWISO PERSPECTIVE',
      ),
    ),
    RibbonGroup((l) => l.visualStyle, [
      _large('VSWIREFRAME'),
      _large('VSHIDDEN'),
      _large('VSSHADED'),
      _large('VSSHADEDEDGES'),
      ..._small('VSREALISTIC VSCONCEPTUAL VSGRAY VSXRAY VSSKETCHY'),
    ]),
    RibbonGroup((l) => l.displayMenu, _small('_lineweights _dark _panel')),
  ]),
  RibbonTab((l) => l.ribbonOutput, [
    RibbonGroup((l) => l.printTitle, [_large('PLOT'), _large('EXPORTPDF')]),
    RibbonGroup((l) => l.fileMenu, [
      _large('_save'),
      ..._small('_saveDxf _new _open'),
    ]),
    RibbonGroup((l) => l.info, [_large('_info')]),
    RibbonGroup((l) => l.infoLayouts, [_large('_newLayout')]),
  ]),
  RibbonTab((l) => l.ribbonLayout, context: .layout, [
    RibbonGroup((l) => l.infoLayouts, [_large('_newLayout')]),
    RibbonGroup((l) => l.ribbonViewports, [
      _large('MVIEW'),
      _large('VPCLIP'),
      ..._small('MSPACE PSPACE'),
    ]),
    RibbonGroup((l) => l.printTitle, [_large('PLOT'), _large('EXPORTPDF')]),
  ]),
  RibbonTab((l) => l.ribbonBlock, context: .block, [
    RibbonGroup((l) => l.sectionAttributes, [
      _large('ATTDEF'),
      _large('ATTSYNC'),
    ]),
    RibbonGroup((l) => l.close, [_large('BCLOSE')]),
  ]),
];
