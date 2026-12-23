// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class DartCadViewerLocalizationsEn extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get clear => 'Clear';

  @override
  String get layersTitle => 'Layers';

  @override
  String layersVisibleCount(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$visibleString/$totalString';
  }

  @override
  String get newLayer => 'New layer';

  @override
  String get layersShowAll => 'All';

  @override
  String get layersShowNone => 'None';

  @override
  String get layersFilterHint => 'Filter layers';

  @override
  String get noLayers => 'No layers';

  @override
  String get noLayersMatch => 'No layers match';

  @override
  String get layerNameLabel => 'Name';

  @override
  String get layerNameEmpty => 'Enter a name';

  @override
  String get layerNameTaken => 'A layer with that name exists';

  @override
  String get currentLayerTooltip => 'Current layer: new objects go here';

  @override
  String get lockedLayerTooltip => 'Locked: can\'t be selected';

  @override
  String get showOnlyThisLayer => 'Show only this layer';

  @override
  String get makeLayerCurrent => 'Make current';

  @override
  String get lockLayer => 'Lock';

  @override
  String get unlockLayer => 'Unlock';

  @override
  String get layerColor => 'Color';

  @override
  String get layerOptions => 'Layer options';

  @override
  String get undoLayerColor => 'Layer color';

  @override
  String get undoLockLayer => 'Lock layer';

  @override
  String get undoUnlockLayer => 'Unlock layer';

  @override
  String get freezeLayer => 'Freeze';

  @override
  String get thawLayer => 'Thaw';

  @override
  String get renameLayer => 'Rename';

  @override
  String get deleteLayer => 'Delete';

  @override
  String get deleteLayerBlocked =>
      'Layer 0, the current layer and layers in use can\'t be deleted';

  @override
  String get frozenLayerTooltip =>
      'Frozen: hidden, with the blocks placed on it';

  @override
  String get undoFreezeLayer => 'Freeze layer';

  @override
  String get undoThawLayer => 'Thaw layer';

  @override
  String get undoRenameLayer => 'Rename layer';

  @override
  String get undoDeleteLayer => 'Delete layer';

  @override
  String get undoLayerVisibility => 'Layer visibility';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'Red';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'White';

  @override
  String get colorGray => 'Gray';

  @override
  String get colorLightGray => 'Light gray';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => 'Default';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Block: $name';
  }

  @override
  String get formatUnknown => 'Unknown';

  @override
  String get osnapEndpoint => 'Endpoint';

  @override
  String get osnapMidpoint => 'Midpoint';

  @override
  String get osnapCenter => 'Center';

  @override
  String get osnapQuadrant => 'Quadrant';

  @override
  String get osnapNode => 'Node';

  @override
  String get osnapInsertion => 'Insertion';

  @override
  String get osnapIntersection => 'Intersection';

  @override
  String get osnapPerpendicular => 'Perpendicular';

  @override
  String get osnapNearest => 'Nearest';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Line';

  @override
  String get entityPoint => 'Point';

  @override
  String get entityCircle => 'Circle';

  @override
  String get entityArc => 'Arc';

  @override
  String get entityEllipse => 'Ellipse';

  @override
  String get entityPolyline => 'Polyline';

  @override
  String get entity3dPolyline => '3D Polyline';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => '3D Face';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Text';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Dimension';

  @override
  String get entityBlockReference => 'Block Reference';

  @override
  String get entityViewport => 'Viewport';

  @override
  String get entityHatch => 'Hatch';

  @override
  String get entityLeader => 'Leader';

  @override
  String get entityImage => 'Image';

  @override
  String get entityWipeout => 'Wipeout';

  @override
  String get entityMultiline => 'Multiline';

  @override
  String get entityConstructionLine => 'Construction Line';

  @override
  String get entityRay => 'Ray';

  @override
  String get entityTolerance => 'Tolerance';

  @override
  String get entityAttributeDefinition => 'Attribute Definition';

  @override
  String get commandLine => 'Line';

  @override
  String get commandPolyline => 'Polyline';

  @override
  String get commandCircle => 'Circle';

  @override
  String get commandArc => 'Arc';

  @override
  String get commandRectangle => 'Rectangle';

  @override
  String get commandText => 'Text';

  @override
  String get commandAttribute => 'Attribute';

  @override
  String get commandBlock => 'Block';

  @override
  String get commandInsert => 'Insert block';

  @override
  String get commandEditBlock => 'Edit block';

  @override
  String get commandUpdateAttributes => 'Update attributes';

  @override
  String get commandPoint => 'Point';

  @override
  String get commandPolygon => 'Polygon';

  @override
  String get commandDimension => 'Dimension';

  @override
  String get commandHatch => 'Hatch';

  @override
  String get commandMove => 'Move';

  @override
  String get commandCut => 'Cut';

  @override
  String get commandCopyBase => 'Copy with base point';

  @override
  String get commandPaste => 'Paste';

  @override
  String get commandPasteOriginal => 'Paste to original coordinates';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'Nothing has been copied';

  @override
  String get helpCopyclip => 'Copy objects to the clipboard';

  @override
  String get helpCutclip => 'Move objects to the clipboard';

  @override
  String get helpCopybase =>
      'Copy objects to the clipboard, held by a base point';

  @override
  String get helpPasteclip => 'Paste what was copied, at the pointer';

  @override
  String get helpPasteorig => 'Paste what was copied, where it was';

  @override
  String get commandCopy => 'Copy';

  @override
  String get commandRotate => 'Rotate';

  @override
  String get commandScale => 'Scale';

  @override
  String get commandMirror => 'Mirror';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Stretch';

  @override
  String get commandTrim => 'Trim';

  @override
  String get commandExtend => 'Extend';

  @override
  String get commandFillet => 'Fillet';

  @override
  String get commandChamfer => 'Chamfer';

  @override
  String get commandBreak => 'Break';

  @override
  String get commandArray => 'Array';

  @override
  String get commandJoin => 'Join';

  @override
  String get commandExplode => 'Explode';

  @override
  String get commandMatchProperties => 'Match properties';

  @override
  String get commandErase => 'Erase';

  @override
  String get helpLine => 'Draw line segments';

  @override
  String get helpPline => 'Draw a polyline';

  @override
  String get helpCircle => 'Circle by center and radius';

  @override
  String get helpArc => 'Arc through three points';

  @override
  String get helpRectang => 'Rectangle by two corners';

  @override
  String get helpEllipse => 'Ellipse by its axes';

  @override
  String get helpPolygon => 'Regular polygon by center or edge';

  @override
  String get helpText => 'Single-line text';

  @override
  String get helpMtext => 'Text on several lines, wrapped in a box';

  @override
  String get helpPoint => 'Point';

  @override
  String get helpAttdef =>
      'Text each reference of a block has its own value for';

  @override
  String get helpBlock => 'Make a block of objects, to insert again and again';

  @override
  String get helpInsert => 'Insert a block';

  @override
  String get helpBedit => 'Change a block everywhere it is placed';

  @override
  String get helpBclose => 'Leave the block being edited';

  @override
  String get helpAttsync =>
      'Give placed blocks the attributes their block has now';

  @override
  String get helpDimlinear => 'Horizontal or vertical dimension';

  @override
  String get helpDimaligned => 'Dimension aligned to two points';

  @override
  String get helpHatch => 'Fill an area or closed objects';

  @override
  String get helpStretch => 'Stretch the points inside a crossing window';

  @override
  String get helpMatchprop => 'Copy properties from one object to others';

  @override
  String get helpJoin => 'Join connected lines, arcs and polylines';

  @override
  String get helpMove => 'Move objects';

  @override
  String get helpCopy => 'Copy objects';

  @override
  String get helpRotate => 'Rotate objects';

  @override
  String get helpScale => 'Scale objects';

  @override
  String get helpMirror => 'Mirror objects';

  @override
  String get helpOffset => 'Offset lines, circles, arcs and polylines';

  @override
  String get helpTrim => 'Trim objects at their intersections';

  @override
  String get helpExtend =>
      'Extend lines, arcs and polylines to the nearest boundary';

  @override
  String get helpFillet =>
      'Round or square the corner between lines, arcs, circles or polyline segments';

  @override
  String get helpChamfer => 'Bevel the corner between two lines';

  @override
  String get helpBreak => 'Remove part of an object, or split it';

  @override
  String get helpExplode => 'Break blocks and polylines into their parts';

  @override
  String get helpArray => 'Copy objects in rows and columns';

  @override
  String get helpArraypolar => 'Copy objects around a center';

  @override
  String get helpErase => 'Erase objects';

  @override
  String get helpUndo => 'Undo the last change';

  @override
  String get helpRedo => 'Redo';

  @override
  String get helpZoom => 'Zoom extents or window';

  @override
  String get helpDist => 'Measure a distance';

  @override
  String get promptFirstPoint => 'Specify first point';

  @override
  String get promptNextPoint => 'Specify next point';

  @override
  String get promptStartPoint => 'Specify start point';

  @override
  String get promptCenterPoint => 'Specify center point';

  @override
  String get promptRadius => 'Specify radius (type a value or pick a point)';

  @override
  String get promptArcStart => 'Specify start point of arc';

  @override
  String get promptArcSecond => 'Specify second point of arc';

  @override
  String get promptArcEnd => 'Specify end point of arc';

  @override
  String get promptFirstCorner => 'Specify first corner';

  @override
  String get promptOtherCorner => 'Specify other corner (or @width,height)';

  @override
  String get promptEllipseAxisStart => 'Specify endpoint of axis';

  @override
  String get promptEllipseAxisEnd => 'Specify other endpoint of axis';

  @override
  String get promptEllipseCenter => 'Specify center of ellipse';

  @override
  String get promptEllipseOther => 'Specify distance to other axis';

  @override
  String promptPolygonSides(String count) {
    return 'Enter number of sides <$count>';
  }

  @override
  String get promptPolygonCenter => 'Specify center of polygon';

  @override
  String get promptPolygonFit =>
      'Inscribed in circle or circumscribed about it? <Inscribed>';

  @override
  String get promptPolygonEdgeStart => 'Specify first endpoint of edge';

  @override
  String get promptPolygonEdgeEnd => 'Specify second endpoint of edge';

  @override
  String get promptPoint => 'Specify a point';

  @override
  String get promptTextStart => 'Specify start point of text';

  @override
  String promptTextHeight(String height) {
    return 'Specify height <$height>';
  }

  @override
  String get promptTextRotation => 'Specify rotation angle of text <0>';

  @override
  String promptTextStyle(String name) {
    return 'Enter text style name <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'There is no text style called $name';
  }

  @override
  String get promptEnterText => 'Enter text';

  @override
  String get promptAttributeTag =>
      'Enter the attribute\'s tag (its name, without spaces)';

  @override
  String get promptAttributeQuestion =>
      'Enter the question to ask when the block is inserted, or press Enter for none';

  @override
  String get promptAttributeDefault =>
      'Enter the default value, or press Enter for none';

  @override
  String get promptBlockName => 'Enter a name for the block';

  @override
  String promptRedefineBlock(String name) {
    return 'Block \"$name\" already exists. Replace it everywhere? <No>';
  }

  @override
  String get promptInsertName => 'Enter the name of the block to insert';

  @override
  String get promptEditBlock => 'Enter the name of the block to edit';

  @override
  String get promptSyncBlock =>
      'Enter the name of the block whose placed copies to update';

  @override
  String get promptInsertionPoint => 'Specify insertion point';

  @override
  String get promptMtextCorner => 'Specify opposite corner (or type a width)';

  @override
  String get promptMtextNext => 'Enter next line (Enter to finish)';

  @override
  String get promptSelectObjects => 'Select objects';

  @override
  String get promptBasePoint => 'Specify base point';

  @override
  String get promptSecondPoint => 'Specify second point';

  @override
  String get promptSecondPointOrEnter =>
      'Specify second point (Enter to finish)';

  @override
  String get promptRotationAngle => 'Specify rotation angle';

  @override
  String get promptScaleFactor => 'Specify scale factor';

  @override
  String get promptMirrorFirst => 'Specify first point of mirror line';

  @override
  String get promptMirrorSecond => 'Specify second point of mirror line';

  @override
  String get promptEraseSource => 'Erase source objects? <No>';

  @override
  String get promptOffsetDistance => 'Specify offset distance';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Specify offset distance <$distance>';
  }

  @override
  String get promptOffsetSelect => 'Select object to offset (Enter to finish)';

  @override
  String get promptOffsetSide => 'Specify point on side to offset';

  @override
  String get promptTrimSelect => 'Select object to trim (Enter to finish)';

  @override
  String get promptExtendSelect => 'Select object to extend (Enter to finish)';

  @override
  String promptFilletRadius(String radius) {
    return 'Specify fillet radius <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Select first object (radius $radius)';
  }

  @override
  String get promptFilletSecond => 'Select second object';

  @override
  String get promptChamferSecond => 'Select second line';

  @override
  String promptChamferDistance1(String distance) {
    return 'Specify first chamfer distance <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Specify second chamfer distance <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Select first line (distances $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Select object to break';

  @override
  String get promptBreakFirst => 'Specify first break point';

  @override
  String get promptBreakSecond =>
      'Specify second break point (@ splits without a gap)';

  @override
  String get promptArrayRows => 'Enter number of rows <1>';

  @override
  String get promptArrayColumns => 'Enter number of columns <4>';

  @override
  String get promptArrayRowGap => 'Specify the distance between rows';

  @override
  String get promptArrayColumnGap => 'Specify the distance between columns';

  @override
  String get promptPolarCenter => 'Specify center point of array';

  @override
  String get promptPolarCount => 'Enter number of items <6>';

  @override
  String get promptPolarAngle => 'Specify the angle to fill <360>';

  @override
  String get promptDimFirst => 'Specify first extension line origin';

  @override
  String get promptDimSecond => 'Specify second extension line origin';

  @override
  String get promptDimLocation => 'Specify dimension line location';

  @override
  String promptHatchPick(String pattern) {
    return 'Click inside an area to hatch ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Select closed boundaries, Enter to hatch ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Specify first corner of crossing window';

  @override
  String get promptStretchOpposite => 'Specify opposite corner';

  @override
  String get promptMatchSource => 'Select source object';

  @override
  String get promptMatchDestination =>
      'Select destination object(s) (Enter to finish)';

  @override
  String get keywordClose => 'Close';

  @override
  String get keywordUndo => 'Undo';

  @override
  String get keywordYes => 'Yes';

  @override
  String get keywordNo => 'No';

  @override
  String get keywordRadius => 'Radius';

  @override
  String get keywordCenter => 'Center';

  @override
  String get keywordEdge => 'Edge';

  @override
  String get keywordInscribed => 'Inscribed';

  @override
  String get keywordCircumscribed => 'Circumscribed';

  @override
  String get keywordHeight => 'Height';

  @override
  String get keywordDistance => 'Distance';

  @override
  String get keywordFirst => 'First point';

  @override
  String get keywordSolid => 'Solid';

  @override
  String get keywordLines => 'Lines';

  @override
  String get keywordCross => 'Cross';

  @override
  String get noteOffsetNothing =>
      'Nothing is left of the object at that distance.';

  @override
  String get noteNoBoundary => 'No boundary in that direction.';

  @override
  String get noteNoCuttingEdge => 'Object does not cross a cutting edge.';

  @override
  String get noteFilletUnsupported =>
      'FILLET works on lines, arcs, circles and 2D polylines.';

  @override
  String get noteFilletFailed => 'No fillet with that radius fits there.';

  @override
  String get noteChamferFailed =>
      'Lines are parallel or too short for those distances.';

  @override
  String get noteBreakUnsupported =>
      'BREAK works on lines, arcs, circles, ellipses and polylines.';

  @override
  String get noteBreakFailed => 'Nothing to break between those points.';

  @override
  String get noteNothingExplodes => 'Nothing in the selection explodes.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects could not be exploded.',
      one: '1 object could not be exploded.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'The selected objects don\'t enclose a closed area.';

  @override
  String get noteHatchNoArea => 'No closed area around that point.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The boundary has $countString gaps, the widest $size at $point.',
      one: 'The boundary has a gap of $size at $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nothing in the selection connects end to end.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects joined into a polyline.',
      one: '1 object joined into a polyline.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'That can\'t be a block\'s name.';

  @override
  String noteBlockInItself(String name) {
    return 'Block \"$name\" can\'t contain itself.';
  }

  @override
  String get noteNoBlocks => 'This drawing has no blocks. Make one with BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'There is no block \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString placed blocks updated.',
      one: '1 placed block updated.',
      zero: 'Nothing to update.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Command: $name';
  }

  @override
  String get historyCancel => '*Cancel*';

  @override
  String historyUndid(String label) {
    return 'Undid $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Unknown command \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Invalid input \"$input\".';
  }

  @override
  String get undoEdit => 'Edit';

  @override
  String get undoAdd => 'Add';

  @override
  String get undoProperties => 'Properties';

  @override
  String get undoGripEdit => 'Grip edit';

  @override
  String get promptAreaObject => 'Select a closed object';

  @override
  String get keywordObject => 'Object';

  @override
  String noteArea(String area, String perimeter) {
    return 'Area $area, perimeter $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Total area $area';
  }

  @override
  String get noteAreaNotClosed =>
      'That object isn\'t closed, so it has no area.';

  @override
  String get helpArea => 'Measure an area and its perimeter';

  @override
  String get helpFind => 'Find text in the drawing';

  @override
  String get findHint => 'Find text';

  @override
  String get findNoMatches => 'No matches';

  @override
  String get findPrevious => 'Previous match (Shift+Enter)';

  @override
  String get findNext => 'Next match (Enter)';

  @override
  String get findClose => 'Close (Esc)';

  @override
  String get keywordAngle => 'Angle';

  @override
  String get keywordDiameter => 'Diameter';

  @override
  String get keywordDirection => 'Direction';

  @override
  String get keywordHalfwidth => 'Halfwidth';

  @override
  String get keywordLength => 'Length';

  @override
  String get keywordPoints => 'Points';

  @override
  String get keywordReference => 'Reference';

  @override
  String get keywordSecond => 'Second point';

  @override
  String get keywordWidth => 'Width';

  @override
  String get promptCircleFirst => 'Specify first point on circle';

  @override
  String get promptCircleSecond => 'Specify second point on circle';

  @override
  String get promptCircleThird => 'Specify third point on circle';

  @override
  String get promptDiameter =>
      'Specify diameter (type a value or pick a point)';

  @override
  String get promptDiameterFirst => 'Specify first endpoint of diameter';

  @override
  String get promptDiameterSecond => 'Specify second endpoint of diameter';

  @override
  String promptWidthStart(String width) {
    return 'Specify starting width <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Specify ending width <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Specify starting half-width <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Specify ending half-width <$width>';
  }

  @override
  String get promptSegmentLength => 'Specify length of segment';

  @override
  String get promptArcAngle => 'Specify included angle';

  @override
  String get promptArcRadius => 'Specify radius of arc';

  @override
  String get promptArcDirection => 'Specify start direction of arc';

  @override
  String get promptChordLength => 'Specify length of chord';

  @override
  String get promptChordDirection => 'Specify direction of chord';

  @override
  String get promptReferenceAngle => 'Specify reference angle <0>';

  @override
  String get promptReferenceLength => 'Specify reference length <1>';

  @override
  String get promptNewAngle => 'Specify new angle';

  @override
  String get promptNewLength => 'Specify new length';

  @override
  String notePolylineWidth(String width) {
    return 'Current line width is $width';
  }

  @override
  String get keywordAll => 'All';

  @override
  String get keywordLast => 'Last';

  @override
  String get keywordPrevious => 'Previous';

  @override
  String get keywordExtents => 'Extents';

  @override
  String get promptZoom => 'Drag a box, or type a scale such as 2x';

  @override
  String get keywordFence => 'Fence';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Exit';

  @override
  String get promptStretchPoint => 'Specify stretch point';

  @override
  String get promptRemoveObjects =>
      'Select objects to remove from the selection';

  @override
  String get commandLengthen => 'Lengthen';

  @override
  String get commandDivide => 'Divide';

  @override
  String get commandMeasure => 'Measure';

  @override
  String get commandAlign => 'Align';

  @override
  String get helpLengthen => 'Change the length of lines, arcs and polylines';

  @override
  String get helpDivide => 'Put points between equal parts of an object';

  @override
  String get helpMeasure => 'Put points at equal distances along an object';

  @override
  String get helpAlign => 'Move and turn objects to line up with points';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamic';

  @override
  String get keywordPercent => 'Percent';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Choose how to change the length, or select an object to see it';

  @override
  String get promptLengthenSelect =>
      'Select object to change (Enter to finish)';

  @override
  String get promptLengthenEnd => 'Specify new endpoint';

  @override
  String get promptLengthenDelta => 'Enter change in length';

  @override
  String get promptLengthenDeltaAngle => 'Enter change in angle';

  @override
  String get promptLengthenPercent => 'Enter percentage of present length';

  @override
  String get promptLengthenTotal => 'Enter total length';

  @override
  String get promptLengthenTotalAngle => 'Enter total angle';

  @override
  String noteLength(String length) {
    return 'Length $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Length $length, included angle $angle';
  }

  @override
  String get noteLengthenFailed => 'The object can\'t be made that length';

  @override
  String get noteLengthenUnsupported =>
      'Only lines, arcs and open polylines can be lengthened';

  @override
  String get noteLengthenArcsOnly => 'Only arcs can be lengthened by angle';

  @override
  String get promptDivideSelect => 'Select object to divide';

  @override
  String get promptDivideCount => 'Enter number of segments';

  @override
  String get promptMeasureSelect => 'Select object to measure';

  @override
  String get promptMeasureStep => 'Enter length of segment';

  @override
  String get noteDivideUnsupported =>
      'Points can\'t be placed along that object';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Points added: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Specify first source point';

  @override
  String get promptAlignTo1 => 'Specify first destination point';

  @override
  String get promptAlignFrom2 =>
      'Specify second source point (Enter to only move)';

  @override
  String get promptAlignTo2 => 'Specify second destination point';

  @override
  String get promptAlignFrom3 =>
      'Specify third source point (Enter to continue)';

  @override
  String get promptAlignTo3 => 'Specify third destination point';

  @override
  String get promptAlignScale => 'Scale objects to the alignment points? <No>';

  @override
  String get helpMview => 'Show the model on a layout, in a viewport';

  @override
  String get keywordFit => 'Fit';

  @override
  String get noteViewportOnLayout =>
      'Viewports go on a layout. Open a layout first.';

  @override
  String get commandSelectSimilar => 'Select similar';

  @override
  String get commandIsolateObjects => 'Isolate objects';

  @override
  String get commandHideObjects => 'Hide objects';

  @override
  String get commandShowHidden => 'Show hidden objects';

  @override
  String get helpSelectSimilar => 'Select objects like the ones picked';

  @override
  String get helpIsolateObjects => 'Hide everything but the objects picked';

  @override
  String get helpLayiso => 'Show only the layers of the objects picked';

  @override
  String get helpLayuniso => 'Bring back the layers LAYISO hid or locked';

  @override
  String get helpLayoff => 'Turn off the layers of the objects picked';

  @override
  String get keywordSettings => 'Settings';

  @override
  String get keywordOff => 'Off';

  @override
  String promptSimilarBy(String properties) {
    return 'Same type and: $properties';
  }

  @override
  String get promptLayisoOthers => 'Other layers';

  @override
  String get noteNothingHidden => 'No objects are hidden';

  @override
  String get noteNoIsolatedLayers => 'No layers to bring back';

  @override
  String get keywordLayer => 'Layer';

  @override
  String get keywordColor => 'Color';

  @override
  String get keywordLinetype => 'Linetype';

  @override
  String get keywordLineweight => 'Lineweight';

  @override
  String get keywordName => 'Name';

  @override
  String get keywordLock => 'Lock';

  @override
  String get commandDonut => 'Donut';

  @override
  String get helpSpline => 'Smooth curve through points';

  @override
  String get helpXline => 'Construction line without ends';

  @override
  String get helpRay => 'Line that starts at a point and never ends';

  @override
  String get helpDonut => 'Filled ring or disc';

  @override
  String get helpList => 'Tell the layer, position and size of objects';

  @override
  String get helpId => 'Tell the coordinates of a point';

  @override
  String get helpCal => 'Work out a sum';

  @override
  String get promptExpression => 'Type a sum';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertical';

  @override
  String get keywordBisect => 'Bisect';

  @override
  String get keywordThrough => 'Through';

  @override
  String get keywordMethod => 'Method';

  @override
  String get keywordFitPoints => 'Fit';

  @override
  String get keywordControl => 'Control';

  @override
  String get promptThroughPoint => 'Specify through point';

  @override
  String get promptXlineAngle => 'Enter angle of line <0>';

  @override
  String get promptSelectLine => 'Select a straight line';

  @override
  String get promptAngleVertex => 'Specify angle vertex point';

  @override
  String get promptAngleStart => 'Specify angle start point';

  @override
  String get promptAngleEnd => 'Specify angle end point';

  @override
  String get promptOffsetOrThrough => 'Specify offset distance <Through>';

  @override
  String get noteNotALine => 'That object isn\'t a straight line';

  @override
  String get promptSplineMethod =>
      'Draw through fit points or by control points?';

  @override
  String get promptFirstControlPoint => 'Specify first control point';

  @override
  String get promptNextControlPoint => 'Specify next control point';

  @override
  String get promptStartTangent =>
      'Specify start tangent (Enter for a natural end)';

  @override
  String get promptEndTangent =>
      'Specify end tangent (Enter for a natural end)';

  @override
  String promptDonutInner(String diameter) {
    return 'Specify inside diameter <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Specify outside diameter <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Specify center of donut (Enter to finish)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objects: $countString, total length $length';
  }

  @override
  String get helpDimradius => 'Radius of a circle or arc';

  @override
  String get helpDimdiameter => 'Diameter of a circle or arc';

  @override
  String get helpDimangular => 'Angle between lines, of an arc or at a vertex';

  @override
  String get helpDimordinate => 'X or Y coordinate of a point';

  @override
  String get helpDimcontinue => 'Dimensions in a row from the last one';

  @override
  String get helpDimbaseline =>
      'Dimensions from the same start as the last one';

  @override
  String get keywordAligned => 'Aligned';

  @override
  String get keywordAngular => 'Angular';

  @override
  String get keywordOrdinate => 'Ordinate';

  @override
  String get keywordContinue => 'Continue';

  @override
  String get keywordBaseline => 'Baseline';

  @override
  String get keywordSelect => 'Select';

  @override
  String get keywordXdatum => 'X coordinate';

  @override
  String get keywordYdatum => 'Y coordinate';

  @override
  String get promptDimArc => 'Select arc or circle';

  @override
  String get promptDimAngle =>
      'Select arc, circle or line (Enter to give a vertex)';

  @override
  String get promptDimSecondLine => 'Select second line';

  @override
  String get promptDimVertex => 'Specify angle vertex';

  @override
  String get promptDimAngleFirst => 'Specify first angle endpoint';

  @override
  String get promptDimAngleSecond => 'Specify second angle endpoint';

  @override
  String get promptDimArcLocation => 'Specify dimension arc location';

  @override
  String get promptDimFeature => 'Specify the point to measure';

  @override
  String get promptDimLeaderEnd => 'Specify leader endpoint';

  @override
  String get promptDimSelect =>
      'Select the dimension to go on from, near the end to use';

  @override
  String get noteDimArc => 'Pick an arc or a circle.';

  @override
  String get noteDimAngle => 'Pick an arc, a circle or a line.';

  @override
  String get noteDimLine => 'Pick a line.';

  @override
  String get noteDimParallel =>
      'Those lines are parallel, so there is no angle between them.';

  @override
  String get noteDimNone => 'There is no dimension to go on from yet.';

  @override
  String get noteDimContinue =>
      'Radius and diameter dimensions can\'t be continued.';

  @override
  String get commandPedit => 'Edit polyline';

  @override
  String get helpPedit => 'Edit a polyline: join, width, corners, curves';

  @override
  String get keywordOpen => 'Open';

  @override
  String get keywordDecurve => 'Decurve';

  @override
  String get keywordReverse => 'Reverse';

  @override
  String get keywordAddVertex => 'Add vertex';

  @override
  String get keywordRemoveVertex => 'Remove vertex';

  @override
  String get keywordMultiple => 'Multiple';

  @override
  String get promptPedit => 'Select a polyline, line or arc';

  @override
  String get promptPeditOption => 'Choose what to change (Enter to finish)';

  @override
  String get promptPeditWidth => 'Specify new width for all segments';

  @override
  String get promptAddVertex =>
      'Click the polyline where to add a vertex (Enter when done)';

  @override
  String get promptPlaceVertex => 'Specify location for the new vertex';

  @override
  String get promptRemoveVertex => 'Click a vertex to remove (Enter when done)';

  @override
  String get notePeditUnsupported =>
      'Only polylines, lines and arcs can be edited this way';

  @override
  String get notePeditNoCurve => 'A curve needs at least three points';

  @override
  String get noteVertexNeeded => 'The polyline needs its remaining vertices';

  @override
  String get osnapTangent => 'Tangent';

  @override
  String get osnapNone => 'None';

  @override
  String noteNoSnap(String snap) {
    return 'Not found here: $snap';
  }

  @override
  String get noteHeightIgnored => 'The Z value was ignored';

  @override
  String get helpMspace => 'Work on the model in a viewport of the layout';

  @override
  String get helpPspace => 'Go back from a viewport to the layout';

  @override
  String get noteNoViewport =>
      'This layout has no viewport to work in. Draw one with MVIEW.';

  @override
  String get freezeInViewport => 'Freeze in this viewport';

  @override
  String get thawInViewport => 'Thaw in this viewport';

  @override
  String get keywordStyle => 'Style';

  @override
  String get newLayout => 'New layout';

  @override
  String get copyLayout => 'Copy layout';

  @override
  String get renameLayout => 'Rename layout';

  @override
  String get deleteLayout => 'Delete layout';

  @override
  String get pageSetup => 'Page setup';

  @override
  String get layoutMenu => 'Layout options';

  @override
  String get layoutNameTaken => 'A layout with that name exists';

  @override
  String get layoutNameInvalid =>
      'A name can\'t be longer than 255 characters or contain any of < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revision cloud';

  @override
  String get commandOverkill => 'Remove duplicates';

  @override
  String get commandPurge => 'Purge';

  @override
  String get helpCloud => 'Revision cloud round a change';

  @override
  String get helpOverkill => 'Remove duplicate and overlapping objects';

  @override
  String get helpPurge => 'Remove blocks, layers and styles that nothing uses';

  @override
  String get keywordArcLength => 'Arc length';

  @override
  String get keywordRectangular => 'Rectangular';

  @override
  String get keywordPolygonal => 'Polygonal';

  @override
  String get keywordBlocks => 'Blocks';

  @override
  String get keywordLayers => 'Layers';

  @override
  String get keywordLinetypes => 'Linetypes';

  @override
  String get keywordTextStyles => 'Text styles';

  @override
  String get keywordDimStyles => 'Dimension styles';

  @override
  String promptCloudArc(String length) {
    return 'Specify arc length <$length>';
  }

  @override
  String get promptCloudObject => 'Select the object to turn into a cloud';

  @override
  String get promptPurge => 'Choose what to remove (Enter to finish)';

  @override
  String get noteCloudUnsupported =>
      'That object can\'t be turned into a cloud';

  @override
  String get noteNoDuplicates => 'No duplicate or overlapping objects found';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicates removed: $duplicatesString, joined into others: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nothing unused to remove';

  @override
  String noteUnused(String list) {
    return 'Unused: $list';
  }

  @override
  String notePurged(String list) {
    return 'Removed: $list';
  }

  @override
  String get promptBlocksAlong => 'Turn the blocks to follow the object? <Yes>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocks added: $countString';
  }

  @override
  String get commandClipViewport => 'Clip viewport';

  @override
  String get helpVpclip => 'Cut a viewport to another shape';

  @override
  String get promptViewport => 'Select a viewport';

  @override
  String get promptViewportShape =>
      'Select a closed object for the edge of the viewport';

  @override
  String get noteViewportShape =>
      'A viewport can be cut to a closed polyline, circle, ellipse or spline that lies flat on the sheet.';

  @override
  String get keywordDelete => 'Delete';

  @override
  String get promptLeaderStart => 'Specify what the arrow points at';

  @override
  String get promptLeaderNext => 'Specify next point (Enter to type the note)';

  @override
  String get promptLeaderText => 'Enter the note (Enter for none)';

  @override
  String get helpLeader => 'Arrow with a note';

  @override
  String get promptPolyline2d => 'Select a 2D polyline';

  @override
  String noteCornersCut(int done, int left) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat leftNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String leftString = leftNumberFormat.format(left);

    return 'Corners changed: $doneString, left as they were: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER works on lines, and on two segments of one 2D polyline.';

  @override
  String get keywordArea => 'Area';

  @override
  String get keywordDimensions => 'Dimensions';

  @override
  String promptLineWidth(String width) {
    return 'Specify line width <$width>';
  }

  @override
  String get promptRectArea => 'Enter area of the rectangle';

  @override
  String get promptRectWidth => 'Specify width of the rectangle';

  @override
  String get promptRectHeight => 'Specify height of the rectangle';

  @override
  String get promptRectSide =>
      'Click on the side of the corner where the rectangle goes';

  @override
  String get keywordTwoTangents => '2 tangents, radius';

  @override
  String get keywordThreeTangents => '3 tangents';

  @override
  String get promptTangentFirst => 'Select first object the circle touches';

  @override
  String get promptTangentSecond => 'Select second object the circle touches';

  @override
  String get promptTangentThird => 'Select third object the circle touches';

  @override
  String promptTangentRadius(String radius) {
    return 'Specify radius of circle <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'A circle can touch lines, arcs, circles and 2D polylines.';

  @override
  String get noteNoTangentCircle => 'No such circle touches these objects.';

  @override
  String get commandExtrude => 'Extrude';

  @override
  String get commandRevolve => 'Revolve';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Make a solid by raising an outline';

  @override
  String get helpRevolve => 'Make a solid by turning an outline about an axis';

  @override
  String get helpSweep => 'Make a solid by taking an outline along a path';

  @override
  String get helpLoft => 'Make a solid between outlines above each other';

  @override
  String get keywordTaper => 'Taper';

  @override
  String promptExtrudeHeight(String height) {
    return 'Specify height of extrusion <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Specify angle of taper <$angle>';
  }

  @override
  String get promptAxisStart => 'Specify start of axis';

  @override
  String get promptAxisEnd => 'Specify end of axis';

  @override
  String get promptAxisObject => 'Select a line as axis';

  @override
  String promptRevolveAngle(String angle) {
    return 'Specify angle of revolution <$angle>';
  }

  @override
  String get promptSweepPath => 'Select the path to sweep along';

  @override
  String get notePathUnsupported =>
      'A path can be a line, a curve, a helix or a 2D polyline. 3D polylines and sloping lines don\'t work yet.';

  @override
  String get promptLoftSection =>
      'Select closed outlines from the bottom up (Enter when done)';

  @override
  String get promptLoftTip => 'Specify point where the solid ends';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Specify height of outline $number above the one before <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'A closed outline is needed: a circle, a closed polyline, or lines and arcs that meet.';

  @override
  String noteSolidFailed(String reason) {
    return 'The solid can\'t be made: $reason';
  }

  @override
  String get commandUnion => 'Union';

  @override
  String get commandSubtract => 'Subtract';

  @override
  String get commandIntersect => 'Intersect';

  @override
  String get helpUnion => 'Join solids into one';

  @override
  String get helpSubtract => 'Cut solids away from others';

  @override
  String get helpIntersect => 'Keep only what solids have in common';

  @override
  String get promptSolidsToCombine =>
      'Select solids to combine (Enter when done)';

  @override
  String get promptSolidsToCutAway =>
      'Select solids to cut away (Enter when done)';

  @override
  String get noteNeedsSolids => 'Not enough solids were selected.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Left out: $countString. Sheet metal, mirrored or stretched parts and other objects can\'t be combined.';
  }

  @override
  String get noteSeenFromEdge =>
      'Turn the view a little: the drawing plane is seen from its edge';

  @override
  String get showAllLayers => 'Show all layers';

  @override
  String get hideAllLayers => 'Hide all layers';

  @override
  String get promptPartsToCutFrom =>
      'Select solids or a sheet metal part to cut from (Enter when done)';

  @override
  String get noteSheetAlone =>
      'Sheet metal is cut one part at a time. The other parts were left out.';

  @override
  String get commandScanAlign => 'Line up scan';

  @override
  String get helpScanAlign => 'Put a 3D scan level, square and at zero';

  @override
  String get promptScanLevel =>
      'Click the floor or another surface to make level, or press Enter to skip';

  @override
  String get promptScanSquare =>
      'Click a wall or side to set square to X and Y, or press Enter to skip';

  @override
  String get promptScanZero =>
      'Click a point to put at X 0, Y 0, or press Enter to finish';

  @override
  String get promptScanLooking => 'Looking for the floor and walls…';

  @override
  String get keywordAutomatic => 'Automatic';

  @override
  String get noteNeedsScan => 'Click a 3D scan, in the 3D view';

  @override
  String get noteScanNotFlat => 'No flat surface found there';

  @override
  String get noteScanNotUpright => 'That is level. Click something upright.';

  @override
  String measureGap(String length) {
    return 'Between surfaces $length';
  }

  @override
  String get helpMove3d => 'Move objects in any direction, up and down too';

  @override
  String get helpRotate3d => 'Rotate objects about an axis through a point';

  @override
  String get helpRotateAxis => 'Rotate objects about any line in space';

  @override
  String get helpScale3d => 'Scale objects about a point in space';

  @override
  String get helpMirror3d => 'Mirror objects in any plane';

  @override
  String get helpArray3d =>
      'Copy objects in rows, columns and levels, or around an axis';

  @override
  String get promptAxisThrough => 'Specify a point on the axis';

  @override
  String get promptAxisCurve => 'Select a line, circle or arc';

  @override
  String get promptAxisDirection => 'Specify the direction of the axis';

  @override
  String get promptAngleOrStart => 'Specify rotation angle or start point';

  @override
  String get promptPlaneFirst => 'Specify first point on the mirror plane';

  @override
  String get promptPlaneSecond => 'Specify second point on the mirror plane';

  @override
  String get promptPlaneThird => 'Specify third point on the mirror plane';

  @override
  String get promptPlaneThrough => 'Specify a point on the plane';

  @override
  String get promptPlaneFacing => 'Specify a point the plane faces';

  @override
  String get promptPlaneObject => 'Select a circle, arc, flat polyline or face';

  @override
  String get promptArrayType => 'Specify the type of array';

  @override
  String get promptArrayLevels => 'Enter number of levels <1>';

  @override
  String get promptArrayLevelGap => 'Specify the distance between levels';

  @override
  String get promptArrayTurn => 'Rotate the copies?';

  @override
  String get noteNoAxis => 'That has no axis';

  @override
  String get noteNoPlane => 'That isn\'t flat';

  @override
  String get keywordXaxis => 'X axis';

  @override
  String get keywordYaxis => 'Y axis';

  @override
  String get keywordZaxis => 'Z axis';

  @override
  String get keywordFree => 'Free';

  @override
  String get keywordView => 'View';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Slice scan';

  @override
  String get helpScanSlice => 'Cut a 3D scan into lines, arcs and circles';

  @override
  String get promptScanSlice =>
      'Click the scan at the height to cut it, or type the height';

  @override
  String get promptScanSliceFrom =>
      'Click a point the upright cut goes through';

  @override
  String get promptScanSliceTo => 'Click a second point for the upright cut';

  @override
  String get promptScanThickness =>
      'Type how thick a slice of points to use, or press Enter for automatic';

  @override
  String get promptScanCutting => 'Finding lines and arcs…';

  @override
  String get keywordUpright => 'Upright';

  @override
  String get keywordLevel => 'Level';

  @override
  String get keywordThickness => 'Thickness';

  @override
  String get noteScanNothingCut =>
      'No lines found there. Try another height or place.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outlines drawn',
      one: '1 outline drawn',
    );
    return '$_temp0 on the layer Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Sheet metal isn\'t scaled: change its dimensions instead';

  @override
  String get noteDimUnsure =>
      'The real size between these points can\'t be told from this view, so the dimension shows a red question mark. Pick points on edges of the part, or a view that shows it from straight ahead.';

  @override
  String get noteDimAtAngle =>
      'This view is at an angle, so the size is the one on the sheet. Pick both points on edges of the model for the true size.';

  @override
  String get commandHelix => 'Helix';

  @override
  String get helpHelix => 'Draw a helix, to sweep a spring or a thread along';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Specify top radius <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Specify top diameter <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Specify height of helix <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Specify number of turns <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Specify height of each turn <$pitch>';
  }

  @override
  String get noteHelixTurns => 'A helix can have up to 500 turns.';

  @override
  String get keywordTurns => 'Turns';

  @override
  String get keywordPitch => 'Pitch';

  @override
  String get keywordLeftHand => 'Left-hand';

  @override
  String get keywordRightHand => 'Right-hand';

  @override
  String get noteFitsRefuse => 'The fits don\'t allow that, so nothing moved';

  @override
  String get noteFitsShort => 'The fits kept it from going all the way there';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Fitted parts moved along: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Parts that lost their fits: $countString';
  }

  @override
  String get commandViewportSettings => 'Viewport settings';

  @override
  String get helpVpset => 'Name, scale, view and lock of a viewport';

  @override
  String get promptViewportSetting => 'What to change';

  @override
  String get promptViewportName => 'Name of the viewport';

  @override
  String get promptViewportScale => 'Scale, such as 1:50';

  @override
  String get promptViewportView => 'Where to look from';

  @override
  String get noteViewportLocked =>
      'The viewport is locked. Unlock it to change its scale or view.';

  @override
  String get keywordOn => 'On';

  @override
  String get keywordUnlock => 'Unlock';

  @override
  String get viewCurrent => 'Current 3D view';

  @override
  String get viewTop => 'Top';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewFront => 'Front';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get viewRight => 'Right';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get commandViewBase => '2D view';

  @override
  String get commandViewProj => 'Projected view';

  @override
  String get commandFlatshot => 'Flat lines';

  @override
  String get helpViewBase =>
      'Draw 3D parts from one side, then the sides next to it';

  @override
  String get helpViewProj => 'Draw the sides next to a 2D view';

  @override
  String get helpFlatshot => 'Draw 3D parts as seen now, as plain lines';

  @override
  String get promptSelectParts =>
      'Select 3D parts, or press Enter for the whole model';

  @override
  String get promptViewSide => 'Choose the side to look at';

  @override
  String promptViewScale(String scale) {
    return 'Specify scale of the view, such as 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Select a 2D view';

  @override
  String get promptViewPosition => 'Specify position of the view';

  @override
  String get promptProjectedView =>
      'Specify position of a projected view, or press Enter to finish';

  @override
  String get noteNoParts => 'There are no 3D parts to draw';

  @override
  String get noteHiddenLinesOn => 'Hidden lines will show';

  @override
  String get noteHiddenLinesOff => 'Hidden lines won\'t show';

  @override
  String get noteTangentLinesOn => 'Tangent lines will show';

  @override
  String get noteTangentLinesOff => 'Tangent lines won\'t show';

  @override
  String noteNotAScale(String text) {
    return '$text is not a scale';
  }

  @override
  String get keywordOrientation => 'Orientation';

  @override
  String get keywordHidden => 'Hidden lines';

  @override
  String get keywordTangent => 'Tangent lines';

  @override
  String get keywordThirdAngle => 'Third angle';

  @override
  String get keywordFirstAngle => 'First angle';

  @override
  String get keywordSwIso => 'SW isometric';

  @override
  String get keywordSeIso => 'SE isometric';

  @override
  String get keywordNeIso => 'NE isometric';

  @override
  String get keywordNwIso => 'NW isometric';

  @override
  String get promptExtrudeFrom =>
      'Specify a point, then how far sideways the other end goes';

  @override
  String get promptExtrudeTo =>
      'Specify where the other end goes from that point';

  @override
  String get promptExtrudePath => 'Select a sloping line or a curve to follow';

  @override
  String get keywordPath => 'Path';

  @override
  String get keywordSmooth => 'Smooth';

  @override
  String get keywordStraight => 'Straight';

  @override
  String get keywordNormal => 'Square ends';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count dimensions on layouts no longer fit the model. They are marked in red: drag their ends to where they belong.',
      one: '1 dimension on a layout no longer fits the model. It is marked in red: drag its ends to where they belong.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Section view';

  @override
  String get helpViewSection => 'Cut the parts along a line on a 2D view';

  @override
  String get promptSectionStart => 'Specify start of the cutting line';

  @override
  String get promptSectionNext => 'Specify next point of the cutting line';

  @override
  String get promptSectionMiddle =>
      'Specify where the cut ends, in the middle of the parts';

  @override
  String get promptSectionPosition => 'Specify position of the section view';

  @override
  String get keywordFullSection => 'Full section';

  @override
  String get keywordHalfSection => 'Half section';

  @override
  String get keywordSteppedSection => 'Stepped section';

  @override
  String get commandScanFit => 'Fit part to scan';

  @override
  String get helpScanFit =>
      'Fit an editable sheet metal part to a 3D scan of one';

  @override
  String get commandScanCompare => 'Compare scan with parts';

  @override
  String get helpScanCompare =>
      'Show in color how far a 3D scan is from the parts';

  @override
  String get keywordRound => 'Round';

  @override
  String get keywordOtherside => 'Otherside';

  @override
  String promptScanFit(String size) {
    return 'Press Enter to fit a sheet metal part to the scan, with sizes rounded to $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Click the scan to fit a sheet metal part to, with sizes rounded to $size';
  }

  @override
  String get promptScanFitRound =>
      'Type what to round sizes to, or 0 to keep them as measured';

  @override
  String get promptScanFitThickness =>
      'Type how thick the sheet is, or press Enter to measure it';

  @override
  String get promptScanFitting => 'Finding flat sides, bends and holes…';

  @override
  String get promptScanComparing => 'Measuring from the scan to the parts…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick (measured $measured), $_temp0, $_temp1';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick, $_temp0, $_temp1';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Half of the scan is within $half of the part, 95% within $most';
  }

  @override
  String get noteScanUnproven =>
      'Not proven on real scans yet. Check sizes on the real part before you make anything.';

  @override
  String get noteScanSideUnknown =>
      'The scan doesn\'t show which side the material is on. If it is wrong, undo and use Otherside.';

  @override
  String get noteScanOtherSideOn =>
      'Material goes on the other side of the scan';

  @override
  String get noteScanOtherSideOff =>
      'Material goes on the likely side of the scan';

  @override
  String noteScanLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flat pieces were',
      one: '1 flat piece was',
    );
    return '$_temp0 left out, as no bend was found to join';
  }

  @override
  String noteScanGaps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gaps in the scan were',
      one: '1 gap in the scan was',
    );
    return '$_temp0 filled. Check that none is a hole.';
  }

  @override
  String get noteScanFewEdges =>
      'The edges of the sheet are hardly in the scan, so its outline is less certain';

  @override
  String get noteScanOneSide =>
      'Only one side of the sheet is in the scan, so its thickness can\'t be measured';

  @override
  String get noteScanNoSheet => 'No flat sheet found in the scan';

  @override
  String get noteScanNoFit => 'No sheet metal part fits the scan';

  @override
  String get noteScanNoPart => 'No part is near the scan';

  @override
  String get scanLegendInside => 'Inside';

  @override
  String get scanLegendOutside => 'Outside';

  @override
  String get scanLegendFar => 'Gray isn\'t near a part';

  @override
  String get commandViewEdit => 'Edit view';

  @override
  String get helpViewEdit => 'Change the lines and the scale of 2D views';

  @override
  String get promptSelectViews => 'Select 2D views';

  @override
  String get promptEditView =>
      'Choose what to change, or press Enter to finish';

  @override
  String get noteNoViews => 'There is no 2D view of 3D parts among these';

  @override
  String get noteCenterLinesOn => 'Center lines will show';

  @override
  String get noteCenterLinesOff => 'Center lines won\'t show';

  @override
  String get keywordCenterLines => 'Center lines';

  @override
  String get commandFourViews => 'Four views';

  @override
  String get helpVports =>
      'Front, top, side and corner views of the model on a layout';

  @override
  String promptFourViews(String projection) {
    return 'First corner for the four views ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'There is nothing in the model to show, or no room for the views.';

  @override
  String get commandAlignViewport => 'Align viewports';

  @override
  String get helpVpalign => 'Line up what a viewport shows with another';

  @override
  String get promptAlignViewportTo => 'Viewport to line up with';

  @override
  String get promptAlignViewport => 'Viewport to move into line';

  @override
  String get noteViewportsNotInLine =>
      'These two views have no direction in common to line up.';

  @override
  String get selectLayerObjects => 'Select its objects';

  @override
  String get zoomToLayer => 'Zoom to layer';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Nothing on layer $layer to show or select here.';
  }

  @override
  String get commandLayerCurrent => 'Make layer current';

  @override
  String get commandToCurrentLayer => 'Move to current layer';

  @override
  String get commandThawLayers => 'Thaw all layers';

  @override
  String get commandTurnOnLayers => 'Turn on all layers';

  @override
  String get promptLayerObject => 'Select an object on the layer';

  @override
  String noteCurrentLayer(String name) {
    return 'Current layer: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'The current layer can\'t be frozen';

  @override
  String get commandViewportLayers => 'Viewport layers';

  @override
  String get helpVplayer => 'Hide or recolor layers in one viewport only';

  @override
  String get promptViewportLayers =>
      'Click an object on the layer, or type layer names';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in this viewport';
  }

  @override
  String get promptLayerColor => 'Color number (1 to 255) or red,green,blue';

  @override
  String noteNoSuchLayer(String name) {
    return 'No layer is called $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name is not a color';
  }

  @override
  String get keywordReset => 'Reset';

  @override
  String onlyInViewport(String viewport) {
    return 'Only in $viewport';
  }

  @override
  String get colorInViewport => 'Color in this viewport';

  @override
  String get colorAsLayer => 'Same as the layer';

  @override
  String get undoRenameBlock => 'Rename block';

  @override
  String get undoDeleteBlock => 'Delete block';

  @override
  String get selectBlockCopies => 'Select its copies';

  @override
  String get zoomToBlockCopies => 'Zoom to its copies';

  @override
  String noteBlockNotHere(String name) {
    return 'Block \"$name\" has no copy here to show or select.';
  }

  @override
  String get commandViewDetail => 'Detail view';

  @override
  String get helpViewDetail => 'Draw a part of a 2D view at a larger scale';

  @override
  String get promptDetailCenter => 'Specify center of the detail';

  @override
  String get promptDetailRadius => 'Specify radius of the detail';

  @override
  String get promptDetailPosition => 'Specify position of the detail view';

  @override
  String get commandViewBreak => 'Break view';

  @override
  String get helpViewBreak => 'Leave out the middle of a long 2D view';

  @override
  String get promptBreakStart => 'Specify where the break starts';

  @override
  String get promptBreakEnd => 'Specify where the break ends';

  @override
  String get noteBreakTooShort =>
      'The break is too short to leave anything out';

  @override
  String get keywordRestoreView => 'Restore';

  @override
  String get commandViewUpdate => 'Update views';

  @override
  String get helpViewUpdate => 'Draw 2D views again after parts were changed';

  @override
  String get promptUpdateViews =>
      'Select 2D views, or press Enter for all of them';

  @override
  String get noteViewsUpdated => 'The views are up to date';

  @override
  String get noteViewsKept =>
      'Views of parts that are gone were left as they were. The others are up to date.';

  @override
  String get commandRuledShell => 'Ruled shell';

  @override
  String get helpRuledShell =>
      'Bend a sheet between two outlines, as for a duct';

  @override
  String get keywordInside => 'Inside';

  @override
  String get keywordOutside => 'Outside';

  @override
  String get promptRuledLower => 'Select the lower outline, closed or open';

  @override
  String get promptRuledUpper => 'Select the upper outline';

  @override
  String promptRuledHeight(String distance) {
    return 'Specify height of the upper outline above the lower one <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Specify sheet thickness <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Specify inside bend radius <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Pick a circle, an arc or a polyline without free curves.';

  @override
  String get noteRuledMixed => 'Both outlines have to be closed, or both open.';

  @override
  String get commandXattach => 'Attach drawing';

  @override
  String get commandXref => 'External reference';

  @override
  String get helpXref => 'Reload, detach or bind an external reference';

  @override
  String promptXrefPlace(String name) {
    return 'Specify where $name goes';
  }

  @override
  String get promptXrefName => 'Enter the name of the reference';

  @override
  String promptXrefAction(String name) {
    return 'What to do with $name?';
  }

  @override
  String get noteNoXrefs => 'This drawing shows no other files.';

  @override
  String noteXrefNotRead(String name) {
    return 'The file of $name has not been read.';
  }

  @override
  String get keywordReload => 'Reload';

  @override
  String get keywordDetach => 'Detach';

  @override
  String get keywordBind => 'Bind';

  @override
  String get noteSheetJoinAlone =>
      'Solids are joined to one sheet metal part at a time. The other parts were left out.';

  @override
  String get commandPull => 'Push and pull';

  @override
  String get helpPull => 'Pull a flat face of a solid out, or push it in';

  @override
  String get promptPullFace => 'Select a flat face of a solid';

  @override
  String get promptPullDistance =>
      'Specify how far to pull the face out, below zero to push it in';

  @override
  String get notePullFlat => 'Only the flat faces of solids can be pulled.';

  @override
  String get notePullSheet =>
      'Faces of sheet metal parts can\'t be pulled. Change the lengths of their flanges instead.';

  @override
  String get notePullLinked =>
      'That part belongs to another file. Change it there.';

  @override
  String get notePullNone => 'There is no solid at that point.';

  @override
  String get commandCutView => 'Cut open';

  @override
  String get helpCutView => 'Cut the 3D view open with a plane, to look inside';

  @override
  String get promptCutFace =>
      'Click a face to cut along, or the inside of a hole to cut through its middle';

  @override
  String get promptCutAt => 'Click or type where to cut';

  @override
  String get noteCutNothing => 'There is nothing in 3D to cut open.';

  @override
  String get keywordFlip => 'Flip';

  @override
  String get commandShell => 'Hollow out';

  @override
  String get helpShell =>
      'Hollow a solid out, with some of its faces left open';

  @override
  String get promptShellFaces => 'Click the faces of a solid to leave open';

  @override
  String promptShellWall(String thickness) {
    return 'Click more faces to leave open, or type how thick the walls are, below zero for walls outside <$thickness>';
  }

  @override
  String get noteShellOther => 'All of the faces have to be on one solid.';

  @override
  String get noteShellSheet => 'Sheet metal parts can\'t be hollowed out.';

  @override
  String get keywordClosed => 'Closed';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Say what parts are made of, for their looks and weight';

  @override
  String get promptMaterialParts => 'Select parts';

  @override
  String promptMaterialNow(String material) {
    return 'Choose a material, now $material';
  }

  @override
  String get promptMaterial => 'Choose a material';

  @override
  String get promptMaterialName => 'Type the name of the material';

  @override
  String promptMaterialDensity(String density) {
    return 'Type its density in g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Choose how the surface shines';

  @override
  String get noteMaterialNone =>
      'None of these is a part that can have a material.';

  @override
  String get noteMaterialDensity => 'A density has to be above zero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Weight: $mass kg';
  }

  @override
  String get keywordOther => 'Other';

  @override
  String get keywordNone => 'None';

  @override
  String get keywordFinish => 'Finish';

  @override
  String get materialSteel => 'Steel';

  @override
  String get materialStainless => 'Stainless steel';

  @override
  String get materialGalvanized => 'Galvanized steel';

  @override
  String get materialPainted => 'Painted steel';

  @override
  String get materialAluminum => 'Aluminum';

  @override
  String get materialBrass => 'Brass';

  @override
  String get materialCopper => 'Copper';

  @override
  String get materialPlastic => 'Plastic';

  @override
  String get materialRubber => 'Rubber';

  @override
  String get materialWood => 'Wood';

  @override
  String get finishPlain => 'Plain';

  @override
  String get finishMatte => 'Matte';

  @override
  String get finishGlossy => 'Glossy';

  @override
  String get finishBrushed => 'Brushed';

  @override
  String get finishPolished => 'Polished';

  @override
  String get commandLight => 'Light';

  @override
  String get helpLight => 'Choose where the light in the 3D view comes from';

  @override
  String get promptLight => 'Click where the light comes from';

  @override
  String promptLightSide(String angle) {
    return 'Type how far it comes from the right, in degrees, below zero for the left <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Type its direction in the plan, in degrees from X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Type how far it comes from above, in degrees <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Type how bright it is, in percent <$percent>';
  }

  @override
  String get noteLightNoView => 'Turn the drawing in 3D first.';

  @override
  String get noteLightBrightness =>
      'The brightness has to be from 20 to 300 percent.';

  @override
  String get keywordBrightness => 'Brightness';

  @override
  String get keywordViewer => 'Viewer';

  @override
  String get keywordModel => 'Model';
}

