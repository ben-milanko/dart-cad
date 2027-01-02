// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline =>
      'DWG-, DXF- und DGN-Zeichnungen anzeigen und bearbeiten';

  @override
  String get openDrawing => 'Zeichnung öffnen';

  @override
  String get newDrawing => 'Neue Zeichnung';

  @override
  String get sampleModel => 'Beispielmodell';

  @override
  String dropHint(String shortcut) {
    return 'oder Datei hier ablegen · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 und V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Zuletzt verwendet';

  @override
  String get clearRecent => 'Leeren';

  @override
  String get removeFromList => 'Aus Liste entfernen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Schließen';

  @override
  String get discardTitle => 'Änderungen verwerfen?';

  @override
  String discardBody(String name) {
    return '$name enthält nicht gespeicherte Änderungen.';
  }

  @override
  String get discard => 'Verwerfen';

  @override
  String overwriteTitle(String name) {
    return '$name überschreiben?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Wird aus der Datei entfernt: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Wird vereinfacht gespeichert: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Teile dieser Datei konnten nicht gelesen werden und gehen verloren.';

  @override
  String dgnUnsaved(String items) {
    return 'Änderungen, die nicht als DGN gespeichert werden können: $items';
  }

  @override
  String get dgnCheckFile =>
      'Das Speichern als DGN ist neu. Prüfen Sie die gespeicherte Datei in MicroStation, bevor Sie sich darauf verlassen.';

  @override
  String get saveCopy => 'Kopie speichern…';

  @override
  String get overwrite => 'Überschreiben';

  @override
  String get untitled => 'Unbenannt';

  @override
  String get drawing => 'Zeichnung';

  @override
  String get dxfFileType => 'DXF-Zeichnung';

  @override
  String get dgnFileType => 'DGN-Zeichnung';

  @override
  String get drawingsFileType => 'Zeichnungen';

  @override
  String couldNotSave(String name, String error) {
    return '$name konnte nicht gespeichert werden: $error';
  }

  @override
  String saved(String name) {
    return '$name gespeichert';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Dateiauswahl konnte nicht geöffnet werden: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '$name konnte nicht gelesen werden. Die Datei wurde eventuell verschoben oder gelöscht.';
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
          'Teile dieser Zeichnung konnten nicht gelesen werden ($countString Fehler). Siehe Zeichnungsinfo.',
      one: 'Teile dieser Zeichnung konnten nicht gelesen werden (1 Fehler). Siehe Zeichnungsinfo.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Keine DWG-, DXF-, DGN-, STEP-, IGES-, SAT- oder PDF-Datei';

  @override
  String couldNotRead(String name, String error) {
    return '$name konnte nicht gelesen werden: $error';
  }

  @override
  String opening(String name) {
    return '$name wird geöffnet…';
  }

  @override
  String get dropToOpen =>
      'DWG-, DXF-, DGN-, STEP-, IGES-, SAT- oder PDF-Datei zum Öffnen hier ablegen';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Ausblenden';

  @override
  String repeatCommand(String command) {
    return '$command wiederholen';
  }

  @override
  String get undo => 'Zurück';

  @override
  String undoNamed(String label) {
    return '$label zurücknehmen';
  }

  @override
  String get redo => 'Wiederherstellen';

  @override
  String redoNamed(String label) {
    return '$label wiederherstellen';
  }

  @override
  String get deselectAll => 'Auswahl aufheben';

  @override
  String get selectAll => 'Alles auswählen';

  @override
  String get undoPaste => 'Einfügen';

  @override
  String get propertiesTab => 'Eigenschaften';

  @override
  String get layersTab => 'Layer';

  @override
  String get zoomOut => 'Verkleinern (−)';

  @override
  String get zoomIn => 'Vergrößern (+)';

  @override
  String get zoomExtentsHome => 'Zoom Grenzen (Home)';

  @override
  String get zoomExtents => 'Zoom Grenzen';

  @override
  String get zoomSelection => 'Zoom Auswahl';

  @override
  String get propertiesAndLayers => 'Eigenschaften und Layer';

  @override
  String get fileMenu => 'Datei';

  @override
  String get openFile => 'Öffnen…';

  @override
  String get save => 'Speichern';

  @override
  String get saveAsDxf => 'Als DXF speichern…';

  @override
  String get saveAsDgn => 'Als DGN speichern…';

  @override
  String get addShxFonts => 'Schriften hinzufügen…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Schriften hinzugefügt',
      one: '1 Schrift hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Keine dieser Dateien ist eine Schrift';

  @override
  String get language => 'Sprache';

  @override
  String get languageSystem => 'Systemstandard';

  @override
  String get toolSelect => 'Wählen';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom Fenster (Z)';

  @override
  String get toolMeasure => 'Messen (DI)';

  @override
  String get showLineweights => 'Linienstärken anzeigen';

  @override
  String get darkBackground => 'Dunkler Hintergrund';

  @override
  String get backgroundColors => 'Hintergrundfarben';

  @override
  String get colorTypedHint =>
      'Farbe wählen oder eingeben, etwa #F5F0E1 oder 245,240,225. Zeichnungen und Ausdrucke ändern sich nicht.';

  @override
  String get colorBlack => 'Schwarz';

  @override
  String get colorCream => 'Creme';

  @override
  String get displayMenu => 'Anzeige';

  @override
  String get drawingInfo => 'Zeichnungsinfo';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zeichnungsinfo ($countString Lesermeldungen)',
      one: 'Zeichnungsinfo (1 Lesermeldung)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Zeichnen und Ändern';

  @override
  String get paletteDraw => 'Zeichnen';

  @override
  String get paletteModify => 'Ändern';

  @override
  String get hintDragZoomBox => 'Rahmen aufziehen, um hineinzuzoomen';

  @override
  String get hintMeasureFirstClick =>
      'Ersten Punkt anklicken · fängt Scheitelpunkte';

  @override
  String get hintMeasureFirstTap =>
      'Ersten Punkt antippen · fängt Scheitelpunkte';

  @override
  String get hintMeasureSecondClick => 'Zweiten Punkt anklicken';

  @override
  String get hintMeasureSecondTap => 'Zweiten Punkt antippen';

  @override
  String get doneEsc => 'Fertig (Esc)';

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
      other: '$visibleString/$totalString Layer',
      one: '$visibleString/1 Layer',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString ausgewählt';
  }

  @override
  String get statusGrid => 'RASTER';

  @override
  String get statusSnap => 'FANG';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OFANG';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Rasteranzeige (F7)';

  @override
  String get statusSnapTooltip => 'Rasterfang (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Polare Spur, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Objektfang (F3)';

  @override
  String get statusOrthoTooltip => 'Ortho-Modus (F8)';

  @override
  String get typeACommand => 'Befehl eingeben';

  @override
  String get typeAValue => 'Wert eingeben';

  @override
  String get valueHint => 'Wert, x,y oder @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Version';

  @override
  String get infoUnits => 'Einheiten';

  @override
  String get infoModelEntities => 'Objekte im Modell';

  @override
  String get infoLayers => 'Layer';

  @override
  String get infoBlocks => 'Blöcke';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'Keine';

  @override
  String get unitsNotSet => 'Nicht festgelegt';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Zoll',
      'feet': 'Fuß',
      'miles': 'Meilen',
      'millimeters': 'Millimeter',
      'centimeters': 'Zentimeter',
      'meters': 'Meter',
      'kilometers': 'Kilometer',
      'other': 'Ohne Einheit',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Ohne Probleme gelesen.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Lesermeldungen ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…und $countString weitere';
  }

  @override
  String get noSelection => 'Keine Auswahl';

  @override
  String get currentLayer => 'Aktueller Layer';

  @override
  String get selectionHelp =>
      'Objekte wählen, um ihre Eigenschaften anzuzeigen und zu ändern. Klicken zum Wählen, von links nach rechts ziehen für ein Fenster oder von rechts nach links für eine Kreuzen-Auswahl.';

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

    return 'Alle ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Allgemein';

  @override
  String get sectionGeometry => 'Geometrie';

  @override
  String get sectionAttributes => 'Attribute';

  @override
  String get propLayer => 'Layer';

  @override
  String get propColor => 'Farbe';

  @override
  String get propLinetype => 'Linientyp';

  @override
  String get propLineweight => 'Linienstärke';

  @override
  String get varies => '*VARIIERT*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Start X';

  @override
  String get propStartY => 'Start Y';

  @override
  String get propEndX => 'Ende X';

  @override
  String get propEndY => 'Ende Y';

  @override
  String get propLength => 'Länge';

  @override
  String get propAngle => 'Winkel';

  @override
  String get propCenterX => 'Zentrum X';

  @override
  String get propCenterY => 'Zentrum Y';

  @override
  String get propRadius => 'Radius';

  @override
  String get propDiameter => 'Durchmesser';

  @override
  String get propCircumference => 'Umfang';

  @override
  String get propArea => 'Fläche';

  @override
  String get propStartAngle => 'Startwinkel';

  @override
  String get propEndAngle => 'Endwinkel';

  @override
  String get propArcLength => 'Bogenlänge';

  @override
  String get propVertices => 'Scheitelpunkte';

  @override
  String get propClosed => 'Geschlossen';

  @override
  String get propGlobalWidth => 'Globale Breite';

  @override
  String get propContents => 'Inhalt';

  @override
  String get propHeight => 'Höhe';

  @override
  String get propRotation => 'Drehung';

  @override
  String get propPosition => 'Position';

  @override
  String get propName => 'Name';

  @override
  String get propScale => 'Skalierung';

  @override
  String get propScaleX => 'Skalierung X';

  @override
  String get propScaleY => 'Skalierung Y';

  @override
  String get propAttribute => 'Attribut';

  @override
  String get propTag => 'Bezeichnung';

  @override
  String get propPrompt => 'Eingabeaufforderung';

  @override
  String get propDefault => 'Vorgabe';

  @override
  String get propInvisible => 'Unsichtbar';

  @override
  String get propConstant => 'Konstant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Grenzen min';

  @override
  String get propExtentsMax => 'Grenzen max';

  @override
  String get editText => 'Text bearbeiten';

  @override
  String get editAttributes => 'Attribute bearbeiten';

  @override
  String get editDefinition => 'Attributdefinition bearbeiten';

  @override
  String hintEditingBlock(String name) {
    return 'Block $name wird bearbeitet. Änderungen erscheinen überall, wo er eingefügt ist.';
  }

  @override
  String get closeBlock => 'Block schließen';

  @override
  String get attributesNeedBlock =>
      'Wählen Sie zuerst einen Block mit Attributen aus.';

  @override
  String get editNeedsText => 'Wählen Sie zuerst einen Text aus.';

  @override
  String get cut => 'Ausschneiden';

  @override
  String get sheetMetal => 'Blechteil';

  @override
  String get sheetNeedsOutline =>
      'Wählen Sie zuerst eine geschlossene Kontur. Geschlossene Formen darin werden zu Löchern.';

  @override
  String get sheetPart => 'Teil';

  @override
  String get sheetThickness => 'Dicke';

  @override
  String get sheetBendRadius => 'Biegeradius';

  @override
  String get sheetKFactor => 'K-Faktor';

  @override
  String get sheetAddFlange => 'Lasche hinzufügen';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Lasche $numberString';
  }

  @override
  String get sheetDirection => 'Richtung';

  @override
  String get sheetUp => 'Oben';

  @override
  String get sheetDown => 'Unten';

  @override
  String get sheetBendOutside => 'Biegung außen';

  @override
  String get sheetMaterialOutside => 'Material außen';

  @override
  String get sheetMaterialInside => 'Material innen';

  @override
  String get sheetStartInset => 'Einzug am Anfang';

  @override
  String get sheetEndInset => 'Einzug am Ende';

  @override
  String get sheetRelief => 'Biegefreistellung';

  @override
  String get sheetReliefNone => 'Keine';

  @override
  String get sheetReliefRectangular => 'Rechteckig';

  @override
  String get sheetReliefRound => 'Abgerundet';

  @override
  String get sheetUnbend => 'Abwickeln';

  @override
  String get sheetFlat => 'Flach';

  @override
  String get sheetFolded => 'Gebogen';

  @override
  String get sheetFlatPattern => 'Abwicklung';

  @override
  String get sheetFlatSize => 'Größe';

  @override
  String get sheetBendTable => 'Biegetabelle';

  @override
  String get sheetAllowance => 'Biegezugabe';

  @override
  String get sheetDeduction => 'Biegeverkürzung';

  @override
  String get sheetProblemOverlap =>
      'Laschen überlappen sich in der Abwicklung.';

  @override
  String get sheetProblemHoleOutside =>
      'Ein Loch reicht über die Kante hinaus.';

  @override
  String get sheetProblemHoleNearBend =>
      'Ein Loch liegt so nah an einer Biegung, dass es sich verzieht.';

  @override
  String get sheetSquared =>
      'Die Wände dieses Teils sind an den Ecken schräg durch das Blech geschnitten. Hier sind sie rechtwinklig geschnitten, so breit wie ihre Innenseite.';

  @override
  String sheetCantMake(String reason) {
    return 'Das lässt sich nicht herstellen: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Oben';

  @override
  String get sheetViewFront => 'Vorne';

  @override
  String get sheetViewRight => 'Rechts';

  @override
  String get sheetOpenPart => 'Teil öffnen…';

  @override
  String get sheetPlaceFlat => 'Abwicklung in Zeichnung einfügen';

  @override
  String get sheetExportStl => 'Gebogenes Teil exportieren (STL)…';

  @override
  String get sheetPartFileType => 'Blechteile';

  @override
  String get exportPdf => 'Als PDF exportieren…';

  @override
  String get print => 'Drucken…';

  @override
  String get exportPdfTitle => 'Als PDF exportieren';

  @override
  String get printTitle => 'Drucken';

  @override
  String get exportButton => 'Exportieren';

  @override
  String get printPreview => 'Vorschau';

  @override
  String get pdfSheets => 'Pläne';

  @override
  String get pdfPaper => 'Papierformat';

  @override
  String get pdfPaperFromDrawing => 'Aus der Zeichnung';

  @override
  String get pdfPaperFit => 'Die Zeichnung wird an das Papier angepasst.';

  @override
  String get pdfColors => 'Farben';

  @override
  String get pdfColorsDrawn => 'Wie gezeichnet';

  @override
  String get pdfColorsGray => 'Graustufen';

  @override
  String get pdfColorsBlack => 'Alles schwarz';

  @override
  String get pdfFileType => 'PDF-Dokument';

  @override
  String get preparingPdf => 'PDF wird vorbereitet…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Diese Zeichen konnten nicht übernommen werden und erscheinen als ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Nicht enthaltene Bilder: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Drucken nicht möglich: $error';
  }

  @override
  String get sheetBase => 'Grundplatte';

  @override
  String get sheetAddHem => 'Umschlag hinzufügen';

  @override
  String get sheetStartMiter => 'Gehrung am Anfang';

  @override
  String get sheetEndMiter => 'Gehrung am Ende';

  @override
  String get sheetReliefWidth => 'Freistellungsbreite';

  @override
  String get sheetReliefDepth => 'Freistellungstiefe';

  @override
  String get sheetMeasure => 'Länge ab';

  @override
  String get sheetMeasureOutside => 'Außenflächen';

  @override
  String get sheetMeasureTangent => 'Biegungsende';

  @override
  String get sheetMeasureInside => 'Innenflächen';

  @override
  String get sheetBendOffset => 'Versatz';

  @override
  String get sheetEdgeOptions => 'Kantenoptionen';

  @override
  String get sheetRadiusType => 'Radiusart';

  @override
  String get sheetRadiusInside => 'Innen';

  @override
  String get sheetRadiusOutside => 'Außen';

  @override
  String get sheetAngleType => 'Winkelart';

  @override
  String get sheetAngleBend => 'Biegewinkel';

  @override
  String get sheetAngleIncluded => 'Öffnungswinkel';

  @override
  String get sheetBendTangent => 'Tangential zur Biegung';

  @override
  String get sheetStartExtension => 'Verlängerung am Anfang';

  @override
  String get sheetEndExtension => 'Verlängerung am Ende';

  @override
  String get sheetAsPart => 'Wie das Teil';

  @override
  String get sheetAddEdge => 'Weitere Kante biegen';

  @override
  String sheetHole(int number) {
    return 'Loch $number';
  }

  @override
  String get sheetRoundHole => 'Rundes Loch';

  @override
  String get sheetRectangularHole => 'Rechteckiges Loch';

  @override
  String get sheetWidth => 'Breite';

  @override
  String get sheetStartCorner => 'Ecke am Anfang';

  @override
  String get sheetEndCorner => 'Ecke am Ende';

  @override
  String get sheetCornerOpen => 'Offen';

  @override
  String get sheetCornerMeet => 'Kanten treffen sich';

  @override
  String get sheetCornerCovers => 'Überdeckt die andere';

  @override
  String get sheetCornerCovered => 'Von der anderen überdeckt';

  @override
  String get sheetGap => 'Spalt';

  @override
  String get sheetCloseCorners => 'Ecken schließen';

  @override
  String get propWidth => 'Breite';

  @override
  String get propViewLocked => 'Ansicht gesperrt';

  @override
  String get propViewOn => 'Ein';

  @override
  String get propFrozenLayers => 'Gefrorene Layer';

  @override
  String statusHidden(int count) {
    return '$count ausgeblendet';
  }

  @override
  String get solids => 'Volumenkörper';

  @override
  String get solidAdd => 'Hinzufügen';

  @override
  String get solidBox => 'Quader';

  @override
  String get solidWedge => 'Keil';

  @override
  String get solidCylinder => 'Zylinder';

  @override
  String get solidCone => 'Kegel';

  @override
  String get solidSphere => 'Kugel';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Extrusion';

  @override
  String get solidRevolution => 'Rotationskörper';

  @override
  String get solidExtrude => 'Kontur extrudieren';

  @override
  String get solidRevolve => 'Kontur rotieren';

  @override
  String get solidOutlineHint =>
      'Zum Extrudieren oder Rotieren wählen Sie zuerst geschlossene Konturen in der Zeichnung. Eine einzelne mit ausgewählte Linie ist die Drehachse.';

  @override
  String get solidTopRadius => 'Oberer Radius';

  @override
  String get solidTubeRadius => 'Rohrradius';

  @override
  String get solidVolume => 'Volumen';

  @override
  String get solidDelete => 'Volumenkörper löschen';

  @override
  String get solidOpen => 'Volumenkörper öffnen…';

  @override
  String get solidExportStep => 'STEP exportieren…';

  @override
  String get solidExportStl => 'STL exportieren…';

  @override
  String get solidNeedsOutline => 'Wählen Sie zuerst eine geschlossene Kontur.';

  @override
  String get statusTrack => 'OTRACK';

  @override
  String get statusTrackTooltip => 'Objektfangspur (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Rechtsklick für Einstellungen';
  }

  @override
  String get viewportLeave => 'Zurück zum Blatt';

  @override
  String get textStyles => 'Textstile';

  @override
  String get textStyle => 'Textstil';

  @override
  String get textStyleEdit => 'Textstile bearbeiten';

  @override
  String get propFont => 'Schrift';

  @override
  String get fontDefault => 'Standardschrift';

  @override
  String get fontsOfComputer => 'Schriften dieses Computers verwenden…';

  @override
  String get fontBold => 'Fett';

  @override
  String get fontItalic => 'Kursiv';

  @override
  String get textFixedHeight => 'Feste Höhe (0: fragen)';

  @override
  String get textWidthFactor => 'Breitenfaktor';

  @override
  String get textSlant => 'Neigung (°)';

  @override
  String get dimStyles => 'Bemaßungsstile';

  @override
  String get dimStyle => 'Bemaßungsstil';

  @override
  String get dimStyleAuto => 'Automatisch';

  @override
  String get dimStyleNew => 'Neuer Stil';

  @override
  String get dimStyleTaken => 'Es gibt bereits einen Stil mit diesem Namen.';

  @override
  String get dimStyleEdit => 'Bemaßungsstile bearbeiten';

  @override
  String get dimTextHeight => 'Texthöhe';

  @override
  String get dimArrowSize => 'Pfeilgröße';

  @override
  String get dimDecimals => 'Dezimalstellen';

  @override
  String get dimTrailingZeros => 'Nachgestellte Nullen anzeigen';

  @override
  String get dimScale => 'Gesamtskalierung';

  @override
  String get dimFactor => 'Messfaktor';

  @override
  String get dimPrefix => 'Präfix';

  @override
  String get dimSuffix => 'Suffix';

  @override
  String get dimArrowheads => 'Pfeilspitzen';

  @override
  String get dimArrow => 'Pfeil';

  @override
  String get dimTick => 'Schrägstrich';

  @override
  String get dimTextPlace => 'Textposition';

  @override
  String get dimTextAbove => 'Über der Linie';

  @override
  String get dimTextInLine => 'In der Linie';

  @override
  String get dimTextBelow => 'Unter der Linie';

  @override
  String get dimTextTurn => 'Textrichtung';

  @override
  String get dimTextAlong => 'Entlang der Linie';

  @override
  String get dimTextLevel => 'Waagerecht';

  @override
  String get dimLineGap => 'Abstand vom Objekt';

  @override
  String get dimLinePast => 'Überstand der Hilfslinien';

  @override
  String get sheetAddJog => 'Absatz hinzufügen';

  @override
  String sheetJog(int number) {
    return 'Absatz $number';
  }

  @override
  String get sheetJogKeeps => 'Teil behält seine Größe';

  @override
  String get sheetJogAdds => 'Vergrößert das Teil';

  @override
  String get sheetRoundStamp => 'Runde Prägung';

  @override
  String get sheetRectangularStamp => 'Rechteckige Prägung';

  @override
  String get sheetAddLouvre => 'Lüftungsschlitz';

  @override
  String sheetStamp(int number) {
    return 'Prägung $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Lüftungsschlitz $number';
  }

  @override
  String get sheetDepth => 'Tiefe';

  @override
  String get sheetCornerRadius => 'Eckenradius';

  @override
  String get sheetOpenBottom => 'Boden offen';

  @override
  String get sheetMakeStamp => 'In Prägung umwandeln';

  @override
  String get sheetDeleteForm => 'Löschen';

  @override
  String get sheetProblemFormNoRoom =>
      'Eine Prägung, ein Lüftungsschlitz oder eine Sicke ist zu nah an einer Kante, einer Biegung, einem Loch oder einem anderen Element.';

  @override
  String get paperPortrait => 'Hochformat';

  @override
  String get paperLandscape => 'Querformat';

  @override
  String get solidUnion => 'Vereinigung';

  @override
  String get solidSubtraction => 'Differenz';

  @override
  String get solidIntersection => 'Schnittmenge';

  @override
  String get solidPickOther =>
      'Klicken Sie auf den Volumenkörper, mit dem kombiniert wird.';

  @override
  String get solidPickTool =>
      'Klicken Sie auf den Volumenkörper, der abgezogen wird.';

  @override
  String get solidSeparate => 'Trennen';

  @override
  String get solidPickEdges => 'Klicken Sie zuerst auf Kanten in der Ansicht.';

  @override
  String get solidRestoreEdges => 'Kanten wiederherstellen';

  @override
  String get view3d => '3D-Ansicht';

  @override
  String get backToPlan => 'Zurück zum Grundriss';

  @override
  String get viewFrom => 'Ansicht von';

  @override
  String get viewSouthwest => 'Isometrie Südwest';

  @override
  String get viewSoutheast => 'Isometrie Südost';

  @override
  String get viewNortheast => 'Isometrie Nordost';

  @override
  String get viewNorthwest => 'Isometrie Nordwest';

  @override
  String get viewBottom => 'Unten';

  @override
  String get viewBack => 'Hinten';

  @override
  String get viewLeft => 'Links';

  @override
  String get styleWireframe => 'Drahtkörper';

  @override
  String get styleHidden => 'Verdeckte Linien';

  @override
  String get styleShaded => 'Schattiert';

  @override
  String get styleShadedWithEdges => 'Schattiert mit Kanten';

  @override
  String get importPdf => 'PDF importieren…';

  @override
  String get importPdfAsDrawing => 'Als Zeichnung importieren…';

  @override
  String get importPdfTitle => 'PDF importieren';

  @override
  String get importButton => 'Importieren';

  @override
  String get importPdfPages => 'Seiten';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Diese Seite ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Alle $countString Seiten';
  }

  @override
  String get importPdfScale => 'Maßstab';

  @override
  String get importPdfScaleHelp =>
      'Der auf dem Blatt angegebene Maßstab, damit Längen ihre wirkliche Größe haben.';

  @override
  String get importPdfScaleFound => 'In der PDF-Datei gefunden.';

  @override
  String get importPdfInto => 'Importieren in';

  @override
  String get importPdfInclude => 'Einschließen';

  @override
  String get importPdfText => 'Text';

  @override
  String get importPdfFills => 'Gefüllte Flächen';

  @override
  String get importPdfPictures => 'Bilder';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Objekte aus $name importiert',
      one: '$countString Objekt aus $name importiert',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Dies ist ein Scan oder ein Bild, die Linien lassen sich daher nicht einzeln bearbeiten.';

  @override
  String importPdfLeftOut(String items) {
    return 'Weggelassen: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'In $name wurde nichts zum Importieren gefunden';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name ist mit einem Kennwort geschützt und kann nicht geöffnet werden';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Diese Bilder aus der PDF-Datei sind nicht in der Datei: $files';
  }

  @override
  String get sketch => 'Skizze';

  @override
  String get sketchEdit => 'Skizze bearbeiten';

  @override
  String get sketchFinish => 'Fertig';

  @override
  String get sketchConflict =>
      'Das lässt sich nicht mit den übrigen Abhängigkeiten und Bemaßungen vereinbaren.';

  @override
  String get sketchNeedless =>
      'Das ist in der Skizze schon festgelegt und wird nicht gebraucht.';

  @override
  String get sketchHintSelect =>
      'Klicken Sie Linien und Punkte an, um sie abhängig zu machen, oder ziehen Sie sie. Umschalt erweitert die Auswahl.';

  @override
  String get sketchHintLine =>
      'Klicken Sie auf Anfang und Ende jeder Linie. Esc beendet.';

  @override
  String get sketchHintRectangle =>
      'Klicken Sie auf zwei gegenüberliegende Ecken.';

  @override
  String get sketchHintCircle =>
      'Klicken Sie auf den Mittelpunkt, dann auf einen Punkt des Kreises.';

  @override
  String get sketchHintArc =>
      'Klicken Sie auf beide Enden des Bogens, dann auf einen Punkt darauf.';

  @override
  String get sketchHintFillet =>
      'Klicken Sie auf eine Ecke zwischen zwei Linien, um sie abzurunden.';

  @override
  String get sketchHintDimension =>
      'Klicken Sie auf eine Linie, einen Kreis oder zwei Objekte, dann auf die Stelle für die Bemaßung.';

  @override
  String get sketchCoincident => 'Koinzident';

  @override
  String get sketchParallel => 'Parallel';

  @override
  String get sketchCollinear => 'Kollinear';

  @override
  String get sketchEqual => 'Gleich';

  @override
  String get sketchSymmetric => 'Symmetrisch';

  @override
  String get sketchConcentric => 'Konzentrisch';

  @override
  String get sketchFixed => 'Fest';

  @override
  String get sketchConstruction => 'Konstruktion';

  @override
  String get sketchConstraints => 'Abhängigkeiten';

  @override
  String get sketchPickFirst =>
      'Wählen Sie Linien, Kreise oder Punkte, um sie abhängig zu machen.';

  @override
  String get sketchDimensions => 'Bemaßungen';

  @override
  String get sketchDefined => 'Vollständig bestimmt';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch $count Größen oder Positionen offen',
      one: 'Noch 1 Größe oder Position offen',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'An das Papier anpassen';

  @override
  String get pdfScaleHelp =>
      'Für das Modell. Layouts behalten ihren eigenen Maßstab.';

  @override
  String get pdfCutOff =>
      'Die Zeichnung ist in diesem Maßstab größer als das Papier, die Ränder sind daher abgeschnitten.';

  @override
  String get pdfArea => 'Teil des Modells';

  @override
  String get pdfAreaAll => 'Alles';

  @override
  String get pdfAreaView => 'Was das Fenster zeigt';

  @override
  String get workshopDrawing => 'Werkstattzeichnung';

  @override
  String get workshopDrawingMenu => 'Werkstattzeichnung erstellen…';

  @override
  String get workshopTitle => 'Titel';

  @override
  String get workshopNumber => 'Zeichnungsnummer';

  @override
  String get workshopRevision => 'Revision';

  @override
  String get workshopMaterial => 'Werkstoff';

  @override
  String get workshopFinish => 'Oberfläche';

  @override
  String get workshopDrawnBy => 'Gezeichnet von';

  @override
  String get workshopDate => 'Datum';

  @override
  String get workshopHidden => 'Verdeckte Linien';

  @override
  String get workshopTangent => 'Linien am Biegebeginn';

  @override
  String get workshopSection => 'Schnittansicht';

  @override
  String workshopSectionName(String letters) {
    return 'Schnitt $letters';
  }

  @override
  String get workshopIsometric => 'Isometrisch';

  @override
  String get workshopBend => 'Biegung';

  @override
  String get workshopSheet => 'Blatt';

  @override
  String get sketchHintTrim =>
      'Klicken Sie auf das Stück einer Linie, eines Bogens oder eines Kreises, das wegfallen soll.';

  @override
  String get viewPerspective => 'Perspektive';

  @override
  String get sketchHintNew =>
      'Zeichnen Sie einen geschlossenen Umriss für eine Platte oder die offene Seitenansicht eines Teils, aus der es gebogen wird.';

  @override
  String get sheetProfile => 'Profil';

  @override
  String get sheetEditProfile => 'Profil bearbeiten';

  @override
  String get sheetProfileFlip => 'Blech auf der anderen Seite der Linie';

  @override
  String get sheetProfileDrives => 'Das Profil bestimmt Länge und Biegung.';

  @override
  String get assembly => 'Baugruppe';

  @override
  String assemblyPart(int number) {
    return 'Teil $number';
  }

  @override
  String get assemblyNoParts => 'Diese Zeichnung enthält keine 3D-Teile.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Teile',
      one: '1 Teil',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Auswählen';

  @override
  String get assemblyDrag => 'Ziehen';

  @override
  String get assemblyFit => 'Anfügen';

  @override
  String get assemblySelectHint =>
      'Klicken Sie auf Teile, um sie auszuwählen. Mit gedrückter Umschalttaste kommen weitere hinzu.';

  @override
  String get assemblyDragHint =>
      'Ziehen Sie ein Teil, um es entlang der Fläche zu verschieben, an der Sie es fassen.';

  @override
  String get assemblyFitFirst =>
      'Klicken Sie auf eine Fläche, eine Bohrung oder eine Kante des Teils, das bewegt werden soll.';

  @override
  String assemblyFitSecond(String part) {
    return 'Klicken Sie auf die Stelle an einem anderen Teil, an die es soll. $part wird bewegt.';
  }

  @override
  String get assemblyRefused =>
      'Das passt nicht mit den vorherigen Anfügungen zusammen.';

  @override
  String get assemblyDistance => 'Abstand dazwischen';

  @override
  String get assemblyFlip => 'Umdrehen';

  @override
  String get assemblyNoneSelected => 'Keine Teile ausgewählt';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Teile ausgewählt',
      one: '1 Teil ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Verschieben';

  @override
  String get assemblyAngle => 'Winkel';

  @override
  String assemblyTurn(String axis) {
    return 'Um $axis drehen';
  }

  @override
  String get assemblyTurned => 'Drehen';

  @override
  String get assemblyCopies => 'Kopien in einer Reihe';

  @override
  String get assemblyCount => 'Anzahl der Kopien';

  @override
  String get assemblySpacing => 'Abstand';

  @override
  String get assemblyCopy => 'Kopieren';

  @override
  String get assemblyCheck => 'Prüfen';

  @override
  String get assemblyClashes => 'Auf Kollisionen prüfen';

  @override
  String get assemblyNoClash => 'Keine Teile überschneiden sich.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Paare von Teilen überschneiden sich',
      one: '1 Paar von Teilen überschneidet sich',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Teile haben Lücken in der Oberfläche, daher ist die Prüfung dafür nicht sicher.',
      one: '1 Teil hat Lücken in der Oberfläche, daher ist die Prüfung dafür nicht sicher.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Mindestens $depth tief';
  }

  @override
  String get assemblyPartsList => 'Stückliste';

  @override
  String get assemblyItem => 'Pos.';

  @override
  String get assemblyName => 'Name';

  @override
  String get assemblyQuantity => 'Anzahl';

  @override
  String get assemblySize => 'Außenmaße';

  @override
  String get assemblyCopyList => 'Als Text kopieren';

  @override
  String get lasercutMenu => 'Laserschnittdatei erstellen…';

  @override
  String get lasercutFile => 'Laserschnittdatei';

  @override
  String get lasercutQuantity => 'Menge';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString Körper werden ausgelassen: Sie sind nicht aus einem Blech gebogen.',
      one: '1 Körper wird ausgelassen: Er ist nicht aus einem Blech gebogen.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Hier gibt es kein Blechteil zum Schneiden. Wählen Sie eines aus oder öffnen Sie die Zeichnung mit dem 3D-Teil.';

  @override
  String get visualStyle => 'Visueller Stil';

  @override
  String get styleRealistic => 'Realistisch';

  @override
  String get styleConceptual => 'Konzeptuell';

  @override
  String get styleShadesOfGray => 'Graustufen';

  @override
  String get styleXRay => 'Röntgen';

  @override
  String get styleSketchy => 'Skizzenhaft';

  @override
  String get styleNeedsViewport => 'Wählen Sie zuerst ein Ansichtsfenster aus.';

  @override
  String get editPart => 'Teil bearbeiten';

  @override
  String get turnOffLayer => 'Ausschalten';

  @override
  String get sheetNewPart => 'Neues Teil';

  @override
  String get sheetHistory => 'Verlauf';

  @override
  String get sheetExport => 'Exportieren';

  @override
  String get sheetClickEdge => 'Klicken Sie auf eine Kante des Teils.';

  @override
  String get sheetRename => 'Umbenennen';

  @override
  String get sheetRollBack => 'Bis hierher zurückgehen';

  @override
  String get sheetShowWhole => 'Ganzes Teil anzeigen';

  @override
  String get sheetLeaveOut => 'Unterdrücken';

  @override
  String get sheetPutBack => 'Unterdrückung aufheben';

  @override
  String get sheetFeatureMenu => 'Optionen';

  @override
  String get sheetOtherStep => 'Kann hier nicht geändert werden';

  @override
  String get snapNextPoint => 'Fang für nächsten Punkt';

  @override
  String get copyHistory => 'Verlauf kopieren';

  @override
  String get solidFaceAdd => 'Auf Fläche hinzufügen';

  @override
  String get solidFaceCut => 'Aus Fläche ausschneiden';

  @override
  String get solidPickFace =>
      'Klicken Sie auf eine ebene Fläche, um darauf zu skizzieren.';

  @override
  String get solidFaceGone =>
      'Die Fläche, auf der dies skizziert wurde, gibt es nicht mehr. Es bleibt daher, wo es war.';

  @override
  String get solidSketchHint =>
      'Zeichnen Sie einen oder mehrere geschlossene Umrisse.';

  @override
  String get closeTab => 'Tab schließen';

  @override
  String get closeOtherTabs => 'Andere schließen';

  @override
  String get closeTabsToRight => 'Tabs rechts schließen';

  @override
  String get closeAllTabs => 'Alle schließen';

  @override
  String get sortTabsByName => 'Tabs nach Name sortieren';

  @override
  String get viewAllTabs => 'Alle Tabs anzeigen';

  @override
  String get openTabs => 'Offene Tabs';

  @override
  String get tabs => 'Tabs';

  @override
  String get selectTabs => 'Tabs auswählen';

  @override
  String get searchTabs => 'Tabs durchsuchen';

  @override
  String get clearTabSearch => 'Suche löschen';

  @override
  String get noMatchingTabs => 'Keine passenden Tabs';

  @override
  String get closeSelectedTabs => 'Auswahl schließen';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString offen';
  }

  @override
  String get saveCopies => 'Kopien speichern';

  @override
  String get saveChangesTitle => 'Änderungen speichern?';

  @override
  String get dontSave => 'Nicht speichern';

  @override
  String get saveAll => 'Alle speichern';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Dokumente haben nicht gespeicherte Änderungen.',
      one: 'Ein Dokument hat nicht gespeicherte Änderungen.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Im Ordner anzeigen';

  @override
  String get couldNotShowInFolder =>
      'Die Datei konnte nicht in ihrem Ordner angezeigt werden.';

  @override
  String get sheetAddBend => 'Biegung hinzufügen';

  @override
  String sheetBend(int number) {
    return 'Biegung $number';
  }

  @override
  String get sheetFromEdge => 'Abstand von der Kante';

  @override
  String get partFinishTip =>
      'Teil in die Zeichnung übernehmen und zurückgehen';

  @override
  String get partSaveFile => 'In einer Teiledatei speichern…';

  @override
  String get dockLeft => 'Links andocken';

  @override
  String get dockRight => 'Rechts andocken';

  @override
  String get dockTop => 'Oben andocken';

  @override
  String get dockBottom => 'Unten andocken';

  @override
  String get dockFloat => 'Schweben lassen';

  @override
  String get dockCollapse => 'Einklappen';

  @override
  String get dockExpand => 'Ausklappen';

  @override
  String get dockReset => 'Fensterlayout zurücksetzen';

  @override
  String get panels => 'Paletten';

  @override
  String get commandLinePanel => 'Befehlszeile';

  @override
  String get solidThroughAll => 'Durch alles';

  @override
  String get assemblyFits => 'Anfügungen';

  @override
  String get assemblyRemoveFit => 'Anfügung lösen';

  @override
  String get assemblyFixed => 'Fixiert';

  @override
  String get photoTitle => 'Foto nachzeichnen';

  @override
  String get photoSheet => 'Markierungsblatt';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint =>
      'Drucken Sie das Markierungsblatt in voller Größe.';

  @override
  String get photoStepLay =>
      'Legen Sie das Teil flach zwischen die Quadrate, bei weichem Licht von allen Seiten. Harte Schatten verschieben Kanten.';

  @override
  String get photoStepTake =>
      'Fotografieren Sie von oben, mit allen Quadraten im Bild.';

  @override
  String get photoRulerAcross => 'Lineal, quer';

  @override
  String get photoRulerDown => 'Lineal, hoch';

  @override
  String get photoRulerHelp =>
      'Drucker halten die Größe selten genau ein. Messen Sie die zwei gedruckten Linien und geben Sie die Werte ein.';

  @override
  String get photoEdge => 'Kantendunkelheit';

  @override
  String get photoRound => 'Maße runden auf';

  @override
  String get photoLeaveOut => 'Klicken Sie auf ein Loch, um es wegzulassen.';

  @override
  String get photoMakePart => 'Blechteil erstellen';

  @override
  String get photoPlace => 'Zur Zeichnung hinzufügen';

  @override
  String get photoUnreadable =>
      'Dieses Bild kann hier nicht geöffnet werden. Versuchen Sie es mit JPEG oder PNG.';

  @override
  String get photoNoSheet =>
      'Das Markierungsblatt wurde nicht gefunden. Mindestens vier Quadrate müssen scharf und ganz sichtbar sein.';

  @override
  String get photoNotFlat =>
      'Die Quadrate passen nicht zusammen. Legen Sie das Blatt flach hin und fotografieren Sie erneut.';

  @override
  String get photoNoPart =>
      'Auf dem Blatt wurde kein Teil gefunden. Ändern Sie die Kantendunkelheit.';

  @override
  String get photoCutOff =>
      'Das Teil ragt über die Quadrate. Nehmen Sie ein größeres Blatt oder legen Sie das Teil in die Mitte.';

  @override
  String sheetCut(int number) {
    return 'Ausschnitt $number';
  }

  @override
  String get scanOpen => 'Öffnen';

  @override
  String get scanUnits => 'Einheiten in der Datei';

  @override
  String get scanUp => 'Oben';

  @override
  String scanSize(String size) {
    return 'Größe: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Punkte',
      one: '1 Punkt',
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
      other: '$countString Dreiecke',
      one: '1 Dreieck',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Es sind zu viele Punkte, daher wird 1 von $countString angezeigt.';
  }

  @override
  String get scanCompressed =>
      'Komprimierte LAZ-Scans können nicht geöffnet werden. Exportieren Sie den Scan als LAS.';

  @override
  String get scanEmpty => 'Die Datei enthält keine Punkte.';

  @override
  String get scanUnreadable =>
      'Die Datei ist beschädigt oder keine Art von Scan, die DartCAD kennt.';

  @override
  String scanKeepBeside(String files) {
    return 'Bewahren Sie diesen Scan im selben Ordner wie die Zeichnung auf: $files';
  }

  @override
  String get ribbonHome => 'Start';

  @override
  String get ribbonInsert => 'Einfügen';

  @override
  String get ribbonAnnotate => 'Beschriften';

  @override
  String get ribbonView => 'Ansicht';

  @override
  String get ribbonOutput => 'Ausgabe';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Blockeditor';

  @override
  String get ribbonCollapse => 'Multifunktionsleiste einklappen';

  @override
  String get ribbonExpand => 'Multifunktionsleiste ausklappen';

  @override
  String get ribbonSelection => 'Auswahl';

  @override
  String get ribbonUtilities => 'Dienstprogramme';

  @override
  String get ribbonClipboard => 'Zwischenablage';

  @override
  String get ribbonMarkup => 'Markierung';

  @override
  String get ribbonCombine => 'Kombinieren';

  @override
  String get ribbonEdges => 'Kanten';

  @override
  String get ribbonNavigate => 'Navigieren';

  @override
  String get ribbonViews2d => '2D-Ansichten';

  @override
  String get ribbonViewports => 'Ansichtsfenster';

  @override
  String get toolPolarArray => 'Polare Anordnung';

  @override
  String get toolDimLinear => 'Linear';

  @override
  String get toolDimAligned => 'Ausgerichtet';

  @override
  String get toolDimOrdinate => 'Koordinate';

  @override
  String get toolDimContinue => 'Weiterführen';

  @override
  String get toolDimBaseline => 'Basislinie';

  @override
  String get toolLayerIsolate => 'Layer isolieren';

  @override
  String get toolLayerRestore => 'Layer wiederherstellen';

  @override
  String get toolLayerOff => 'Layer ausschalten';

  @override
  String get toolCopyClip => 'In Zwischenablage kopieren';

  @override
  String get toolList => 'Liste';

  @override
  String get toolCoordinates => 'Koordinaten';

  @override
  String get toolCalculator => 'Taschenrechner';

  @override
  String get toolFind => 'Suchen';

  @override
  String get toolNewLayout => 'Neues Layout';

  @override
  String get toolModelSpace => 'Modell im Ansichtsfenster';

  @override
  String get toolFilletEdge => 'Kante abrunden';

  @override
  String get toolChamferEdge => 'Kante fasen';

  @override
  String get ribbonBends => 'Biegungen';

  @override
  String get ribbonCutouts => 'Löcher und Prägungen';

  @override
  String get ribbonCustomize => 'Multifunktionsleiste anpassen';

  @override
  String get ribbonCustomizeHint =>
      'Werkzeuge und Abschnitte an die gewünschte Stelle ziehen oder ein Werkzeug doppelklicken, um es hinzuzufügen.';

  @override
  String get ribbonFindTool => 'Werkzeug suchen';

  @override
  String get ribbonAdd => 'Zur Multifunktionsleiste hinzufügen';

  @override
  String get ribbonRemove => 'Aus der Multifunktionsleiste entfernen';

  @override
  String get ribbonLarge => 'Große Schaltfläche';

  @override
  String get ribbonMoveUp => 'Nach oben';

  @override
  String get ribbonMoveDown => 'Nach unten';

  @override
  String get ribbonNewTab => 'Neue Registerkarte';

  @override
  String get ribbonNewGroup => 'Neuer Abschnitt';

  @override
  String get ribbonShowTab => 'Diese Registerkarte anzeigen';

  @override
  String get ribbonHideTab => 'Diese Registerkarte ausblenden';

  @override
  String get ribbonReset => 'Auf Standard zurücksetzen';

  @override
  String get theme => 'Design';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get sheetAddBead => 'Sicke';

  @override
  String sheetBead(int number) {
    return 'Sicke $number';
  }

  @override
  String get sheetSection => 'Querschnitt';

  @override
  String get sheetSectionRound => 'Rund';

  @override
  String get sheetSectionFlat => 'Flacher Boden';

  @override
  String get sheetSectionV => 'V-förmig';

  @override
  String get moveToNewWindow => 'In neues Fenster verschieben';

  @override
  String get newWindow => 'Neues Fenster';

  @override
  String get newView => 'Neue Ansicht der Zeichnung';

  @override
  String partEditing(String name) {
    return '$name wird bearbeitet';
  }

  @override
  String get paperTitle => 'Zeichnung nachzeichnen';

  @override
  String get paperStepTake =>
      'Öffnen Sie einen Scan oder ein Foto von oben, auf dem alle vier Ecken des Papiers zu sehen sind.';

  @override
  String get paperStepSize =>
      'Wählen Sie die Papiergröße oder geben Sie die wahre Länge einer Linie ein.';

  @override
  String get paperOther => 'Andere';

  @override
  String get paperCorners => 'Ecken verschieben';

  @override
  String get paperUseCorners => 'Diese Ecken verwenden';

  @override
  String get paperCornersHelp =>
      'Ziehen Sie jeden Griff in die Nähe einer Papierecke. Er springt dann an den Papierrand.';

  @override
  String get paperSmooth => 'Wacklige Linien glätten';

  @override
  String get paperLetters => 'Buchstaben behalten';

  @override
  String get paperLength => 'Länge';

  @override
  String get paperDiameter => 'Durchmesser';

  @override
  String get paperRadius => 'Radius';

  @override
  String get paperSizeHelp =>
      'Klicken Sie auf eine Linie und geben Sie ihre wahre Länge ein, um den Maßstab festzulegen.';

  @override
  String get paperNoLines =>
      'Es wurden keine Linien gefunden. Ändern Sie die Kantendunkelheit.';

  @override
  String get sheetAddStiffener => 'Versteifungsrippe';

  @override
  String sheetStiffener(int number) {
    return 'Versteifungsrippe $number';
  }

  @override
  String get sheetAlongBend => 'Abstand entlang der Biegung';

  @override
  String get sheetStiffenerLength => 'Schenkellänge';

  @override
  String get ribbonModify3d => 'In 3D ändern';

  @override
  String get ribbonRotateAxis => 'Um Gerade drehen';

  @override
  String get namedSizes => 'Benannte Maße';

  @override
  String get namedSizesHint =>
      'Ein Maß kann eine Zahl, ein Name oder eine Formel sein, zum Beispiel width / 2 - 1.5. Wird es hier geändert, folgt alles, was es verwendet.';

  @override
  String get namedSizesFormula => 'Maß oder Formel';

  @override
  String get namedSizesValue => 'Wert';

  @override
  String get sheetBendRule => 'Abwickeln nach';

  @override
  String get sheetOtherBends => 'Andere Biegungen';

  @override
  String sheetEditBendTable(int count) {
    return 'Biegetabelle bearbeiten ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Biegungen, die nicht in der Tabelle stehen: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Gemessene Biegungen für jede Dicke, jeden Innenradius und jeden Winkel. Radien und Winkel dazwischen werden berechnet.';

  @override
  String get importCsv => 'CSV importieren…';

  @override
  String get exportCsv => 'CSV exportieren…';

  @override
  String get sheetBendTableColumns =>
      'Die erste Zeile muss die Spalten benennen: Thickness, Radius, Angle und K-factor, Allowance oder Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Zeile $line ist keine Biegung.';
  }

  @override
  String get history3d => 'Teile und Verlauf';

  @override
  String get historyFilterHint => 'Teile und Schritte filtern';

  @override
  String get historyNone => 'Diese Zeichnung enthält keine 3D-Teile.';

  @override
  String get historyNoMatch => 'Kein Teil oder Schritt passt.';

  @override
  String get historyEditPart => 'Teil bearbeiten';

  @override
  String get historyHide => 'Ausblenden';

  @override
  String get historyShow => 'Einblenden';

  @override
  String get scanAdd => '3D-Scan hinzufügen';

  @override
  String get scanFileType => '3D-Scans';

  @override
  String get ribbonScans => '3D-Scans';

  @override
  String get agents => 'KI-Agenten (MCP)';

  @override
  String get agentsAllow =>
      'Agenten auf diesem Computer dürfen DartCAD verwenden';

  @override
  String get agentsAbout =>
      'Nur Programme auf diesem Computer, die den Schlüssel haben, können sich verbinden. DartCAD fragt Sie, bevor ein Agent eine Datei ersetzt.';

  @override
  String get agentsConnect =>
      'Um Claude Code zu verbinden, führen Sie dies einmal in einem Terminal aus:';

  @override
  String get agentsCopy => 'Befehl kopieren';

  @override
  String get agentsNewKey => 'Neuer Schlüssel';

  @override
  String agentsFailed(String error) {
    return 'Agenten können sich nicht verbinden: $error';
  }

  @override
  String get agentsReplaceTitle => 'Darf der Agent diese Datei ersetzen?';

  @override
  String agentsReplaceBody(String path) {
    return 'Ein Agent möchte $path überschreiben. Der jetzige Inhalt der Datei ginge verloren.';
  }

  @override
  String get viewportOtherView => 'Andere Ansicht';

  @override
  String get viewportCurrentView => 'Aktuelle 3D-Ansicht';

  @override
  String get viewportsFilter => 'Ansichtsfenster suchen';

  @override
  String get viewportsNone => 'Dieses Layout hat noch keine Ansichtsfenster.';

  @override
  String get viewportsNoMatch => 'Kein passendes Ansichtsfenster.';

  @override
  String get viewportsOnLayout =>
      'Öffnen Sie ein Layout, um seine Ansichtsfenster zu sehen.';

  @override
  String get viewportShowAll => 'Ganzes Modell zeigen';

  @override
  String get viewportWorkInside => 'Darin arbeiten';

  @override
  String get solidSlant => 'Neigung';

  @override
  String get solidSlantDirection => 'Neigungsrichtung';

  @override
  String get solidSmooth => 'Glatte Seiten';

  @override
  String get solidSquareStart => 'Unten rechtwinklig';

  @override
  String get solidSquareEnd => 'Oben rechtwinklig';

  @override
  String get stepAdd => 'STEP/IGES/SAT-Datei hinzufügen';

  @override
  String get stepFileType => 'STEP/IGES/SAT-Dateien';

  @override
  String get blockNameTaken => 'Es gibt bereits einen Block mit diesem Namen.';

  @override
  String get blocksFilter => 'Block suchen';

  @override
  String get blocksNoMatch => 'Kein Block passt.';

  @override
  String get blockOptions => 'Blockoptionen';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-mal in der Zeichnung platziert',
      one: 'Einmal in der Zeichnung platziert',
      zero: 'In der Zeichnung nicht verwendet',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Winkel je Biegung in Bögen (°)';

  @override
  String get sheetShellSeam => 'Naht zeigt nach (°)';

  @override
  String get sheetShellOutside => 'Konturen sind die Außenseite';

  @override
  String get linksTitle => 'Externe Referenzen';

  @override
  String get linksReload => 'Alle neu laden';

  @override
  String get linkOpen => 'Datei öffnen';

  @override
  String get linkFind => 'Datei suchen…';

  @override
  String get linkBind => 'In diese Zeichnung übernehmen';

  @override
  String get linkChanged => 'Datei hat sich geändert';

  @override
  String get linkMissing => 'Datei nicht gefunden';

  @override
  String get linkOutside =>
      'In einem noch nicht geöffneten Ordner: „Datei suchen“ verwenden';

  @override
  String get linkUnreadable => 'Datei ist nicht lesbar';

  @override
  String linksChanged(String names) {
    return 'Geänderte Dateien: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Neu geladen: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Referenzierte Dateien nicht geladen: $names';
  }

  @override
  String get linksShow => 'Anzeigen';

  @override
  String get linkSelf => 'Eine Zeichnung kann sich nicht selbst zeigen.';

  @override
  String get chamferBy => 'Größe über';

  @override
  String get chamferEqual => 'Gleiche Abstände';

  @override
  String get chamferTwo => 'Zwei Abstände';

  @override
  String get chamferAngle => 'Abstand und Winkel';

  @override
  String get chamferSwap => 'Seiten tauschen';

  @override
  String get chamferSecond => 'Zweiter Abstand';

  @override
  String get toolThread => 'Gewinde';

  @override
  String get threadSize => 'Gewindegröße';

  @override
  String get threadPitch => 'Steigung';

  @override
  String get threadWhole => 'Ganze Länge';

  @override
  String get threadRemove => 'Gewinde entfernen';

  @override
  String get devTools => 'Entwicklertools';

  @override
  String sheetBody(int number) {
    return 'Verbundener Körper $number';
  }

  @override
  String get threadNone => 'Keins';

  @override
  String get solidPulled => 'Herausgezogene Fläche';

  @override
  String get solidPushed => 'Hineingedrückte Fläche';

  @override
  String get cutViewOff => 'Nicht mehr aufschneiden';

  @override
  String get shellRemove => 'Wieder füllen';

  @override
  String get propDensity => 'Dichte (g/cm³)';

  @override
  String get propWeight => 'Gewicht (kg)';

  @override
  String get crashTitle => 'DartCAD ist beim letzten Mal abgestürzt';

  @override
  String get crashQuestion =>
      'Möchten Sie diesen Bericht senden, um bei der Fehlerbehebung zu helfen? Nur die hier gezeigten Daten werden gesendet.';

  @override
  String get crashSend => 'Senden';

  @override
  String get crashDecline => 'Nicht senden';

  @override
  String get crashSent => 'Absturzbericht gesendet';

  @override
  String get crashFailure =>
      'Der Bericht konnte nicht gesendet werden. Prüfen Sie Ihre Verbindung und versuchen Sie es erneut.';

  @override
  String get privacyPolicy => 'Datenschutzerklärung';

  @override
  String get crashWebTitle =>
      'Bei der letzten Verwendung von DartCAD ist ein Fehler aufgetreten';

  @override
  String get saveAsDwg => 'Als DWG speichern…';

  @override
  String get dwgCheckFile =>
      'Das Speichern als DWG ist neu. Prüfen Sie die Kopie vor der Verwendung im vorgesehenen CAD-Programm.';

  @override
  String get dwgInUse => 'Diese Datei ist geöffnet';

  @override
  String get dwgChooseAnother => 'Anderen Namen wählen';

  @override
  String get dwgTransparency =>
      'Objekte und Layer, die ihre Transparenz verlieren';

  @override
  String get dwgClip => 'Zuschneidegrenzen';

  @override
  String get dwgLinks => 'Verknüpfungen zwischen Objekten';

  @override
  String get dwgPartEdits =>
      'Die Kopie enthält nicht alle Änderungen am Bauteil.';

  @override
  String get dwgOtherData =>
      'Daten anderer Programme, die DartCAD nicht anzeigt';

  @override
  String get dwgCopyTitle => 'DWG-Kopie speichern?';

  @override
  String get dwgNearestColor =>
      'Farben, die in die nächstliegende der 255 Standardfarben geändert werden';

  @override
  String get dwgRenamed => 'Umbenannte Elemente';

  @override
  String get dwgViewportLayers => 'Layereinstellungen im Ansichtsfenster';

  @override
  String get dwgSolidEdges =>
      '3D-Volumenkörper, von denen nur die Kanten bleiben';

  @override
  String get dwgSolidFaces => 'Flächen von 3D-Volumenkörpern';

  @override
  String dwgCheckLinks(String names) {
    return 'Diese Referenzpfade in der Kopie konnten nicht geprüft werden\n$names';
  }
}
