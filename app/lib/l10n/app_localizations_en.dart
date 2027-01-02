// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'View and edit DWG, DXF and DGN drawings';

  @override
  String get openDrawing => 'Open drawing';

  @override
  String get newDrawing => 'New drawing';

  @override
  String get sampleModel => 'Sample model';

  @override
  String dropHint(String shortcut) {
    return 'or drop a file here · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 and V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recent';

  @override
  String get clearRecent => 'Clear';

  @override
  String get removeFromList => 'Remove from list';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Close';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String discardBody(String name) {
    return '$name has changes that haven\'t been saved.';
  }

  @override
  String get discard => 'Discard';

  @override
  String overwriteTitle(String name) {
    return 'Overwrite $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Will be removed from the file: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Will be saved in a simpler form: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Parts of this file could not be read and will be lost.';

  @override
  String dgnUnsaved(String items) {
    return 'Changes that can\'t be saved as DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Saving as DGN is new. Check the saved file in MicroStation before you rely on it.';

  @override
  String get saveCopy => 'Save a copy…';

  @override
  String get overwrite => 'Overwrite';

  @override
  String get untitled => 'Untitled';

  @override
  String get drawing => 'Drawing';

  @override
  String get dxfFileType => 'DXF drawing';

  @override
  String get dgnFileType => 'DGN drawing';

  @override
  String get drawingsFileType => 'Drawings';

  @override
  String couldNotSave(String name, String error) {
    return 'Could not save $name: $error';
  }

  @override
  String saved(String name) {
    return 'Saved $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Could not open the file picker: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Could not read $name. It may have been moved or deleted.';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parts of this drawing could not be read ($countString errors). See drawing info.',
      one: 'Parts of this drawing could not be read (1 error). See drawing info.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'Not a DWG, DXF, DGN, STEP, IGES, SAT or PDF file';

  @override
  String couldNotRead(String name, String error) {
    return 'Could not read $name: $error';
  }

  @override
  String opening(String name) {
    return 'Opening $name…';
  }

  @override
  String get dropToOpen =>
      'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Dismiss';

  @override
  String repeatCommand(String command) {
    return 'Repeat $command';
  }

  @override
  String get undo => 'Undo';

  @override
  String undoNamed(String label) {
    return 'Undo $label';
  }

  @override
  String get redo => 'Redo';

  @override
  String redoNamed(String label) {
    return 'Redo $label';
  }

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get selectAll => 'Select all';

  @override
  String get undoPaste => 'Paste';

  @override
  String get propertiesTab => 'Properties';

  @override
  String get layersTab => 'Layers';

  @override
  String get zoomOut => 'Zoom out (−)';

  @override
  String get zoomIn => 'Zoom in (+)';

  @override
  String get zoomExtentsHome => 'Zoom extents (Home)';

  @override
  String get zoomExtents => 'Zoom extents';

  @override
  String get zoomSelection => 'Zoom to selection';

  @override
  String get propertiesAndLayers => 'Properties and layers';

  @override
  String get fileMenu => 'File';

  @override
  String get openFile => 'Open…';

  @override
  String get save => 'Save';

  @override
  String get saveAsDxf => 'Save as DXF…';

  @override
  String get saveAsDgn => 'Save as DGN…';

  @override
  String get addShxFonts => 'Add fonts…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fonts added',
      one: '1 font added',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'None of those files is a font';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get toolSelect => 'Select';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom to box (Z)';

  @override
  String get toolMeasure => 'Measure (DI)';

  @override
  String get showLineweights => 'Show lineweights';

  @override
  String get darkBackground => 'Dark background';

  @override
  String get backgroundColors => 'Background colors';

  @override
  String get colorTypedHint =>
      'Pick a color, or type one such as #F5F0E1 or 245,240,225. Drawings and prints don\'t change.';

  @override
  String get colorBlack => 'Black';

  @override
  String get colorCream => 'Cream';

  @override
  String get displayMenu => 'Display';

  @override
  String get drawingInfo => 'Drawing info';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drawing info ($countString reader messages)',
      one: 'Drawing info (1 reader message)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Draw and modify';

  @override
  String get paletteDraw => 'Draw';

  @override
  String get paletteModify => 'Modify';

  @override
  String get hintDragZoomBox => 'Drag a box to zoom to it';

  @override
  String get hintMeasureFirstClick =>
      'Click the first point · snaps to vertices';

  @override
  String get hintMeasureFirstTap => 'Tap the first point · snaps to vertices';

  @override
  String get hintMeasureSecondClick => 'Click the second point';

  @override
  String get hintMeasureSecondTap => 'Tap the second point';

  @override
  String get doneEsc => 'Done (Esc)';

  @override
  String statusLayers(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$visibleString/$totalString layers',
      one: '$visibleString/1 layer',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selected';
  }

  @override
  String get statusGrid => 'GRID';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Grid display (F7)';

  @override
  String get statusSnapTooltip => 'Snap to grid (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Polar tracking, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Object snap (F3)';

  @override
  String get statusOrthoTooltip => 'Ortho mode (F8)';

  @override
  String get typeACommand => 'Type a command';

  @override
  String get typeAValue => 'Type a value';

  @override
  String get valueHint => 'Value, x,y or @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Version';

  @override
  String get infoUnits => 'Units';

  @override
  String get infoModelEntities => 'Model entities';

  @override
  String get infoLayers => 'Layers';

  @override
  String get infoBlocks => 'Blocks';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'None';

  @override
  String get unitsNotSet => 'Not set';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inches',
      'feet': 'Feet',
      'miles': 'Miles',
      'millimeters': 'Millimeters',
      'centimeters': 'Centimeters',
      'meters': 'Meters',
      'kilometers': 'Kilometers',
      'other': 'Unitless',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Read without problems.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Reader messages ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…and $countString more';
  }

  @override
  String get noSelection => 'No selection';

  @override
  String get currentLayer => 'Current layer';

  @override
  String get selectionHelp =>
      'Select objects to see and change their properties. Click to pick, drag left-to-right for a window or right-to-left for a crossing selection.';

  @override
  String selectionOfType(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type ($countString)';
  }

  @override
  String selectionAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'General';

  @override
  String get sectionGeometry => 'Geometry';

  @override
  String get sectionAttributes => 'Attributes';

  @override
  String get propLayer => 'Layer';

  @override
  String get propColor => 'Color';

  @override
  String get propLinetype => 'Linetype';

  @override
  String get propLineweight => 'Lineweight';

  @override
  String get varies => '*VARIES*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Start X';

  @override
  String get propStartY => 'Start Y';

  @override
  String get propEndX => 'End X';

  @override
  String get propEndY => 'End Y';

  @override
  String get propLength => 'Length';

  @override
  String get propAngle => 'Angle';

  @override
  String get propCenterX => 'Center X';

  @override
  String get propCenterY => 'Center Y';

  @override
  String get propRadius => 'Radius';

  @override
  String get propDiameter => 'Diameter';

  @override
  String get propCircumference => 'Circumference';

  @override
  String get propArea => 'Area';

  @override
  String get propStartAngle => 'Start angle';

  @override
  String get propEndAngle => 'End angle';

  @override
  String get propArcLength => 'Arc length';

  @override
  String get propVertices => 'Vertices';

  @override
  String get propClosed => 'Closed';

  @override
  String get propGlobalWidth => 'Global width';

  @override
  String get propContents => 'Contents';

  @override
  String get propHeight => 'Height';

  @override
  String get propRotation => 'Rotation';

  @override
  String get propPosition => 'Position';

  @override
  String get propName => 'Name';

  @override
  String get propScale => 'Scale';

  @override
  String get propScaleX => 'Scale X';

  @override
  String get propScaleY => 'Scale Y';

  @override
  String get propAttribute => 'Attribute';

  @override
  String get propTag => 'Tag';

  @override
  String get propPrompt => 'Prompt';

  @override
  String get propDefault => 'Default';

  @override
  String get propInvisible => 'Invisible';

  @override
  String get propConstant => 'Constant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Extents min';

  @override
  String get propExtentsMax => 'Extents max';

  @override
  String get editText => 'Edit text';

  @override
  String get editAttributes => 'Edit attributes';

  @override
  String get editDefinition => 'Edit attribute definition';

  @override
  String hintEditingBlock(String name) {
    return 'Editing block $name. Changes show everywhere it is placed.';
  }

  @override
  String get closeBlock => 'Close block';

  @override
  String get attributesNeedBlock => 'Select a block that has attributes first.';

  @override
  String get editNeedsText => 'Select a text first.';

  @override
  String get cut => 'Cut';

  @override
  String get sheetMetal => 'Sheet metal';

  @override
  String get sheetNeedsOutline =>
      'Select a closed outline first. Closed shapes inside it become holes.';

  @override
  String get sheetPart => 'Part';

  @override
  String get sheetThickness => 'Thickness';

  @override
  String get sheetBendRadius => 'Bend radius';

  @override
  String get sheetKFactor => 'K-factor';

  @override
  String get sheetAddFlange => 'Add flange';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flange $numberString';
  }

  @override
  String get sheetDirection => 'Direction';

  @override
  String get sheetUp => 'Up';

  @override
  String get sheetDown => 'Down';

  @override
  String get sheetBendOutside => 'Bend outside';

  @override
  String get sheetMaterialOutside => 'Material outside';

  @override
  String get sheetMaterialInside => 'Material inside';

  @override
  String get sheetStartInset => 'Start inset';

  @override
  String get sheetEndInset => 'End inset';

  @override
  String get sheetRelief => 'Bend relief';

  @override
  String get sheetReliefNone => 'None';

  @override
  String get sheetReliefRectangular => 'Rectangular';

  @override
  String get sheetReliefRound => 'Rounded';

  @override
  String get sheetUnbend => 'Unbend';

  @override
  String get sheetFlat => 'Flat';

  @override
  String get sheetFolded => 'Folded';

  @override
  String get sheetFlatPattern => 'Flat pattern';

  @override
  String get sheetFlatSize => 'Size';

  @override
  String get sheetBendTable => 'Bend table';

  @override
  String get sheetAllowance => 'Allowance';

  @override
  String get sheetDeduction => 'Deduction';

  @override
  String get sheetProblemOverlap => 'Flanges overlap in the flat pattern.';

  @override
  String get sheetProblemHoleOutside => 'A hole reaches past the edge.';

  @override
  String get sheetProblemHoleNearBend =>
      'A hole is close enough to a bend to distort.';

  @override
  String get sheetSquared =>
      'The walls of this part meet at a slant through the sheet. Here they are cut square, as wide as their inner side.';

  @override
  String sheetCantMake(String reason) {
    return 'That can\'t be made: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Top';

  @override
  String get sheetViewFront => 'Front';

  @override
  String get sheetViewRight => 'Right';

  @override
  String get sheetOpenPart => 'Open part…';

  @override
  String get sheetPlaceFlat => 'Place flat pattern in drawing';

  @override
  String get sheetExportStl => 'Export folded part (STL)…';

  @override
  String get sheetPartFileType => 'Sheet metal parts';

  @override
  String get exportPdf => 'Export as PDF…';

  @override
  String get print => 'Print…';

  @override
  String get exportPdfTitle => 'Export as PDF';

  @override
  String get printTitle => 'Print';

  @override
  String get exportButton => 'Export';

  @override
  String get printPreview => 'Preview';

  @override
  String get pdfSheets => 'Sheets';

  @override
  String get pdfPaper => 'Paper size';

  @override
  String get pdfPaperFromDrawing => 'From the drawing';

  @override
  String get pdfPaperFit => 'The drawing is scaled to fit the paper.';

  @override
  String get pdfColors => 'Colors';

  @override
  String get pdfColorsDrawn => 'As drawn';

  @override
  String get pdfColorsGray => 'Grayscale';

  @override
  String get pdfColorsBlack => 'All black';

  @override
  String get pdfFileType => 'PDF document';

  @override
  String get preparingPdf => 'Preparing the PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'These characters could not be included and show as ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Images left out: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Could not print: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Add hem';

  @override
  String get sheetStartMiter => 'Start miter';

  @override
  String get sheetEndMiter => 'End miter';

  @override
  String get sheetReliefWidth => 'Relief width';

  @override
  String get sheetReliefDepth => 'Relief depth';

  @override
  String get sheetMeasure => 'Length from';

  @override
  String get sheetMeasureOutside => 'Outside faces';

  @override
  String get sheetMeasureTangent => 'End of bend';

  @override
  String get sheetMeasureInside => 'Inside faces';

  @override
  String get sheetBendOffset => 'Offset';

  @override
  String get sheetEdgeOptions => 'Edge options';

  @override
  String get sheetRadiusType => 'Radius type';

  @override
  String get sheetRadiusInside => 'Inside';

  @override
  String get sheetRadiusOutside => 'Outside';

  @override
  String get sheetAngleType => 'Angle type';

  @override
  String get sheetAngleBend => 'Bend';

  @override
  String get sheetAngleIncluded => 'Included';

  @override
  String get sheetBendTangent => 'Tangent';

  @override
  String get sheetStartExtension => 'Start extension';

  @override
  String get sheetEndExtension => 'End extension';

  @override
  String get sheetAsPart => 'As the part';

  @override
  String get sheetAddEdge => 'Bend another edge';

  @override
  String sheetHole(int number) {
    return 'Hole $number';
  }

  @override
  String get sheetRoundHole => 'Round hole';

  @override
  String get sheetRectangularHole => 'Rectangular hole';

  @override
  String get sheetWidth => 'Width';

  @override
  String get sheetStartCorner => 'Start corner';

  @override
  String get sheetEndCorner => 'End corner';

  @override
  String get sheetCornerOpen => 'Open';

  @override
  String get sheetCornerMeet => 'Edges meet';

  @override
  String get sheetCornerCovers => 'Covers the other';

  @override
  String get sheetCornerCovered => 'Covered by the other';

  @override
  String get sheetGap => 'Gap';

  @override
  String get sheetCloseCorners => 'Close corners';

  @override
  String get propWidth => 'Width';

  @override
  String get propViewLocked => 'View locked';

  @override
  String get propViewOn => 'On';

  @override
  String get propFrozenLayers => 'Frozen layers';

  @override
  String statusHidden(int count) {
    return '$count hidden';
  }

  @override
  String get solids => 'Solids';

  @override
  String get solidAdd => 'Add';

  @override
  String get solidBox => 'Box';

  @override
  String get solidWedge => 'Wedge';

  @override
  String get solidCylinder => 'Cylinder';

  @override
  String get solidCone => 'Cone';

  @override
  String get solidSphere => 'Sphere';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Extrusion';

  @override
  String get solidRevolution => 'Revolution';

  @override
  String get solidExtrude => 'Extrude outline';

  @override
  String get solidRevolve => 'Revolve outline';

  @override
  String get solidOutlineHint =>
      'To extrude or revolve, select closed outlines in the drawing first. A single line selected with them is the axis to revolve about.';

  @override
  String get solidTopRadius => 'Top radius';

  @override
  String get solidTubeRadius => 'Tube radius';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Delete solid';

  @override
  String get solidOpen => 'Open solids…';

  @override
  String get solidExportStep => 'Export STEP…';

  @override
  String get solidExportStl => 'Export STL…';

  @override
  String get solidNeedsOutline => 'Select a closed outline first.';

  @override
  String get statusTrack => 'TRACK';

  @override
  String get statusTrackTooltip => 'Object snap tracking (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Right-click for settings';
  }

  @override
  String get viewportLeave => 'Back to the sheet';

  @override
  String get textStyles => 'Text styles';

  @override
  String get textStyle => 'Text style';

  @override
  String get textStyleEdit => 'Edit text styles';

  @override
  String get propFont => 'Font';

  @override
  String get fontDefault => 'Default font';

  @override
  String get fontsOfComputer => 'Use this computer’s fonts…';

  @override
  String get fontBold => 'Bold';

  @override
  String get fontItalic => 'Italic';

  @override
  String get textFixedHeight => 'Fixed height (0: ask)';

  @override
  String get textWidthFactor => 'Width factor';

  @override
  String get textSlant => 'Slant (°)';

  @override
  String get dimStyles => 'Dimension styles';

  @override
  String get dimStyle => 'Dimension style';

  @override
  String get dimStyleAuto => 'Automatic';

  @override
  String get dimStyleNew => 'New style';

  @override
  String get dimStyleTaken => 'There is already a style with that name.';

  @override
  String get dimStyleEdit => 'Edit dimension styles';

  @override
  String get dimTextHeight => 'Text height';

  @override
  String get dimArrowSize => 'Arrow size';

  @override
  String get dimDecimals => 'Decimals';

  @override
  String get dimTrailingZeros => 'Show trailing zeros';

  @override
  String get dimScale => 'Overall scale';

  @override
  String get dimFactor => 'Measurement factor';

  @override
  String get dimPrefix => 'Prefix';

  @override
  String get dimSuffix => 'Suffix';

  @override
  String get dimArrowheads => 'Arrowheads';

  @override
  String get dimArrow => 'Arrow';

  @override
  String get dimTick => 'Tick';

  @override
  String get dimTextPlace => 'Text position';

  @override
  String get dimTextAbove => 'Above the line';

  @override
  String get dimTextInLine => 'In the line';

  @override
  String get dimTextBelow => 'Below the line';

  @override
  String get dimTextTurn => 'Text direction';

  @override
  String get dimTextAlong => 'Along the line';

  @override
  String get dimTextLevel => 'Level';

  @override
  String get dimLineGap => 'Gap from object';

  @override
  String get dimLinePast => 'Extension past line';

  @override
  String get sheetAddJog => 'Add jog';

  @override
  String sheetJog(int number) {
    return 'Jog $number';
  }

  @override
  String get sheetJogKeeps => 'Keeps size';

  @override
  String get sheetJogAdds => 'Adds size';

  @override
  String get sheetRoundStamp => 'Round stamp';

  @override
  String get sheetRectangularStamp => 'Rectangular stamp';

  @override
  String get sheetAddLouvre => 'Louvre';

  @override
  String sheetStamp(int number) {
    return 'Stamp $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Louvre $number';
  }

  @override
  String get sheetDepth => 'Depth';

  @override
  String get sheetCornerRadius => 'Corner radius';

  @override
  String get sheetOpenBottom => 'Open bottom';

  @override
  String get sheetMakeStamp => 'Make it a stamp';

  @override
  String get sheetDeleteForm => 'Delete';

  @override
  String get sheetProblemFormNoRoom =>
      'A stamp, louvre or bead is too close to an edge, a bend, a hole or another one.';

  @override
  String get paperPortrait => 'Portrait';

  @override
  String get paperLandscape => 'Landscape';

  @override
  String get solidUnion => 'Union';

  @override
  String get solidSubtraction => 'Subtraction';

  @override
  String get solidIntersection => 'Intersection';

  @override
  String get solidPickOther => 'Click the solid to combine it with.';

  @override
  String get solidPickTool => 'Click the solid to cut away.';

  @override
  String get solidSeparate => 'Separate';

  @override
  String get solidPickEdges => 'Click edges in the view first.';

  @override
  String get solidRestoreEdges => 'Restore edges';

  @override
  String get view3d => '3D view';

  @override
  String get backToPlan => 'Back to plan';

  @override
  String get viewFrom => 'View from';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get styleWireframe => 'Wireframe';

  @override
  String get styleHidden => 'Hidden';

  @override
  String get styleShaded => 'Shaded';

  @override
  String get styleShadedWithEdges => 'Shaded with edges';

  @override
  String get importPdf => 'Import PDF…';

  @override
  String get importPdfAsDrawing => 'Import as drawing…';

  @override
  String get importPdfTitle => 'Import PDF';

  @override
  String get importButton => 'Import';

  @override
  String get importPdfPages => 'Pages';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'This page ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All $countString pages';
  }

  @override
  String get importPdfScale => 'Scale';

  @override
  String get importPdfScaleHelp =>
      'The scale printed on the sheet, so that lengths come out at their real size.';

  @override
  String get importPdfScaleFound => 'Found in the PDF.';

  @override
  String get importPdfInto => 'Import into';

  @override
  String get importPdfInclude => 'Include';

  @override
  String get importPdfText => 'Text';

  @override
  String get importPdfFills => 'Filled areas';

  @override
  String get importPdfPictures => 'Pictures';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects imported from $name',
      one: '1 object imported from $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'This is a scan or a picture, so its lines can\'t be edited one by one.';

  @override
  String importPdfLeftOut(String items) {
    return 'Left out: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Nothing to import was found in $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name is protected with a password, so it can\'t be opened';
  }

  @override
  String picturesNotSaved(String files) {
    return 'These pictures from the PDF aren\'t in the file: $files';
  }

  @override
  String get sketch => 'Sketch';

  @override
  String get sketchEdit => 'Edit sketch';

  @override
  String get sketchFinish => 'Finish';

  @override
  String get sketchConflict =>
      'That can\'t hold together with the other constraints and dimensions.';

  @override
  String get sketchNeedless =>
      'The sketch already does that, so it isn\'t needed.';

  @override
  String get sketchHintSelect =>
      'Click lines and points to constrain them, or drag them. Shift adds to the selection.';

  @override
  String get sketchHintLine =>
      'Click where each line starts and ends. Esc stops.';

  @override
  String get sketchHintRectangle => 'Click two opposite corners.';

  @override
  String get sketchHintCircle =>
      'Click the center, then a point on the circle.';

  @override
  String get sketchHintArc => 'Click both ends of the arc, then a point on it.';

  @override
  String get sketchHintFillet =>
      'Click a corner between two lines to round it.';

  @override
  String get sketchHintDimension =>
      'Click a line, a circle, or two things, then where the dimension goes.';

  @override
  String get sketchCoincident => 'Coincident';

  @override
  String get sketchParallel => 'Parallel';

  @override
  String get sketchCollinear => 'Collinear';

  @override
  String get sketchEqual => 'Equal';

  @override
  String get sketchSymmetric => 'Symmetric';

  @override
  String get sketchConcentric => 'Concentric';

  @override
  String get sketchFixed => 'Fixed';

  @override
  String get sketchConstruction => 'Construction';

  @override
  String get sketchConstraints => 'Constraints';

  @override
  String get sketchPickFirst =>
      'Select lines, circles or points to constrain them.';

  @override
  String get sketchDimensions => 'Dimensions';

  @override
  String get sketchDefined => 'Fully defined';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sizes or positions still open',
      one: '1 size or position still open',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Fit to the paper';

  @override
  String get pdfScaleHelp => 'For the model. Layouts keep their own scale.';

  @override
  String get pdfCutOff =>
      'The drawing is bigger than the paper at this scale, so its edges are cut off.';

  @override
  String get pdfArea => 'Part of the model';

  @override
  String get pdfAreaAll => 'Everything';

  @override
  String get pdfAreaView => 'What the window shows';

  @override
  String get workshopDrawing => 'Workshop drawing';

  @override
  String get workshopDrawingMenu => 'Make workshop drawing…';

  @override
  String get workshopTitle => 'Title';

  @override
  String get workshopNumber => 'Drawing number';

  @override
  String get workshopRevision => 'Revision';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Finish';

  @override
  String get workshopDrawnBy => 'Drawn by';

  @override
  String get workshopDate => 'Date';

  @override
  String get workshopHidden => 'Hidden lines';

  @override
  String get workshopTangent => 'Lines where bends start';

  @override
  String get workshopSection => 'Section view';

  @override
  String workshopSectionName(String letters) {
    return 'Section $letters';
  }

  @override
  String get workshopIsometric => 'Isometric';

  @override
  String get workshopBend => 'Bend';

  @override
  String get workshopSheet => 'Sheet';

  @override
  String get sketchHintTrim =>
      'Click the piece of a line, arc or circle to cut away.';

  @override
  String get viewPerspective => 'Perspective';

  @override
  String get sketchHintNew =>
      'Draw a closed outline for a plate, or the open side view of a part to fold it from.';

  @override
  String get sheetProfile => 'Profile';

  @override
  String get sheetEditProfile => 'Edit profile';

  @override
  String get sheetProfileFlip => 'Sheet on the other side of the line';

  @override
  String get sheetProfileDrives => 'The profile sets its length and bend.';

  @override
  String get assembly => 'Assembly';

  @override
  String assemblyPart(int number) {
    return 'Part $number';
  }

  @override
  String get assemblyNoParts => 'There are no 3D parts in this drawing.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Select';

  @override
  String get assemblyDrag => 'Drag';

  @override
  String get assemblyFit => 'Fit';

  @override
  String get assemblySelectHint =>
      'Click parts to select them. Hold Shift to add more.';

  @override
  String get assemblyDragHint =>
      'Drag a part to slide it along the face you take it by.';

  @override
  String get assemblyFitFirst =>
      'Click a face, hole or edge on the part to move.';

  @override
  String assemblyFitSecond(String part) {
    return 'Click where it goes on another part. $part will move.';
  }

  @override
  String get assemblyRefused =>
      'That can\'t be done together with the fits before it.';

  @override
  String get assemblyDistance => 'Distance between';

  @override
  String get assemblyFlip => 'Flip';

  @override
  String get assemblyNoneSelected => 'No parts selected';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts selected',
      one: '1 part selected',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Move';

  @override
  String get assemblyAngle => 'Angle';

  @override
  String assemblyTurn(String axis) {
    return 'Turn about $axis';
  }

  @override
  String get assemblyTurned => 'Turn';

  @override
  String get assemblyCopies => 'Copies in a row';

  @override
  String get assemblyCount => 'Number of copies';

  @override
  String get assemblySpacing => 'Spacing';

  @override
  String get assemblyCopy => 'Copy';

  @override
  String get assemblyCheck => 'Check';

  @override
  String get assemblyClashes => 'Check for clashes';

  @override
  String get assemblyNoClash => 'No parts overlap.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs of parts overlap',
      one: '1 pair of parts overlaps',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parts have gaps in their surface, so the check is not certain for them.',
      one:
          '1 part has gaps in its surface, so the check is not certain for it.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'At least $depth deep';
  }

  @override
  String get assemblyPartsList => 'Parts list';

  @override
  String get assemblyItem => 'Item';

  @override
  String get assemblyName => 'Name';

  @override
  String get assemblyQuantity => 'Quantity';

  @override
  String get assemblySize => 'Overall size';

  @override
  String get assemblyCopyList => 'Copy as text';

  @override
  String get lasercutMenu => 'Make lasercut file…';

  @override
  String get lasercutFile => 'Lasercut file';

  @override
  String get lasercutQuantity => 'Quantity';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solids are left out: they aren\'t bent from one sheet.',
      one: '1 solid is left out: it isn\'t bent from one sheet.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'There is no sheet metal part to cut here. Select one, or go to the drawing that has the 3D part.';

  @override
  String get visualStyle => 'Visual style';

  @override
  String get styleRealistic => 'Realistic';

  @override
  String get styleConceptual => 'Conceptual';

  @override
  String get styleShadesOfGray => 'Shades of gray';

  @override
  String get styleXRay => 'X-ray';

  @override
  String get styleSketchy => 'Sketchy';

  @override
  String get styleNeedsViewport => 'Select a viewport first.';

  @override
  String get editPart => 'Edit part';

  @override
  String get turnOffLayer => 'Turn off';

  @override
  String get sheetNewPart => 'New part';

  @override
  String get sheetHistory => 'History';

  @override
  String get sheetExport => 'Export';

  @override
  String get sheetClickEdge => 'Click an edge of the part.';

  @override
  String get sheetRename => 'Rename';

  @override
  String get sheetRollBack => 'Roll back to here';

  @override
  String get sheetShowWhole => 'Show the whole part';

  @override
  String get sheetLeaveOut => 'Suppress';

  @override
  String get sheetPutBack => 'Unsuppress';

  @override
  String get sheetFeatureMenu => 'Options';

  @override
  String get sheetOtherStep => 'Can\'t be changed here';

  @override
  String get snapNextPoint => 'Snap for next point';

  @override
  String get copyHistory => 'Copy history';

  @override
  String get solidFaceAdd => 'Add on face';

  @override
  String get solidFaceCut => 'Cut from face';

  @override
  String get solidPickFace => 'Click a flat face to sketch on it.';

  @override
  String get solidFaceGone =>
      'The face this was sketched on is gone, so it stays where it was.';

  @override
  String get solidSketchHint => 'Draw one or more closed outlines.';

  @override
  String get closeTab => 'Close tab';

  @override
  String get closeOtherTabs => 'Close other tabs';

  @override
  String get closeTabsToRight => 'Close tabs to the right';

  @override
  String get closeAllTabs => 'Close all tabs';

  @override
  String get sortTabsByName => 'Sort tabs by name';

  @override
  String get viewAllTabs => 'View all tabs';

  @override
  String get openTabs => 'Open tabs';

  @override
  String get tabs => 'Tabs';

  @override
  String get selectTabs => 'Select tabs';

  @override
  String get searchTabs => 'Search tabs';

  @override
  String get clearTabSearch => 'Clear search';

  @override
  String get noMatchingTabs => 'No matching tabs';

  @override
  String get closeSelectedTabs => 'Close selected';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString open';
  }

  @override
  String get saveCopies => 'Save copies';

  @override
  String get saveChangesTitle => 'Save changes?';

  @override
  String get dontSave => 'Don\'t save';

  @override
  String get saveAll => 'Save all';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documents have unsaved changes.',
      one: 'A document has unsaved changes.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get couldNotShowInFolder => 'Could not show the file in its folder.';

  @override
  String get sheetAddBend => 'Add bend';

  @override
  String sheetBend(int number) {
    return 'Bend $number';
  }

  @override
  String get sheetFromEdge => 'Distance from edge';

  @override
  String get partFinishTip => 'Put the part in the drawing and go back';

  @override
  String get partSaveFile => 'Save to a part file…';

  @override
  String get dockLeft => 'Dock left';

  @override
  String get dockRight => 'Dock right';

  @override
  String get dockTop => 'Dock at top';

  @override
  String get dockBottom => 'Dock at bottom';

  @override
  String get dockFloat => 'Float';

  @override
  String get dockCollapse => 'Collapse';

  @override
  String get dockExpand => 'Expand';

  @override
  String get dockReset => 'Reset panel layout';

  @override
  String get panels => 'Panels';

  @override
  String get commandLinePanel => 'Command line';

  @override
  String get solidThroughAll => 'Through all';

  @override
  String get assemblyFits => 'Fits';

  @override
  String get assemblyRemoveFit => 'Remove fit';

  @override
  String get assemblyFixed => 'Fixed in place';

  @override
  String get photoTitle => 'Trace a photo';

  @override
  String get photoSheet => 'Marker sheet';

  @override
  String get photoFile => 'Photo';

  @override
  String get photoStepPrint => 'Print the marker sheet at full size.';

  @override
  String get photoStepLay =>
      'Lay the part flat inside the squares, in soft light from all round. Hard shadows move edges.';

  @override
  String get photoStepTake =>
      'Take the photo from above, with all the squares in it.';

  @override
  String get photoRulerAcross => 'Ruler, across';

  @override
  String get photoRulerDown => 'Ruler, down';

  @override
  String get photoRulerHelp =>
      'Printers seldom keep to size. Measure the two printed lines and enter what the ruler says.';

  @override
  String get photoEdge => 'Edge darkness';

  @override
  String get photoRound => 'Round sizes to';

  @override
  String get photoLeaveOut => 'Click a hole to leave it out.';

  @override
  String get photoMakePart => 'Make sheet metal part';

  @override
  String get photoPlace => 'Add to drawing';

  @override
  String get photoUnreadable =>
      'This picture can\'t be opened here. Try a JPEG or PNG.';

  @override
  String get photoNoSheet =>
      'The marker sheet wasn\'t found. At least four of its squares must be sharp and in full view.';

  @override
  String get photoNotFlat =>
      'The squares don\'t line up. Lay the sheet flat and take the photo again.';

  @override
  String get photoNoPart =>
      'No part was found on the sheet. Try the edge darkness.';

  @override
  String get photoCutOff =>
      'The part runs over the squares. Use a larger sheet, or move the part to the middle.';

  @override
  String sheetCut(int number) {
    return 'Cut $number';
  }

  @override
  String get scanOpen => 'Open';

  @override
  String get scanUnits => 'Units in the file';

  @override
  String get scanUp => 'Up';

  @override
  String scanSize(String size) {
    return 'Size: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String scanTriangles(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString triangles',
      one: '1 triangle',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'There are too many points, so 1 in $countString is shown.';
  }

  @override
  String get scanCompressed =>
      'Compressed LAZ scans can’t be opened. Export it as LAS.';

  @override
  String get scanEmpty => 'There are no points in it.';

  @override
  String get scanUnreadable =>
      'It is damaged, or not a kind of scan DartCAD knows.';

  @override
  String scanKeepBeside(String files) {
    return 'Keep this scan in the same folder as the drawing: $files';
  }

  @override
  String get ribbonHome => 'Home';

  @override
  String get ribbonInsert => 'Insert';

  @override
  String get ribbonAnnotate => 'Annotate';

  @override
  String get ribbonView => 'View';

  @override
  String get ribbonOutput => 'Output';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Block editor';

  @override
  String get ribbonCollapse => 'Collapse the ribbon';

  @override
  String get ribbonExpand => 'Expand the ribbon';

  @override
  String get ribbonSelection => 'Selection';

  @override
  String get ribbonUtilities => 'Utilities';

  @override
  String get ribbonClipboard => 'Clipboard';

  @override
  String get ribbonMarkup => 'Markup';

  @override
  String get ribbonCombine => 'Combine';

  @override
  String get ribbonEdges => 'Edges';

  @override
  String get ribbonNavigate => 'Navigate';

  @override
  String get ribbonViews2d => '2D views';

  @override
  String get ribbonViewports => 'Viewports';

  @override
  String get toolPolarArray => 'Polar array';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Aligned';

  @override
  String get toolDimOrdinate => 'Ordinate';

  @override
  String get toolDimContinue => 'Continue';

  @override
  String get toolDimBaseline => 'Baseline';

  @override
  String get toolLayerIsolate => 'Isolate layers';

  @override
  String get toolLayerRestore => 'Restore layers';

  @override
  String get toolLayerOff => 'Turn off layers';

  @override
  String get toolCopyClip => 'Copy to clipboard';

  @override
  String get toolList => 'List';

  @override
  String get toolCoordinates => 'Coordinates';

  @override
  String get toolCalculator => 'Calculator';

  @override
  String get toolFind => 'Find';

  @override
  String get toolNewLayout => 'New layout';

  @override
  String get toolModelSpace => 'Model in viewport';

  @override
  String get toolFilletEdge => 'Fillet edge';

  @override
  String get toolChamferEdge => 'Chamfer edge';

  @override
  String get ribbonBends => 'Bends';

  @override
  String get ribbonCutouts => 'Holes and stamps';

  @override
  String get ribbonCustomize => 'Customize the ribbon';

  @override
  String get ribbonCustomizeHint =>
      'Drag tools and sections where you want them, or double-click a tool to add it.';

  @override
  String get ribbonFindTool => 'Find a tool';

  @override
  String get ribbonAdd => 'Add to the ribbon';

  @override
  String get ribbonRemove => 'Remove from the ribbon';

  @override
  String get ribbonLarge => 'Large button';

  @override
  String get ribbonMoveUp => 'Move up';

  @override
  String get ribbonMoveDown => 'Move down';

  @override
  String get ribbonNewTab => 'New tab';

  @override
  String get ribbonNewGroup => 'New section';

  @override
  String get ribbonShowTab => 'Show this tab';

  @override
  String get ribbonHideTab => 'Hide this tab';

  @override
  String get ribbonReset => 'Reset to standard';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sheetAddBead => 'Bead';

  @override
  String sheetBead(int number) {
    return 'Bead $number';
  }

  @override
  String get sheetSection => 'Cross-section';

  @override
  String get sheetSectionRound => 'Round';

  @override
  String get sheetSectionFlat => 'Flat bottom';

  @override
  String get sheetSectionV => 'V-shaped';

  @override
  String get moveToNewWindow => 'Move to new window';

  @override
  String get newWindow => 'New window';

  @override
  String get newView => 'New view of this drawing';

  @override
  String partEditing(String name) {
    return 'Editing $name';
  }

  @override
  String get paperTitle => 'Trace a drawing';

  @override
  String get paperStepTake =>
      'Open a scan, or a photo taken from above with all four corners of the paper in it.';

  @override
  String get paperStepSize =>
      'Choose the paper size, or enter the true length of one line.';

  @override
  String get paperOther => 'Other';

  @override
  String get paperCorners => 'Move corners';

  @override
  String get paperUseCorners => 'Use these corners';

  @override
  String get paperCornersHelp =>
      'Drag each handle near a corner of the paper. It then moves to the paper\'s edge.';

  @override
  String get paperSmooth => 'Smooth wobbly lines';

  @override
  String get paperLetters => 'Keep letters';

  @override
  String get paperLength => 'Length';

  @override
  String get paperDiameter => 'Diameter';

  @override
  String get paperRadius => 'Radius';

  @override
  String get paperSizeHelp =>
      'Click a line and enter its true length to set the scale.';

  @override
  String get paperNoLines => 'No lines were found. Try the edge darkness.';

  @override
  String get sheetAddStiffener => 'Stiffener';

  @override
  String sheetStiffener(int number) {
    return 'Stiffener $number';
  }

  @override
  String get sheetAlongBend => 'Distance along bend';

  @override
  String get sheetStiffenerLength => 'Length of each side';

  @override
  String get ribbonModify3d => 'Modify in 3D';

  @override
  String get ribbonRotateAxis => 'Rotate about line';

  @override
  String get namedSizes => 'Named sizes';

  @override
  String get namedSizesHint =>
      'A size can be a number, a name or a formula, such as width / 2 - 1.5. Change it here and everything that uses it follows.';

  @override
  String get namedSizesFormula => 'Size or formula';

  @override
  String get namedSizesValue => 'Value';

  @override
  String get sheetBendRule => 'Unfold by';

  @override
  String get sheetOtherBends => 'Other bends';

  @override
  String sheetEditBendTable(int count) {
    return 'Edit bend table ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Bends not in the table: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Bends you have measured, for each thickness, inside radius and angle. Radii and angles in between are worked out.';

  @override
  String get importCsv => 'Import CSV…';

  @override
  String get exportCsv => 'Export CSV…';

  @override
  String get sheetBendTableColumns =>
      'The first line has to name the columns: Thickness, Radius, Angle, and K-factor, Allowance or Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Line $line is not a bend.';
  }

  @override
  String get history3d => 'Parts and history';

  @override
  String get historyFilterHint => 'Filter parts and steps';

  @override
  String get historyNone => 'This drawing has no 3D parts.';

  @override
  String get historyNoMatch => 'No part or step matches.';

  @override
  String get historyEditPart => 'Edit part';

  @override
  String get historyHide => 'Hide';

  @override
  String get historyShow => 'Show';

  @override
  String get scanAdd => 'Add a 3D scan';

  @override
  String get scanFileType => '3D scans';

  @override
  String get ribbonScans => '3D scans';

  @override
  String get agents => 'AI agents (MCP)';

  @override
  String get agentsAllow => 'Let agents on this computer use DartCAD';

  @override
  String get agentsAbout =>
      'Only programs on this computer that have the key can connect. DartCAD asks you before an agent replaces a file.';

  @override
  String get agentsConnect =>
      'To connect Claude Code, run this once in a terminal:';

  @override
  String get agentsCopy => 'Copy command';

  @override
  String get agentsNewKey => 'New key';

  @override
  String agentsFailed(String error) {
    return 'Agents can\'t connect: $error';
  }

  @override
  String get agentsReplaceTitle => 'Let the agent replace this file?';

  @override
  String agentsReplaceBody(String path) {
    return 'An agent wants to save over $path. What the file holds now would be lost.';
  }

  @override
  String get viewportOtherView => 'Other view';

  @override
  String get viewportCurrentView => 'Current 3D view';

  @override
  String get viewportsFilter => 'Find a viewport';

  @override
  String get viewportsNone => 'This layout has no viewports yet.';

  @override
  String get viewportsNoMatch => 'No viewport matches.';

  @override
  String get viewportsOnLayout => 'Open a layout to see its viewports.';

  @override
  String get viewportShowAll => 'Show all of the model';

  @override
  String get viewportWorkInside => 'Work inside';

  @override
  String get solidSlant => 'Slant';

  @override
  String get solidSlantDirection => 'Slant direction';

  @override
  String get solidSmooth => 'Smooth sides';

  @override
  String get solidSquareStart => 'Square at the bottom';

  @override
  String get solidSquareEnd => 'Square at the top';

  @override
  String get stepAdd => 'Add a STEP, IGES or SAT file';

  @override
  String get stepFileType => 'STEP, IGES and SAT files';

  @override
  String get blockNameTaken => 'There is already a block with that name.';

  @override
  String get blocksFilter => 'Find a block';

  @override
  String get blocksNoMatch => 'No block matches.';

  @override
  String get blockOptions => 'Block options';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Placed $count times in the drawing',
      one: 'Placed once in the drawing',
      zero: 'Not used in the drawing',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Turn per bend in arcs (°)';

  @override
  String get sheetShellSeam => 'Seam faces (°)';

  @override
  String get sheetShellOutside => 'Outlines are the outer side';

  @override
  String get linksTitle => 'External references';

  @override
  String get linksReload => 'Reload all';

  @override
  String get linkOpen => 'Open file';

  @override
  String get linkFind => 'Find file…';

  @override
  String get linkBind => 'Make part of this drawing';

  @override
  String get linkChanged => 'File has changed';

  @override
  String get linkMissing => 'File not found';

  @override
  String get linkOutside => 'In a folder not opened before: use Find file';

  @override
  String get linkUnreadable => 'File can’t be read';

  @override
  String linksChanged(String names) {
    return 'Files have changed: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Loaded again: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Referenced files not loaded: $names';
  }

  @override
  String get linksShow => 'Show';

  @override
  String get linkSelf => 'A drawing can’t show itself.';

  @override
  String get chamferBy => 'Size by';

  @override
  String get chamferEqual => 'Equal distances';

  @override
  String get chamferTwo => 'Two distances';

  @override
  String get chamferAngle => 'Distance and angle';

  @override
  String get chamferSwap => 'Swap sides';

  @override
  String get chamferSecond => 'Second distance';

  @override
  String get toolThread => 'Thread';

  @override
  String get threadSize => 'Thread size';

  @override
  String get threadPitch => 'Pitch';

  @override
  String get threadWhole => 'Whole length';

  @override
  String get threadRemove => 'Remove thread';

  @override
  String get devTools => 'Developer tools';

  @override
  String sheetBody(int number) {
    return 'Joined solid $number';
  }

  @override
  String get threadNone => 'None';

  @override
  String get solidPulled => 'Pulled face';

  @override
  String get solidPushed => 'Pushed face';

  @override
  String get cutViewOff => 'Stop cutting open';

  @override
  String get shellRemove => 'Fill it again';

  @override
  String get propDensity => 'Density (g/cm³)';

  @override
  String get propWeight => 'Weight (kg)';

  @override
  String get crashTitle => 'DartCAD crashed last time';

  @override
  String get crashQuestion =>
      'Send this note to help fix it? This is everything that gets sent.';

  @override
  String get crashSend => 'Send';

  @override
  String get crashDecline => 'Don\'t send';

  @override
  String get crashSent => 'Crash note sent';

  @override
  String get crashFailure =>
      'The note couldn\'t be sent. Check your connection and try again.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get crashWebTitle => 'DartCAD ran into an error last time';

  @override
  String get saveAsDwg => 'Save as DWG…';

  @override
  String get dwgCheckFile =>
      'Saving as DWG is new. Check the copy in the CAD program you plan to use before you rely on it.';

  @override
  String get dwgInUse => 'This file is open';

  @override
  String get dwgChooseAnother => 'Choose another name';

  @override
  String get dwgTransparency => 'Objects and layers that lose transparency';

  @override
  String get dwgClip => 'Clip boundaries';

  @override
  String get dwgLinks => 'Links between objects';

  @override
  String get dwgPartEdits => 'The copy will not include all part edits.';

  @override
  String get dwgOtherData =>
      'Data stored by other programs that DartCAD doesn\'t show';

  @override
  String get dwgCopyTitle => 'Save a DWG copy?';

  @override
  String get dwgNearestColor =>
      'Colors changed to the nearest of 255 standard colors';

  @override
  String get dwgRenamed => 'Renamed items';

  @override
  String get dwgViewportLayers => 'Viewport layer settings';

  @override
  String get dwgSolidEdges => '3D solids kept as edges only';

  @override
  String get dwgSolidFaces => 'Faces of 3D solids';

  @override
  String dwgCheckLinks(String names) {
    return 'Could not verify these reference paths in the copy\n$names';
  }
}