/// The translations for English, as used in Australia (`en_AU`).
class DartCadViewerLocalizationsEnAu extends DartCadViewerLocalizationsEn {
  DartCadViewerLocalizationsEnAu() : super('en_AU');

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get clear => 'Clear';

  @override
  String get layersTitle => 'Layers';

  @override
  String layersVisibleCount(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$visibleString/$totalString';
  }

  @override
  String get newLayer => 'New layer';

  @override
  String get layersShowAll => 'All';

  @override
  String get layersShowNone => 'None';

  @override
  String get layersFilterHint => 'Filter layers';

  @override
  String get noLayers => 'No layers';

  @override
  String get noLayersMatch => 'No layers match';

  @override
  String get layerNameLabel => 'Name';

  @override
  String get layerNameEmpty => 'Enter a name';

  @override
  String get layerNameTaken => 'A layer with that name exists';

  @override
  String get currentLayerTooltip => 'Current layer: new objects go here';

  @override
  String get lockedLayerTooltip => 'Locked: can\'t be selected';

  @override
  String get showOnlyThisLayer => 'Show only this layer';

  @override
  String get makeLayerCurrent => 'Make current';

  @override
  String get lockLayer => 'Lock';

  @override
  String get unlockLayer => 'Unlock';

  @override
  String get layerColor => 'Colour';