/// The translations for English, as used in Australia (`en_AU`).
class AppLocalizationsEnAu extends AppLocalizationsEn {
  AppLocalizationsEnAu() : super('en_AU');

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'View and edit DWG, DXF and DGN drawings';

  @override
  String get openDrawing => 'Open drawing';

  @override
  String get newDrawing => 'New drawing';

  @override
  String get sampleModel => 'Sample model';

  @override
  String dropHint(String shortcut) {
    return 'or drop a file here · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 and V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recent';

  @override
  String get clearRecent => 'Clear';

  @override
  String get removeFromList => 'Remove from list';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Close';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String discardBody(String name) {
    return '$name has changes that haven\'t been saved.';
  }

  @override
  String get discard => 'Discard';

  @override
  String overwriteTitle(String name) {
    return 'Overwrite $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Will be removed from the file: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Will be saved in a simpler form: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Parts of this file could not be read and will be lost.';

  @override
  String dgnUnsaved(String items) {
    return 'Changes that can\'t be saved as DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Saving as DGN is new. Check the saved file in MicroStation before you rely on it.';

  @override
  String get saveCopy => 'Save a copy…';

  @override
  String get overwrite => 'Overwrite';

  @override
  String get untitled => 'Untitled';

  @override
  String get drawing => 'Drawing';

  @override
  String get dxfFileType => 'DXF drawing';

  @override
  String get dgnFileType => 'DGN drawing';

  @override
  String get drawingsFileType => 'Drawings';

  @override
  String couldNotSave(String name, String error) {
    return 'Could not save $name: $error';
  }

  @override
  String saved(String name) {
    return 'Saved $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Could not open the file picker: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Could not read $name. It may have been moved or deleted.';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parts of this drawing could not be read ($countString errors). See drawing info.',
      one: 'Parts of this drawing could not be read (1 error). See drawing info.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'Not a DWG, DXF, DGN, STEP, IGES, SAT or PDF file';

  @override
  String couldNotRead(String name, String error) {
    return 'Could not read $name: $error';
  }

  @override
  String opening(String name) {
    return 'Opening $name…';
  }

  @override
  String get dropToOpen =>
      'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Dismiss';

  @override
  String repeatCommand(String command) {
    return 'Repeat $command';
  }

  @override
  String get undo => 'Undo';

  @override
  String undoNamed(String label) {
    return 'Undo $label';
  }

  @override
  String get redo => 'Redo';

  @override
  String redoNamed(String label) {
    return 'Redo $label';
  }

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get selectAll => 'Select all';

  @override
  String get undoPaste => 'Paste';

  @override
  String get propertiesTab => 'Properties';

  @override
  String get layersTab => 'Layers';

  @override
  String get zoomOut => 'Zoom out (−)';

  @override
  String get zoomIn => 'Zoom in (+)';

  @override
  String get zoomExtentsHome => 'Zoom extents (Home)';

  @override
  String get zoomExtents => 'Zoom extents';

  @override
  String get zoomSelection => 'Zoom to selection';

  @override
  String get propertiesAndLayers => 'Properties and layers';

  @override
  String get fileMenu => 'File';

  @override
  String get openFile => 'Open…';

  @override
  String get save => 'Save';

  @override
  String get saveAsDxf => 'Save as DXF…';

  @override
  String get saveAsDgn => 'Save as DGN…';

  @override
  String get addShxFonts => 'Add fonts…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fonts added',
      one: '1 font added',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'None of those files is a font';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get toolSelect => 'Select';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom to box (Z)';

  @override
  String get toolMeasure => 'Measure (DI)';

  @override
  String get showLineweights => 'Show lineweights';

  @override
  String get darkBackground => 'Dark background';

  @override
  String get backgroundColors => 'Background colours';

  @override
  String get colorTypedHint =>
      'Pick a colour, or type one such as #F5F0E1 or 245,240,225. Drawings and prints don\'t change.';

  @override
  String get colorBlack => 'Black';

  @override
  String get colorCream => 'Cream';

  @override
  String get displayMenu => 'Display';

  @override
  String get drawingInfo => 'Drawing info';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drawing info ($countString reader messages)',
      one: 'Drawing info (1 reader message)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Draw and modify';

  @override
  String get paletteDraw => 'Draw';

  @override
  String get paletteModify => 'Modify';

  @override
  String get hintDragZoomBox => 'Drag a box to zoom to it';

  @override
  String get hintMeasureFirstClick =>
      'Click the first point · snaps to vertices';

  @override
  String get hintMeasureFirstTap => 'Tap the first point · snaps to vertices';

  @override
  String get hintMeasureSecondClick => 'Click the second point';

  @override
  String get hintMeasureSecondTap => 'Tap the second point';

  @override
  String get doneEsc => 'Done (Esc)';

  @override
  String statusLayers(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$visibleString/$totalString layers',
      one: '$visibleString/1 layer',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selected';
  }

  @override
  String get statusGrid => 'GRID';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Grid display (F7)';

  @override
  String get statusSnapTooltip => 'Snap to grid (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Polar tracking, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Object snap (F3)';

  @override
  String get statusOrthoTooltip => 'Ortho mode (F8)';

  @override
  String get typeACommand => 'Type a command';

  @override
  String get typeAValue => 'Type a value';

  @override
  String get valueHint => 'Value, x,y or @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Version';

  @override
  String get infoUnits => 'Units';

  @override
  String get infoModelEntities => 'Model entities';

  @override
  String get infoLayers => 'Layers';

  @override
  String get infoBlocks => 'Blocks';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'None';

  @override
  String get unitsNotSet => 'Not set';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inches',
      'feet': 'Feet',
      'miles': 'Miles',
      'millimeters': 'Millimetres',
      'centimeters': 'Centimetres',
      'meters': 'Metres',
      'kilometers': 'Kilometres',
      'other': 'Unitless',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Read without problems.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Reader messages ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…and $countString more';
  }

  @override
  String get noSelection => 'No selection';

  @override
  String get currentLayer => 'Current layer';

  @override
  String get selectionHelp =>
      'Select objects to see and change their properties. Click to pick, drag left-to-right for a window or right-to-left for a crossing selection.';

  @override
  String selectionOfType(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type ($countString)';
  }

  @override
  String selectionAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'General';

  @override
  String get sectionGeometry => 'Geometry';

  @override
  String get sectionAttributes => 'Attributes';

  @override
  String get propLayer => 'Layer';

  @override
  String get propColor => 'Colour';

  @override
  String get propLinetype => 'Linetype';

  @override
  String get propLineweight => 'Lineweight';

  @override
  String get varies => '*VARIES*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Start X';

  @override
  String get propStartY => 'Start Y';

  @override
  String get propEndX => 'End X';

  @override
  String get propEndY => 'End Y';

  @override
  String get propLength => 'Length';

  @override
  String get propAngle => 'Angle';

  @override
  String get propCenterX => 'Centre X';

  @override
  String get propCenterY => 'Centre Y';

  @override
  String get propRadius => 'Radius';

  @override
  String get propDiameter => 'Diameter';

  @override
  String get propCircumference => 'Circumference';

  @override
  String get propArea => 'Area';

  @override
  String get propStartAngle => 'Start angle';

  @override
  String get propEndAngle => 'End angle';

  @override
  String get propArcLength => 'Arc length';

  @override
  String get propVertices => 'Vertices';

  @override
  String get propClosed => 'Closed';

  @override
  String get propGlobalWidth => 'Global width';

  @override
  String get propContents => 'Contents';

  @override
  String get propHeight => 'Height';

  @override
  String get propRotation => 'Rotation';

  @override
  String get propPosition => 'Position';

  @override
  String get propName => 'Name';

  @override
  String get propScale => 'Scale';

  @override
  String get propScaleX => 'Scale X';

  @override
  String get propScaleY => 'Scale Y';

  @override
  String get propAttribute => 'Attribute';

  @override
  String get propTag => 'Tag';

  @override
  String get propPrompt => 'Prompt';

  @override
  String get propDefault => 'Default';

  @override
  String get propInvisible => 'Invisible';

  @override
  String get propConstant => 'Constant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Extents min';

  @override
  String get propExtentsMax => 'Extents max';

  @override
  String get editText => 'Edit text';

  @override
  String get editAttributes => 'Edit attributes';

  @override
  String get editDefinition => 'Edit attribute definition';

  @override
  String hintEditingBlock(String name) {
    return 'Editing block $name. Changes show everywhere it is placed.';
  }

  @override
  String get closeBlock => 'Close block';

  @override
  String get attributesNeedBlock => 'Select a block that has attributes first.';

  @override
  String get editNeedsText => 'Select a text first.';

  @override
  String get cut => 'Cut';

  @override
  String get sheetMetal => 'Sheet metal';

  @override
  String get sheetNeedsOutline =>
      'Select a closed outline first. Closed shapes inside it become holes.';

  @override
  String get sheetPart => 'Part';

  @override
  String get sheetThickness => 'Thickness';

  @override
  String get sheetBendRadius => 'Bend radius';

  @override
  String get sheetKFactor => 'K-factor';

  @override
  String get sheetAddFlange => 'Add flange';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flange $numberString';
  }

  @override
  String get sheetDirection => 'Direction';

  @override
  String get sheetUp => 'Up';

  @override
  String get sheetDown => 'Down';

  @override
  String get sheetBendOutside => 'Bend outside';

  @override
  String get sheetMaterialOutside => 'Material outside';

  @override
  String get sheetMaterialInside => 'Material inside';

  @override
  String get sheetStartInset => 'Start inset';

  @override
  String get sheetEndInset => 'End inset';

  @override
  String get sheetRelief => 'Bend relief';

  @override
  String get sheetReliefNone => 'None';

  @override
  String get sheetReliefRectangular => 'Rectangular';

  @override
  String get sheetReliefRound => 'Rounded';

  @override
  String get sheetUnbend => 'Unbend';

  @override
  String get sheetFlat => 'Flat';

  @override
  String get sheetFolded => 'Folded';

  @override
  String get sheetFlatPattern => 'Flat pattern';

  @override
  String get sheetFlatSize => 'Size';

  @override
  String get sheetBendTable => 'Bend table';

  @override
  String get sheetAllowance => 'Allowance';

  @override
  String get sheetDeduction => 'Deduction';

  @override
  String get sheetProblemOverlap => 'Flanges overlap in the flat pattern.';

  @override
  String get sheetProblemHoleOutside => 'A hole reaches past the edge.';

  @override
  String get sheetProblemHoleNearBend =>
      'A hole is close enough to a bend to distort.';

  @override
  String get sheetSquared =>
      'The walls of this part meet at a slant through the sheet. Here they are cut square, as wide as their inner side.';

  @override
  String sheetCantMake(String reason) {
    return 'That can\'t be made: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Top';

  @override
  String get sheetViewFront => 'Front';

  @override
  String get sheetViewRight => 'Right';

  @override
  String get sheetOpenPart => 'Open part…';

  @override
  String get sheetPlaceFlat => 'Place flat pattern in drawing';

  @override
  String get sheetExportStl => 'Export folded part (STL)…';

  @override
  String get sheetPartFileType => 'Sheet metal parts';

  @override
  String get exportPdf => 'Export as PDF…';

  @override
  String get print => 'Print…';

  @override
  String get exportPdfTitle => 'Export as PDF';

  @override
  String get printTitle => 'Print';

  @override
  String get exportButton => 'Export';

  @override
  String get printPreview => 'Preview';

  @override
  String get pdfSheets => 'Sheets';

  @override
  String get pdfPaper => 'Paper size';

  @override
  String get pdfPaperFromDrawing => 'From the drawing';

  @override
  String get pdfPaperFit => 'The drawing is scaled to fit the paper.';

  @override
  String get pdfColors => 'Colours';

  @override
  String get pdfColorsDrawn => 'As drawn';

  @override
  String get pdfColorsGray => 'Greyscale';

  @override
  String get pdfColorsBlack => 'All black';

  @override
  String get pdfFileType => 'PDF document';

  @override
  String get preparingPdf => 'Preparing the PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'These characters could not be included and show as ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Images left out: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Could not print: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Add hem';

  @override
  String get sheetStartMiter => 'Start mitre';

  @override
  String get sheetEndMiter => 'End mitre';

  @override
  String get sheetReliefWidth => 'Relief width';

  @override
  String get sheetReliefDepth => 'Relief depth';

  @override
  String get sheetMeasure => 'Length from';

  @override
  String get sheetMeasureOutside => 'Outside faces';

  @override
  String get sheetMeasureTangent => 'End of bend';

  @override
  String get sheetMeasureInside => 'Inside faces';

  @override
  String get sheetBendOffset => 'Offset';

  @override
  String get sheetEdgeOptions => 'Edge options';

  @override
  String get sheetRadiusType => 'Radius type';

  @override
  String get sheetRadiusInside => 'Inside';

  @override
  String get sheetRadiusOutside => 'Outside';

  @override
  String get sheetAngleType => 'Angle type';

  @override
  String get sheetAngleBend => 'Bend';

  @override
  String get sheetAngleIncluded => 'Included';

  @override
  String get sheetBendTangent => 'Tangent';

  @override
  String get sheetStartExtension => 'Start extension';

  @override
  String get sheetEndExtension => 'End extension';

  @override
  String get sheetAsPart => 'As the part';

  @override
  String get sheetAddEdge => 'Bend another edge';

  @override
  String sheetHole(int number) {
    return 'Hole $number';
  }

  @override
  String get sheetRoundHole => 'Round hole';

  @override
  String get sheetRectangularHole => 'Rectangular hole';

  @override
  String get sheetWidth => 'Width';

  @override
  String get sheetStartCorner => 'Start corner';

  @override
  String get sheetEndCorner => 'End corner';

  @override
  String get sheetCornerOpen => 'Open';

  @override
  String get sheetCornerMeet => 'Edges meet';

  @override
  String get sheetCornerCovers => 'Covers the other';

  @override
  String get sheetCornerCovered => 'Covered by the other';

  @override
  String get sheetGap => 'Gap';

  @override
  String get sheetCloseCorners => 'Close corners';

  @override
  String get propWidth => 'Width';

  @override
  String get propViewLocked => 'View locked';

  @override
  String get propViewOn => 'On';

  @override
  String get propFrozenLayers => 'Frozen layers';

  @override
  String statusHidden(int count) {
    return '$count hidden';
  }

  @override
  String get solids => 'Solids';

  @override
  String get solidAdd => 'Add';

  @override
  String get solidBox => 'Box';

  @override
  String get solidWedge => 'Wedge';

  @override
  String get solidCylinder => 'Cylinder';

  @override
  String get solidCone => 'Cone';

  @override
  String get solidSphere => 'Sphere';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Extrusion';

  @override
  String get solidRevolution => 'Revolution';

  @override
  String get solidExtrude => 'Extrude outline';

  @override
  String get solidRevolve => 'Revolve outline';

  @override
  String get solidOutlineHint =>
      'To extrude or revolve, select closed outlines in the drawing first. A single line selected with them is the axis to revolve about.';

  @override
  String get solidTopRadius => 'Top radius';

  @override
  String get solidTubeRadius => 'Tube radius';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Delete solid';

  @override
  String get solidOpen => 'Open solids…';

  @override
  String get solidExportStep => 'Export STEP…';

  @override
  String get solidExportStl => 'Export STL…';

  @override
  String get solidNeedsOutline => 'Select a closed outline first.';

  @override
  String get statusTrack => 'TRACK';

  @override
  String get statusTrackTooltip => 'Object snap tracking (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Right-click for settings';
  }

  @override
  String get viewportLeave => 'Back to the sheet';

  @override
  String get textStyles => 'Text styles';

  @override
  String get textStyle => 'Text style';

  @override
  String get textStyleEdit => 'Edit text styles';

  @override
  String get propFont => 'Font';

  @override
  String get fontDefault => 'Default font';

  @override
  String get fontsOfComputer => 'Use this computer’s fonts…';

  @override
  String get fontBold => 'Bold';

  @override
  String get fontItalic => 'Italic';

  @override
  String get textFixedHeight => 'Fixed height (0: ask)';

  @override
  String get textWidthFactor => 'Width factor';

  @override
  String get textSlant => 'Slant (°)';

  @override
  String get dimStyles => 'Dimension styles';

  @override
  String get dimStyle => 'Dimension style';

  @override
  String get dimStyleAuto => 'Automatic';

  @override
  String get dimStyleNew => 'New style';

  @override
  String get dimStyleTaken => 'There is already a style with that name.';

  @override
  String get dimStyleEdit => 'Edit dimension styles';

  @override
  String get dimTextHeight => 'Text height';

  @override
  String get dimArrowSize => 'Arrow size';

  @override
  String get dimDecimals => 'Decimals';

  @override
  String get dimTrailingZeros => 'Show trailing zeros';

  @override
  String get dimScale => 'Overall scale';

  @override
  String get dimFactor => 'Measurement factor';

  @override
  String get dimPrefix => 'Prefix';

  @override
  String get dimSuffix => 'Suffix';

  @override
  String get dimArrowheads => 'Arrowheads';

  @override
  String get dimArrow => 'Arrow';

  @override
  String get dimTick => 'Tick';

  @override
  String get dimTextPlace => 'Text position';

  @override
  String get dimTextAbove => 'Above the line';

  @override
  String get dimTextInLine => 'In the line';

  @override
  String get dimTextBelow => 'Below the line';

  @override
  String get dimTextTurn => 'Text direction';

  @override
  String get dimTextAlong => 'Along the line';

  @override
  String get dimTextLevel => 'Level';

  @override
  String get dimLineGap => 'Gap from object';

  @override
  String get dimLinePast => 'Extension past line';

  @override
  String get sheetAddJog => 'Add jog';

  @override
  String sheetJog(int number) {
    return 'Jog $number';
  }

  @override
  String get sheetJogKeeps => 'Keeps size';

  @override
  String get sheetJogAdds => 'Adds size';

  @override
  String get sheetRoundStamp => 'Round stamp';

  @override
  String get sheetRectangularStamp => 'Rectangular stamp';

  @override
  String get sheetAddLouvre => 'Louvre';

  @override
  String sheetStamp(int number) {
    return 'Stamp $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Louvre $number';
  }

  @override
  String get sheetDepth => 'Depth';

  @override
  String get sheetCornerRadius => 'Corner radius';

  @override
  String get sheetOpenBottom => 'Open bottom';

  @override
  String get sheetMakeStamp => 'Make it a stamp';

  @override
  String get sheetDeleteForm => 'Delete';

  @override
  String get sheetProblemFormNoRoom =>
      'A stamp, louvre or bead is too close to an edge, a bend, a hole or another one.';

  @override
  String get paperPortrait => 'Portrait';

  @override
  String get paperLandscape => 'Landscape';

  @override
  String get solidUnion => 'Union';

  @override
  String get solidSubtraction => 'Subtraction';

  @override
  String get solidIntersection => 'Intersection';

  @override
  String get solidPickOther => 'Click the solid to combine it with.';

  @override
  String get solidPickTool => 'Click the solid to cut away.';

  @override
  String get solidSeparate => 'Separate';

  @override
  String get solidPickEdges => 'Click edges in the view first.';

  @override
  String get solidRestoreEdges => 'Restore edges';

  @override
  String get view3d => '3D view';

  @override
  String get backToPlan => 'Back to plan';

  @override
  String get viewFrom => 'View from';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get styleWireframe => 'Wireframe';

  @override
  String get styleHidden => 'Hidden';

  @override
  String get styleShaded => 'Shaded';

  @override
  String get styleShadedWithEdges => 'Shaded with edges';

  @override
  String get importPdf => 'Import PDF…';

  @override
  String get importPdfAsDrawing => 'Import as drawing…';

  @override
  String get importPdfTitle => 'Import PDF';

  @override
  String get importButton => 'Import';

  @override
  String get importPdfPages => 'Pages';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'This page ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All $countString pages';
  }

  @override
  String get importPdfScale => 'Scale';

  @override
  String get importPdfScaleHelp =>
      'The scale printed on the sheet, so that lengths come out at their real size.';

  @override
  String get importPdfScaleFound => 'Found in the PDF.';

  @override
  String get importPdfInto => 'Import into';

  @override
  String get importPdfInclude => 'Include';

  @override
  String get importPdfText => 'Text';

  @override
  String get importPdfFills => 'Filled areas';

  @override
  String get importPdfPictures => 'Pictures';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects imported from $name',
      one: '1 object imported from $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'This is a scan or a picture, so its lines can\'t be edited one by one.';

  @override
  String importPdfLeftOut(String items) {
    return 'Left out: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Nothing to import was found in $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name is protected with a password, so it can\'t be opened';
  }

  @override
  String picturesNotSaved(String files) {
    return 'These pictures from the PDF aren\'t in the file: $files';
  }

  @override
  String get sketch => 'Sketch';

  @override
  String get sketchEdit => 'Edit sketch';

  @override
  String get sketchFinish => 'Finish';

  @override
  String get sketchConflict =>
      'That can\'t hold together with the other constraints and dimensions.';

  @override
  String get sketchNeedless =>
      'The sketch already does that, so it isn\'t needed.';

  @override
  String get sketchHintSelect =>
      'Click lines and points to constrain them, or drag them. Shift adds to the selection.';