  @override
  String get layerOptions => 'Layer options';

  @override
  String get undoLayerColor => 'Layer colour';

  @override
  String get undoLockLayer => 'Lock layer';

  @override
  String get undoUnlockLayer => 'Unlock layer';

  @override
  String get freezeLayer => 'Freeze';

  @override
  String get thawLayer => 'Thaw';

  @override
  String get renameLayer => 'Rename';

  @override
  String get deleteLayer => 'Delete';

  @override
  String get deleteLayerBlocked =>
      'Layer 0, the current layer and layers in use can\'t be deleted';

  @override
  String get frozenLayerTooltip =>
      'Frozen: hidden, with the blocks placed on it';

  @override
  String get undoFreezeLayer => 'Freeze layer';

  @override
  String get undoThawLayer => 'Thaw layer';

  @override
  String get undoRenameLayer => 'Rename layer';

  @override
  String get undoDeleteLayer => 'Delete layer';

  @override
  String get undoLayerVisibility => 'Layer visibility';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'Red';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'White';

  @override
  String get colorGray => 'Grey';

  @override
  String get colorLightGray => 'Light grey';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => 'Default';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Block: $name';
  }

  @override
  String get formatUnknown => 'Unknown';

  @override
  String get osnapEndpoint => 'Endpoint';

  @override
  String get osnapMidpoint => 'Midpoint';

  @override
  String get osnapCenter => 'Centre';

  @override
  String get osnapQuadrant => 'Quadrant';

  @override
  String get osnapNode => 'Node';

  @override
  String get osnapInsertion => 'Insertion';

  @override
  String get osnapIntersection => 'Intersection';

  @override
  String get osnapPerpendicular => 'Perpendicular';

  @override
  String get osnapNearest => 'Nearest';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Line';

  @override
  String get entityPoint => 'Point';

  @override
  String get entityCircle => 'Circle';

  @override
  String get entityArc => 'Arc';

  @override
  String get entityEllipse => 'Ellipse';

  @override
  String get entityPolyline => 'Polyline';

  @override
  String get entity3dPolyline => '3D Polyline';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => '3D Face';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Text';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Dimension';

  @override
  String get entityBlockReference => 'Block Reference';

  @override
  String get entityViewport => 'Viewport';

  @override
  String get entityHatch => 'Hatch';

  @override
  String get entityLeader => 'Leader';

  @override
  String get entityImage => 'Image';

  @override
  String get entityWipeout => 'Wipeout';

  @override
  String get entityMultiline => 'Multiline';

  @override
  String get entityConstructionLine => 'Construction Line';

  @override
  String get entityRay => 'Ray';

  @override
  String get entityTolerance => 'Tolerance';

  @override
  String get entityAttributeDefinition => 'Attribute Definition';

  @override
  String get commandLine => 'Line';

  @override
  String get commandPolyline => 'Polyline';

  @override
  String get commandCircle => 'Circle';

  @override
  String get commandArc => 'Arc';

  @override
  String get commandRectangle => 'Rectangle';

  @override
  String get commandText => 'Text';

  @override
  String get commandAttribute => 'Attribute';

  @override
  String get commandBlock => 'Block';

  @override
  String get commandInsert => 'Insert block';

  @override
  String get commandEditBlock => 'Edit block';

  @override
  String get commandUpdateAttributes => 'Update attributes';

  @override
  String get commandPoint => 'Point';

  @override
  String get commandPolygon => 'Polygon';

  @override
  String get commandDimension => 'Dimension';

  @override
  String get commandHatch => 'Hatch';

  @override
  String get commandMove => 'Move';

  @override
  String get commandCut => 'Cut';

  @override
  String get commandCopyBase => 'Copy with base point';

  @override
  String get commandPaste => 'Paste';

  @override
  String get commandPasteOriginal => 'Paste to original coordinates';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'Nothing has been copied';

  @override
  String get helpCopyclip => 'Copy objects to the clipboard';

  @override
  String get helpCutclip => 'Move objects to the clipboard';

  @override
  String get helpCopybase =>
      'Copy objects to the clipboard, held by a base point';

  @override
  String get helpPasteclip => 'Paste what was copied, at the pointer';

  @override
  String get helpPasteorig => 'Paste what was copied, where it was';

  @override
  String get commandCopy => 'Copy';

  @override
  String get commandRotate => 'Rotate';

  @override
  String get commandScale => 'Scale';

  @override
  String get commandMirror => 'Mirror';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Stretch';

  @override
  String get commandTrim => 'Trim';

  @override
  String get commandExtend => 'Extend';

  @override
  String get commandFillet => 'Fillet';

  @override
  String get commandChamfer => 'Chamfer';

  @override
  String get commandBreak => 'Break';

  @override
  String get commandArray => 'Array';

  @override
  String get commandJoin => 'Join';

  @override
  String get commandExplode => 'Explode';

  @override
  String get commandMatchProperties => 'Match properties';

  @override
  String get commandErase => 'Erase';

  @override
  String get helpLine => 'Draw line segments';

  @override
  String get helpPline => 'Draw a polyline';

  @override
  String get helpCircle => 'Circle by centre and radius';

  @override
  String get helpArc => 'Arc through three points';

  @override
  String get helpRectang => 'Rectangle by two corners';

  @override
  String get helpEllipse => 'Ellipse by its axes';

  @override
  String get helpPolygon => 'Regular polygon by centre or edge';

  @override
  String get helpText => 'Single-line text';

  @override
  String get helpMtext => 'Text on several lines, wrapped in a box';

  @override
  String get helpPoint => 'Point';

  @override
  String get helpAttdef =>
      'Text each reference of a block has its own value for';

  @override
  String get helpBlock => 'Make a block of objects, to insert again and again';

  @override
  String get helpInsert => 'Insert a block';

  @override
  String get helpBedit => 'Change a block everywhere it is placed';

  @override
  String get helpBclose => 'Leave the block being edited';

  @override
  String get helpAttsync =>
      'Give placed blocks the attributes their block has now';

  @override
  String get helpDimlinear => 'Horizontal or vertical dimension';

  @override
  String get helpDimaligned => 'Dimension aligned to two points';

  @override
  String get helpHatch => 'Fill an area or closed objects';

  @override
  String get helpStretch => 'Stretch the points inside a crossing window';

  @override
  String get helpMatchprop => 'Copy properties from one object to others';

  @override
  String get helpJoin => 'Join connected lines, arcs and polylines';

  @override
  String get helpMove => 'Move objects';

  @override
  String get helpCopy => 'Copy objects';

  @override
  String get helpRotate => 'Rotate objects';

  @override
  String get helpScale => 'Scale objects';

  @override
  String get helpMirror => 'Mirror objects';

  @override
  String get helpOffset => 'Offset lines, circles, arcs and polylines';

  @override
  String get helpTrim => 'Trim objects at their intersections';

  @override
  String get helpExtend =>
      'Extend lines, arcs and polylines to the nearest boundary';

  @override
  String get helpFillet =>
      'Round or square the corner between lines, arcs, circles or polyline segments';

  @override
  String get helpChamfer => 'Bevel the corner between two lines';

  @override
  String get helpBreak => 'Remove part of an object, or split it';

  @override
  String get helpExplode => 'Break blocks and polylines into their parts';

  @override
  String get helpArray => 'Copy objects in rows and columns';

  @override
  String get helpArraypolar => 'Copy objects around a centre';

  @override
  String get helpErase => 'Erase objects';

  @override
  String get helpUndo => 'Undo the last change';

  @override
  String get helpRedo => 'Redo';

  @override
  String get helpZoom => 'Zoom extents or window';

  @override
  String get helpDist => 'Measure a distance';

  @override
  String get promptFirstPoint => 'Specify first point';

  @override
  String get promptNextPoint => 'Specify next point';

  @override
  String get promptStartPoint => 'Specify start point';

  @override
  String get promptCenterPoint => 'Specify centre point';

  @override
  String get promptRadius => 'Specify radius (type a value or pick a point)';

  @override
  String get promptArcStart => 'Specify start point of arc';

  @override
  String get promptArcSecond => 'Specify second point of arc';

  @override
  String get promptArcEnd => 'Specify end point of arc';

  @override
  String get promptFirstCorner => 'Specify first corner';

  @override
  String get promptOtherCorner => 'Specify other corner (or @width,height)';

  @override
  String get promptEllipseAxisStart => 'Specify endpoint of axis';

  @override
  String get promptEllipseAxisEnd => 'Specify other endpoint of axis';

  @override
  String get promptEllipseCenter => 'Specify centre of ellipse';

  @override
  String get promptEllipseOther => 'Specify distance to other axis';

  @override
  String promptPolygonSides(String count) {
    return 'Enter number of sides <$count>';
  }

  @override
  String get promptPolygonCenter => 'Specify centre of polygon';

  @override
  String get promptPolygonFit =>
      'Inscribed in circle or circumscribed about it? <Inscribed>';

  @override
  String get promptPolygonEdgeStart => 'Specify first endpoint of edge';

  @override
  String get promptPolygonEdgeEnd => 'Specify second endpoint of edge';

  @override
  String get promptPoint => 'Specify a point';

  @override
  String get promptTextStart => 'Specify start point of text';

  @override
  String promptTextHeight(String height) {
    return 'Specify height <$height>';
  }

  @override
  String get promptTextRotation => 'Specify rotation angle of text <0>';

  @override
  String promptTextStyle(String name) {
    return 'Enter text style name <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'There is no text style called $name';
  }

  @override
  String get promptEnterText => 'Enter text';

  @override
  String get promptAttributeTag =>
      'Enter the attribute\'s tag (its name, without spaces)';

  @override
  String get promptAttributeQuestion =>
      'Enter the question to ask when the block is inserted, or press Enter for none';

  @override
  String get promptAttributeDefault =>
      'Enter the default value, or press Enter for none';

  @override
  String get promptBlockName => 'Enter a name for the block';

  @override
  String promptRedefineBlock(String name) {
    return 'Block \"$name\" already exists. Replace it everywhere? <No>';
  }

  @override
  String get promptInsertName => 'Enter the name of the block to insert';

  @override
  String get promptEditBlock => 'Enter the name of the block to edit';

  @override
  String get promptSyncBlock =>
      'Enter the name of the block whose placed copies to update';

  @override
  String get promptInsertionPoint => 'Specify insertion point';

  @override
  String get promptMtextCorner => 'Specify opposite corner (or type a width)';

  @override
  String get promptMtextNext => 'Enter next line (Enter to finish)';

  @override
  String get promptSelectObjects => 'Select objects';

  @override
  String get promptBasePoint => 'Specify base point';

  @override
  String get promptSecondPoint => 'Specify second point';

  @override
  String get promptSecondPointOrEnter =>
      'Specify second point (Enter to finish)';

  @override
  String get promptRotationAngle => 'Specify rotation angle';

  @override
  String get promptScaleFactor => 'Specify scale factor';

  @override
  String get promptMirrorFirst => 'Specify first point of mirror line';

  @override
  String get promptMirrorSecond => 'Specify second point of mirror line';

  @override
  String get promptEraseSource => 'Erase source objects? <No>';

  @override
  String get promptOffsetDistance => 'Specify offset distance';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Specify offset distance <$distance>';
  }

  @override
  String get promptOffsetSelect => 'Select object to offset (Enter to finish)';

  @override
  String get promptOffsetSide => 'Specify point on side to offset';

  @override
  String get promptTrimSelect => 'Select object to trim (Enter to finish)';

  @override
  String get promptExtendSelect => 'Select object to extend (Enter to finish)';

  @override
  String promptFilletRadius(String radius) {
    return 'Specify fillet radius <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Select first object (radius $radius)';
  }

  @override
  String get promptFilletSecond => 'Select second object';

  @override
  String get promptChamferSecond => 'Select second line';

  @override
  String promptChamferDistance1(String distance) {
    return 'Specify first chamfer distance <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Specify second chamfer distance <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Select first line (distances $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Select object to break';

  @override
  String get promptBreakFirst => 'Specify first break point';

  @override
  String get promptBreakSecond =>
      'Specify second break point (@ splits without a gap)';

  @override
  String get promptArrayRows => 'Enter number of rows <1>';

  @override
  String get promptArrayColumns => 'Enter number of columns <4>';

  @override
  String get promptArrayRowGap => 'Specify the distance between rows';

  @override
  String get promptArrayColumnGap => 'Specify the distance between columns';

  @override
  String get promptPolarCenter => 'Specify centre point of array';

  @override
  String get promptPolarCount => 'Enter number of items <6>';

  @override
  String get promptPolarAngle => 'Specify the angle to fill <360>';

  @override
  String get promptDimFirst => 'Specify first extension line origin';

  @override
  String get promptDimSecond => 'Specify second extension line origin';

  @override
  String get promptDimLocation => 'Specify dimension line location';

  @override
  String promptHatchPick(String pattern) {
    return 'Click inside an area to hatch ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Select closed boundaries, Enter to hatch ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Specify first corner of crossing window';

  @override
  String get promptStretchOpposite => 'Specify opposite corner';

  @override
  String get promptMatchSource => 'Select source object';

  @override
  String get promptMatchDestination =>
      'Select destination object(s) (Enter to finish)';

  @override
  String get keywordClose => 'Close';

  @override
  String get keywordUndo => 'Undo';

  @override
  String get keywordYes => 'Yes';

  @override
  String get keywordNo => 'No';

  @override
  String get keywordRadius => 'Radius';

  @override
  String get keywordCenter => 'Centre';

  @override
  String get keywordEdge => 'Edge';

  @override
  String get keywordInscribed => 'Inscribed';

  @override
  String get keywordCircumscribed => 'Circumscribed';

  @override
  String get keywordHeight => 'Height';

  @override
  String get keywordDistance => 'Distance';

  @override
  String get keywordFirst => 'First point';

  @override
  String get keywordSolid => 'Solid';

  @override
  String get keywordLines => 'Lines';

  @override
  String get keywordCross => 'Cross';

  @override
  String get noteOffsetNothing =>
      'Nothing is left of the object at that distance.';

  @override
  String get noteNoBoundary => 'No boundary in that direction.';

  @override
  String get noteNoCuttingEdge => 'Object does not cross a cutting edge.';

  @override
  String get noteFilletUnsupported =>
      'FILLET works on lines, arcs, circles and 2D polylines.';

  @override
  String get noteFilletFailed => 'No fillet with that radius fits there.';

  @override
  String get noteChamferFailed =>
      'Lines are parallel or too short for those distances.';

  @override
  String get noteBreakUnsupported =>
      'BREAK works on lines, arcs, circles, ellipses and polylines.';

  @override
  String get noteBreakFailed => 'Nothing to break between those points.';

  @override
  String get noteNothingExplodes => 'Nothing in the selection explodes.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects could not be exploded.',
      one: '1 object could not be exploded.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'The selected objects don\'t enclose a closed area.';

  @override
  String get noteHatchNoArea => 'No closed area around that point.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The boundary has $countString gaps, the widest $size at $point.',
      one: 'The boundary has a gap of $size at $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nothing in the selection connects end to end.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects joined into a polyline.',
      one: '1 object joined into a polyline.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'That can\'t be a block\'s name.';

  @override
  String noteBlockInItself(String name) {
    return 'Block \"$name\" can\'t contain itself.';
  }

  @override
  String get noteNoBlocks => 'This drawing has no blocks. Make one with BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'There is no block \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString placed blocks updated.',
      one: '1 placed block updated.',
      zero: 'Nothing to update.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Command: $name';
  }

  @override
  String get historyCancel => '*Cancel*';

  @override
  String historyUndid(String label) {
    return 'Undid $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Unknown command \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Invalid input \"$input\".';
  }

  @override
  String get undoEdit => 'Edit';

  @override
  String get undoAdd => 'Add';

  @override
  String get undoProperties => 'Properties';

  @override
  String get undoGripEdit => 'Grip edit';

  @override
  String get promptAreaObject => 'Select a closed object';

  @override
  String get keywordObject => 'Object';

  @override
  String noteArea(String area, String perimeter) {
    return 'Area $area, perimeter $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Total area $area';
  }

  @override
  String get noteAreaNotClosed =>
      'That object isn\'t closed, so it has no area.';

  @override
  String get helpArea => 'Measure an area and its perimeter';

  @override
  String get helpFind => 'Find text in the drawing';

  @override
  String get findHint => 'Find text';

  @override
  String get findNoMatches => 'No matches';

  @override
  String get findPrevious => 'Previous match (Shift+Enter)';

  @override
  String get findNext => 'Next match (Enter)';

  @override
  String get findClose => 'Close (Esc)';

  @override
  String get keywordAngle => 'Angle';

  @override
  String get keywordDiameter => 'Diameter';

  @override
  String get keywordDirection => 'Direction';

  @override
  String get keywordHalfwidth => 'Halfwidth';

  @override
  String get keywordLength => 'Length';

  @override
  String get keywordPoints => 'Points';

  @override
  String get keywordReference => 'Reference';

  @override
  String get keywordSecond => 'Second point';

  @override
  String get keywordWidth => 'Width';

  @override
  String get promptCircleFirst => 'Specify first point on circle';

  @override
  String get promptCircleSecond => 'Specify second point on circle';

  @override
  String get promptCircleThird => 'Specify third point on circle';

  @override
  String get promptDiameter =>
      'Specify diameter (type a value or pick a point)';

  @override
  String get promptDiameterFirst => 'Specify first endpoint of diameter';

  @override
  String get promptDiameterSecond => 'Specify second endpoint of diameter';

  @override
  String promptWidthStart(String width) {
    return 'Specify starting width <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Specify ending width <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Specify starting half-width <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Specify ending half-width <$width>';
  }

  @override
  String get promptSegmentLength => 'Specify length of segment';

  @override
  String get promptArcAngle => 'Specify included angle';

  @override
  String get promptArcRadius => 'Specify radius of arc';

  @override
  String get promptArcDirection => 'Specify start direction of arc';

  @override
  String get promptChordLength => 'Specify length of chord';

  @override
  String get promptChordDirection => 'Specify direction of chord';

  @override
  String get promptReferenceAngle => 'Specify reference angle <0>';

  @override
  String get promptReferenceLength => 'Specify reference length <1>';

  @override
  String get promptNewAngle => 'Specify new angle';

  @override
  String get promptNewLength => 'Specify new length';

  @override
  String notePolylineWidth(String width) {
    return 'Current line width is $width';
  }

  @override
  String get keywordAll => 'All';

  @override
  String get keywordLast => 'Last';

  @override
  String get keywordPrevious => 'Previous';

  @override
  String get keywordExtents => 'Extents';

  @override
  String get promptZoom => 'Drag a box, or type a scale such as 2x';

  @override
  String get keywordFence => 'Fence';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Exit';

  @override
  String get promptStretchPoint => 'Specify stretch point';

  @override
  String get promptRemoveObjects =>
      'Select objects to remove from the selection';

  @override
  String get commandLengthen => 'Lengthen';

  @override
  String get commandDivide => 'Divide';

  @override
  String get commandMeasure => 'Measure';

  @override
  String get commandAlign => 'Align';

  @override
  String get helpLengthen => 'Change the length of lines, arcs and polylines';

  @override
  String get helpDivide => 'Put points between equal parts of an object';

  @override
  String get helpMeasure => 'Put points at equal distances along an object';

  @override
  String get helpAlign => 'Move and turn objects to line up with points';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamic';

  @override
  String get keywordPercent => 'Percent';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Choose how to change the length, or select an object to see it';

  @override
  String get promptLengthenSelect =>
      'Select object to change (Enter to finish)';

  @override
  String get promptLengthenEnd => 'Specify new endpoint';

  @override
  String get promptLengthenDelta => 'Enter change in length';

  @override
  String get promptLengthenDeltaAngle => 'Enter change in angle';

  @override
  String get promptLengthenPercent => 'Enter percentage of present length';

  @override
  String get promptLengthenTotal => 'Enter total length';

  @override
  String get promptLengthenTotalAngle => 'Enter total angle';

  @override
  String noteLength(String length) {
    return 'Length $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Length $length, included angle $angle';
  }

  @override
  String get noteLengthenFailed => 'The object can\'t be made that length';

  @override
  String get noteLengthenUnsupported =>
      'Only lines, arcs and open polylines can be lengthened';

  @override
  String get noteLengthenArcsOnly => 'Only arcs can be lengthened by angle';

  @override
  String get promptDivideSelect => 'Select object to divide';

  @override
  String get promptDivideCount => 'Enter number of segments';

  @override
  String get promptMeasureSelect => 'Select object to measure';

  @override
  String get promptMeasureStep => 'Enter length of segment';

  @override
  String get noteDivideUnsupported =>
      'Points can\'t be placed along that object';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Points added: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Specify first source point';

  @override
  String get promptAlignTo1 => 'Specify first destination point';

  @override
  String get promptAlignFrom2 =>
      'Specify second source point (Enter to only move)';

  @override
  String get promptAlignTo2 => 'Specify second destination point';

  @override
  String get promptAlignFrom3 =>
      'Specify third source point (Enter to continue)';

  @override
  String get promptAlignTo3 => 'Specify third destination point';

  @override
  String get promptAlignScale => 'Scale objects to the alignment points? <No>';

  @override
  String get helpMview => 'Show the model on a layout, in a viewport';

  @override
  String get keywordFit => 'Fit';

  @override
  String get noteViewportOnLayout =>
      'Viewports go on a layout. Open a layout first.';

  @override
  String get commandSelectSimilar => 'Select similar';

  @override
  String get commandIsolateObjects => 'Isolate objects';

  @override
  String get commandHideObjects => 'Hide objects';

  @override
  String get commandShowHidden => 'Show hidden objects';

  @override
  String get helpSelectSimilar => 'Select objects like the ones picked';

  @override
  String get helpIsolateObjects => 'Hide everything but the objects picked';

  @override
  String get helpLayiso => 'Show only the layers of the objects picked';

  @override
  String get helpLayuniso => 'Bring back the layers LAYISO hid or locked';

  @override
  String get helpLayoff => 'Turn off the layers of the objects picked';

  @override
  String get keywordSettings => 'Settings';

  @override
  String get keywordOff => 'Off';

  @override
  String promptSimilarBy(String properties) {
    return 'Same type and: $properties';
  }

  @override
  String get promptLayisoOthers => 'Other layers';

  @override
  String get noteNothingHidden => 'No objects are hidden';

  @override
  String get noteNoIsolatedLayers => 'No layers to bring back';

  @override
  String get keywordLayer => 'Layer';

  @override
  String get keywordColor => 'Colour';

  @override
  String get keywordLinetype => 'Linetype';

  @override
  String get keywordLineweight => 'Lineweight';

  @override
  String get keywordName => 'Name';

  @override
  String get keywordLock => 'Lock';

  @override
  String get commandDonut => 'Donut';

  @override
  String get helpSpline => 'Smooth curve through points';

  @override
  String get helpXline => 'Construction line without ends';

  @override
  String get helpRay => 'Line that starts at a point and never ends';

  @override
  String get helpDonut => 'Filled ring or disc';

  @override
  String get helpList => 'Tell the layer, position and size of objects';

  @override
  String get helpId => 'Tell the coordinates of a point';

  @override
  String get helpCal => 'Work out a sum';

  @override
  String get promptExpression => 'Type a sum';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertical';

  @override
  String get keywordBisect => 'Bisect';

  @override
  String get keywordThrough => 'Through';

  @override
  String get keywordMethod => 'Method';

  @override
  String get keywordFitPoints => 'Fit';

  @override
  String get keywordControl => 'Control';

  @override
  String get promptThroughPoint => 'Specify through point';

  @override
  String get promptXlineAngle => 'Enter angle of line <0>';

  @override
  String get promptSelectLine => 'Select a straight line';

  @override
  String get promptAngleVertex => 'Specify angle vertex point';

  @override
  String get promptAngleStart => 'Specify angle start point';

  @override
  String get promptAngleEnd => 'Specify angle end point';

  @override
  String get promptOffsetOrThrough => 'Specify offset distance <Through>';

  @override
  String get noteNotALine => 'That object isn\'t a straight line';

  @override
  String get promptSplineMethod =>
      'Draw through fit points or by control points?';

  @override
  String get promptFirstControlPoint => 'Specify first control point';

  @override
  String get promptNextControlPoint => 'Specify next control point';

  @override
  String get promptStartTangent =>
      'Specify start tangent (Enter for a natural end)';

  @override
  String get promptEndTangent =>
      'Specify end tangent (Enter for a natural end)';

  @override
  String promptDonutInner(String diameter) {
    return 'Specify inside diameter <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Specify outside diameter <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Specify centre of donut (Enter to finish)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objects: $countString, total length $length';
  }

  @override
  String get helpDimradius => 'Radius of a circle or arc';

  @override
  String get helpDimdiameter => 'Diameter of a circle or arc';

  @override
  String get helpDimangular => 'Angle between lines, of an arc or at a vertex';

  @override
  String get helpDimordinate => 'X or Y coordinate of a point';

  @override
  String get helpDimcontinue => 'Dimensions in a row from the last one';

  @override
  String get helpDimbaseline =>
      'Dimensions from the same start as the last one';

  @override
  String get keywordAligned => 'Aligned';

  @override
  String get keywordAngular => 'Angular';

  @override
  String get keywordOrdinate => 'Ordinate';

  @override
  String get keywordContinue => 'Continue';

  @override
  String get keywordBaseline => 'Baseline';

  @override
  String get keywordSelect => 'Select';

  @override
  String get keywordXdatum => 'X coordinate';

  @override
  String get keywordYdatum => 'Y coordinate';

  @override
  String get promptDimArc => 'Select arc or circle';

  @override
  String get promptDimAngle =>
      'Select arc, circle or line (Enter to give a vertex)';

  @override
  String get promptDimSecondLine => 'Select second line';

  @override
  String get promptDimVertex => 'Specify angle vertex';

  @override
  String get promptDimAngleFirst => 'Specify first angle endpoint';

  @override
  String get promptDimAngleSecond => 'Specify second angle endpoint';

  @override
  String get promptDimArcLocation => 'Specify dimension arc location';

  @override
  String get promptDimFeature => 'Specify the point to measure';

  @override
  String get promptDimLeaderEnd => 'Specify leader endpoint';

  @override
  String get promptDimSelect =>
      'Select the dimension to go on from, near the end to use';

  @override
  String get noteDimArc => 'Pick an arc or a circle.';

  @override
  String get noteDimAngle => 'Pick an arc, a circle or a line.';

  @override
  String get noteDimLine => 'Pick a line.';

  @override
  String get noteDimParallel =>
      'Those lines are parallel, so there is no angle between them.';

  @override
  String get noteDimNone => 'There is no dimension to go on from yet.';

  @override
  String get noteDimContinue =>
      'Radius and diameter dimensions can\'t be continued.';

  @override
  String get commandPedit => 'Edit polyline';

  @override
  String get helpPedit => 'Edit a polyline: join, width, corners, curves';

  @override
  String get keywordOpen => 'Open';

  @override
  String get keywordDecurve => 'Decurve';

  @override
  String get keywordReverse => 'Reverse';

  @override
  String get keywordAddVertex => 'Add vertex';

  @override
  String get keywordRemoveVertex => 'Remove vertex';

  @override
  String get keywordMultiple => 'Multiple';

  @override
  String get promptPedit => 'Select a polyline, line or arc';

  @override
  String get promptPeditOption => 'Choose what to change (Enter to finish)';

  @override
  String get promptPeditWidth => 'Specify new width for all segments';

  @override
  String get promptAddVertex =>
      'Click the polyline where to add a vertex (Enter when done)';

  @override
  String get promptPlaceVertex => 'Specify location for the new vertex';

  @override
  String get promptRemoveVertex => 'Click a vertex to remove (Enter when done)';

  @override
  String get notePeditUnsupported =>
      'Only polylines, lines and arcs can be edited this way';

  @override
  String get notePeditNoCurve => 'A curve needs at least three points';

  @override
  String get noteVertexNeeded => 'The polyline needs its remaining vertices';

  @override
  String get osnapTangent => 'Tangent';

  @override
  String get osnapNone => 'None';

  @override
  String noteNoSnap(String snap) {
    return 'Not found here: $snap';
  }

  @override
  String get noteHeightIgnored => 'The Z value was ignored';

  @override
  String get helpMspace => 'Work on the model in a viewport of the layout';

  @override
  String get helpPspace => 'Go back from a viewport to the layout';

  @override
  String get noteNoViewport =>
      'This layout has no viewport to work in. Draw one with MVIEW.';

  @override
  String get freezeInViewport => 'Freeze in this viewport';

  @override
  String get thawInViewport => 'Thaw in this viewport';

  @override
  String get keywordStyle => 'Style';

  @override
  String get newLayout => 'New layout';

  @override
  String get copyLayout => 'Copy layout';

  @override
  String get renameLayout => 'Rename layout';

  @override
  String get deleteLayout => 'Delete layout';

  @override
  String get pageSetup => 'Page setup';

  @override
  String get layoutMenu => 'Layout options';

  @override
  String get layoutNameTaken => 'A layout with that name exists';

  @override
  String get layoutNameInvalid =>
      'A name can\'t be longer than 255 characters or contain any of < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revision cloud';

  @override
  String get commandOverkill => 'Remove duplicates';

  @override
  String get commandPurge => 'Purge';

  @override
  String get helpCloud => 'Revision cloud round a change';

  @override
  String get helpOverkill => 'Remove duplicate and overlapping objects';

  @override
  String get helpPurge => 'Remove blocks, layers and styles that nothing uses';

  @override
  String get keywordArcLength => 'Arc length';

  @override
  String get keywordRectangular => 'Rectangular';

  @override
  String get keywordPolygonal => 'Polygonal';

  @override
  String get keywordBlocks => 'Blocks';

  @override
  String get keywordLayers => 'Layers';

  @override
  String get keywordLinetypes => 'Linetypes';

  @override
  String get keywordTextStyles => 'Text styles';

  @override
  String get keywordDimStyles => 'Dimension styles';

  @override
  String promptCloudArc(String length) {
    return 'Specify arc length <$length>';
  }

  @override
  String get promptCloudObject => 'Select the object to turn into a cloud';

  @override
  String get promptPurge => 'Choose what to remove (Enter to finish)';

  @override
  String get noteCloudUnsupported =>
      'That object can\'t be turned into a cloud';

  @override
  String get noteNoDuplicates => 'No duplicate or overlapping objects found';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicates removed: $duplicatesString, joined into others: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nothing unused to remove';

  @override
  String noteUnused(String list) {
    return 'Unused: $list';
  }

  @override
  String notePurged(String list) {
    return 'Removed: $list';
  }

  @override
  String get promptBlocksAlong => 'Turn the blocks to follow the object? <Yes>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocks added: $countString';
  }

  @override
  String get commandClipViewport => 'Clip viewport';

  @override
  String get helpVpclip => 'Cut a viewport to another shape';

  @override
  String get promptViewport => 'Select a viewport';

  @override
  String get promptViewportShape =>
      'Select a closed object for the edge of the viewport';

  @override
  String get noteViewportShape =>
      'A viewport can be cut to a closed polyline, circle, ellipse or spline that lies flat on the sheet.';

  @override
  String get keywordDelete => 'Delete';

  @override
  String get promptLeaderStart => 'Specify what the arrow points at';

  @override
  String get promptLeaderNext => 'Specify next point (Enter to type the note)';

  @override
  String get promptLeaderText => 'Enter the note (Enter for none)';

  @override
  String get helpLeader => 'Arrow with a note';

  @override
  String get promptPolyline2d => 'Select a 2D polyline';

  @override
  String noteCornersCut(int done, int left) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat leftNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String leftString = leftNumberFormat.format(left);

    return 'Corners changed: $doneString, left as they were: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER works on lines, and on two segments of one 2D polyline.';

  @override
  String get keywordArea => 'Area';

  @override
  String get keywordDimensions => 'Dimensions';

  @override
  String promptLineWidth(String width) {
    return 'Specify line width <$width>';
  }

  @override
  String get promptRectArea => 'Enter area of the rectangle';

  @override
  String get promptRectWidth => 'Specify width of the rectangle';

  @override
  String get promptRectHeight => 'Specify height of the rectangle';

  @override
  String get promptRectSide =>
      'Click on the side of the corner where the rectangle goes';

  @override
  String get keywordTwoTangents => '2 tangents, radius';

  @override
  String get keywordThreeTangents => '3 tangents';

  @override
  String get promptTangentFirst => 'Select first object the circle touches';

  @override
  String get promptTangentSecond => 'Select second object the circle touches';

  @override
  String get promptTangentThird => 'Select third object the circle touches';

  @override
  String promptTangentRadius(String radius) {
    return 'Specify radius of circle <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'A circle can touch lines, arcs, circles and 2D polylines.';

  @override
  String get noteNoTangentCircle => 'No such circle touches these objects.';

  @override
  String get commandExtrude => 'Extrude';

  @override
  String get commandRevolve => 'Revolve';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Make a solid by raising an outline';

  @override
  String get helpRevolve => 'Make a solid by turning an outline about an axis';

  @override
  String get helpSweep => 'Make a solid by taking an outline along a path';

  @override
  String get helpLoft => 'Make a solid between outlines above each other';

  @override
  String get keywordTaper => 'Taper';

  @override
  String promptExtrudeHeight(String height) {
    return 'Specify height of extrusion <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Specify angle of taper <$angle>';
  }

  @override
  String get promptAxisStart => 'Specify start of axis';

  @override
  String get promptAxisEnd => 'Specify end of axis';

  @override
  String get promptAxisObject => 'Select a line as axis';

  @override
  String promptRevolveAngle(String angle) {
    return 'Specify angle of revolution <$angle>';
  }

  @override
  String get promptSweepPath => 'Select the path to sweep along';

  @override
  String get notePathUnsupported =>
      'A path can be a line, a curve, a helix or a 2D polyline. 3D polylines and sloping lines don\'t work yet.';

  @override
  String get promptLoftSection =>
      'Select closed outlines from the bottom up (Enter when done)';

  @override
  String get promptLoftTip => 'Specify point where the solid ends';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Specify height of outline $number above the one before <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'A closed outline is needed: a circle, a closed polyline, or lines and arcs that meet.';

  @override
  String noteSolidFailed(String reason) {
    return 'The solid can\'t be made: $reason';
  }

  @override
  String get commandUnion => 'Union';

  @override
  String get commandSubtract => 'Subtract';

  @override
  String get commandIntersect => 'Intersect';

  @override
  String get helpUnion => 'Join solids into one';

  @override
  String get helpSubtract => 'Cut solids away from others';

  @override
  String get helpIntersect => 'Keep only what solids have in common';

  @override
  String get promptSolidsToCombine =>
      'Select solids to combine (Enter when done)';

  @override
  String get promptSolidsToCutAway =>
      'Select solids to cut away (Enter when done)';

  @override
  String get noteNeedsSolids => 'Not enough solids were selected.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Left out: $countString. Sheet metal, mirrored or stretched parts and other objects can\'t be combined.';
  }

  @override
  String get noteSeenFromEdge =>
      'Turn the view a little: the drawing plane is seen from its edge';

  @override
  String get showAllLayers => 'Show all layers';

  @override
  String get hideAllLayers => 'Hide all layers';

  @override
  String get promptPartsToCutFrom =>
      'Select solids or a sheet metal part to cut from (Enter when done)';

  @override
  String get noteSheetAlone =>
      'Sheet metal is cut one part at a time. The other parts were left out.';

  @override
  String get commandScanAlign => 'Line up scan';

  @override
  String get helpScanAlign => 'Put a 3D scan level, square and at zero';

  @override
  String get promptScanLevel =>
      'Click the floor or another surface to make level, or press Enter to skip';

  @override
  String get promptScanSquare =>
      'Click a wall or side to set square to X and Y, or press Enter to skip';

  @override
  String get promptScanZero =>
      'Click a point to put at X 0, Y 0, or press Enter to finish';

  @override
  String get promptScanLooking => 'Looking for the floor and walls…';

  @override
  String get keywordAutomatic => 'Automatic';

  @override
  String get noteNeedsScan => 'Click a 3D scan, in the 3D view';

  @override
  String get noteScanNotFlat => 'No flat surface found there';

  @override
  String get noteScanNotUpright => 'That is level. Click something upright.';

  @override
  String measureGap(String length) {
    return 'Between surfaces $length';
  }

  @override
  String get helpMove3d => 'Move objects in any direction, up and down too';

  @override
  String get helpRotate3d => 'Rotate objects about an axis through a point';

  @override
  String get helpRotateAxis => 'Rotate objects about any line in space';

  @override
  String get helpScale3d => 'Scale objects about a point in space';

  @override
  String get helpMirror3d => 'Mirror objects in any plane';

  @override
  String get helpArray3d =>
      'Copy objects in rows, columns and levels, or around an axis';

  @override
  String get promptAxisThrough => 'Specify a point on the axis';

  @override
  String get promptAxisCurve => 'Select a line, circle or arc';

  @override
  String get promptAxisDirection => 'Specify the direction of the axis';

  @override
  String get promptAngleOrStart => 'Specify rotation angle or start point';

  @override
  String get promptPlaneFirst => 'Specify first point on the mirror plane';

  @override
  String get promptPlaneSecond => 'Specify second point on the mirror plane';

  @override
  String get promptPlaneThird => 'Specify third point on the mirror plane';

  @override
  String get promptPlaneThrough => 'Specify a point on the plane';

  @override
  String get promptPlaneFacing => 'Specify a point the plane faces';

  @override
  String get promptPlaneObject => 'Select a circle, arc, flat polyline or face';

  @override
  String get promptArrayType => 'Specify the type of array';

  @override
  String get promptArrayLevels => 'Enter number of levels <1>';

  @override
  String get promptArrayLevelGap => 'Specify the distance between levels';

  @override
  String get promptArrayTurn => 'Rotate the copies?';

  @override
  String get noteNoAxis => 'That has no axis';

  @override
  String get noteNoPlane => 'That isn\'t flat';

  @override
  String get keywordXaxis => 'X axis';

  @override
  String get keywordYaxis => 'Y axis';

  @override
  String get keywordZaxis => 'Z axis';

  @override
  String get keywordFree => 'Free';

  @override
  String get keywordView => 'View';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Slice scan';

  @override
  String get helpScanSlice => 'Cut a 3D scan into lines, arcs and circles';

  @override
  String get promptScanSlice =>
      'Click the scan at the height to cut it, or type the height';

  @override
  String get promptScanSliceFrom =>
      'Click a point the upright cut goes through';

  @override
  String get promptScanSliceTo => 'Click a second point for the upright cut';

  @override
  String get promptScanThickness =>
      'Type how thick a slice of points to use, or press Enter for automatic';

  @override
  String get promptScanCutting => 'Finding lines and arcs…';

  @override
  String get keywordUpright => 'Upright';

  @override
  String get keywordLevel => 'Level';

  @override
  String get keywordThickness => 'Thickness';

  @override
  String get noteScanNothingCut =>
      'No lines found there. Try another height or place.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outlines drawn',
      one: '1 outline drawn',
    );
    return '$_temp0 on the layer Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Sheet metal isn\'t scaled: change its dimensions instead';

  @override
  String get noteDimUnsure =>
      'The real size between these points can\'t be told from this view, so the dimension shows a red question mark. Pick points on edges of the part, or a view that shows it from straight ahead.';

  @override
  String get noteDimAtAngle =>
      'This view is at an angle, so the size is the one on the sheet. Pick both points on edges of the model for the true size.';

  @override
  String get commandHelix => 'Helix';

  @override
  String get helpHelix => 'Draw a helix, to sweep a spring or a thread along';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Specify top radius <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Specify top diameter <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Specify height of helix <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Specify number of turns <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Specify height of each turn <$pitch>';
  }

  @override
  String get noteHelixTurns => 'A helix can have up to 500 turns.';

  @override
  String get keywordTurns => 'Turns';

  @override
  String get keywordPitch => 'Pitch';

  @override
  String get keywordLeftHand => 'Left-hand';

  @override
  String get keywordRightHand => 'Right-hand';

  @override
  String get noteFitsRefuse => 'The fits don\'t allow that, so nothing moved';

  @override
  String get noteFitsShort => 'The fits kept it from going all the way there';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Fitted parts moved along: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Parts that lost their fits: $countString';
  }

  @override
  String get commandViewportSettings => 'Viewport settings';

  @override
  String get helpVpset => 'Name, scale, view and lock of a viewport';

  @override
  String get promptViewportSetting => 'What to change';

  @override
  String get promptViewportName => 'Name of the viewport';

  @override
  String get promptViewportScale => 'Scale, such as 1:50';

  @override
  String get promptViewportView => 'Where to look from';

  @override
  String get noteViewportLocked =>
      'The viewport is locked. Unlock it to change its scale or view.';

  @override
  String get keywordOn => 'On';

  @override
  String get keywordUnlock => 'Unlock';

  @override
  String get viewCurrent => 'Current 3D view';

  @override
  String get viewTop => 'Top';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewFront => 'Front';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get viewRight => 'Right';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get commandViewBase => '2D view';

  @override
  String get commandViewProj => 'Projected view';

  @override
  String get commandFlatshot => 'Flat lines';

  @override
  String get helpViewBase =>
      'Draw 3D parts from one side, then the sides next to it';

  @override
  String get helpViewProj => 'Draw the sides next to a 2D view';

  @override
  String get helpFlatshot => 'Draw 3D parts as seen now, as plain lines';

  @override
  String get promptSelectParts =>
      'Select 3D parts, or press Enter for the whole model';

  @override
  String get promptViewSide => 'Choose the side to look at';

  @override
  String promptViewScale(String scale) {
    return 'Specify scale of the view, such as 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Select a 2D view';

  @override
  String get promptViewPosition => 'Specify position of the view';

  @override
  String get promptProjectedView =>
      'Specify position of a projected view, or press Enter to finish';

  @override
  String get noteNoParts => 'There are no 3D parts to draw';

  @override
  String get noteHiddenLinesOn => 'Hidden lines will show';

  @override
  String get noteHiddenLinesOff => 'Hidden lines won\'t show';

  @override
  String get noteTangentLinesOn => 'Tangent lines will show';

  @override
  String get noteTangentLinesOff => 'Tangent lines won\'t show';

  @override
  String noteNotAScale(String text) {
    return '$text is not a scale';
  }

  @override
  String get keywordOrientation => 'Orientation';

  @override
  String get keywordHidden => 'Hidden lines';

  @override
  String get keywordTangent => 'Tangent lines';

  @override
  String get keywordThirdAngle => 'Third angle';

  @override
  String get keywordFirstAngle => 'First angle';

  @override
  String get keywordSwIso => 'SW isometric';

  @override
  String get keywordSeIso => 'SE isometric';

  @override
  String get keywordNeIso => 'NE isometric';

  @override
  String get keywordNwIso => 'NW isometric';

  @override
  String get promptExtrudeFrom =>
      'Specify a point, then how far sideways the other end goes';

  @override
  String get promptExtrudeTo =>
      'Specify where the other end goes from that point';

  @override
  String get promptExtrudePath => 'Select a sloping line or a curve to follow';

  @override
  String get keywordPath => 'Path';

  @override
  String get keywordSmooth => 'Smooth';

  @override
  String get keywordStraight => 'Straight';

  @override
  String get keywordNormal => 'Square ends';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count dimensions on layouts no longer fit the model. They are marked in red: drag their ends to where they belong.',
      one: '1 dimension on a layout no longer fits the model. It is marked in red: drag its ends to where they belong.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Section view';

  @override
  String get helpViewSection => 'Cut the parts along a line on a 2D view';

  @override
  String get promptSectionStart => 'Specify start of the cutting line';

  @override
  String get promptSectionNext => 'Specify next point of the cutting line';

  @override
  String get promptSectionMiddle =>
      'Specify where the cut ends, in the middle of the parts';

  @override
  String get promptSectionPosition => 'Specify position of the section view';

  @override
  String get keywordFullSection => 'Full section';

  @override
  String get keywordHalfSection => 'Half section';

  @override
  String get keywordSteppedSection => 'Stepped section';

  @override
  String get commandScanFit => 'Fit part to scan';

  @override
  String get helpScanFit =>
      'Fit an editable sheet metal part to a 3D scan of one';

  @override
  String get commandScanCompare => 'Compare scan with parts';

  @override
  String get helpScanCompare =>
      'Show in colour how far a 3D scan is from the parts';

  @override
  String get keywordRound => 'Round';

  @override
  String get keywordOtherside => 'Otherside';

  @override
  String promptScanFit(String size) {
    return 'Press Enter to fit a sheet metal part to the scan, with sizes rounded to $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Click the scan to fit a sheet metal part to, with sizes rounded to $size';
  }

  @override
  String get promptScanFitRound =>
      'Type what to round sizes to, or 0 to keep them as measured';

  @override
  String get promptScanFitThickness =>
      'Type how thick the sheet is, or press Enter to measure it';

  @override
  String get promptScanFitting => 'Finding flat sides, bends and holes…';

  @override
  String get promptScanComparing => 'Measuring from the scan to the parts…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick (measured $measured), $_temp0, $_temp1';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick, $_temp0, $_temp1';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Half of the scan is within $half of the part, 95% within $most';
  }

  @override
  String get noteScanUnproven =>
      'Not proven on real scans yet. Check sizes on the real part before you make anything.';

  @override
  String get noteScanSideUnknown =>
      'The scan doesn\'t show which side the material is on. If it is wrong, undo and use Otherside.';

  @override
  String get noteScanOtherSideOn =>
      'Material goes on the other side of the scan';

  @override
  String get noteScanOtherSideOff =>
      'Material goes on the likely side of the scan';

  @override
  String noteScanLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flat pieces were',
      one: '1 flat piece was',
    );
    return '$_temp0 left out, as no bend was found to join';
  }

  @override
  String noteScanGaps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gaps in the scan were',
      one: '1 gap in the scan was',
    );
    return '$_temp0 filled. Check that none is a hole.';
  }

  @override
  String get noteScanFewEdges =>
      'The edges of the sheet are hardly in the scan, so its outline is less certain';

  @override
  String get noteScanOneSide =>
      'Only one side of the sheet is in the scan, so its thickness can\'t be measured';

  @override
  String get noteScanNoSheet => 'No flat sheet found in the scan';

  @override
  String get noteScanNoFit => 'No sheet metal part fits the scan';

  @override
  String get noteScanNoPart => 'No part is near the scan';

  @override
  String get scanLegendInside => 'Inside';

  @override
  String get scanLegendOutside => 'Outside';

  @override
  String get scanLegendFar => 'Grey isn\'t near a part';

  @override
  String get commandViewEdit => 'Edit view';

  @override
  String get helpViewEdit => 'Change the lines and the scale of 2D views';

  @override
  String get promptSelectViews => 'Select 2D views';

  @override
  String get promptEditView =>
      'Choose what to change, or press Enter to finish';

  @override
  String get noteNoViews => 'There is no 2D view of 3D parts among these';

  @override
  String get noteCenterLinesOn => 'Centre lines will show';

  @override
  String get noteCenterLinesOff => 'Centre lines won\'t show';

  @override
  String get keywordCenterLines => 'Centre lines';

  @override
  String get commandFourViews => 'Four views';

  @override
  String get helpVports =>
      'Front, top, side and corner views of the model on a layout';

  @override
  String promptFourViews(String projection) {
    return 'First corner for the four views ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'There is nothing in the model to show, or no room for the views.';

  @override
  String get commandAlignViewport => 'Align viewports';

  @override
  String get helpVpalign => 'Line up what a viewport shows with another';

  @override
  String get promptAlignViewportTo => 'Viewport to line up with';

  @override
  String get promptAlignViewport => 'Viewport to move into line';

  @override
  String get noteViewportsNotInLine =>
      'These two views have no direction in common to line up.';

  @override
  String get selectLayerObjects => 'Select its objects';

  @override
  String get zoomToLayer => 'Zoom to layer';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Nothing on layer $layer to show or select here.';
  }

  @override
  String get commandLayerCurrent => 'Make layer current';

  @override
  String get commandToCurrentLayer => 'Move to current layer';

  @override
  String get commandThawLayers => 'Thaw all layers';

  @override
  String get commandTurnOnLayers => 'Turn on all layers';

  @override
  String get promptLayerObject => 'Select an object on the layer';

  @override
  String noteCurrentLayer(String name) {
    return 'Current layer: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'The current layer can\'t be frozen';

  @override
  String get commandViewportLayers => 'Viewport layers';

  @override
  String get helpVplayer => 'Hide or recolour layers in one viewport only';

  @override
  String get promptViewportLayers =>
      'Click an object on the layer, or type layer names';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in this viewport';
  }

  @override
  String get promptLayerColor => 'Colour number (1 to 255) or red,green,blue';

  @override
  String noteNoSuchLayer(String name) {
    return 'No layer is called $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name is not a colour';
  }

  @override
  String get keywordReset => 'Reset';

  @override
  String onlyInViewport(String viewport) {
    return 'Only in $viewport';
  }

  @override
  String get colorInViewport => 'Colour in this viewport';

  @override
  String get colorAsLayer => 'Same as the layer';

  @override
  String get undoRenameBlock => 'Rename block';

  @override
  String get undoDeleteBlock => 'Delete block';

  @override
  String get selectBlockCopies => 'Select its copies';

  @override
  String get zoomToBlockCopies => 'Zoom to its copies';

  @override
  String noteBlockNotHere(String name) {
    return 'Block \"$name\" has no copy here to show or select.';
  }

  @override
  String get commandViewDetail => 'Detail view';

  @override
  String get helpViewDetail => 'Draw a part of a 2D view at a larger scale';

  @override
  String get promptDetailCenter => 'Specify centre of the detail';

  @override
  String get promptDetailRadius => 'Specify radius of the detail';

  @override
  String get promptDetailPosition => 'Specify position of the detail view';

  @override
  String get commandViewBreak => 'Break view';

  @override
  String get helpViewBreak => 'Leave out the middle of a long 2D view';

  @override
  String get promptBreakStart => 'Specify where the break starts';

  @override
  String get promptBreakEnd => 'Specify where the break ends';

  @override
  String get noteBreakTooShort =>
      'The break is too short to leave anything out';

  @override
  String get keywordRestoreView => 'Restore';

  @override
  String get commandViewUpdate => 'Update views';

  @override
  String get helpViewUpdate => 'Draw 2D views again after parts were changed';

  @override
  String get promptUpdateViews =>
      'Select 2D views, or press Enter for all of them';

  @override
  String get noteViewsUpdated => 'The views are up to date';

  @override
  String get noteViewsKept =>
      'Views of parts that are gone were left as they were. The others are up to date.';

  @override
  String get commandRuledShell => 'Ruled shell';

  @override
  String get helpRuledShell =>
      'Bend a sheet between two outlines, as for a duct';

  @override
  String get keywordInside => 'Inside';

  @override
  String get keywordOutside => 'Outside';

  @override
  String get promptRuledLower => 'Select the lower outline, closed or open';

  @override
  String get promptRuledUpper => 'Select the upper outline';

  @override
  String promptRuledHeight(String distance) {
    return 'Specify height of the upper outline above the lower one <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Specify sheet thickness <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Specify inside bend radius <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Pick a circle, an arc or a polyline without free curves.';

  @override
  String get noteRuledMixed => 'Both outlines have to be closed, or both open.';

  @override
  String get commandXattach => 'Attach drawing';

  @override
  String get commandXref => 'External reference';

  @override
  String get helpXref => 'Reload, detach or bind an external reference';

  @override
  String promptXrefPlace(String name) {
    return 'Specify where $name goes';
  }

  @override
  String get promptXrefName => 'Enter the name of the reference';

  @override
  String promptXrefAction(String name) {
    return 'What to do with $name?';
  }

  @override
  String get noteNoXrefs => 'This drawing shows no other files.';

  @override
  String noteXrefNotRead(String name) {
    return 'The file of $name has not been read.';
  }

  @override
  String get keywordReload => 'Reload';

  @override
  String get keywordDetach => 'Detach';

  @override
  String get keywordBind => 'Bind';

  @override
  String get noteSheetJoinAlone =>
      'Solids are joined to one sheet metal part at a time. The other parts were left out.';

  @override
  String get commandPull => 'Push and pull';

  @override
  String get helpPull => 'Pull a flat face of a solid out, or push it in';

  @override
  String get promptPullFace => 'Select a flat face of a solid';

  @override
  String get promptPullDistance =>
      'Specify how far to pull the face out, below zero to push it in';

  @override
  String get notePullFlat => 'Only the flat faces of solids can be pulled.';

  @override
  String get notePullSheet =>
      'Faces of sheet metal parts can\'t be pulled. Change the lengths of their flanges instead.';

  @override
  String get notePullLinked =>
      'That part belongs to another file. Change it there.';

  @override
  String get notePullNone => 'There is no solid at that point.';

  @override
  String get commandCutView => 'Cut open';

  @override
  String get helpCutView => 'Cut the 3D view open with a plane, to look inside';

  @override
  String get promptCutFace =>
      'Click a face to cut along, or the inside of a hole to cut through its middle';

  @override
  String get promptCutAt => 'Click or type where to cut';

  @override
  String get noteCutNothing => 'There is nothing in 3D to cut open.';

  @override
  String get keywordFlip => 'Flip';

  @override
  String get commandShell => 'Hollow out';

  @override
  String get helpShell =>
      'Hollow a solid out, with some of its faces left open';

  @override
  String get promptShellFaces => 'Click the faces of a solid to leave open';

  @override
  String promptShellWall(String thickness) {
    return 'Click more faces to leave open, or type how thick the walls are, below zero for walls outside <$thickness>';
  }

  @override
  String get noteShellOther => 'All of the faces have to be on one solid.';

  @override
  String get noteShellSheet => 'Sheet metal parts can\'t be hollowed out.';

  @override
  String get keywordClosed => 'Closed';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Say what parts are made of, for their looks and weight';

  @override
  String get promptMaterialParts => 'Select parts';

  @override
  String promptMaterialNow(String material) {
    return 'Choose a material, now $material';
  }

  @override
  String get promptMaterial => 'Choose a material';

  @override
  String get promptMaterialName => 'Type the name of the material';

  @override
  String promptMaterialDensity(String density) {
    return 'Type its density in g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Choose how the surface shines';

  @override
  String get noteMaterialNone =>
      'None of these is a part that can have a material.';

  @override
  String get noteMaterialDensity => 'A density has to be above zero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Weight: $mass kg';
  }

  @override
  String get keywordOther => 'Other';

  @override
  String get keywordNone => 'None';

  @override
  String get keywordFinish => 'Finish';

  @override
  String get materialSteel => 'Steel';

  @override
  String get materialStainless => 'Stainless steel';

  @override
  String get materialGalvanized => 'Galvanised steel';

  @override
  String get materialPainted => 'Painted steel';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Brass';

  @override
  String get materialCopper => 'Copper';

  @override
  String get materialPlastic => 'Plastic';

  @override
  String get materialRubber => 'Rubber';

  @override
  String get materialWood => 'Wood';

  @override
  String get finishPlain => 'Plain';

  @override
  String get finishMatte => 'Matte';

  @override
  String get finishGlossy => 'Glossy';

  @override
  String get finishBrushed => 'Brushed';

  @override
  String get finishPolished => 'Polished';

  @override
  String get commandLight => 'Light';

  @override
  String get helpLight => 'Choose where the light in the 3D view comes from';

  @override
  String get promptLight => 'Click where the light comes from';

  @override
  String promptLightSide(String angle) {
    return 'Type how far it comes from the right, in degrees, below zero for the left <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Type its direction in the plan, in degrees from X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Type how far it comes from above, in degrees <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Type how bright it is, in percent <$percent>';
  }

  @override
  String get noteLightNoView => 'Turn the drawing in 3D first.';

  @override
  String get noteLightBrightness =>
      'The brightness has to be from 20 to 300 percent.';

  @override
  String get keywordBrightness => 'Brightness';

  @override
  String get keywordViewer => 'Viewer';

  @override
  String get keywordModel => 'Model';
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class DartCadViewerLocalizationsEnGb extends DartCadViewerLocalizationsEn {
  DartCadViewerLocalizationsEnGb() : super('en_GB');

  @override
  String get cancel => 'Cancel';

  @override
  String get create => 'Create';

  @override
  String get clear => 'Clear';

  @override
  String get layersTitle => 'Layers';

  @override
  String layersVisibleCount(int visible, int total) {
    final intl.NumberFormat visibleNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String visibleString = visibleNumberFormat.format(visible);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$visibleString/$totalString';
  }

  @override
  String get newLayer => 'New layer';

  @override
  String get layersShowAll => 'All';

  @override
  String get layersShowNone => 'None';

  @override
  String get layersFilterHint => 'Filter layers';

  @override
  String get noLayers => 'No layers';

  @override
  String get noLayersMatch => 'No layers match';

  @override
  String get layerNameLabel => 'Name';

  @override
  String get layerNameEmpty => 'Enter a name';

  @override
  String get layerNameTaken => 'A layer with that name exists';

  @override
  String get currentLayerTooltip => 'Current layer: new objects go here';

  @override
  String get lockedLayerTooltip => 'Locked: can\'t be selected';

  @override
  String get showOnlyThisLayer => 'Show only this layer';

  @override
  String get makeLayerCurrent => 'Make current';

  @override
  String get lockLayer => 'Lock';

  @override
  String get unlockLayer => 'Unlock';

  @override
  String get layerColor => 'Colour';

  @override
  String get layerOptions => 'Layer options';

  @override
  String get undoLayerColor => 'Layer colour';

  @override
  String get undoLockLayer => 'Lock layer';

  @override
  String get undoUnlockLayer => 'Unlock layer';

  @override
  String get freezeLayer => 'Freeze';

  @override
  String get thawLayer => 'Thaw';

  @override
  String get renameLayer => 'Rename';

  @override
  String get deleteLayer => 'Delete';

  @override
  String get deleteLayerBlocked =>
      'Layer 0, the current layer and layers in use can\'t be deleted';

  @override
  String get frozenLayerTooltip =>
      'Frozen: hidden, with the blocks placed on it';

  @override
  String get undoFreezeLayer => 'Freeze layer';

  @override
  String get undoThawLayer => 'Thaw layer';

  @override
  String get undoRenameLayer => 'Rename layer';

  @override
  String get undoDeleteLayer => 'Delete layer';

  @override
  String get undoLayerVisibility => 'Layer visibility';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'Red';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorBlue => 'Blue';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'White';

  @override
  String get colorGray => 'Grey';

  @override
  String get colorLightGray => 'Light grey';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => 'Default';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Block: $name';
  }

  @override
  String get formatUnknown => 'Unknown';

  @override
  String get osnapEndpoint => 'Endpoint';

  @override
  String get osnapMidpoint => 'Midpoint';

  @override
  String get osnapCenter => 'Centre';

  @override
  String get osnapQuadrant => 'Quadrant';

  @override
  String get osnapNode => 'Node';

  @override
  String get osnapInsertion => 'Insertion';

  @override
  String get osnapIntersection => 'Intersection';

  @override
  String get osnapPerpendicular => 'Perpendicular';

  @override
  String get osnapNearest => 'Nearest';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Line';

  @override
  String get entityPoint => 'Point';

  @override
  String get entityCircle => 'Circle';

  @override
  String get entityArc => 'Arc';

  @override
  String get entityEllipse => 'Ellipse';

  @override
  String get entityPolyline => 'Polyline';

  @override
  String get entity3dPolyline => '3D Polyline';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => '3D Face';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Text';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Dimension';

  @override
  String get entityBlockReference => 'Block Reference';

  @override
  String get entityViewport => 'Viewport';

  @override
  String get entityHatch => 'Hatch';

  @override
  String get entityLeader => 'Leader';

  @override
  String get entityImage => 'Image';

  @override
  String get entityWipeout => 'Wipeout';

  @override
  String get entityMultiline => 'Multiline';

  @override
  String get entityConstructionLine => 'Construction Line';

  @override
  String get entityRay => 'Ray';

  @override
  String get entityTolerance => 'Tolerance';

  @override
  String get entityAttributeDefinition => 'Attribute Definition';

  @override
  String get commandLine => 'Line';

  @override
  String get commandPolyline => 'Polyline';

  @override
  String get commandCircle => 'Circle';

  @override
  String get commandArc => 'Arc';

  @override
  String get commandRectangle => 'Rectangle';

  @override
  String get commandText => 'Text';

  @override
  String get commandAttribute => 'Attribute';

  @override
  String get commandBlock => 'Block';

  @override
  String get commandInsert => 'Insert block';

  @override
  String get commandEditBlock => 'Edit block';

  @override
  String get commandUpdateAttributes => 'Update attributes';

  @override
  String get commandPoint => 'Point';

  @override
  String get commandPolygon => 'Polygon';

  @override
  String get commandDimension => 'Dimension';

  @override
  String get commandHatch => 'Hatch';

  @override
  String get commandMove => 'Move';

  @override
  String get commandCut => 'Cut';

  @override
  String get commandCopyBase => 'Copy with base point';

  @override
  String get commandPaste => 'Paste';

  @override
  String get commandPasteOriginal => 'Paste to original coordinates';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'Nothing has been copied';

  @override
  String get helpCopyclip => 'Copy objects to the clipboard';

  @override
  String get helpCutclip => 'Move objects to the clipboard';

  @override
  String get helpCopybase =>
      'Copy objects to the clipboard, held by a base point';

  @override
  String get helpPasteclip => 'Paste what was copied, at the pointer';

  @override
  String get helpPasteorig => 'Paste what was copied, where it was';

  @override
  String get commandCopy => 'Copy';

  @override
  String get commandRotate => 'Rotate';

  @override
  String get commandScale => 'Scale';

  @override
  String get commandMirror => 'Mirror';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Stretch';

  @override
  String get commandTrim => 'Trim';

  @override
  String get commandExtend => 'Extend';

  @override
  String get commandFillet => 'Fillet';

  @override
  String get commandChamfer => 'Chamfer';

  @override
  String get commandBreak => 'Break';

  @override
  String get commandArray => 'Array';

  @override
  String get commandJoin => 'Join';

  @override
  String get commandExplode => 'Explode';

  @override
  String get commandMatchProperties => 'Match properties';

  @override
  String get commandErase => 'Erase';

  @override
  String get helpLine => 'Draw line segments';

  @override
  String get helpPline => 'Draw a polyline';

  @override
  String get helpCircle => 'Circle by centre and radius';

  @override
  String get helpArc => 'Arc through three points';

  @override
  String get helpRectang => 'Rectangle by two corners';

  @override
  String get helpEllipse => 'Ellipse by its axes';

  @override
  String get helpPolygon => 'Regular polygon by centre or edge';

  @override
  String get helpText => 'Single-line text';

  @override
  String get helpMtext => 'Text on several lines, wrapped in a box';

  @override
  String get helpPoint => 'Point';

  @override
  String get helpAttdef =>
      'Text each reference of a block has its own value for';

  @override
  String get helpBlock => 'Make a block of objects, to insert again and again';

  @override
  String get helpInsert => 'Insert a block';

  @override
  String get helpBedit => 'Change a block everywhere it is placed';

  @override
  String get helpBclose => 'Leave the block being edited';

  @override
  String get helpAttsync =>
      'Give placed blocks the attributes their block has now';

  @override
  String get helpDimlinear => 'Horizontal or vertical dimension';

  @override
  String get helpDimaligned => 'Dimension aligned to two points';

  @override
  String get helpHatch => 'Fill an area or closed objects';

  @override
  String get helpStretch => 'Stretch the points inside a crossing window';

  @override
  String get helpMatchprop => 'Copy properties from one object to others';

  @override
  String get helpJoin => 'Join connected lines, arcs and polylines';

  @override
  String get helpMove => 'Move objects';

  @override
  String get helpCopy => 'Copy objects';

  @override
  String get helpRotate => 'Rotate objects';

  @override
  String get helpScale => 'Scale objects';

  @override
  String get helpMirror => 'Mirror objects';

  @override
  String get helpOffset => 'Offset lines, circles, arcs and polylines';

  @override
  String get helpTrim => 'Trim objects at their intersections';

  @override
  String get helpExtend =>
      'Extend lines, arcs and polylines to the nearest boundary';

  @override
  String get helpFillet =>
      'Round or square the corner between lines, arcs, circles or polyline segments';

  @override
  String get helpChamfer => 'Bevel the corner between two lines';

  @override
  String get helpBreak => 'Remove part of an object, or split it';

  @override
  String get helpExplode => 'Break blocks and polylines into their parts';

  @override
  String get helpArray => 'Copy objects in rows and columns';

  @override
  String get helpArraypolar => 'Copy objects around a centre';

  @override
  String get helpErase => 'Erase objects';

  @override
  String get helpUndo => 'Undo the last change';

  @override
  String get helpRedo => 'Redo';

  @override
  String get helpZoom => 'Zoom extents or window';

  @override
  String get helpDist => 'Measure a distance';

  @override
  String get promptFirstPoint => 'Specify first point';

  @override
  String get promptNextPoint => 'Specify next point';

  @override
  String get promptStartPoint => 'Specify start point';

  @override
  String get promptCenterPoint => 'Specify centre point';

  @override
  String get promptRadius => 'Specify radius (type a value or pick a point)';

  @override
  String get promptArcStart => 'Specify start point of arc';

  @override
  String get promptArcSecond => 'Specify second point of arc';

  @override
  String get promptArcEnd => 'Specify end point of arc';

  @override
  String get promptFirstCorner => 'Specify first corner';

  @override
  String get promptOtherCorner => 'Specify other corner (or @width,height)';

  @override
  String get promptEllipseAxisStart => 'Specify endpoint of axis';

  @override
  String get promptEllipseAxisEnd => 'Specify other endpoint of axis';

  @override
  String get promptEllipseCenter => 'Specify centre of ellipse';

  @override
  String get promptEllipseOther => 'Specify distance to other axis';

  @override
  String promptPolygonSides(String count) {
    return 'Enter number of sides <$count>';
  }

  @override
  String get promptPolygonCenter => 'Specify centre of polygon';

  @override
  String get promptPolygonFit =>
      'Inscribed in circle or circumscribed about it? <Inscribed>';

  @override
  String get promptPolygonEdgeStart => 'Specify first endpoint of edge';

  @override
  String get promptPolygonEdgeEnd => 'Specify second endpoint of edge';

  @override
  String get promptPoint => 'Specify a point';

  @override
  String get promptTextStart => 'Specify start point of text';

  @override
  String promptTextHeight(String height) {
    return 'Specify height <$height>';
  }

  @override
  String get promptTextRotation => 'Specify rotation angle of text <0>';

  @override
  String promptTextStyle(String name) {
    return 'Enter text style name <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'There is no text style called $name';
  }

  @override
  String get promptEnterText => 'Enter text';

  @override
  String get promptAttributeTag =>
      'Enter the attribute\'s tag (its name, without spaces)';

  @override
  String get promptAttributeQuestion =>
      'Enter the question to ask when the block is inserted, or press Enter for none';

  @override
  String get promptAttributeDefault =>
      'Enter the default value, or press Enter for none';

  @override
  String get promptBlockName => 'Enter a name for the block';

  @override
  String promptRedefineBlock(String name) {
    return 'Block \"$name\" already exists. Replace it everywhere? <No>';
  }

  @override
  String get promptInsertName => 'Enter the name of the block to insert';

  @override
  String get promptEditBlock => 'Enter the name of the block to edit';

  @override
  String get promptSyncBlock =>
      'Enter the name of the block whose placed copies to update';

  @override
  String get promptInsertionPoint => 'Specify insertion point';

  @override
  String get promptMtextCorner => 'Specify opposite corner (or type a width)';

  @override
  String get promptMtextNext => 'Enter next line (Enter to finish)';

  @override
  String get promptSelectObjects => 'Select objects';

  @override
  String get promptBasePoint => 'Specify base point';

  @override
  String get promptSecondPoint => 'Specify second point';

  @override
  String get promptSecondPointOrEnter =>
      'Specify second point (Enter to finish)';

  @override
  String get promptRotationAngle => 'Specify rotation angle';

  @override
  String get promptScaleFactor => 'Specify scale factor';

  @override
  String get promptMirrorFirst => 'Specify first point of mirror line';

  @override
  String get promptMirrorSecond => 'Specify second point of mirror line';

  @override
  String get promptEraseSource => 'Erase source objects? <No>';

  @override
  String get promptOffsetDistance => 'Specify offset distance';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Specify offset distance <$distance>';
  }

  @override
  String get promptOffsetSelect => 'Select object to offset (Enter to finish)';

  @override
  String get promptOffsetSide => 'Specify point on side to offset';

  @override
  String get promptTrimSelect => 'Select object to trim (Enter to finish)';

  @override
  String get promptExtendSelect => 'Select object to extend (Enter to finish)';

  @override
  String promptFilletRadius(String radius) {
    return 'Specify fillet radius <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Select first object (radius $radius)';
  }

  @override
  String get promptFilletSecond => 'Select second object';

  @override
  String get promptChamferSecond => 'Select second line';

  @override
  String promptChamferDistance1(String distance) {
    return 'Specify first chamfer distance <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Specify second chamfer distance <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Select first line (distances $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Select object to break';

  @override
  String get promptBreakFirst => 'Specify first break point';

  @override
  String get promptBreakSecond =>
      'Specify second break point (@ splits without a gap)';

  @override
  String get promptArrayRows => 'Enter number of rows <1>';

  @override
  String get promptArrayColumns => 'Enter number of columns <4>';

  @override
  String get promptArrayRowGap => 'Specify the distance between rows';

  @override
  String get promptArrayColumnGap => 'Specify the distance between columns';

  @override
  String get promptPolarCenter => 'Specify centre point of array';

  @override
  String get promptPolarCount => 'Enter number of items <6>';

  @override
  String get promptPolarAngle => 'Specify the angle to fill <360>';

  @override
  String get promptDimFirst => 'Specify first extension line origin';

  @override
  String get promptDimSecond => 'Specify second extension line origin';

  @override
  String get promptDimLocation => 'Specify dimension line location';

  @override
  String promptHatchPick(String pattern) {
    return 'Click inside an area to hatch ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Select closed boundaries, Enter to hatch ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Specify first corner of crossing window';

  @override
  String get promptStretchOpposite => 'Specify opposite corner';

  @override
  String get promptMatchSource => 'Select source object';

  @override
  String get promptMatchDestination =>
      'Select destination object(s) (Enter to finish)';

  @override
  String get keywordClose => 'Close';

  @override
  String get keywordUndo => 'Undo';

  @override
  String get keywordYes => 'Yes';

  @override
  String get keywordNo => 'No';

  @override
  String get keywordRadius => 'Radius';

  @override
  String get keywordCenter => 'Centre';

  @override
  String get keywordEdge => 'Edge';

  @override
  String get keywordInscribed => 'Inscribed';

  @override
  String get keywordCircumscribed => 'Circumscribed';

  @override
  String get keywordHeight => 'Height';

  @override
  String get keywordDistance => 'Distance';

  @override
  String get keywordFirst => 'First point';

  @override
  String get keywordSolid => 'Solid';

  @override
  String get keywordLines => 'Lines';

  @override
  String get keywordCross => 'Cross';

  @override
  String get noteOffsetNothing =>
      'Nothing is left of the object at that distance.';

  @override
  String get noteNoBoundary => 'No boundary in that direction.';

  @override
  String get noteNoCuttingEdge => 'Object does not cross a cutting edge.';

  @override
  String get noteFilletUnsupported =>
      'FILLET works on lines, arcs, circles and 2D polylines.';

  @override
  String get noteFilletFailed => 'No fillet with that radius fits there.';

  @override
  String get noteChamferFailed =>
      'Lines are parallel or too short for those distances.';

  @override
  String get noteBreakUnsupported =>
      'BREAK works on lines, arcs, circles, ellipses and polylines.';

  @override
  String get noteBreakFailed => 'Nothing to break between those points.';

  @override
  String get noteNothingExplodes => 'Nothing in the selection explodes.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects could not be exploded.',
      one: '1 object could not be exploded.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'The selected objects don\'t enclose a closed area.';

  @override
  String get noteHatchNoArea => 'No closed area around that point.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The boundary has $countString gaps, the widest $size at $point.',
      one: 'The boundary has a gap of $size at $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nothing in the selection connects end to end.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objects joined into a polyline.',
      one: '1 object joined into a polyline.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'That can\'t be a block\'s name.';

  @override
  String noteBlockInItself(String name) {
    return 'Block \"$name\" can\'t contain itself.';
  }

  @override
  String get noteNoBlocks => 'This drawing has no blocks. Make one with BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'There is no block \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString placed blocks updated.',
      one: '1 placed block updated.',
      zero: 'Nothing to update.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Command: $name';
  }

  @override
  String get historyCancel => '*Cancel*';

  @override
  String historyUndid(String label) {
    return 'Undid $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Unknown command \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Invalid input \"$input\".';
  }

  @override
  String get undoEdit => 'Edit';

  @override
  String get undoAdd => 'Add';

  @override
  String get undoProperties => 'Properties';

  @override
  String get undoGripEdit => 'Grip edit';

  @override
  String get promptAreaObject => 'Select a closed object';

  @override
  String get keywordObject => 'Object';

  @override
  String noteArea(String area, String perimeter) {
    return 'Area $area, perimeter $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Total area $area';
  }

  @override
  String get noteAreaNotClosed =>
      'That object isn\'t closed, so it has no area.';

  @override
  String get helpArea => 'Measure an area and its perimeter';

  @override
  String get helpFind => 'Find text in the drawing';

  @override
  String get findHint => 'Find text';

  @override
  String get findNoMatches => 'No matches';

  @override
  String get findPrevious => 'Previous match (Shift+Enter)';

  @override
  String get findNext => 'Next match (Enter)';

  @override
  String get findClose => 'Close (Esc)';

  @override
  String get keywordAngle => 'Angle';

  @override
  String get keywordDiameter => 'Diameter';

  @override
  String get keywordDirection => 'Direction';

  @override
  String get keywordHalfwidth => 'Halfwidth';

  @override
  String get keywordLength => 'Length';

  @override
  String get keywordPoints => 'Points';

  @override
  String get keywordReference => 'Reference';

  @override
  String get keywordSecond => 'Second point';

  @override
  String get keywordWidth => 'Width';

  @override
  String get promptCircleFirst => 'Specify first point on circle';

  @override
  String get promptCircleSecond => 'Specify second point on circle';

  @override
  String get promptCircleThird => 'Specify third point on circle';

  @override
  String get promptDiameter =>
      'Specify diameter (type a value or pick a point)';

  @override
  String get promptDiameterFirst => 'Specify first endpoint of diameter';

  @override
  String get promptDiameterSecond => 'Specify second endpoint of diameter';

  @override
  String promptWidthStart(String width) {
    return 'Specify starting width <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Specify ending width <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Specify starting half-width <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Specify ending half-width <$width>';
  }

  @override
  String get promptSegmentLength => 'Specify length of segment';

  @override
  String get promptArcAngle => 'Specify included angle';

  @override
  String get promptArcRadius => 'Specify radius of arc';

  @override
  String get promptArcDirection => 'Specify start direction of arc';

  @override
  String get promptChordLength => 'Specify length of chord';

  @override
  String get promptChordDirection => 'Specify direction of chord';

  @override
  String get promptReferenceAngle => 'Specify reference angle <0>';

  @override
  String get promptReferenceLength => 'Specify reference length <1>';

  @override
  String get promptNewAngle => 'Specify new angle';

  @override
  String get promptNewLength => 'Specify new length';

  @override
  String notePolylineWidth(String width) {
    return 'Current line width is $width';
  }

  @override
  String get keywordAll => 'All';

  @override
  String get keywordLast => 'Last';

  @override
  String get keywordPrevious => 'Previous';

  @override
  String get keywordExtents => 'Extents';

  @override
  String get promptZoom => 'Drag a box, or type a scale such as 2x';

  @override
  String get keywordFence => 'Fence';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Exit';

  @override
  String get promptStretchPoint => 'Specify stretch point';

  @override
  String get promptRemoveObjects =>
      'Select objects to remove from the selection';

  @override
  String get commandLengthen => 'Lengthen';

  @override
  String get commandDivide => 'Divide';

  @override
  String get commandMeasure => 'Measure';

  @override
  String get commandAlign => 'Align';

  @override
  String get helpLengthen => 'Change the length of lines, arcs and polylines';

  @override
  String get helpDivide => 'Put points between equal parts of an object';

  @override
  String get helpMeasure => 'Put points at equal distances along an object';

  @override
  String get helpAlign => 'Move and turn objects to line up with points';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamic';

  @override
  String get keywordPercent => 'Percent';

  @override
  String get keywordTotal => 'Total';

  @override
  String get promptLengthenFirst =>
      'Choose how to change the length, or select an object to see it';

  @override
  String get promptLengthenSelect =>
      'Select object to change (Enter to finish)';

  @override
  String get promptLengthenEnd => 'Specify new endpoint';

  @override
  String get promptLengthenDelta => 'Enter change in length';

  @override
  String get promptLengthenDeltaAngle => 'Enter change in angle';

  @override
  String get promptLengthenPercent => 'Enter percentage of present length';

  @override
  String get promptLengthenTotal => 'Enter total length';

  @override
  String get promptLengthenTotalAngle => 'Enter total angle';

  @override
  String noteLength(String length) {
    return 'Length $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Length $length, included angle $angle';
  }

  @override
  String get noteLengthenFailed => 'The object can\'t be made that length';

  @override
  String get noteLengthenUnsupported =>
      'Only lines, arcs and open polylines can be lengthened';

  @override
  String get noteLengthenArcsOnly => 'Only arcs can be lengthened by angle';

  @override
  String get promptDivideSelect => 'Select object to divide';

  @override
  String get promptDivideCount => 'Enter number of segments';

  @override
  String get promptMeasureSelect => 'Select object to measure';

  @override
  String get promptMeasureStep => 'Enter length of segment';

  @override
  String get noteDivideUnsupported =>
      'Points can\'t be placed along that object';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Points added: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Specify first source point';

  @override
  String get promptAlignTo1 => 'Specify first destination point';

  @override
  String get promptAlignFrom2 =>
      'Specify second source point (Enter to only move)';

  @override
  String get promptAlignTo2 => 'Specify second destination point';

  @override
  String get promptAlignFrom3 =>
      'Specify third source point (Enter to continue)';

  @override
  String get promptAlignTo3 => 'Specify third destination point';

  @override
  String get promptAlignScale => 'Scale objects to the alignment points? <No>';

  @override
  String get helpMview => 'Show the model on a layout, in a viewport';

  @override
  String get keywordFit => 'Fit';

  @override
  String get noteViewportOnLayout =>
      'Viewports go on a layout. Open a layout first.';

  @override
  String get commandSelectSimilar => 'Select similar';

  @override
  String get commandIsolateObjects => 'Isolate objects';

  @override
  String get commandHideObjects => 'Hide objects';

  @override
  String get commandShowHidden => 'Show hidden objects';

  @override
  String get helpSelectSimilar => 'Select objects like the ones picked';

  @override
  String get helpIsolateObjects => 'Hide everything but the objects picked';

  @override
  String get helpLayiso => 'Show only the layers of the objects picked';

  @override
  String get helpLayuniso => 'Bring back the layers LAYISO hid or locked';

  @override
  String get helpLayoff => 'Turn off the layers of the objects picked';

  @override
  String get keywordSettings => 'Settings';

  @override
  String get keywordOff => 'Off';

  @override
  String promptSimilarBy(String properties) {
    return 'Same type and: $properties';
  }

  @override
  String get promptLayisoOthers => 'Other layers';

  @override
  String get noteNothingHidden => 'No objects are hidden';

  @override
  String get noteNoIsolatedLayers => 'No layers to bring back';

  @override
  String get keywordLayer => 'Layer';

  @override
  String get keywordColor => 'Colour';

  @override
  String get keywordLinetype => 'Linetype';

  @override
  String get keywordLineweight => 'Lineweight';

  @override
  String get keywordName => 'Name';

  @override
  String get keywordLock => 'Lock';

  @override
  String get commandDonut => 'Donut';

  @override
  String get helpSpline => 'Smooth curve through points';

  @override
  String get helpXline => 'Construction line without ends';

  @override
  String get helpRay => 'Line that starts at a point and never ends';

  @override
  String get helpDonut => 'Filled ring or disc';

  @override
  String get helpList => 'Tell the layer, position and size of objects';

  @override
  String get helpId => 'Tell the coordinates of a point';

  @override
  String get helpCal => 'Work out a sum';

  @override
  String get promptExpression => 'Type a sum';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertical';

  @override
  String get keywordBisect => 'Bisect';

  @override
  String get keywordThrough => 'Through';

  @override
  String get keywordMethod => 'Method';

  @override
  String get keywordFitPoints => 'Fit';

  @override
  String get keywordControl => 'Control';

  @override
  String get promptThroughPoint => 'Specify through point';

  @override
  String get promptXlineAngle => 'Enter angle of line <0>';

  @override
  String get promptSelectLine => 'Select a straight line';

  @override
  String get promptAngleVertex => 'Specify angle vertex point';

  @override
  String get promptAngleStart => 'Specify angle start point';

  @override
  String get promptAngleEnd => 'Specify angle end point';

  @override
  String get promptOffsetOrThrough => 'Specify offset distance <Through>';

  @override
  String get noteNotALine => 'That object isn\'t a straight line';

  @override
  String get promptSplineMethod =>
      'Draw through fit points or by control points?';

  @override
  String get promptFirstControlPoint => 'Specify first control point';

  @override
  String get promptNextControlPoint => 'Specify next control point';

  @override
  String get promptStartTangent =>
      'Specify start tangent (Enter for a natural end)';

  @override
  String get promptEndTangent =>
      'Specify end tangent (Enter for a natural end)';

  @override
  String promptDonutInner(String diameter) {
    return 'Specify inside diameter <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Specify outside diameter <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Specify centre of donut (Enter to finish)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objects: $countString, total length $length';
  }

  @override
  String get helpDimradius => 'Radius of a circle or arc';

  @override
  String get helpDimdiameter => 'Diameter of a circle or arc';

  @override
  String get helpDimangular => 'Angle between lines, of an arc or at a vertex';

  @override
  String get helpDimordinate => 'X or Y coordinate of a point';

  @override
  String get helpDimcontinue => 'Dimensions in a row from the last one';

  @override
  String get helpDimbaseline =>
      'Dimensions from the same start as the last one';

  @override
  String get keywordAligned => 'Aligned';

  @override
  String get keywordAngular => 'Angular';

  @override
  String get keywordOrdinate => 'Ordinate';

  @override
  String get keywordContinue => 'Continue';

  @override
  String get keywordBaseline => 'Baseline';

  @override
  String get keywordSelect => 'Select';

  @override
  String get keywordXdatum => 'X coordinate';

  @override
  String get keywordYdatum => 'Y coordinate';

  @override
  String get promptDimArc => 'Select arc or circle';

  @override
  String get promptDimAngle =>
      'Select arc, circle or line (Enter to give a vertex)';

  @override
  String get promptDimSecondLine => 'Select second line';

  @override
  String get promptDimVertex => 'Specify angle vertex';

  @override
  String get promptDimAngleFirst => 'Specify first angle endpoint';

  @override
  String get promptDimAngleSecond => 'Specify second angle endpoint';

  @override
  String get promptDimArcLocation => 'Specify dimension arc location';

  @override
  String get promptDimFeature => 'Specify the point to measure';

  @override
  String get promptDimLeaderEnd => 'Specify leader endpoint';

  @override
  String get promptDimSelect =>
      'Select the dimension to go on from, near the end to use';

  @override
  String get noteDimArc => 'Pick an arc or a circle.';

  @override
  String get noteDimAngle => 'Pick an arc, a circle or a line.';

  @override
  String get noteDimLine => 'Pick a line.';

  @override
  String get noteDimParallel =>
      'Those lines are parallel, so there is no angle between them.';

  @override
  String get noteDimNone => 'There is no dimension to go on from yet.';

  @override
  String get noteDimContinue =>
      'Radius and diameter dimensions can\'t be continued.';

  @override
  String get commandPedit => 'Edit polyline';

  @override
  String get helpPedit => 'Edit a polyline: join, width, corners, curves';

  @override
  String get keywordOpen => 'Open';

  @override
  String get keywordDecurve => 'Decurve';

  @override
  String get keywordReverse => 'Reverse';

  @override
  String get keywordAddVertex => 'Add vertex';

  @override
  String get keywordRemoveVertex => 'Remove vertex';

  @override
  String get keywordMultiple => 'Multiple';

  @override
  String get promptPedit => 'Select a polyline, line or arc';

  @override
  String get promptPeditOption => 'Choose what to change (Enter to finish)';

  @override
  String get promptPeditWidth => 'Specify new width for all segments';

  @override
  String get promptAddVertex =>
      'Click the polyline where to add a vertex (Enter when done)';

  @override
  String get promptPlaceVertex => 'Specify location for the new vertex';

  @override
  String get promptRemoveVertex => 'Click a vertex to remove (Enter when done)';

  @override
  String get notePeditUnsupported =>
      'Only polylines, lines and arcs can be edited this way';

  @override
  String get notePeditNoCurve => 'A curve needs at least three points';

  @override
  String get noteVertexNeeded => 'The polyline needs its remaining vertices';

  @override
  String get osnapTangent => 'Tangent';

  @override
  String get osnapNone => 'None';

  @override
  String noteNoSnap(String snap) {
    return 'Not found here: $snap';
  }

  @override
  String get noteHeightIgnored => 'The Z value was ignored';

  @override
  String get helpMspace => 'Work on the model in a viewport of the layout';

  @override
  String get helpPspace => 'Go back from a viewport to the layout';

  @override
  String get noteNoViewport =>
      'This layout has no viewport to work in. Draw one with MVIEW.';

  @override
  String get freezeInViewport => 'Freeze in this viewport';

  @override
  String get thawInViewport => 'Thaw in this viewport';

  @override
  String get keywordStyle => 'Style';

  @override
  String get newLayout => 'New layout';

  @override
  String get copyLayout => 'Copy layout';

  @override
  String get renameLayout => 'Rename layout';

  @override
  String get deleteLayout => 'Delete layout';

  @override
  String get pageSetup => 'Page setup';

  @override
  String get layoutMenu => 'Layout options';

  @override
  String get layoutNameTaken => 'A layout with that name exists';

  @override
  String get layoutNameInvalid =>
      'A name can\'t be longer than 255 characters or contain any of < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revision cloud';

  @override
  String get commandOverkill => 'Remove duplicates';

  @override
  String get commandPurge => 'Purge';

  @override
  String get helpCloud => 'Revision cloud round a change';

  @override
  String get helpOverkill => 'Remove duplicate and overlapping objects';

  @override
  String get helpPurge => 'Remove blocks, layers and styles that nothing uses';

  @override
  String get keywordArcLength => 'Arc length';

  @override
  String get keywordRectangular => 'Rectangular';

  @override
  String get keywordPolygonal => 'Polygonal';

  @override
  String get keywordBlocks => 'Blocks';

  @override
  String get keywordLayers => 'Layers';

  @override
  String get keywordLinetypes => 'Linetypes';

  @override
  String get keywordTextStyles => 'Text styles';

  @override
  String get keywordDimStyles => 'Dimension styles';

  @override
  String promptCloudArc(String length) {
    return 'Specify arc length <$length>';
  }

  @override
  String get promptCloudObject => 'Select the object to turn into a cloud';

  @override
  String get promptPurge => 'Choose what to remove (Enter to finish)';

  @override
  String get noteCloudUnsupported =>
      'That object can\'t be turned into a cloud';

  @override
  String get noteNoDuplicates => 'No duplicate or overlapping objects found';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicates removed: $duplicatesString, joined into others: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nothing unused to remove';

  @override
  String noteUnused(String list) {
    return 'Unused: $list';
  }

  @override
  String notePurged(String list) {
    return 'Removed: $list';
  }

  @override
  String get promptBlocksAlong => 'Turn the blocks to follow the object? <Yes>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocks added: $countString';
  }

  @override
  String get commandClipViewport => 'Clip viewport';

  @override
  String get helpVpclip => 'Cut a viewport to another shape';

  @override
  String get promptViewport => 'Select a viewport';

  @override
  String get promptViewportShape =>
      'Select a closed object for the edge of the viewport';

  @override
  String get noteViewportShape =>
      'A viewport can be cut to a closed polyline, circle, ellipse or spline that lies flat on the sheet.';

  @override
  String get keywordDelete => 'Delete';

  @override
  String get promptLeaderStart => 'Specify what the arrow points at';

  @override
  String get promptLeaderNext => 'Specify next point (Enter to type the note)';

  @override
  String get promptLeaderText => 'Enter the note (Enter for none)';

  @override
  String get helpLeader => 'Arrow with a note';

  @override
  String get promptPolyline2d => 'Select a 2D polyline';

  @override
  String noteCornersCut(int done, int left) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat leftNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String leftString = leftNumberFormat.format(left);

    return 'Corners changed: $doneString, left as they were: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER works on lines, and on two segments of one 2D polyline.';

  @override
  String get keywordArea => 'Area';

  @override
  String get keywordDimensions => 'Dimensions';

  @override
  String promptLineWidth(String width) {
    return 'Specify line width <$width>';
  }

  @override
  String get promptRectArea => 'Enter area of the rectangle';

  @override
  String get promptRectWidth => 'Specify width of the rectangle';

  @override
  String get promptRectHeight => 'Specify height of the rectangle';

  @override
  String get promptRectSide =>
      'Click on the side of the corner where the rectangle goes';

  @override
  String get keywordTwoTangents => '2 tangents, radius';

  @override
  String get keywordThreeTangents => '3 tangents';

  @override
  String get promptTangentFirst => 'Select first object the circle touches';

  @override
  String get promptTangentSecond => 'Select second object the circle touches';

  @override
  String get promptTangentThird => 'Select third object the circle touches';

  @override
  String promptTangentRadius(String radius) {
    return 'Specify radius of circle <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'A circle can touch lines, arcs, circles and 2D polylines.';

  @override
  String get noteNoTangentCircle => 'No such circle touches these objects.';

  @override
  String get commandExtrude => 'Extrude';

  @override
  String get commandRevolve => 'Revolve';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Make a solid by raising an outline';

  @override
  String get helpRevolve => 'Make a solid by turning an outline about an axis';

  @override
  String get helpSweep => 'Make a solid by taking an outline along a path';

  @override
  String get helpLoft => 'Make a solid between outlines above each other';

  @override
  String get keywordTaper => 'Taper';

  @override
  String promptExtrudeHeight(String height) {
    return 'Specify height of extrusion <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Specify angle of taper <$angle>';
  }

  @override
  String get promptAxisStart => 'Specify start of axis';

  @override
  String get promptAxisEnd => 'Specify end of axis';

  @override
  String get promptAxisObject => 'Select a line as axis';

  @override
  String promptRevolveAngle(String angle) {
    return 'Specify angle of revolution <$angle>';
  }

  @override
  String get promptSweepPath => 'Select the path to sweep along';

  @override
  String get notePathUnsupported =>
      'A path can be a line, a curve, a helix or a 2D polyline. 3D polylines and sloping lines don\'t work yet.';

  @override
  String get promptLoftSection =>
      'Select closed outlines from the bottom up (Enter when done)';

  @override
  String get promptLoftTip => 'Specify point where the solid ends';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Specify height of outline $number above the one before <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'A closed outline is needed: a circle, a closed polyline, or lines and arcs that meet.';

  @override
  String noteSolidFailed(String reason) {
    return 'The solid can\'t be made: $reason';
  }

  @override
  String get commandUnion => 'Union';

  @override
  String get commandSubtract => 'Subtract';

  @override
  String get commandIntersect => 'Intersect';

  @override
  String get helpUnion => 'Join solids into one';

  @override
  String get helpSubtract => 'Cut solids away from others';

  @override
  String get helpIntersect => 'Keep only what solids have in common';

  @override
  String get promptSolidsToCombine =>
      'Select solids to combine (Enter when done)';

  @override
  String get promptSolidsToCutAway =>
      'Select solids to cut away (Enter when done)';

  @override
  String get noteNeedsSolids => 'Not enough solids were selected.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Left out: $countString. Sheet metal, mirrored or stretched parts and other objects can\'t be combined.';
  }

  @override
  String get noteSeenFromEdge =>
      'Turn the view a little: the drawing plane is seen from its edge';

  @override
  String get showAllLayers => 'Show all layers';

  @override
  String get hideAllLayers => 'Hide all layers';

  @override
  String get promptPartsToCutFrom =>
      'Select solids or a sheet metal part to cut from (Enter when done)';

  @override
  String get noteSheetAlone =>
      'Sheet metal is cut one part at a time. The other parts were left out.';

  @override
  String get commandScanAlign => 'Line up scan';

  @override
  String get helpScanAlign => 'Put a 3D scan level, square and at zero';

  @override
  String get promptScanLevel =>
      'Click the floor or another surface to make level, or press Enter to skip';

  @override
  String get promptScanSquare =>
      'Click a wall or side to set square to X and Y, or press Enter to skip';

  @override
  String get promptScanZero =>
      'Click a point to put at X 0, Y 0, or press Enter to finish';

  @override
  String get promptScanLooking => 'Looking for the floor and walls…';

  @override
  String get keywordAutomatic => 'Automatic';

  @override
  String get noteNeedsScan => 'Click a 3D scan, in the 3D view';

  @override
  String get noteScanNotFlat => 'No flat surface found there';

  @override
  String get noteScanNotUpright => 'That is level. Click something upright.';

  @override
  String measureGap(String length) {
    return 'Between surfaces $length';
  }

  @override
  String get helpMove3d => 'Move objects in any direction, up and down too';

  @override
  String get helpRotate3d => 'Rotate objects about an axis through a point';

  @override
  String get helpRotateAxis => 'Rotate objects about any line in space';

  @override
  String get helpScale3d => 'Scale objects about a point in space';

  @override
  String get helpMirror3d => 'Mirror objects in any plane';

  @override
  String get helpArray3d =>
      'Copy objects in rows, columns and levels, or around an axis';

  @override
  String get promptAxisThrough => 'Specify a point on the axis';

  @override
  String get promptAxisCurve => 'Select a line, circle or arc';

  @override
  String get promptAxisDirection => 'Specify the direction of the axis';

  @override
  String get promptAngleOrStart => 'Specify rotation angle or start point';

  @override
  String get promptPlaneFirst => 'Specify first point on the mirror plane';

  @override
  String get promptPlaneSecond => 'Specify second point on the mirror plane';

  @override
  String get promptPlaneThird => 'Specify third point on the mirror plane';

  @override
  String get promptPlaneThrough => 'Specify a point on the plane';

  @override
  String get promptPlaneFacing => 'Specify a point the plane faces';

  @override
  String get promptPlaneObject => 'Select a circle, arc, flat polyline or face';

  @override
  String get promptArrayType => 'Specify the type of array';

  @override
  String get promptArrayLevels => 'Enter number of levels <1>';

  @override
  String get promptArrayLevelGap => 'Specify the distance between levels';

  @override
  String get promptArrayTurn => 'Rotate the copies?';

  @override
  String get noteNoAxis => 'That has no axis';

  @override
  String get noteNoPlane => 'That isn\'t flat';

  @override
  String get keywordXaxis => 'X axis';

  @override
  String get keywordYaxis => 'Y axis';

  @override
  String get keywordZaxis => 'Z axis';

  @override
  String get keywordFree => 'Free';

  @override
  String get keywordView => 'View';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Slice scan';

  @override
  String get helpScanSlice => 'Cut a 3D scan into lines, arcs and circles';

  @override
  String get promptScanSlice =>
      'Click the scan at the height to cut it, or type the height';

  @override
  String get promptScanSliceFrom =>
      'Click a point the upright cut goes through';

  @override
  String get promptScanSliceTo => 'Click a second point for the upright cut';

  @override
  String get promptScanThickness =>
      'Type how thick a slice of points to use, or press Enter for automatic';

  @override
  String get promptScanCutting => 'Finding lines and arcs…';

  @override
  String get keywordUpright => 'Upright';

  @override
  String get keywordLevel => 'Level';

  @override
  String get keywordThickness => 'Thickness';

  @override
  String get noteScanNothingCut =>
      'No lines found there. Try another height or place.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count outlines drawn',
      one: '1 outline drawn',
    );
    return '$_temp0 on the layer Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Sheet metal isn\'t scaled: change its dimensions instead';

  @override
  String get noteDimUnsure =>
      'The real size between these points can\'t be told from this view, so the dimension shows a red question mark. Pick points on edges of the part, or a view that shows it from straight ahead.';

  @override
  String get noteDimAtAngle =>
      'This view is at an angle, so the size is the one on the sheet. Pick both points on edges of the model for the true size.';

  @override
  String get commandHelix => 'Helix';

  @override
  String get helpHelix => 'Draw a helix, to sweep a spring or a thread along';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Specify top radius <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Specify top diameter <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Specify height of helix <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Specify number of turns <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Specify height of each turn <$pitch>';
  }

  @override
  String get noteHelixTurns => 'A helix can have up to 500 turns.';

  @override
  String get keywordTurns => 'Turns';

  @override
  String get keywordPitch => 'Pitch';

  @override
  String get keywordLeftHand => 'Left-hand';

  @override
  String get keywordRightHand => 'Right-hand';

  @override
  String get noteFitsRefuse => 'The fits don\'t allow that, so nothing moved';

  @override
  String get noteFitsShort => 'The fits kept it from going all the way there';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Fitted parts moved along: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Parts that lost their fits: $countString';
  }

  @override
  String get commandViewportSettings => 'Viewport settings';

  @override
  String get helpVpset => 'Name, scale, view and lock of a viewport';

  @override
  String get promptViewportSetting => 'What to change';

  @override
  String get promptViewportName => 'Name of the viewport';

  @override
  String get promptViewportScale => 'Scale, such as 1:50';

  @override
  String get promptViewportView => 'Where to look from';

  @override
  String get noteViewportLocked =>
      'The viewport is locked. Unlock it to change its scale or view.';

  @override
  String get keywordOn => 'On';

  @override
  String get keywordUnlock => 'Unlock';

  @override
  String get viewCurrent => 'Current 3D view';

  @override
  String get viewTop => 'Top';

  @override
  String get viewBottom => 'Bottom';

  @override
  String get viewFront => 'Front';

  @override
  String get viewBack => 'Back';

  @override
  String get viewLeft => 'Left';

  @override
  String get viewRight => 'Right';

  @override
  String get viewSouthwest => 'Southwest isometric';

  @override
  String get viewSoutheast => 'Southeast isometric';

  @override
  String get viewNortheast => 'Northeast isometric';

  @override
  String get viewNorthwest => 'Northwest isometric';

  @override
  String get commandViewBase => '2D view';

  @override
  String get commandViewProj => 'Projected view';

  @override
  String get commandFlatshot => 'Flat lines';

  @override
  String get helpViewBase =>
      'Draw 3D parts from one side, then the sides next to it';

  @override
  String get helpViewProj => 'Draw the sides next to a 2D view';

  @override
  String get helpFlatshot => 'Draw 3D parts as seen now, as plain lines';

  @override
  String get promptSelectParts =>
      'Select 3D parts, or press Enter for the whole model';

  @override
  String get promptViewSide => 'Choose the side to look at';

  @override
  String promptViewScale(String scale) {
    return 'Specify scale of the view, such as 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Select a 2D view';

  @override
  String get promptViewPosition => 'Specify position of the view';

  @override
  String get promptProjectedView =>
      'Specify position of a projected view, or press Enter to finish';

  @override
  String get noteNoParts => 'There are no 3D parts to draw';

  @override
  String get noteHiddenLinesOn => 'Hidden lines will show';

  @override
  String get noteHiddenLinesOff => 'Hidden lines won\'t show';

  @override
  String get noteTangentLinesOn => 'Tangent lines will show';

  @override
  String get noteTangentLinesOff => 'Tangent lines won\'t show';

  @override
  String noteNotAScale(String text) {
    return '$text is not a scale';
  }

  @override
  String get keywordOrientation => 'Orientation';

  @override
  String get keywordHidden => 'Hidden lines';

  @override
  String get keywordTangent => 'Tangent lines';

  @override
  String get keywordThirdAngle => 'Third angle';

  @override
  String get keywordFirstAngle => 'First angle';

  @override
  String get keywordSwIso => 'SW isometric';

  @override
  String get keywordSeIso => 'SE isometric';

  @override
  String get keywordNeIso => 'NE isometric';

  @override
  String get keywordNwIso => 'NW isometric';

  @override
  String get promptExtrudeFrom =>
      'Specify a point, then how far sideways the other end goes';

  @override
  String get promptExtrudeTo =>
      'Specify where the other end goes from that point';

  @override
  String get promptExtrudePath => 'Select a sloping line or a curve to follow';

  @override
  String get keywordPath => 'Path';

  @override
  String get keywordSmooth => 'Smooth';

  @override
  String get keywordStraight => 'Straight';

  @override
  String get keywordNormal => 'Square ends';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count dimensions on layouts no longer fit the model. They are marked in red: drag their ends to where they belong.',
      one: '1 dimension on a layout no longer fits the model. It is marked in red: drag its ends to where they belong.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Section view';

  @override
  String get helpViewSection => 'Cut the parts along a line on a 2D view';

  @override
  String get promptSectionStart => 'Specify start of the cutting line';

  @override
  String get promptSectionNext => 'Specify next point of the cutting line';

  @override
  String get promptSectionMiddle =>
      'Specify where the cut ends, in the middle of the parts';

  @override
  String get promptSectionPosition => 'Specify position of the section view';

  @override
  String get keywordFullSection => 'Full section';

  @override
  String get keywordHalfSection => 'Half section';

  @override
  String get keywordSteppedSection => 'Stepped section';

  @override
  String get commandScanFit => 'Fit part to scan';

  @override
  String get helpScanFit =>
      'Fit an editable sheet metal part to a 3D scan of one';

  @override
  String get commandScanCompare => 'Compare scan with parts';

  @override
  String get helpScanCompare =>
      'Show in colour how far a 3D scan is from the parts';

  @override
  String get keywordRound => 'Round';

  @override
  String get keywordOtherside => 'Otherside';

  @override
  String promptScanFit(String size) {
    return 'Press Enter to fit a sheet metal part to the scan, with sizes rounded to $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Click the scan to fit a sheet metal part to, with sizes rounded to $size';
  }

  @override
  String get promptScanFitRound =>
      'Type what to round sizes to, or 0 to keep them as measured';

  @override
  String get promptScanFitThickness =>
      'Type how thick the sheet is, or press Enter to measure it';

  @override
  String get promptScanFitting => 'Finding flat sides, bends and holes…';

  @override
  String get promptScanComparing => 'Measuring from the scan to the parts…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick (measured $measured), $_temp0, $_temp1';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    String _temp0 = intl.Intl.pluralLogic(
      bends,
      locale: localeName,
      other: '$bends bends',
      one: '1 bend',
      zero: 'no bends',
    );
    String _temp1 = intl.Intl.pluralLogic(
      holes,
      locale: localeName,
      other: '$holes holes',
      one: '1 hole',
      zero: 'no holes',
    );
    return 'Sheet metal $thickness thick, $_temp0, $_temp1';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Half of the scan is within $half of the part, 95% within $most';
  }

  @override
  String get noteScanUnproven =>
      'Not proven on real scans yet. Check sizes on the real part before you make anything.';

  @override
  String get noteScanSideUnknown =>
      'The scan doesn\'t show which side the material is on. If it is wrong, undo and use Otherside.';

  @override
  String get noteScanOtherSideOn =>
      'Material goes on the other side of the scan';

  @override
  String get noteScanOtherSideOff =>
      'Material goes on the likely side of the scan';

  @override
  String noteScanLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count flat pieces were',
      one: '1 flat piece was',
    );
    return '$_temp0 left out, as no bend was found to join';
  }

  @override
  String noteScanGaps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gaps in the scan were',
      one: '1 gap in the scan was',
    );
    return '$_temp0 filled. Check that none is a hole.';
  }

  @override
  String get noteScanFewEdges =>
      'The edges of the sheet are hardly in the scan, so its outline is less certain';

  @override
  String get noteScanOneSide =>
      'Only one side of the sheet is in the scan, so its thickness can\'t be measured';

  @override
  String get noteScanNoSheet => 'No flat sheet found in the scan';

  @override
  String get noteScanNoFit => 'No sheet metal part fits the scan';

  @override
  String get noteScanNoPart => 'No part is near the scan';

  @override
  String get scanLegendInside => 'Inside';

  @override
  String get scanLegendOutside => 'Outside';

  @override
  String get scanLegendFar => 'Grey isn\'t near a part';

  @override
  String get commandViewEdit => 'Edit view';

  @override
  String get helpViewEdit => 'Change the lines and the scale of 2D views';

  @override
  String get promptSelectViews => 'Select 2D views';

  @override
  String get promptEditView =>
      'Choose what to change, or press Enter to finish';

  @override
  String get noteNoViews => 'There is no 2D view of 3D parts among these';

  @override
  String get noteCenterLinesOn => 'Centre lines will show';

  @override
  String get noteCenterLinesOff => 'Centre lines won\'t show';

  @override
  String get keywordCenterLines => 'Centre lines';

  @override
  String get commandFourViews => 'Four views';

  @override
  String get helpVports =>
      'Front, top, side and corner views of the model on a layout';

  @override
  String promptFourViews(String projection) {
    return 'First corner for the four views ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'There is nothing in the model to show, or no room for the views.';

  @override
  String get commandAlignViewport => 'Align viewports';

  @override
  String get helpVpalign => 'Line up what a viewport shows with another';

  @override
  String get promptAlignViewportTo => 'Viewport to line up with';

  @override
  String get promptAlignViewport => 'Viewport to move into line';

  @override
  String get noteViewportsNotInLine =>
      'These two views have no direction in common to line up.';

  @override
  String get selectLayerObjects => 'Select its objects';

  @override
  String get zoomToLayer => 'Zoom to layer';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Nothing on layer $layer to show or select here.';
  }

  @override
  String get commandLayerCurrent => 'Make layer current';

  @override
  String get commandToCurrentLayer => 'Move to current layer';

  @override
  String get commandThawLayers => 'Thaw all layers';

  @override
  String get commandTurnOnLayers => 'Turn on all layers';

  @override
  String get promptLayerObject => 'Select an object on the layer';

  @override
  String noteCurrentLayer(String name) {
    return 'Current layer: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'The current layer can\'t be frozen';

  @override
  String get commandViewportLayers => 'Viewport layers';

  @override
  String get helpVplayer => 'Hide or recolour layers in one viewport only';

  @override
  String get promptViewportLayers =>
      'Click an object on the layer, or type layer names';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in this viewport';
  }

  @override
  String get promptLayerColor => 'Colour number (1 to 255) or red,green,blue';

  @override
  String noteNoSuchLayer(String name) {
    return 'No layer is called $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name is not a colour';
  }

  @override
  String get keywordReset => 'Reset';

  @override
  String onlyInViewport(String viewport) {
    return 'Only in $viewport';
  }

  @override
  String get colorInViewport => 'Colour in this viewport';

  @override
  String get colorAsLayer => 'Same as the layer';

  @override
  String get undoRenameBlock => 'Rename block';

  @override
  String get undoDeleteBlock => 'Delete block';

  @override
  String get selectBlockCopies => 'Select its copies';

  @override
  String get zoomToBlockCopies => 'Zoom to its copies';

  @override
  String noteBlockNotHere(String name) {
    return 'Block \"$name\" has no copy here to show or select.';
  }

  @override
  String get commandViewDetail => 'Detail view';

  @override
  String get helpViewDetail => 'Draw a part of a 2D view at a larger scale';

  @override
  String get promptDetailCenter => 'Specify centre of the detail';

  @override
  String get promptDetailRadius => 'Specify radius of the detail';

  @override
  String get promptDetailPosition => 'Specify position of the detail view';

  @override
  String get commandViewBreak => 'Break view';

  @override
  String get helpViewBreak => 'Leave out the middle of a long 2D view';

  @override
  String get promptBreakStart => 'Specify where the break starts';

  @override
  String get promptBreakEnd => 'Specify where the break ends';

  @override
  String get noteBreakTooShort =>
      'The break is too short to leave anything out';

  @override
  String get keywordRestoreView => 'Restore';

  @override
  String get commandViewUpdate => 'Update views';

  @override
  String get helpViewUpdate => 'Draw 2D views again after parts were changed';

  @override
  String get promptUpdateViews =>
      'Select 2D views, or press Enter for all of them';

  @override
  String get noteViewsUpdated => 'The views are up to date';

  @override
  String get noteViewsKept =>
      'Views of parts that are gone were left as they were. The others are up to date.';

  @override
  String get commandRuledShell => 'Ruled shell';

  @override
  String get helpRuledShell =>
      'Bend a sheet between two outlines, as for a duct';

  @override
  String get keywordInside => 'Inside';

  @override
  String get keywordOutside => 'Outside';

  @override
  String get promptRuledLower => 'Select the lower outline, closed or open';

  @override
  String get promptRuledUpper => 'Select the upper outline';

  @override
  String promptRuledHeight(String distance) {
    return 'Specify height of the upper outline above the lower one <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Specify sheet thickness <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Specify inside bend radius <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Pick a circle, an arc or a polyline without free curves.';

  @override
  String get noteRuledMixed => 'Both outlines have to be closed, or both open.';

  @override
  String get commandXattach => 'Attach drawing';

  @override
  String get commandXref => 'External reference';

  @override
  String get helpXref => 'Reload, detach or bind an external reference';

  @override
  String promptXrefPlace(String name) {
    return 'Specify where $name goes';
  }

  @override
  String get promptXrefName => 'Enter the name of the reference';

  @override
  String promptXrefAction(String name) {
    return 'What to do with $name?';
  }

  @override
  String get noteNoXrefs => 'This drawing shows no other files.';

  @override
  String noteXrefNotRead(String name) {
    return 'The file of $name has not been read.';
  }

  @override
  String get keywordReload => 'Reload';

  @override
  String get keywordDetach => 'Detach';

  @override
  String get keywordBind => 'Bind';

  @override
  String get noteSheetJoinAlone =>
      'Solids are joined to one sheet metal part at a time. The other parts were left out.';

  @override
  String get commandPull => 'Push and pull';

  @override
  String get helpPull => 'Pull a flat face of a solid out, or push it in';

  @override
  String get promptPullFace => 'Select a flat face of a solid';

  @override
  String get promptPullDistance =>
      'Specify how far to pull the face out, below zero to push it in';

  @override
  String get notePullFlat => 'Only the flat faces of solids can be pulled.';

  @override
  String get notePullSheet =>
      'Faces of sheet metal parts can\'t be pulled. Change the lengths of their flanges instead.';

  @override
  String get notePullLinked =>
      'That part belongs to another file. Change it there.';

  @override
  String get notePullNone => 'There is no solid at that point.';

  @override
  String get commandCutView => 'Cut open';

  @override
  String get helpCutView => 'Cut the 3D view open with a plane, to look inside';

  @override
  String get promptCutFace =>
      'Click a face to cut along, or the inside of a hole to cut through its middle';

  @override
  String get promptCutAt => 'Click or type where to cut';

  @override
  String get noteCutNothing => 'There is nothing in 3D to cut open.';

  @override
  String get keywordFlip => 'Flip';

  @override
  String get commandShell => 'Hollow out';

  @override
  String get helpShell =>
      'Hollow a solid out, with some of its faces left open';

  @override
  String get promptShellFaces => 'Click the faces of a solid to leave open';

  @override
  String promptShellWall(String thickness) {
    return 'Click more faces to leave open, or type how thick the walls are, below zero for walls outside <$thickness>';
  }

  @override
  String get noteShellOther => 'All of the faces have to be on one solid.';

  @override
  String get noteShellSheet => 'Sheet metal parts can\'t be hollowed out.';

  @override
  String get keywordClosed => 'Closed';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Say what parts are made of, for their looks and weight';

  @override
  String get promptMaterialParts => 'Select parts';

  @override
  String promptMaterialNow(String material) {
    return 'Choose a material, now $material';
  }

  @override
  String get promptMaterial => 'Choose a material';

  @override
  String get promptMaterialName => 'Type the name of the material';

  @override
  String promptMaterialDensity(String density) {
    return 'Type its density in g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Choose how the surface shines';

  @override
  String get noteMaterialNone =>
      'None of these is a part that can have a material.';

  @override
  String get noteMaterialDensity => 'A density has to be above zero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Weight: $mass kg';
  }

  @override
  String get keywordOther => 'Other';

  @override
  String get keywordNone => 'None';

  @override
  String get keywordFinish => 'Finish';

  @override
  String get materialSteel => 'Steel';

  @override
  String get materialStainless => 'Stainless steel';

  @override
  String get materialGalvanized => 'Galvanised steel';

  @override
  String get materialPainted => 'Painted steel';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Brass';

  @override
  String get materialCopper => 'Copper';

  @override
  String get materialPlastic => 'Plastic';

  @override
  String get materialRubber => 'Rubber';

  @override
  String get materialWood => 'Wood';

  @override
  String get finishPlain => 'Plain';

  @override
  String get finishMatte => 'Matte';

  @override
  String get finishGlossy => 'Glossy';

  @override
  String get finishBrushed => 'Brushed';

  @override
  String get finishPolished => 'Polished';

  @override
  String get commandLight => 'Light';

  @override
  String get helpLight => 'Choose where the light in the 3D view comes from';

  @override
  String get promptLight => 'Click where the light comes from';

  @override
  String promptLightSide(String angle) {
    return 'Type how far it comes from the right, in degrees, below zero for the left <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Type its direction in the plan, in degrees from X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Type how far it comes from above, in degrees <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Type how bright it is, in percent <$percent>';
  }

  @override
  String get noteLightNoView => 'Turn the drawing in 3D first.';

  @override
  String get noteLightBrightness =>
      'The brightness has to be from 20 to 300 percent.';

  @override
  String get keywordBrightness => 'Brightness';

  @override
  String get keywordViewer => 'Viewer';

  @override
  String get keywordModel => 'Model';
}