  @override
  String get sketchHintLine =>
      'Click where each line starts and ends. Esc stops.';

  @override
  String get sketchHintRectangle => 'Click two opposite corners.';

  @override
  String get sketchHintCircle =>
      'Click the centre, then a point on the circle.';

  @override
  String get sketchHintArc => 'Click both ends of the arc, then a point on it.';

  @override
  String get sketchHintFillet =>
      'Click a corner between two lines to round it.';

  @override
  String get sketchHintDimension =>
      'Click a line, a circle, or two things, then where the dimension goes.';

  @override
  String get sketchCoincident => 'Coincident';

  @override
  String get sketchParallel => 'Parallel';

  @override
  String get sketchCollinear => 'Collinear';

  @override
  String get sketchEqual => 'Equal';

  @override
  String get sketchSymmetric => 'Symmetric';

  @override
  String get sketchConcentric => 'Concentric';

  @override
  String get sketchFixed => 'Fixed';

  @override
  String get sketchConstruction => 'Construction';

  @override
  String get sketchConstraints => 'Constraints';

  @override
  String get sketchPickFirst =>
      'Select lines, circles or points to constrain them.';

  @override
  String get sketchDimensions => 'Dimensions';

  @override
  String get sketchDefined => 'Fully defined';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sizes or positions still open',
      one: '1 size or position still open',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Fit to the paper';

  @override
  String get pdfScaleHelp => 'For the model. Layouts keep their own scale.';

  @override
  String get pdfCutOff =>
      'The drawing is bigger than the paper at this scale, so its edges are cut off.';

  @override
  String get pdfArea => 'Part of the model';

  @override
  String get pdfAreaAll => 'Everything';

  @override
  String get pdfAreaView => 'What the window shows';

  @override
  String get workshopDrawing => 'Workshop drawing';

  @override
  String get workshopDrawingMenu => 'Make workshop drawing…';

  @override
  String get workshopTitle => 'Title';

  @override
  String get workshopNumber => 'Drawing number';

  @override
  String get workshopRevision => 'Revision';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Finish';

  @override
  String get workshopDrawnBy => 'Drawn by';

  @override
  String get workshopDate => 'Date';

  @override
  String get workshopHidden => 'Hidden lines';

  @override
  String get workshopTangent => 'Lines where bends start';

  @override
  String get workshopSection => 'Section view';

  @override
  String workshopSectionName(String letters) {
    return 'Section $letters';
  }

  @override
  String get workshopIsometric => 'Isometric';

  @override
  String get workshopBend => 'Bend';

  @override
  String get workshopSheet => 'Sheet';

  @override
  String get sketchHintTrim =>
      'Click the piece of a line, arc or circle to cut away.';

  @override
  String get viewPerspective => 'Perspective';

  @override
  String get sketchHintNew =>
      'Draw a closed outline for a plate, or the open side view of a part to fold it from.';

  @override
  String get sheetProfile => 'Profile';

  @override
  String get sheetEditProfile => 'Edit profile';

  @override
  String get sheetProfileFlip => 'Sheet on the other side of the line';

  @override
  String get sheetProfileDrives => 'The profile sets its length and bend.';

  @override
  String get assembly => 'Assembly';

  @override
  String assemblyPart(int number) {
    return 'Part $number';
  }

  @override
  String get assemblyNoParts => 'There are no 3D parts in this drawing.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Select';

  @override
  String get assemblyDrag => 'Drag';

  @override
  String get assemblyFit => 'Fit';

  @override
  String get assemblySelectHint =>
      'Click parts to select them. Hold Shift to add more.';

  @override
  String get assemblyDragHint =>
      'Drag a part to slide it along the face you take it by.';

  @override
  String get assemblyFitFirst =>
      'Click a face, hole or edge on the part to move.';

  @override
  String assemblyFitSecond(String part) {
    return 'Click where it goes on another part. $part will move.';
  }

  @override
  String get assemblyRefused =>
      'That can\'t be done together with the fits before it.';

  @override
  String get assemblyDistance => 'Distance between';

  @override
  String get assemblyFlip => 'Flip';

  @override
  String get assemblyNoneSelected => 'No parts selected';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts selected',
      one: '1 part selected',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Move';

  @override
  String get assemblyAngle => 'Angle';

  @override
  String assemblyTurn(String axis) {
    return 'Turn about $axis';
  }

  @override
  String get assemblyTurned => 'Turn';

  @override
  String get assemblyCopies => 'Copies in a row';

  @override
  String get assemblyCount => 'Number of copies';

  @override
  String get assemblySpacing => 'Spacing';

  @override
  String get assemblyCopy => 'Copy';

  @override
  String get assemblyCheck => 'Check';

  @override
  String get assemblyClashes => 'Check for clashes';

  @override
  String get assemblyNoClash => 'No parts overlap.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs of parts overlap',
      one: '1 pair of parts overlaps',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parts have gaps in their surface, so the check is not certain for them.',
      one:
          '1 part has gaps in its surface, so the check is not certain for it.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'At least $depth deep';
  }

  @override
  String get assemblyPartsList => 'Parts list';

  @override
  String get assemblyItem => 'Item';

  @override
  String get assemblyName => 'Name';

  @override
  String get assemblyQuantity => 'Quantity';

  @override
  String get assemblySize => 'Overall size';

  @override
  String get assemblyCopyList => 'Copy as text';

  @override
  String get lasercutMenu => 'Make lasercut file…';

  @override
  String get lasercutFile => 'Lasercut file';

  @override
  String get lasercutQuantity => 'Quantity';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solids are left out: they aren\'t bent from one sheet.',
      one: '1 solid is left out: it isn\'t bent from one sheet.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'There is no sheet metal part to cut here. Select one, or go to the drawing that has the 3D part.';

  @override
  String get visualStyle => 'Visual style';

  @override
  String get styleRealistic => 'Realistic';

  @override
  String get styleConceptual => 'Conceptual';

  @override
  String get styleShadesOfGray => 'Shades of grey';

  @override
  String get styleXRay => 'X-ray';

  @override
  String get styleSketchy => 'Sketchy';

  @override
  String get styleNeedsViewport => 'Select a viewport first.';

  @override
  String get editPart => 'Edit part';

  @override
  String get turnOffLayer => 'Turn off';

  @override
  String get sheetNewPart => 'New part';

  @override
  String get sheetHistory => 'History';

  @override
  String get sheetExport => 'Export';

  @override
  String get sheetClickEdge => 'Click an edge of the part.';

  @override
  String get sheetRename => 'Rename';

  @override
  String get sheetRollBack => 'Roll back to here';

  @override
  String get sheetShowWhole => 'Show the whole part';

  @override
  String get sheetLeaveOut => 'Suppress';

  @override
  String get sheetPutBack => 'Unsuppress';

  @override
  String get sheetFeatureMenu => 'Options';

  @override
  String get sheetOtherStep => 'Can\'t be changed here';

  @override
  String get snapNextPoint => 'Snap for next point';

  @override
  String get copyHistory => 'Copy history';

  @override
  String get solidFaceAdd => 'Add on face';

  @override
  String get solidFaceCut => 'Cut from face';

  @override
  String get solidPickFace => 'Click a flat face to sketch on it.';

  @override
  String get solidFaceGone =>
      'The face this was sketched on is gone, so it stays where it was.';

  @override
  String get solidSketchHint => 'Draw one or more closed outlines.';

  @override
  String get closeTab => 'Close tab';

  @override
  String get closeOtherTabs => 'Close other tabs';

  @override
  String get closeTabsToRight => 'Close tabs to the right';

  @override
  String get closeAllTabs => 'Close all tabs';

  @override
  String get sortTabsByName => 'Sort tabs by name';

  @override
  String get viewAllTabs => 'View all tabs';

  @override
  String get openTabs => 'Open tabs';

  @override
  String get tabs => 'Tabs';

  @override
  String get selectTabs => 'Select tabs';

  @override
  String get searchTabs => 'Search tabs';

  @override
  String get clearTabSearch => 'Clear search';

  @override
  String get noMatchingTabs => 'No matching tabs';

  @override
  String get closeSelectedTabs => 'Close selected';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString open';
  }

  @override
  String get saveCopies => 'Save copies';

  @override
  String get saveChangesTitle => 'Save changes?';

  @override
  String get dontSave => 'Don\'t save';

  @override
  String get saveAll => 'Save all';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documents have unsaved changes.',
      one: 'A document has unsaved changes.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get couldNotShowInFolder => 'Could not show the file in its folder.';

  @override
  String get sheetAddBend => 'Add bend';

  @override
  String sheetBend(int number) {
    return 'Bend $number';
  }

  @override
  String get sheetFromEdge => 'Distance from edge';

  @override
  String get partFinishTip => 'Put the part in the drawing and go back';

  @override
  String get partSaveFile => 'Save to a part file…';

  @override
  String get dockLeft => 'Dock left';

  @override
  String get dockRight => 'Dock right';

  @override
  String get dockTop => 'Dock at top';

  @override
  String get dockBottom => 'Dock at bottom';

  @override
  String get dockFloat => 'Float';

  @override
  String get dockCollapse => 'Collapse';

  @override
  String get dockExpand => 'Expand';

  @override
  String get dockReset => 'Reset panel layout';

  @override
  String get panels => 'Panels';

  @override
  String get commandLinePanel => 'Command line';

  @override
  String get solidThroughAll => 'Through all';

  @override
  String get assemblyFits => 'Fits';

  @override
  String get assemblyRemoveFit => 'Remove fit';

  @override
  String get assemblyFixed => 'Fixed in place';

  @override
  String get photoTitle => 'Trace a photo';

  @override
  String get photoSheet => 'Marker sheet';

  @override
  String get photoFile => 'Photo';

  @override
  String get photoStepPrint => 'Print the marker sheet at full size.';

  @override
  String get photoStepLay =>
      'Lay the part flat inside the squares, in soft light from all round. Hard shadows move edges.';

  @override
  String get photoStepTake =>
      'Take the photo from above, with all the squares in it.';

  @override
  String get photoRulerAcross => 'Ruler, across';

  @override
  String get photoRulerDown => 'Ruler, down';

  @override
  String get photoRulerHelp =>
      'Printers seldom keep to size. Measure the two printed lines and enter what the ruler says.';

  @override
  String get photoEdge => 'Edge darkness';

  @override
  String get photoRound => 'Round sizes to';

  @override
  String get photoLeaveOut => 'Click a hole to leave it out.';

  @override
  String get photoMakePart => 'Make sheet metal part';

  @override
  String get photoPlace => 'Add to drawing';

  @override
  String get photoUnreadable =>
      'This picture can\'t be opened here. Try a JPEG or PNG.';

  @override
  String get photoNoSheet =>
      'The marker sheet wasn\'t found. At least four of its squares must be sharp and in full view.';

  @override
  String get photoNotFlat =>
      'The squares don\'t line up. Lay the sheet flat and take the photo again.';

  @override
  String get photoNoPart =>
      'No part was found on the sheet. Try the edge darkness.';

  @override
  String get photoCutOff =>
      'The part runs over the squares. Use a larger sheet, or move the part to the middle.';

  @override
  String sheetCut(int number) {
    return 'Cut $number';
  }

  @override
  String get scanOpen => 'Open';

  @override
  String get scanUnits => 'Units in the file';

  @override
  String get scanUp => 'Up';

  @override
  String scanSize(String size) {
    return 'Size: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String scanTriangles(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString triangles',
      one: '1 triangle',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'There are too many points, so 1 in $countString is shown.';
  }

  @override
  String get scanCompressed =>
      'Compressed LAZ scans can’t be opened. Export it as LAS.';

  @override
  String get scanEmpty => 'There are no points in it.';

  @override
  String get scanUnreadable =>
      'It is damaged, or not a kind of scan DartCAD knows.';

  @override
  String scanKeepBeside(String files) {
    return 'Keep this scan in the same folder as the drawing: $files';
  }

  @override
  String get ribbonHome => 'Home';

  @override
  String get ribbonInsert => 'Insert';

  @override
  String get ribbonAnnotate => 'Annotate';

  @override
  String get ribbonView => 'View';

  @override
  String get ribbonOutput => 'Output';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Block editor';

  @override
  String get ribbonCollapse => 'Collapse the ribbon';

  @override
  String get ribbonExpand => 'Expand the ribbon';

  @override
  String get ribbonSelection => 'Selection';

  @override
  String get ribbonUtilities => 'Utilities';

  @override
  String get ribbonClipboard => 'Clipboard';

  @override
  String get ribbonMarkup => 'Markup';

  @override
  String get ribbonCombine => 'Combine';

  @override
  String get ribbonEdges => 'Edges';

  @override
  String get ribbonNavigate => 'Navigate';

  @override
  String get ribbonViews2d => '2D views';

  @override
  String get ribbonViewports => 'Viewports';

  @override
  String get toolPolarArray => 'Polar array';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Aligned';

  @override
  String get toolDimOrdinate => 'Ordinate';

  @override
  String get toolDimContinue => 'Continue';

  @override
  String get toolDimBaseline => 'Baseline';

  @override
  String get toolLayerIsolate => 'Isolate layers';

  @override
  String get toolLayerRestore => 'Restore layers';

  @override
  String get toolLayerOff => 'Turn off layers';

  @override
  String get toolCopyClip => 'Copy to clipboard';

  @override
  String get toolList => 'List';

  @override
  String get toolCoordinates => 'Coordinates';

  @override
  String get toolCalculator => 'Calculator';

  @override
  String get toolFind => 'Find';

  @override
  String get toolNewLayout => 'New layout';

  @override
  String get toolModelSpace => 'Model in viewport';

  @override
  String get toolFilletEdge => 'Fillet edge';

  @override
  String get toolChamferEdge => 'Chamfer edge';

  @override
  String get ribbonBends => 'Bends';

  @override
  String get ribbonCutouts => 'Holes and stamps';

  @override
  String get ribbonCustomize => 'Customise the ribbon';

  @override
  String get ribbonCustomizeHint =>
      'Drag tools and sections where you want them, or double-click a tool to add it.';

  @override
  String get ribbonFindTool => 'Find a tool';

  @override
  String get ribbonAdd => 'Add to the ribbon';

  @override
  String get ribbonRemove => 'Remove from the ribbon';

  @override
  String get ribbonLarge => 'Large button';

  @override
  String get ribbonMoveUp => 'Move up';

  @override
  String get ribbonMoveDown => 'Move down';

  @override
  String get ribbonNewTab => 'New tab';

  @override
  String get ribbonNewGroup => 'New section';

  @override
  String get ribbonShowTab => 'Show this tab';

  @override
  String get ribbonHideTab => 'Hide this tab';

  @override
  String get ribbonReset => 'Reset to standard';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sheetAddBead => 'Bead';

  @override
  String sheetBead(int number) {
    return 'Bead $number';
  }

  @override
  String get sheetSection => 'Cross-section';

  @override
  String get sheetSectionRound => 'Round';

  @override
  String get sheetSectionFlat => 'Flat bottom';

  @override
  String get sheetSectionV => 'V-shaped';

  @override
  String get moveToNewWindow => 'Move to new window';

  @override
  String get newWindow => 'New window';

  @override
  String get newView => 'New view of this drawing';

  @override
  String partEditing(String name) {
    return 'Editing $name';
  }

  @override
  String get paperTitle => 'Trace a drawing';

  @override
  String get paperStepTake =>
      'Open a scan, or a photo taken from above with all four corners of the paper in it.';

  @override
  String get paperStepSize =>
      'Choose the paper size, or enter the true length of one line.';

  @override
  String get paperOther => 'Other';

  @override
  String get paperCorners => 'Move corners';

  @override
  String get paperUseCorners => 'Use these corners';

  @override
  String get paperCornersHelp =>
      'Drag each handle near a corner of the paper. It then moves to the paper\'s edge.';

  @override
  String get paperSmooth => 'Smooth wobbly lines';

  @override
  String get paperLetters => 'Keep letters';

  @override
  String get paperLength => 'Length';

  @override
  String get paperDiameter => 'Diameter';

  @override
  String get paperRadius => 'Radius';

  @override
  String get paperSizeHelp =>
      'Click a line and enter its true length to set the scale.';

  @override
  String get paperNoLines => 'No lines were found. Try the edge darkness.';

  @override
  String get sheetAddStiffener => 'Stiffener';

  @override
  String sheetStiffener(int number) {
    return 'Stiffener $number';
  }

  @override
  String get sheetAlongBend => 'Distance along bend';

  @override
  String get sheetStiffenerLength => 'Length of each side';

  @override
  String get ribbonModify3d => 'Modify in 3D';

  @override
  String get ribbonRotateAxis => 'Rotate about line';

  @override
  String get namedSizes => 'Named sizes';

  @override
  String get namedSizesHint =>
      'A size can be a number, a name or a formula, such as width / 2 - 1.5. Change it here and everything that uses it follows.';

  @override
  String get namedSizesFormula => 'Size or formula';

  @override
  String get namedSizesValue => 'Value';

  @override
  String get sheetBendRule => 'Unfold by';

  @override
  String get sheetOtherBends => 'Other bends';

  @override
  String sheetEditBendTable(int count) {
    return 'Edit bend table ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Bends not in the table: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Bends you have measured, for each thickness, inside radius and angle. Radii and angles in between are worked out.';

  @override
  String get importCsv => 'Import CSV…';

  @override
  String get exportCsv => 'Export CSV…';

  @override
  String get sheetBendTableColumns =>
      'The first line has to name the columns: Thickness, Radius, Angle, and K-factor, Allowance or Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Line $line is not a bend.';
  }

  @override
  String get history3d => 'Parts and history';

  @override
  String get historyFilterHint => 'Filter parts and steps';

  @override
  String get historyNone => 'This drawing has no 3D parts.';

  @override
  String get historyNoMatch => 'No part or step matches.';

  @override
  String get historyEditPart => 'Edit part';

  @override
  String get historyHide => 'Hide';

  @override
  String get historyShow => 'Show';

  @override
  String get scanAdd => 'Add a 3D scan';

  @override
  String get scanFileType => '3D scans';

  @override
  String get ribbonScans => '3D scans';

  @override
  String get agents => 'AI agents (MCP)';

  @override
  String get agentsAllow => 'Let agents on this computer use DartCAD';

  @override
  String get agentsAbout =>
      'Only programs on this computer that have the key can connect. DartCAD asks you before an agent replaces a file.';

  @override
  String get agentsConnect =>
      'To connect Claude Code, run this once in a terminal:';

  @override
  String get agentsCopy => 'Copy command';

  @override
  String get agentsNewKey => 'New key';

  @override
  String agentsFailed(String error) {
    return 'Agents can\'t connect: $error';
  }

  @override
  String get agentsReplaceTitle => 'Let the agent replace this file?';

  @override
  String agentsReplaceBody(String path) {
    return 'An agent wants to save over $path. What the file holds now would be lost.';
  }

  @override
  String get viewportOtherView => 'Other view';

  @override
  String get viewportCurrentView => 'Current 3D view';

  @override
  String get viewportsFilter => 'Find a viewport';

  @override
  String get viewportsNone => 'This layout has no viewports yet.';

  @override
  String get viewportsNoMatch => 'No viewport matches.';

  @override
  String get viewportsOnLayout => 'Open a layout to see its viewports.';

  @override
  String get viewportShowAll => 'Show all of the model';

  @override
  String get viewportWorkInside => 'Work inside';

  @override
  String get solidSlant => 'Slant';

  @override
  String get solidSlantDirection => 'Slant direction';

  @override
  String get solidSmooth => 'Smooth sides';

  @override
  String get solidSquareStart => 'Square at the bottom';

  @override
  String get solidSquareEnd => 'Square at the top';

  @override
  String get stepAdd => 'Add a STEP, IGES or SAT file';

  @override
  String get stepFileType => 'STEP, IGES and SAT files';

  @override
  String get blockNameTaken => 'There is already a block with that name.';

  @override
  String get blocksFilter => 'Find a block';

  @override
  String get blocksNoMatch => 'No block matches.';

  @override
  String get blockOptions => 'Block options';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Placed $count times in the drawing',
      one: 'Placed once in the drawing',
      zero: 'Not used in the drawing',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Turn per bend in arcs (°)';

  @override
  String get sheetShellSeam => 'Seam faces (°)';

  @override
  String get sheetShellOutside => 'Outlines are the outer side';

  @override
  String get linksTitle => 'External references';

  @override
  String get linksReload => 'Reload all';

  @override
  String get linkOpen => 'Open file';

  @override
  String get linkFind => 'Find file…';

  @override
  String get linkBind => 'Make part of this drawing';

  @override
  String get linkChanged => 'File has changed';

  @override
  String get linkMissing => 'File not found';

  @override
  String get linkOutside => 'In a folder not opened before: use Find file';

  @override
  String get linkUnreadable => 'File can’t be read';

  @override
  String linksChanged(String names) {
    return 'Files have changed: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Loaded again: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Referenced files not loaded: $names';
  }

  @override
  String get linksShow => 'Show';

  @override
  String get linkSelf => 'A drawing can’t show itself.';

  @override
  String get chamferBy => 'Size by';

  @override
  String get chamferEqual => 'Equal distances';

  @override
  String get chamferTwo => 'Two distances';

  @override
  String get chamferAngle => 'Distance and angle';

  @override
  String get chamferSwap => 'Swap sides';

  @override
  String get chamferSecond => 'Second distance';

  @override
  String get toolThread => 'Thread';

  @override
  String get threadSize => 'Thread size';

  @override
  String get threadPitch => 'Pitch';

  @override
  String get threadWhole => 'Whole length';

  @override
  String get threadRemove => 'Remove thread';

  @override
  String get devTools => 'Developer tools';

  @override
  String sheetBody(int number) {
    return 'Joined solid $number';
  }

  @override
  String get threadNone => 'None';

  @override
  String get solidPulled => 'Pulled face';

  @override
  String get solidPushed => 'Pushed face';

  @override
  String get cutViewOff => 'Stop cutting open';

  @override
  String get shellRemove => 'Fill it again';

  @override
  String get propDensity => 'Density (g/cm³)';

  @override
  String get propWeight => 'Weight (kg)';

  @override
  String get crashTitle => 'DartCAD crashed last time';

  @override
  String get crashQuestion =>
      'Send this note to help fix it? This is everything that gets sent.';

  @override
  String get crashSend => 'Send';

  @override
  String get crashDecline => 'Don\'t send';

  @override
  String get crashSent => 'Crash note sent';

  @override
  String get crashFailure =>
      'The note couldn\'t be sent. Check your connection and try again.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get crashWebTitle => 'DartCAD ran into an error last time';

  @override
  String get saveAsDwg => 'Save as DWG…';

  @override
  String get dwgCheckFile =>
      'Saving as DWG is new. Check the copy in the CAD program you plan to use before you rely on it.';

  @override
  String get dwgInUse => 'This file is open';

  @override
  String get dwgChooseAnother => 'Choose another name';

  @override
  String get dwgTransparency => 'Objects and layers that lose transparency';

  @override
  String get dwgClip => 'Clip boundaries';

  @override
  String get dwgLinks => 'Links between objects';

  @override
  String get dwgPartEdits => 'The copy will not include all part edits.';

  @override
  String get dwgOtherData =>
      'Data stored by other programs that DartCAD doesn\'t show';

  @override
  String get dwgCopyTitle => 'Save a DWG copy?';

  @override
  String get dwgNearestColor =>
      'Colours changed to the nearest of 255 standard colours';

  @override
  String get dwgRenamed => 'Renamed items';

  @override
  String get dwgViewportLayers => 'Viewport layer settings';

  @override
  String get dwgSolidEdges => '3D solids kept as edges only';

  @override
  String get dwgSolidFaces => 'Faces of 3D solids';

  @override
  String dwgCheckLinks(String names) {
    return 'Could not verify these reference paths in the copy\n$names';
  }
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class AppLocalizationsEnGb extends AppLocalizationsEn {
  AppLocalizationsEnGb() : super('en_GB');

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'View and edit DWG, DXF and DGN drawings';

  @override
  String get openDrawing => 'Open drawing';

  @override
  String get newDrawing => 'New drawing';

  @override
  String get sampleModel => 'Sample model';

  @override
  String dropHint(String shortcut) {
    return 'or drop a file here · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 and V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recent';

  @override
  String get clearRecent => 'Clear';

  @override
  String get removeFromList => 'Remove from list';

  @override
  String get cancel => 'Cancel';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Close';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String discardBody(String name) {
    return '$name has changes that haven\'t been saved.';
  }

  @override
  String get discard => 'Discard';

  @override
  String overwriteTitle(String name) {
    return 'Overwrite $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Will be removed from the file: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Will be saved in a simpler form: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Parts of this file could not be read and will be lost.';

  @override
  String dgnUnsaved(String items) {
    return 'Changes that can\'t be saved as DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Saving as DGN is new. Check the saved file in MicroStation before you rely on it.';

  @override
  String get saveCopy => 'Save a copy…';

  @override
  String get overwrite => 'Overwrite';

  @override
  String get untitled => 'Untitled';

  @override
  String get drawing => 'Drawing';

  @override
  String get dxfFileType => 'DXF drawing';

  @override
  String get dgnFileType => 'DGN drawing';

  @override
  String get drawingsFileType => 'Drawings';

  @override
  String couldNotSave(String name, String error) {
    return 'Could not save $name: $error';
  }

  @override
  String saved(String name) {
    return 'Saved $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Could not open the file picker: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Could not read $name. It may have been moved or deleted.';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Parts of this drawing could not be read ($countString errors). See drawing info.',
      one: 'Parts of this drawing could not be read (1 error). See drawing info.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'Not a DWG, DXF, DGN, STEP, IGES, SAT or PDF file';

  @override
  String couldNotRead(String name, String error) {
    return 'Could not read $name: $error';
  }

  @override
  String opening(String name) {
    return 'Opening $name…';
  }

  @override
  String get dropToOpen =>
      'Drop a DWG, DXF, DGN, STEP, IGES, SAT or PDF file to open it';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Dismiss';

  @override
  String repeatCommand(String command) {
    return 'Repeat $command';
  }

  @override
  String get undo => 'Undo';

  @override
  String undoNamed(String label) {
    return 'Undo $label';
  }

  @override
  String get redo => 'Redo';

  @override
  String redoNamed(String label) {
    return 'Redo $label';
  }

  @override
  String get deselectAll => 'Deselect all';

  @override
  String get selectAll => 'Select all';

  @override
  String get undoPaste => 'Paste';

  @override
  String get propertiesTab => 'Properties';

  @override
  String get layersTab => 'Layers';

  @override
  String get zoomOut => 'Zoom out (−)';

  @override
  String get zoomIn => 'Zoom in (+)';

  @override
  String get zoomExtentsHome => 'Zoom extents (Home)';

  @override
  String get zoomExtents => 'Zoom extents';

  @override
  String get zoomSelection => 'Zoom to selection';

  @override
  String get propertiesAndLayers => 'Properties and layers';

  @override
  String get fileMenu => 'File';

  @override
  String get openFile => 'Open…';

  @override
  String get save => 'Save';

  @override
  String get saveAsDxf => 'Save as DXF…';

  @override
  String get saveAsDgn => 'Save as DGN…';

  @override
  String get addShxFonts => 'Add fonts…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString fonts added',
      one: '1 font added',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'None of those files is a font';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get toolSelect => 'Select';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom to box (Z)';

  @override
  String get toolMeasure => 'Measure (DI)';

  @override
  String get showLineweights => 'Show lineweights';

  @override
  String get darkBackground => 'Dark background';

  @override
  String get backgroundColors => 'Background colours';

  @override
  String get colorTypedHint =>
      'Pick a colour, or type one such as #F5F0E1 or 245,240,225. Drawings and prints don\'t change.';

  @override
  String get colorBlack => 'Black';

  @override
  String get colorCream => 'Cream';

  @override
  String get displayMenu => 'Display';

  @override
  String get drawingInfo => 'Drawing info';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Drawing info ($countString reader messages)',
      one: 'Drawing info (1 reader message)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Draw and modify';

  @override
  String get paletteDraw => 'Draw';

  @override
  String get paletteModify => 'Modify';

  @override
  String get hintDragZoomBox => 'Drag a box to zoom to it';

  @override
  String get hintMeasureFirstClick =>
      'Click the first point · snaps to vertices';

  @override
  String get hintMeasureFirstTap => 'Tap the first point · snaps to vertices';

  @override
  String get hintMeasureSecondClick => 'Click the second point';

  @override
  String get hintMeasureSecondTap => 'Tap the second point';

  @override
  String get doneEsc => 'Done (Esc)';

  @override
  String statusLayers(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$visibleString/$totalString layers',
      one: '$visibleString/1 layer',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selected';
  }

  @override
  String get statusGrid => 'GRID';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Grid display (F7)';

  @override
  String get statusSnapTooltip => 'Snap to grid (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Polar tracking, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Object snap (F3)';

  @override
  String get statusOrthoTooltip => 'Ortho mode (F8)';

  @override
  String get typeACommand => 'Type a command';

  @override
  String get typeAValue => 'Type a value';

  @override
  String get valueHint => 'Value, x,y or @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Version';

  @override
  String get infoUnits => 'Units';

  @override
  String get infoModelEntities => 'Model entities';

  @override
  String get infoLayers => 'Layers';

  @override
  String get infoBlocks => 'Blocks';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'None';

  @override
  String get unitsNotSet => 'Not set';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inches',
      'feet': 'Feet',
      'miles': 'Miles',
      'millimeters': 'Millimetres',
      'centimeters': 'Centimetres',
      'meters': 'Metres',
      'kilometers': 'Kilometres',
      'other': 'Unitless',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Read without problems.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Reader messages ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…and $countString more';
  }

  @override
  String get noSelection => 'No selection';

  @override
  String get currentLayer => 'Current layer';

  @override
  String get selectionHelp =>
      'Select objects to see and change their properties. Click to pick, drag left-to-right for a window or right-to-left for a crossing selection.';

  @override
  String selectionOfType(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type ($countString)';
  }

  @override
  String selectionAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'General';

  @override
  String get sectionGeometry => 'Geometry';

  @override
  String get sectionAttributes => 'Attributes';

  @override
  String get propLayer => 'Layer';

  @override
  String get propColor => 'Colour';

  @override
  String get propLinetype => 'Linetype';

  @override
  String get propLineweight => 'Lineweight';

  @override
  String get varies => '*VARIES*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Start X';

  @override
  String get propStartY => 'Start Y';

  @override
  String get propEndX => 'End X';

  @override
  String get propEndY => 'End Y';

  @override
  String get propLength => 'Length';

  @override
  String get propAngle => 'Angle';

  @override
  String get propCenterX => 'Centre X';

  @override
  String get propCenterY => 'Centre Y';

  @override
  String get propRadius => 'Radius';

  @override
  String get propDiameter => 'Diameter';

  @override
  String get propCircumference => 'Circumference';

  @override
  String get propArea => 'Area';

  @override
  String get propStartAngle => 'Start angle';

  @override
  String get propEndAngle => 'End angle';

  @override
  String get propArcLength => 'Arc length';

  @override
  String get propVertices => 'Vertices';

  @override
  String get propClosed => 'Closed';

  @override
  String get propGlobalWidth => 'Global width';

  @override
  String get propContents => 'Contents';

  @override
  String get propHeight => 'Height';

  @override
  String get propRotation => 'Rotation';

  @override
  String get propPosition => 'Position';

  @override
  String get propName => 'Name';

  @override
  String get propScale => 'Scale';

  @override
  String get propScaleX => 'Scale X';

  @override
  String get propScaleY => 'Scale Y';

  @override
  String get propAttribute => 'Attribute';

  @override
  String get propTag => 'Tag';

  @override
  String get propPrompt => 'Prompt';

  @override
  String get propDefault => 'Default';

  @override
  String get propInvisible => 'Invisible';

  @override
  String get propConstant => 'Constant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Extents min';

  @override
  String get propExtentsMax => 'Extents max';

  @override
  String get editText => 'Edit text';

  @override
  String get editAttributes => 'Edit attributes';

  @override
  String get editDefinition => 'Edit attribute definition';

  @override
  String hintEditingBlock(String name) {
    return 'Editing block $name. Changes show everywhere it is placed.';
  }

  @override
  String get closeBlock => 'Close block';

  @override
  String get attributesNeedBlock => 'Select a block that has attributes first.';

  @override
  String get editNeedsText => 'Select a text first.';

  @override
  String get cut => 'Cut';

  @override
  String get sheetMetal => 'Sheet metal';

  @override
  String get sheetNeedsOutline =>
      'Select a closed outline first. Closed shapes inside it become holes.';

  @override
  String get sheetPart => 'Part';

  @override
  String get sheetThickness => 'Thickness';

  @override
  String get sheetBendRadius => 'Bend radius';

  @override
  String get sheetKFactor => 'K-factor';

  @override
  String get sheetAddFlange => 'Add flange';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flange $numberString';
  }

  @override
  String get sheetDirection => 'Direction';

  @override
  String get sheetUp => 'Up';

  @override
  String get sheetDown => 'Down';

  @override
  String get sheetBendOutside => 'Bend outside';

  @override
  String get sheetMaterialOutside => 'Material outside';

  @override
  String get sheetMaterialInside => 'Material inside';

  @override
  String get sheetStartInset => 'Start inset';

  @override
  String get sheetEndInset => 'End inset';

  @override
  String get sheetRelief => 'Bend relief';

  @override
  String get sheetReliefNone => 'None';

  @override
  String get sheetReliefRectangular => 'Rectangular';

  @override
  String get sheetReliefRound => 'Rounded';

  @override
  String get sheetUnbend => 'Unbend';

  @override
  String get sheetFlat => 'Flat';

  @override
  String get sheetFolded => 'Folded';

  @override
  String get sheetFlatPattern => 'Flat pattern';

  @override
  String get sheetFlatSize => 'Size';

  @override
  String get sheetBendTable => 'Bend table';

  @override
  String get sheetAllowance => 'Allowance';

  @override
  String get sheetDeduction => 'Deduction';

  @override
  String get sheetProblemOverlap => 'Flanges overlap in the flat pattern.';

  @override
  String get sheetProblemHoleOutside => 'A hole reaches past the edge.';

  @override
  String get sheetProblemHoleNearBend =>
      'A hole is close enough to a bend to distort.';

  @override
  String get sheetSquared =>
      'The walls of this part meet at a slant through the sheet. Here they are cut square, as wide as their inner side.';

  @override
  String sheetCantMake(String reason) {
    return 'That can\'t be made: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Top';

  @override
  String get sheetViewFront => 'Front';

  @override
  String get sheetViewRight => 'Right';

  @override
  String get sheetOpenPart => 'Open part…';

  @override
  String get sheetPlaceFlat => 'Place flat pattern in drawing';

  @override
  String get sheetExportStl => 'Export folded part (STL)…';

  @override
  String get sheetPartFileType => 'Sheet metal parts';

  @override
  String get exportPdf => 'Export as PDF…';

  @override
  String get print => 'Print…';

  @override
  String get exportPdfTitle => 'Export as PDF';

  @override
  String get printTitle => 'Print';

  @override
  String get exportButton => 'Export';

  @override
  String get printPreview => 'Preview';

  @override
  String get pdfSheets => 'Sheets';

  @override
  String get pdfPaper => 'Paper size';

  @override
  String get pdfPaperFromDrawing => 'From the drawing';

  @override
  String get pdfPaperFit => 'The drawing is scaled to fit the paper.';

  @override
  String get pdfColors => 'Colours';

  @override
  String get pdfColorsDrawn => 'As drawn';

  @override
  String get pdfColorsGray => 'Greyscale';

  @override
  String get pdfColorsBlack => 'All black';

  @override
  String get pdfFileType => 'PDF document';

  @override
  String get preparingPdf => 'Preparing the PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'These characters could not be included and show as ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Images left out: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Could not print: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Add hem';

  @override
  String get sheetStartMiter => 'Start mitre';

  @override
  String get sheetEndMiter => 'End mitre';

  @override
  String get sheetReliefWidth => 'Relief width';

  @override
  String get sheetReliefDepth => 'Relief depth';

  @override
  String get sheetMeasure => 'Length from';

  @override
  String get sheetMeasureOutside => 'Outside faces';

  @override
  String get sheetMeasureTangent => 'End of bend';

  @override
  String get sheetMeasureInside => 'Inside faces';

  @override
  String get sheetBendOffset => 'Offset';

  @override
  String get sheetEdgeOptions => 'Edge options';

  @override
  String get sheetRadiusType => 'Radius type';

  @override
  String get sheetRadiusInside => 'Inside';

  @override
  String get sheetRadiusOutside => 'Outside';

  @override
  String get sheetAngleType => 'Angle type';

  @override
  String get sheetAngleBend => 'Bend';

  @override
  String get sheetAngleIncluded => 'Included';

  @override
  String get sheetBendTangent => 'Tangent';

  @override
  String get sheetStartExtension => 'Start extension';

  @override
  String get sheetEndExtension => 'End extension';

  @override
  String get sheetAsPart => 'As the part';

  @override
  String get sheetAddEdge => 'Bend another edge';

  @override
  String sheetHole(int number) {
    return 'Hole $number';
  }

  @override
  String get sheetRoundHole => 'Round hole';

  @override
  String get sheetRectangularHole => 'Rectangular hole';

  @override
  String get sheetWidth => 'Width';

  @override
  String get sheetStartCorner => 'Start corner';

  @override
  String get sheetEndCorner => 'End corner';

  @override
  String get sheetCornerOpen => 'Open';

  @override
  String get sheetCornerMeet => 'Edges meet';

  @override
  String get sheetCornerCovers => 'Covers the other';

  @override
  String get sheetCornerCovered => 'Covered by the other';

  @override
  String get sheetGap => 'Gap';

  @override
  String get sheetCloseCorners => 'Close corners';

  @override
  String get propWidth => 'Width';

  @override
  String get propViewLocked => 'View locked';

  @override
  String get propViewOn => 'On';

  @override
  String get propFrozenLayers => 'Frozen layers';

  @override
  String statusHidden(int count) {
    return '$count hidden';
  }

  @override
  String get solids => 'Solids';

  @override
  String get solidAdd => 'Add';

  @override
  String get solidBox => 'Box';

  @override
  String get solidWedge => 'Wedge';

  @override
  String get solidCylinder => 'Cylinder';

  @override
  String get solidCone => 'Cone';

  @override
  String get solidSphere => 'Sphere';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Extrusion';

  @override
  String get solidRevolution => 'Revolution';

  @override
  String get solidExtrude => 'Extrude outline';

  @override
  String get solidRevolve => 'Revolve outline';

  @override
  String get solidOutlineHint =>
      'To extrude or revolve, select closed outlines in the drawing first. A single line selected with them is the axis to revolve about.';

  @override
  String get solidTopRadius => 'Top radius';

  @override
  String get solidTubeRadius => 'Tube radius';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Delete solid';

  @override
  String get solidOpen => 'Open solids…';

  @override
  String get solidExportStep => 'Export STEP…';

  @override
  String get solidExportStl => 'Export STL…';

  @override
  String get solidNeedsOutline => 'Select a closed outline first.';

  @override
  String get statusTrack => 'TRACK';

  @override
  String get statusTrackTooltip => 'Object snap tracking (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Right-click for settings';
  }

  @override
  String get viewportLeave => 'Back to the sheet';

  @override
  String get textStyles => 'Text styles';

  @override
  String get textStyle => 'Text style';

  @override
  String get textStyleEdit => 'Edit text styles';

  @override
  String get propFont => 'Font';

  @override
  String get fontDefault => 'Default font';

  @override
  String get fontsOfComputer => 'Use this computer’s fonts…';

  @override
  String get fontBold => 'Bold';

  @override
  String get fontItalic => 'Italic';

  @override
  String get textFixedHeight => 'Fixed height (0: ask)';

  @override
  String get textWidthFactor => 'Width factor';

  @override
  String get textSlant => 'Slant (°)';

  @override
  String get dimStyles => 'Dimension styles';

  @override
  String get dimStyle => 'Dimension style';

  @override
  String get dimStyleAuto => 'Automatic';

  @override
  String get dimStyleNew => 'New style';

  @override
  String get dimStyleTaken => 'There is already a style with that name.';

  @override
  String get dimStyleEdit => 'Edit dimension styles';

  @override
  String get dimTextHeight => 'Text height';

  @override
  String get dimArrowSize => 'Arrow size';

  @override
  String get dimDecimals => 'Decimals';

  @override
  String get dimTrailingZeros => 'Show trailing zeros';

  @override
  String get dimScale => 'Overall scale';

  @override
  String get dimFactor => 'Measurement factor';

  @override
  String get dimPrefix => 'Prefix';

  @override
  String get dimSuffix => 'Suffix';

  @override
  String get dimArrowheads => 'Arrowheads';

  @override
  String get dimArrow => 'Arrow';

  @override
  String get dimTick => 'Tick';

  @override
  String get dimTextPlace => 'Text position';

  @override
  String get dimTextAbove => 'Above the line';

  @override
  String get dimTextInLine => 'In the line';

  @override
  String get dimTextBelow => 'Below the line';

  @override
  String get dimTextTurn => 'Text direction';

  @override
  String get dimTextAlong => 'Along the line';

  @override
  String get dimTextLevel => 'Level';

  @override
  String get dimLineGap => 'Gap from object';

  @override
  String get dimLinePast => 'Extension past line';

  @override
  String get sheetAddJog => 'Add jog';

  @override
  String sheetJog(int number) {
    return 'Jog $number';
  }

  @override
  String get sheetJogKeeps => 'Keeps size';

  @override
  String get sheetJogAdds => 'Adds size';

  @override
  String get sheetRoundStamp => 'Round stamp';

  @override
  String get sheetRectangularStamp => 'Rectangular stamp';

  @override
  String get sheetAddLouvre => 'Louvre';

  @override
  String sheetStamp(int number) {
    return 'Stamp $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Louvre $number';
  }

  @override
  String get sheetDepth => 'Depth';

  @override
  String get sheetCornerRadius => 'Corner radius';

  @override
  String get sheetOpenBottom => 'Open bottom';

  @override
  String get sheetMakeStamp => 'Make it a stamp';

  @override
  String get sheetDeleteForm => 'Delete';

  @override
  String get sheetProblemFormNoRoom =>
      'A stamp, louvre or bead is too close to an edge, a bend, a hole or another one.';

  @override
  String get paperPortrait => 'Portrait';

  @override
  String get paperLandscape => 'Landscape';

  @override
  String get solidUnion => 'Union';

  @override
  String get solidSubtraction => 'Subtraction';

  @override
  String get solidIntersection => 'Intersection';

  @override
  String get solidPickOther => 'Click the solid to combine it with.';

  @override
  String get solidPickTool => 'Click the solid to cut away.';

  @override
  String get solidSeparate => 'Separate';

  @override
  String get solidPickEdges => 'Click edges in the view first.';

  @override
  String get solidRestoreEdges => 'Restore edges';

  @override
  String get view3d => '3D view';

  @override
  String get backToPlan => 'Back to plan';

  @override
  String get viewFrom => 'View from';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get styleWireframe => 'Wireframe';

  @override
  String get styleHidden => 'Hidden';

  @override
  String get styleShaded => 'Shaded';

  @override
  String get styleShadedWithEdges => 'Shaded with edges';

  @override
  String get importPdf => 'Import PDF…';

  @override
  String get importPdfAsDrawing => 'Import as drawing…';

  @override
  String get importPdfTitle => 'Import PDF';

  @override
  String get importButton => 'Import';

  @override
  String get importPdfPages => 'Pages';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'This page ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All $countString pages';
  }

  @override
  String get importPdfScale => 'Scale';

  @override
  String get importPdfScaleHelp =>
      'The scale printed on the sheet, so that lengths come out at their real size.';

  @override
  String get importPdfScaleFound => 'Found in the PDF.';

  @override
  String get importPdfInto => 'Import into';

  @override
  String get importPdfInclude => 'Include';

  @override
  String get importPdfText => 'Text';

  @override
  String get importPdfFills => 'Filled areas';

  @override
  String get importPdfPictures => 'Pictures';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects imported from $name',
      one: '1 object imported from $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'This is a scan or a picture, so its lines can\'t be edited one by one.';

  @override
  String importPdfLeftOut(String items) {
    return 'Left out: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Nothing to import was found in $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name is protected with a password, so it can\'t be opened';
  }

  @override
  String picturesNotSaved(String files) {
    return 'These pictures from the PDF aren\'t in the file: $files';
  }

  @override
  String get sketch => 'Sketch';

  @override
  String get sketchEdit => 'Edit sketch';

  @override
  String get sketchFinish => 'Finish';

  @override
  String get sketchConflict =>
      'That can\'t hold together with the other constraints and dimensions.';

  @override
  String get sketchNeedless =>
      'The sketch already does that, so it isn\'t needed.';

  @override
  String get sketchHintSelect =>
      'Click lines and points to constrain them, or drag them. Shift adds to the selection.';

  @override
  String get sketchHintLine =>
      'Click where each line starts and ends. Esc stops.';

  @override
  String get sketchHintRectangle => 'Click two opposite corners.';

  @override
  String get sketchHintCircle =>
      'Click the centre, then a point on the circle.';

  @override
  String get sketchHintArc => 'Click both ends of the arc, then a point on it.';

  @override
  String get sketchHintFillet =>
      'Click a corner between two lines to round it.';

  @override
  String get sketchHintDimension =>
      'Click a line, a circle, or two things, then where the dimension goes.';

  @override
  String get sketchCoincident => 'Coincident';

  @override
  String get sketchParallel => 'Parallel';

  @override
  String get sketchCollinear => 'Collinear';

  @override
  String get sketchEqual => 'Equal';

  @override
  String get sketchSymmetric => 'Symmetric';

  @override
  String get sketchConcentric => 'Concentric';

  @override
  String get sketchFixed => 'Fixed';

  @override
  String get sketchConstruction => 'Construction';

  @override
  String get sketchConstraints => 'Constraints';

  @override
  String get sketchPickFirst =>
      'Select lines, circles or points to constrain them.';

  @override
  String get sketchDimensions => 'Dimensions';

  @override
  String get sketchDefined => 'Fully defined';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sizes or positions still open',
      one: '1 size or position still open',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Fit to the paper';

  @override
  String get pdfScaleHelp => 'For the model. Layouts keep their own scale.';

  @override
  String get pdfCutOff =>
      'The drawing is bigger than the paper at this scale, so its edges are cut off.';

  @override
  String get pdfArea => 'Part of the model';

  @override
  String get pdfAreaAll => 'Everything';

  @override
  String get pdfAreaView => 'What the window shows';

  @override
  String get workshopDrawing => 'Workshop drawing';

  @override
  String get workshopDrawingMenu => 'Make workshop drawing…';

  @override
  String get workshopTitle => 'Title';

  @override
  String get workshopNumber => 'Drawing number';

  @override
  String get workshopRevision => 'Revision';

  @override
  String get workshopMaterial => 'Material';

  @override
  String get workshopFinish => 'Finish';

  @override
  String get workshopDrawnBy => 'Drawn by';

  @override
  String get workshopDate => 'Date';

  @override
  String get workshopHidden => 'Hidden lines';

  @override
  String get workshopTangent => 'Lines where bends start';

  @override
  String get workshopSection => 'Section view';

  @override
  String workshopSectionName(String letters) {
    return 'Section $letters';
  }

  @override
  String get workshopIsometric => 'Isometric';

  @override
  String get workshopBend => 'Bend';

  @override
  String get workshopSheet => 'Sheet';

  @override
  String get sketchHintTrim =>
      'Click the piece of a line, arc or circle to cut away.';

  @override
  String get viewPerspective => 'Perspective';

  @override
  String get sketchHintNew =>
      'Draw a closed outline for a plate, or the open side view of a part to fold it from.';

  @override
  String get sheetProfile => 'Profile';

  @override
  String get sheetEditProfile => 'Edit profile';

  @override
  String get sheetProfileFlip => 'Sheet on the other side of the line';

  @override
  String get sheetProfileDrives => 'The profile sets its length and bend.';

  @override
  String get assembly => 'Assembly';

  @override
  String assemblyPart(int number) {
    return 'Part $number';
  }

  @override
  String get assemblyNoParts => 'There are no 3D parts in this drawing.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts',
      one: '1 part',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Select';

  @override
  String get assemblyDrag => 'Drag';

  @override
  String get assemblyFit => 'Fit';

  @override
  String get assemblySelectHint =>
      'Click parts to select them. Hold Shift to add more.';

  @override
  String get assemblyDragHint =>
      'Drag a part to slide it along the face you take it by.';

  @override
  String get assemblyFitFirst =>
      'Click a face, hole or edge on the part to move.';

  @override
  String assemblyFitSecond(String part) {
    return 'Click where it goes on another part. $part will move.';
  }

  @override
  String get assemblyRefused =>
      'That can\'t be done together with the fits before it.';

  @override
  String get assemblyDistance => 'Distance between';

  @override
  String get assemblyFlip => 'Flip';

  @override
  String get assemblyNoneSelected => 'No parts selected';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parts selected',
      one: '1 part selected',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Move';

  @override
  String get assemblyAngle => 'Angle';

  @override
  String assemblyTurn(String axis) {
    return 'Turn about $axis';
  }

  @override
  String get assemblyTurned => 'Turn';

  @override
  String get assemblyCopies => 'Copies in a row';

  @override
  String get assemblyCount => 'Number of copies';

  @override
  String get assemblySpacing => 'Spacing';

  @override
  String get assemblyCopy => 'Copy';

  @override
  String get assemblyCheck => 'Check';

  @override
  String get assemblyClashes => 'Check for clashes';

  @override
  String get assemblyNoClash => 'No parts overlap.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pairs of parts overlap',
      one: '1 pair of parts overlaps',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parts have gaps in their surface, so the check is not certain for them.',
      one:
          '1 part has gaps in its surface, so the check is not certain for it.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'At least $depth deep';
  }

  @override
  String get assemblyPartsList => 'Parts list';

  @override
  String get assemblyItem => 'Item';

  @override
  String get assemblyName => 'Name';

  @override
  String get assemblyQuantity => 'Quantity';

  @override
  String get assemblySize => 'Overall size';

  @override
  String get assemblyCopyList => 'Copy as text';

  @override
  String get lasercutMenu => 'Make lasercut file…';

  @override
  String get lasercutFile => 'Lasercut file';

  @override
  String get lasercutQuantity => 'Quantity';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solids are left out: they aren\'t bent from one sheet.',
      one: '1 solid is left out: it isn\'t bent from one sheet.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'There is no sheet metal part to cut here. Select one, or go to the drawing that has the 3D part.';

  @override
  String get visualStyle => 'Visual style';

  @override
  String get styleRealistic => 'Realistic';

  @override
  String get styleConceptual => 'Conceptual';

  @override
  String get styleShadesOfGray => 'Shades of grey';

  @override
  String get styleXRay => 'X-ray';

  @override
  String get styleSketchy => 'Sketchy';

  @override
  String get styleNeedsViewport => 'Select a viewport first.';

  @override
  String get editPart => 'Edit part';

  @override
  String get turnOffLayer => 'Turn off';

  @override
  String get sheetNewPart => 'New part';

  @override
  String get sheetHistory => 'History';

  @override
  String get sheetExport => 'Export';

  @override
  String get sheetClickEdge => 'Click an edge of the part.';

  @override
  String get sheetRename => 'Rename';

  @override
  String get sheetRollBack => 'Roll back to here';

  @override
  String get sheetShowWhole => 'Show the whole part';

  @override
  String get sheetLeaveOut => 'Suppress';

  @override
  String get sheetPutBack => 'Unsuppress';

  @override
  String get sheetFeatureMenu => 'Options';

  @override
  String get sheetOtherStep => 'Can\'t be changed here';

  @override
  String get snapNextPoint => 'Snap for next point';

  @override
  String get copyHistory => 'Copy history';

  @override
  String get solidFaceAdd => 'Add on face';

  @override
  String get solidFaceCut => 'Cut from face';

  @override
  String get solidPickFace => 'Click a flat face to sketch on it.';

  @override
  String get solidFaceGone =>
      'The face this was sketched on is gone, so it stays where it was.';

  @override
  String get solidSketchHint => 'Draw one or more closed outlines.';

  @override
  String get closeTab => 'Close tab';

  @override
  String get closeOtherTabs => 'Close other tabs';

  @override
  String get closeTabsToRight => 'Close tabs to the right';

  @override
  String get closeAllTabs => 'Close all tabs';

  @override
  String get sortTabsByName => 'Sort tabs by name';

  @override
  String get viewAllTabs => 'View all tabs';

  @override
  String get openTabs => 'Open tabs';

  @override
  String get tabs => 'Tabs';

  @override
  String get selectTabs => 'Select tabs';

  @override
  String get searchTabs => 'Search tabs';

  @override
  String get clearTabSearch => 'Clear search';

  @override
  String get noMatchingTabs => 'No matching tabs';

  @override
  String get closeSelectedTabs => 'Close selected';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString open';
  }

  @override
  String get saveCopies => 'Save copies';

  @override
  String get saveChangesTitle => 'Save changes?';

  @override
  String get dontSave => 'Don\'t save';

  @override
  String get saveAll => 'Save all';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documents have unsaved changes.',
      one: 'A document has unsaved changes.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Show in folder';

  @override
  String get couldNotShowInFolder => 'Could not show the file in its folder.';

  @override
  String get sheetAddBend => 'Add bend';

  @override
  String sheetBend(int number) {
    return 'Bend $number';
  }

  @override
  String get sheetFromEdge => 'Distance from edge';

  @override
  String get partFinishTip => 'Put the part in the drawing and go back';

  @override
  String get partSaveFile => 'Save to a part file…';

  @override
  String get dockLeft => 'Dock left';

  @override
  String get dockRight => 'Dock right';

  @override
  String get dockTop => 'Dock at top';

  @override
  String get dockBottom => 'Dock at bottom';

  @override
  String get dockFloat => 'Float';

  @override
  String get dockCollapse => 'Collapse';

  @override
  String get dockExpand => 'Expand';

  @override
  String get dockReset => 'Reset panel layout';

  @override
  String get panels => 'Panels';

  @override
  String get commandLinePanel => 'Command line';

  @override
  String get solidThroughAll => 'Through all';

  @override
  String get assemblyFits => 'Fits';

  @override
  String get assemblyRemoveFit => 'Remove fit';

  @override
  String get assemblyFixed => 'Fixed in place';

  @override
  String get photoTitle => 'Trace a photo';

  @override
  String get photoSheet => 'Marker sheet';

  @override
  String get photoFile => 'Photo';

  @override
  String get photoStepPrint => 'Print the marker sheet at full size.';

  @override
  String get photoStepLay =>
      'Lay the part flat inside the squares, in soft light from all round. Hard shadows move edges.';

  @override
  String get photoStepTake =>
      'Take the photo from above, with all the squares in it.';

  @override
  String get photoRulerAcross => 'Ruler, across';

  @override
  String get photoRulerDown => 'Ruler, down';

  @override
  String get photoRulerHelp =>
      'Printers seldom keep to size. Measure the two printed lines and enter what the ruler says.';

  @override
  String get photoEdge => 'Edge darkness';

  @override
  String get photoRound => 'Round sizes to';

  @override
  String get photoLeaveOut => 'Click a hole to leave it out.';

  @override
  String get photoMakePart => 'Make sheet metal part';

  @override
  String get photoPlace => 'Add to drawing';

  @override
  String get photoUnreadable =>
      'This picture can\'t be opened here. Try a JPEG or PNG.';

  @override
  String get photoNoSheet =>
      'The marker sheet wasn\'t found. At least four of its squares must be sharp and in full view.';

  @override
  String get photoNotFlat =>
      'The squares don\'t line up. Lay the sheet flat and take the photo again.';

  @override
  String get photoNoPart =>
      'No part was found on the sheet. Try the edge darkness.';

  @override
  String get photoCutOff =>
      'The part runs over the squares. Use a larger sheet, or move the part to the middle.';

  @override
  String sheetCut(int number) {
    return 'Cut $number';
  }

  @override
  String get scanOpen => 'Open';

  @override
  String get scanUnits => 'Units in the file';

  @override
  String get scanUp => 'Up';

  @override
  String scanSize(String size) {
    return 'Size: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String scanTriangles(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString triangles',
      one: '1 triangle',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'There are too many points, so 1 in $countString is shown.';
  }

  @override
  String get scanCompressed =>
      'Compressed LAZ scans can’t be opened. Export it as LAS.';

  @override
  String get scanEmpty => 'There are no points in it.';

  @override
  String get scanUnreadable =>
      'It is damaged, or not a kind of scan DartCAD knows.';

  @override
  String scanKeepBeside(String files) {
    return 'Keep this scan in the same folder as the drawing: $files';
  }

  @override
  String get ribbonHome => 'Home';

  @override
  String get ribbonInsert => 'Insert';

  @override
  String get ribbonAnnotate => 'Annotate';

  @override
  String get ribbonView => 'View';

  @override
  String get ribbonOutput => 'Output';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Block editor';

  @override
  String get ribbonCollapse => 'Collapse the ribbon';

  @override
  String get ribbonExpand => 'Expand the ribbon';

  @override
  String get ribbonSelection => 'Selection';

  @override
  String get ribbonUtilities => 'Utilities';

  @override
  String get ribbonClipboard => 'Clipboard';

  @override
  String get ribbonMarkup => 'Markup';

  @override
  String get ribbonCombine => 'Combine';

  @override
  String get ribbonEdges => 'Edges';

  @override
  String get ribbonNavigate => 'Navigate';

  @override
  String get ribbonViews2d => '2D views';

  @override
  String get ribbonViewports => 'Viewports';

  @override
  String get toolPolarArray => 'Polar array';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Aligned';

  @override
  String get toolDimOrdinate => 'Ordinate';

  @override
  String get toolDimContinue => 'Continue';

  @override
  String get toolDimBaseline => 'Baseline';

  @override
  String get toolLayerIsolate => 'Isolate layers';

  @override
  String get toolLayerRestore => 'Restore layers';

  @override
  String get toolLayerOff => 'Turn off layers';

  @override
  String get toolCopyClip => 'Copy to clipboard';

  @override
  String get toolList => 'List';

  @override
  String get toolCoordinates => 'Coordinates';

  @override
  String get toolCalculator => 'Calculator';

  @override
  String get toolFind => 'Find';

  @override
  String get toolNewLayout => 'New layout';

  @override
  String get toolModelSpace => 'Model in viewport';

  @override
  String get toolFilletEdge => 'Fillet edge';

  @override
  String get toolChamferEdge => 'Chamfer edge';

  @override
  String get ribbonBends => 'Bends';

  @override
  String get ribbonCutouts => 'Holes and stamps';

  @override
  String get ribbonCustomize => 'Customise the ribbon';

  @override
  String get ribbonCustomizeHint =>
      'Drag tools and sections where you want them, or double-click a tool to add it.';

  @override
  String get ribbonFindTool => 'Find a tool';

  @override
  String get ribbonAdd => 'Add to the ribbon';

  @override
  String get ribbonRemove => 'Remove from the ribbon';

  @override
  String get ribbonLarge => 'Large button';

  @override
  String get ribbonMoveUp => 'Move up';

  @override
  String get ribbonMoveDown => 'Move down';

  @override
  String get ribbonNewTab => 'New tab';

  @override
  String get ribbonNewGroup => 'New section';

  @override
  String get ribbonShowTab => 'Show this tab';

  @override
  String get ribbonHideTab => 'Hide this tab';

  @override
  String get ribbonReset => 'Reset to standard';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get sheetAddBead => 'Bead';

  @override
  String sheetBead(int number) {
    return 'Bead $number';
  }

  @override
  String get sheetSection => 'Cross-section';

  @override
  String get sheetSectionRound => 'Round';

  @override
  String get sheetSectionFlat => 'Flat bottom';

  @override
  String get sheetSectionV => 'V-shaped';

  @override
  String get moveToNewWindow => 'Move to new window';

  @override
  String get newWindow => 'New window';

  @override
  String get newView => 'New view of this drawing';

  @override
  String partEditing(String name) {
    return 'Editing $name';
  }

  @override
  String get paperTitle => 'Trace a drawing';

  @override
  String get paperStepTake =>
      'Open a scan, or a photo taken from above with all four corners of the paper in it.';

  @override
  String get paperStepSize =>
      'Choose the paper size, or enter the true length of one line.';

  @override
  String get paperOther => 'Other';

  @override
  String get paperCorners => 'Move corners';

  @override
  String get paperUseCorners => 'Use these corners';

  @override
  String get paperCornersHelp =>
      'Drag each handle near a corner of the paper. It then moves to the paper\'s edge.';

  @override
  String get paperSmooth => 'Smooth wobbly lines';

  @override
  String get paperLetters => 'Keep letters';

  @override
  String get paperLength => 'Length';

  @override
  String get paperDiameter => 'Diameter';

  @override
  String get paperRadius => 'Radius';

  @override
  String get paperSizeHelp =>
      'Click a line and enter its true length to set the scale.';

  @override
  String get paperNoLines => 'No lines were found. Try the edge darkness.';

  @override
  String get sheetAddStiffener => 'Stiffener';

  @override
  String sheetStiffener(int number) {
    return 'Stiffener $number';
  }

  @override
  String get sheetAlongBend => 'Distance along bend';

  @override
  String get sheetStiffenerLength => 'Length of each side';

  @override
  String get ribbonModify3d => 'Modify in 3D';

  @override
  String get ribbonRotateAxis => 'Rotate about line';

  @override
  String get namedSizes => 'Named sizes';

  @override
  String get namedSizesHint =>
      'A size can be a number, a name or a formula, such as width / 2 - 1.5. Change it here and everything that uses it follows.';

  @override
  String get namedSizesFormula => 'Size or formula';

  @override
  String get namedSizesValue => 'Value';

  @override
  String get sheetBendRule => 'Unfold by';

  @override
  String get sheetOtherBends => 'Other bends';

  @override
  String sheetEditBendTable(int count) {
    return 'Edit bend table ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Bends not in the table: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Bends you have measured, for each thickness, inside radius and angle. Radii and angles in between are worked out.';

  @override
  String get importCsv => 'Import CSV…';

  @override
  String get exportCsv => 'Export CSV…';

  @override
  String get sheetBendTableColumns =>
      'The first line has to name the columns: Thickness, Radius, Angle, and K-factor, Allowance or Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Line $line is not a bend.';
  }

  @override
  String get history3d => 'Parts and history';

  @override
  String get historyFilterHint => 'Filter parts and steps';

  @override
  String get historyNone => 'This drawing has no 3D parts.';

  @override
  String get historyNoMatch => 'No part or step matches.';

  @override
  String get historyEditPart => 'Edit part';

  @override
  String get historyHide => 'Hide';

  @override
  String get historyShow => 'Show';

  @override
  String get scanAdd => 'Add a 3D scan';

  @override
  String get scanFileType => '3D scans';

  @override
  String get ribbonScans => '3D scans';

  @override
  String get agents => 'AI agents (MCP)';

  @override
  String get agentsAllow => 'Let agents on this computer use DartCAD';

  @override
  String get agentsAbout =>
      'Only programs on this computer that have the key can connect. DartCAD asks you before an agent replaces a file.';

  @override
  String get agentsConnect =>
      'To connect Claude Code, run this once in a terminal:';

  @override
  String get agentsCopy => 'Copy command';

  @override
  String get agentsNewKey => 'New key';

  @override
  String agentsFailed(String error) {
    return 'Agents can\'t connect: $error';
  }

  @override
  String get agentsReplaceTitle => 'Let the agent replace this file?';

  @override
  String agentsReplaceBody(String path) {
    return 'An agent wants to save over $path. What the file holds now would be lost.';
  }

  @override
  String get viewportOtherView => 'Other view';

  @override
  String get viewportCurrentView => 'Current 3D view';

  @override
  String get viewportsFilter => 'Find a viewport';

  @override
  String get viewportsNone => 'This layout has no viewports yet.';

  @override
  String get viewportsNoMatch => 'No viewport matches.';

  @override
  String get viewportsOnLayout => 'Open a layout to see its viewports.';

  @override
  String get viewportShowAll => 'Show all of the model';

  @override
  String get viewportWorkInside => 'Work inside';

  @override
  String get solidSlant => 'Slant';

  @override
  String get solidSlantDirection => 'Slant direction';

  @override
  String get solidSmooth => 'Smooth sides';

  @override
  String get solidSquareStart => 'Square at the bottom';

  @override
  String get solidSquareEnd => 'Square at the top';

  @override
  String get stepAdd => 'Add a STEP, IGES or SAT file';

  @override
  String get stepFileType => 'STEP, IGES and SAT files';

  @override
  String get blockNameTaken => 'There is already a block with that name.';

  @override
  String get blocksFilter => 'Find a block';

  @override
  String get blocksNoMatch => 'No block matches.';

  @override
  String get blockOptions => 'Block options';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Placed $count times in the drawing',
      one: 'Placed once in the drawing',
      zero: 'Not used in the drawing',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Turn per bend in arcs (°)';

  @override
  String get sheetShellSeam => 'Seam faces (°)';

  @override
  String get sheetShellOutside => 'Outlines are the outer side';

  @override
  String get linksTitle => 'External references';

  @override
  String get linksReload => 'Reload all';

  @override
  String get linkOpen => 'Open file';

  @override
  String get linkFind => 'Find file…';

  @override
  String get linkBind => 'Make part of this drawing';

  @override
  String get linkChanged => 'File has changed';

  @override
  String get linkMissing => 'File not found';

  @override
  String get linkOutside => 'In a folder not opened before: use Find file';

  @override
  String get linkUnreadable => 'File can’t be read';

  @override
  String linksChanged(String names) {
    return 'Files have changed: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Loaded again: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Referenced files not loaded: $names';
  }

  @override
  String get linksShow => 'Show';

  @override
  String get linkSelf => 'A drawing can’t show itself.';

  @override
  String get chamferBy => 'Size by';

  @override
  String get chamferEqual => 'Equal distances';

  @override
  String get chamferTwo => 'Two distances';

  @override
  String get chamferAngle => 'Distance and angle';

  @override
  String get chamferSwap => 'Swap sides';

  @override
  String get chamferSecond => 'Second distance';

  @override
  String get toolThread => 'Thread';

  @override
  String get threadSize => 'Thread size';

  @override
  String get threadPitch => 'Pitch';

  @override
  String get threadWhole => 'Whole length';

  @override
  String get threadRemove => 'Remove thread';

  @override
  String get devTools => 'Developer tools';

  @override
  String sheetBody(int number) {
    return 'Joined solid $number';
  }

  @override
  String get threadNone => 'None';

  @override
  String get solidPulled => 'Pulled face';

  @override
  String get solidPushed => 'Pushed face';

  @override
  String get cutViewOff => 'Stop cutting open';

  @override
  String get shellRemove => 'Fill it again';

  @override
  String get propDensity => 'Density (g/cm³)';

  @override
  String get propWeight => 'Weight (kg)';

  @override
  String get crashTitle => 'DartCAD crashed last time';

  @override
  String get crashQuestion =>
      'Send this note to help fix it? This is everything that gets sent.';

  @override
  String get crashSend => 'Send';

  @override
  String get crashDecline => 'Don\'t send';

  @override
  String get crashSent => 'Crash note sent';

  @override
  String get crashFailure =>
      'The note couldn\'t be sent. Check your connection and try again.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get crashWebTitle => 'DartCAD ran into an error last time';

  @override
  String get saveAsDwg => 'Save as DWG…';

  @override
  String get dwgCheckFile =>
      'Saving as DWG is new. Check the copy in the CAD program you plan to use before you rely on it.';

  @override
  String get dwgInUse => 'This file is open';

  @override
  String get dwgChooseAnother => 'Choose another name';

  @override
  String get dwgTransparency => 'Objects and layers that lose transparency';

  @override
  String get dwgClip => 'Clip boundaries';

  @override
  String get dwgLinks => 'Links between objects';

  @override
  String get dwgPartEdits => 'The copy will not include all part edits.';

  @override
  String get dwgOtherData =>
      'Data stored by other programs that DartCAD doesn\'t show';

  @override
  String get dwgCopyTitle => 'Save a DWG copy?';

  @override
  String get dwgNearestColor =>
      'Colours changed to the nearest of 255 standard colours';

  @override
  String get dwgRenamed => 'Renamed items';

  @override
  String get dwgViewportLayers => 'Viewport layer settings';

  @override
  String get dwgSolidEdges => '3D solids kept as edges only';

  @override
  String get dwgSolidFaces => 'Faces of 3D solids';

  @override
  String dwgCheckLinks(String names) {
    return 'Could not verify these reference paths in the copy\n$names';
  }
}
