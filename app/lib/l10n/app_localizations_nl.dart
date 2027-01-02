// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'DWG-, DXF- en DGN-tekeningen bekijken en bewerken';

  @override
  String get openDrawing => 'Tekening openen';

  @override
  String get newDrawing => 'Nieuwe tekening';

  @override
  String get sampleModel => 'Voorbeeldmodel';

  @override
  String dropHint(String shortcut) {
    return 'of zet hier een bestand neer · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 en V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recent';

  @override
  String get clearRecent => 'Wissen';

  @override
  String get removeFromList => 'Uit lijst verwijderen';

  @override
  String get cancel => 'Annuleren';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Sluiten';

  @override
  String get discardTitle => 'Wijzigingen negeren?';

  @override
  String discardBody(String name) {
    return '$name heeft wijzigingen die niet zijn opgeslagen.';
  }

  @override
  String get discard => 'Negeren';

  @override
  String overwriteTitle(String name) {
    return '$name overschrijven?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Wordt uit het bestand verwijderd: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Wordt vereenvoudigd opgeslagen: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Delen van dit bestand konden niet worden gelezen en gaan verloren.';

  @override
  String dgnUnsaved(String items) {
    return 'Wijzigingen die niet als DGN kunnen worden opgeslagen: $items';
  }

  @override
  String get dgnCheckFile =>
      'Opslaan als DGN is nieuw. Controleer het opgeslagen bestand in MicroStation voordat u erop vertrouwt.';

  @override
  String get saveCopy => 'Kopie opslaan…';

  @override
  String get overwrite => 'Overschrijven';

  @override
  String get untitled => 'Naamloos';

  @override
  String get drawing => 'Tekening';

  @override
  String get dxfFileType => 'DXF-tekening';

  @override
  String get dgnFileType => 'DGN-tekening';

  @override
  String get drawingsFileType => 'Tekeningen';

  @override
  String couldNotSave(String name, String error) {
    return 'Kan $name niet opslaan: $error';
  }

  @override
  String saved(String name) {
    return '$name opgeslagen';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Kan de bestandskiezer niet openen: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Kan $name niet lezen. Het bestand is mogelijk verplaatst of verwijderd.';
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
          'Delen van deze tekening konden niet worden gelezen ($countString fouten). Zie tekeninginfo.',
      one: 'Delen van deze tekening konden niet worden gelezen (1 fout). Zie tekeninginfo.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Geen DWG-, DXF-, DGN-, STEP-, IGES-, SAT- of PDF-bestand';

  @override
  String couldNotRead(String name, String error) {
    return 'Kan $name niet lezen: $error';
  }

  @override
  String opening(String name) {
    return '$name openen…';
  }

  @override
  String get dropToOpen =>
      'Zet een DWG-, DXF-, DGN-, STEP-, IGES-, SAT- of PDF-bestand neer om het te openen';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Sluiten';

  @override
  String repeatCommand(String command) {
    return '$command herhalen';
  }

  @override
  String get undo => 'Ongedaan maken';

  @override
  String undoNamed(String label) {
    return '$label ongedaan maken';
  }

  @override
  String get redo => 'Opnieuw';

  @override
  String redoNamed(String label) {
    return '$label opnieuw';
  }

  @override
  String get deselectAll => 'Alles deselecteren';

  @override
  String get selectAll => 'Alles selecteren';

  @override
  String get undoPaste => 'Plakken';

  @override
  String get propertiesTab => 'Eigenschappen';

  @override
  String get layersTab => 'Lagen';

  @override
  String get zoomOut => 'Uitzoomen (−)';

  @override
  String get zoomIn => 'Inzoomen (+)';

  @override
  String get zoomExtentsHome => 'Zoom op alles (Home)';

  @override
  String get zoomExtents => 'Zoom op alles';

  @override
  String get zoomSelection => 'Zoom op selectie';

  @override
  String get propertiesAndLayers => 'Eigenschappen en lagen';

  @override
  String get fileMenu => 'Bestand';

  @override
  String get openFile => 'Openen…';

  @override
  String get save => 'Opslaan';

  @override
  String get saveAsDxf => 'Opslaan als DXF…';

  @override
  String get saveAsDgn => 'Opslaan als DGN…';

  @override
  String get addShxFonts => 'Lettertypen toevoegen…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString lettertypen toegevoegd',
      one: '1 lettertype toegevoegd',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Geen van deze bestanden is een lettertype';

  @override
  String get language => 'Taal';

  @override
  String get languageSystem => 'Systeemstandaard';

  @override
  String get toolSelect => 'Selecteren';

  @override
  String get toolPan => 'Pannen';

  @override
  String get toolZoomWindow => 'Zoom op venster (Z)';

  @override
  String get toolMeasure => 'Meten (DI)';

  @override
  String get showLineweights => 'Lijndiktes tonen';

  @override
  String get darkBackground => 'Donkere achtergrond';

  @override
  String get backgroundColors => 'Achtergrondkleuren';

  @override
  String get colorTypedHint =>
      'Kies een kleur of typ er een, zoals #F5F0E1 of 245,240,225. Tekeningen en afdrukken veranderen niet.';

  @override
  String get colorBlack => 'Zwart';

  @override
  String get colorCream => 'Crème';

  @override
  String get displayMenu => 'Weergave';

  @override
  String get drawingInfo => 'Tekeninginfo';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tekeninginfo ($countString lezermeldingen)',
      one: 'Tekeninginfo (1 lezermelding)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Tekenen en wijzigen';

  @override
  String get paletteDraw => 'Tekenen';

  @override
  String get paletteModify => 'Wijzigen';

  @override
  String get hintDragZoomBox => 'Sleep een kader om erop in te zoomen';

  @override
  String get hintMeasureFirstClick =>
      'Klik op het eerste punt · snapt naar hoekpunten';

  @override
  String get hintMeasureFirstTap =>
      'Tik op het eerste punt · snapt naar hoekpunten';

  @override
  String get hintMeasureSecondClick => 'Klik op het tweede punt';

  @override
  String get hintMeasureSecondTap => 'Tik op het tweede punt';

  @override
  String get doneEsc => 'Klaar (Esc)';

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
      other: '$visibleString/$totalString lagen',
      one: '$visibleString/1 laag',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString geselecteerd';
  }

  @override
  String get statusGrid => 'RASTER';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAIR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'Rasterweergave (F7)';

  @override
  String get statusSnapTooltip => 'Snappen op raster (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Polaire tracking, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Objectsnap (F3)';

  @override
  String get statusOrthoTooltip => 'Orthomodus (F8)';

  @override
  String get typeACommand => 'Typ een opdracht';

  @override
  String get typeAValue => 'Typ een waarde';

  @override
  String get valueHint => 'Waarde, x,y of @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Formaat';

  @override
  String get infoVersion => 'Versie';

  @override
  String get infoUnits => 'Eenheden';

  @override
  String get infoModelEntities => 'Modelobjecten';

  @override
  String get infoLayers => 'Lagen';

  @override
  String get infoBlocks => 'Blokken';

  @override
  String get infoLayouts => 'Layouts';

  @override
  String get infoNone => 'Geen';

  @override
  String get unitsNotSet => 'Niet ingesteld';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inch',
      'feet': 'Voet',
      'miles': 'Mijl',
      'millimeters': 'Millimeter',
      'centimeters': 'Centimeter',
      'meters': 'Meter',
      'kilometers': 'Kilometer',
      'other': 'Zonder eenheid',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Zonder problemen gelezen.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Lezermeldingen ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…en nog $countString';
  }

  @override
  String get noSelection => 'Geen selectie';

  @override
  String get currentLayer => 'Huidige laag';

  @override
  String get selectionHelp =>
      'Selecteer objecten om hun eigenschappen te zien en te wijzigen. Klik om te kiezen, sleep van links naar rechts voor een venster of van rechts naar links voor een kruisende selectie.';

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
  String get sectionGeneral => 'Algemeen';

  @override
  String get sectionGeometry => 'Geometrie';

  @override
  String get sectionAttributes => 'Attributen';

  @override
  String get propLayer => 'Laag';

  @override
  String get propColor => 'Kleur';

  @override
  String get propLinetype => 'Lijntype';

  @override
  String get propLineweight => 'Lijndikte';

  @override
  String get varies => '*VARIEERT*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Begin X';

  @override
  String get propStartY => 'Begin Y';

  @override
  String get propEndX => 'Eind X';

  @override
  String get propEndY => 'Eind Y';

  @override
  String get propLength => 'Lengte';

  @override
  String get propAngle => 'Hoek';

  @override
  String get propCenterX => 'Middelpunt X';

  @override
  String get propCenterY => 'Middelpunt Y';

  @override
  String get propRadius => 'Straal';

  @override
  String get propDiameter => 'Diameter';

  @override
  String get propCircumference => 'Omtrek';

  @override
  String get propArea => 'Oppervlakte';

  @override
  String get propStartAngle => 'Beginhoek';

  @override
  String get propEndAngle => 'Eindhoek';

  @override
  String get propArcLength => 'Booglengte';

  @override
  String get propVertices => 'Hoekpunten';

  @override
  String get propClosed => 'Gesloten';

  @override
  String get propGlobalWidth => 'Globale breedte';

  @override
  String get propContents => 'Inhoud';

  @override
  String get propHeight => 'Hoogte';

  @override
  String get propRotation => 'Rotatie';

  @override
  String get propPosition => 'Positie';

  @override
  String get propName => 'Naam';

  @override
  String get propScale => 'Schaal';

  @override
  String get propScaleX => 'Schaal X';

  @override
  String get propScaleY => 'Schaal Y';

  @override
  String get propAttribute => 'Attribuut';

  @override
  String get propTag => 'Tag';

  @override
  String get propPrompt => 'Vraag';

  @override
  String get propDefault => 'Standaard';

  @override
  String get propInvisible => 'Onzichtbaar';

  @override
  String get propConstant => 'Constant';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Bereik min';

  @override
  String get propExtentsMax => 'Bereik max';

  @override
  String get editText => 'Tekst bewerken';

  @override
  String get editAttributes => 'Attributen bewerken';

  @override
  String get editDefinition => 'Attribuutdefinitie bewerken';

  @override
  String hintEditingBlock(String name) {
    return 'Blok $name wordt bewerkt. Wijzigingen zijn overal te zien waar het staat.';
  }

  @override
  String get closeBlock => 'Blok sluiten';

  @override
  String get attributesNeedBlock => 'Selecteer eerst een blok met attributen.';

  @override
  String get editNeedsText => 'Selecteer eerst een tekst.';

  @override
  String get cut => 'Knippen';

  @override
  String get sheetMetal => 'Plaatwerk';

  @override
  String get sheetNeedsOutline =>
      'Selecteer eerst een gesloten omtrek. Gesloten vormen daarbinnen worden gaten.';

  @override
  String get sheetPart => 'Onderdeel';

  @override
  String get sheetThickness => 'Dikte';

  @override
  String get sheetBendRadius => 'Buigradius';

  @override
  String get sheetKFactor => 'K-factor';

  @override
  String get sheetAddFlange => 'Flens toevoegen';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flens $numberString';
  }

  @override
  String get sheetDirection => 'Richting';

  @override
  String get sheetUp => 'Omhoog';

  @override
  String get sheetDown => 'Omlaag';

  @override
  String get sheetBendOutside => 'Buiging buiten';

  @override
  String get sheetMaterialOutside => 'Materiaal buiten';

  @override
  String get sheetMaterialInside => 'Materiaal binnen';

  @override
  String get sheetStartInset => 'Inspringing begin';

  @override
  String get sheetEndInset => 'Inspringing eind';

  @override
  String get sheetRelief => 'Buigontlasting';

  @override
  String get sheetReliefNone => 'Geen';

  @override
  String get sheetReliefRectangular => 'Rechthoekig';

  @override
  String get sheetReliefRound => 'Afgerond';

  @override
  String get sheetUnbend => 'Ontbuigen';

  @override
  String get sheetFlat => 'Vlak';

  @override
  String get sheetFolded => 'Gebogen';

  @override
  String get sheetFlatPattern => 'Uitslag';

  @override
  String get sheetFlatSize => 'Afmeting';

  @override
  String get sheetBendTable => 'Buigtabel';

  @override
  String get sheetAllowance => 'Buigtoeslag';

  @override
  String get sheetDeduction => 'Buigaftrek';

  @override
  String get sheetProblemOverlap => 'Flenzen overlappen in de uitslag.';

  @override
  String get sheetProblemHoleOutside => 'Een gat steekt over de rand.';

  @override
  String get sheetProblemHoleNearBend =>
      'Een gat ligt zo dicht bij een buiging dat het vervormt.';

  @override
  String get sheetSquared =>
      'De wanden van dit onderdeel sluiten aan met een schuine snede door de plaat. Hier zijn ze recht afgesneden, zo breed als hun binnenzijde.';

  @override
  String sheetCantMake(String reason) {
    return 'Dit kan niet worden gemaakt: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Boven';

  @override
  String get sheetViewFront => 'Voor';

  @override
  String get sheetViewRight => 'Rechts';

  @override
  String get sheetOpenPart => 'Onderdeel openen…';

  @override
  String get sheetPlaceFlat => 'Uitslag in tekening plaatsen';

  @override
  String get sheetExportStl => 'Gebogen onderdeel exporteren (STL)…';

  @override
  String get sheetPartFileType => 'Plaatwerkonderdelen';

  @override
  String get exportPdf => 'Exporteren als PDF…';

  @override
  String get print => 'Afdrukken…';

  @override
  String get exportPdfTitle => 'Exporteren als PDF';

  @override
  String get printTitle => 'Afdrukken';

  @override
  String get exportButton => 'Exporteren';

  @override
  String get printPreview => 'Voorbeeld';

  @override
  String get pdfSheets => 'Bladen';

  @override
  String get pdfPaper => 'Papierformaat';

  @override
  String get pdfPaperFromDrawing => 'Uit de tekening';

  @override
  String get pdfPaperFit =>
      'De tekening wordt passend gemaakt voor het papier.';

  @override
  String get pdfColors => 'Kleuren';

  @override
  String get pdfColorsDrawn => 'Zoals getekend';

  @override
  String get pdfColorsGray => 'Grijstinten';

  @override
  String get pdfColorsBlack => 'Alles zwart';

  @override
  String get pdfFileType => 'PDF-document';

  @override
  String get preparingPdf => 'PDF voorbereiden…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Deze tekens konden niet worden opgenomen en verschijnen als ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Weggelaten afbeeldingen: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Kan niet afdrukken: $error';
  }

  @override
  String get sheetBase => 'Basis';

  @override
  String get sheetAddHem => 'Zoom toevoegen';

  @override
  String get sheetStartMiter => 'Verstek begin';

  @override
  String get sheetEndMiter => 'Verstek eind';

  @override
  String get sheetReliefWidth => 'Breedte ontlasting';

  @override
  String get sheetReliefDepth => 'Diepte ontlasting';

  @override
  String get sheetMeasure => 'Lengte vanaf';

  @override
  String get sheetMeasureOutside => 'Buitenvlakken';

  @override
  String get sheetMeasureTangent => 'Einde buiging';

  @override
  String get sheetMeasureInside => 'Binnenvlakken';

  @override
  String get sheetBendOffset => 'Verschuiving';

  @override
  String get sheetEdgeOptions => 'Randopties';

  @override
  String get sheetRadiusType => 'Soort radius';

  @override
  String get sheetRadiusInside => 'Binnen';

  @override
  String get sheetRadiusOutside => 'Buiten';

  @override
  String get sheetAngleType => 'Soort hoek';

  @override
  String get sheetAngleBend => 'Buighoek';

  @override
  String get sheetAngleIncluded => 'Ingesloten hoek';

  @override
  String get sheetBendTangent => 'Rakend aan buiging';

  @override
  String get sheetStartExtension => 'Verlenging begin';

  @override
  String get sheetEndExtension => 'Verlenging eind';

  @override
  String get sheetAsPart => 'Zoals het onderdeel';

  @override
  String get sheetAddEdge => 'Nog een rand buigen';

  @override
  String sheetHole(int number) {
    return 'Gat $number';
  }

  @override
  String get sheetRoundHole => 'Rond gat';

  @override
  String get sheetRectangularHole => 'Rechthoekig gat';

  @override
  String get sheetWidth => 'Breedte';

  @override
  String get sheetStartCorner => 'Hoek begin';

  @override
  String get sheetEndCorner => 'Hoek eind';

  @override
  String get sheetCornerOpen => 'Open';

  @override
  String get sheetCornerMeet => 'Randen sluiten aan';

  @override
  String get sheetCornerCovers => 'Bedekt de andere';

  @override
  String get sheetCornerCovered => 'Bedekt door de andere';

  @override
  String get sheetGap => 'Spleet';

  @override
  String get sheetCloseCorners => 'Hoeken sluiten';

  @override
  String get propWidth => 'Breedte';

  @override
  String get propViewLocked => 'Weergave vergrendeld';

  @override
  String get propViewOn => 'Aan';

  @override
  String get propFrozenLayers => 'Bevroren lagen';

  @override
  String statusHidden(int count) {
    return '$count verborgen';
  }

  @override
  String get solids => 'Solids';

  @override
  String get solidAdd => 'Toevoegen';

  @override
  String get solidBox => 'Blok';

  @override
  String get solidWedge => 'Wig';

  @override
  String get solidCylinder => 'Cilinder';

  @override
  String get solidCone => 'Kegel';

  @override
  String get solidSphere => 'Bol';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Extrusie';

  @override
  String get solidRevolution => 'Omwenteling';

  @override
  String get solidExtrude => 'Omtrek extruderen';

  @override
  String get solidRevolve => 'Omtrek wentelen';

  @override
  String get solidOutlineHint =>
      'Selecteer eerst gesloten omtrekken in de tekening om te extruderen of te wentelen. Een losse lijn die mee is geselecteerd, is de as.';

  @override
  String get solidTopRadius => 'Bovenradius';

  @override
  String get solidTubeRadius => 'Buisradius';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Solid verwijderen';

  @override
  String get solidOpen => 'Solids openen…';

  @override
  String get solidExportStep => 'STEP exporteren…';

  @override
  String get solidExportStl => 'STL exporteren…';

  @override
  String get solidNeedsOutline => 'Selecteer eerst een gesloten omtrek.';

  @override
  String get statusTrack => 'OTRACK';

  @override
  String get statusTrackTooltip => 'Objectsnaptracking (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Klik met rechts voor instellingen';
  }

  @override
  String get viewportLeave => 'Terug naar het blad';

  @override
  String get textStyles => 'Tekststijlen';

  @override
  String get textStyle => 'Tekststijl';

  @override
  String get textStyleEdit => 'Tekststijlen bewerken';

  @override
  String get propFont => 'Lettertype';

  @override
  String get fontDefault => 'Standaardlettertype';

  @override
  String get fontsOfComputer => 'Lettertypen van deze computer gebruiken…';

  @override
  String get fontBold => 'Vet';

  @override
  String get fontItalic => 'Cursief';

  @override
  String get textFixedHeight => 'Vaste hoogte (0: vragen)';

  @override
  String get textWidthFactor => 'Breedtefactor';

  @override
  String get textSlant => 'Helling (°)';

  @override
  String get dimStyles => 'Maatstijlen';

  @override
  String get dimStyle => 'Maatstijl';

  @override
  String get dimStyleAuto => 'Automatisch';

  @override
  String get dimStyleNew => 'Nieuwe stijl';

  @override
  String get dimStyleTaken => 'Er is al een stijl met die naam.';

  @override
  String get dimStyleEdit => 'Maatstijlen bewerken';

  @override
  String get dimTextHeight => 'Teksthoogte';

  @override
  String get dimArrowSize => 'Pijlgrootte';

  @override
  String get dimDecimals => 'Decimalen';

  @override
  String get dimTrailingZeros => 'Nullen aan het eind tonen';

  @override
  String get dimScale => 'Algemene schaal';

  @override
  String get dimFactor => 'Meetfactor';

  @override
  String get dimPrefix => 'Voorvoegsel';

  @override
  String get dimSuffix => 'Achtervoegsel';

  @override
  String get dimArrowheads => 'Pijlpunten';

  @override
  String get dimArrow => 'Pijl';

  @override
  String get dimTick => 'Schuin streepje';

  @override
  String get dimTextPlace => 'Tekstpositie';

  @override
  String get dimTextAbove => 'Boven de lijn';

  @override
  String get dimTextInLine => 'In de lijn';

  @override
  String get dimTextBelow => 'Onder de lijn';

  @override
  String get dimTextTurn => 'Tekstrichting';

  @override
  String get dimTextAlong => 'Langs de lijn';

  @override
  String get dimTextLevel => 'Horizontaal';

  @override
  String get dimLineGap => 'Afstand tot object';

  @override
  String get dimLinePast => 'Verlenging voorbij lijn';

  @override
  String get sheetAddJog => 'Verspringing toevoegen';

  @override
  String sheetJog(int number) {
    return 'Verspringing $number';
  }

  @override
  String get sheetJogKeeps => 'Onderdeel behoudt zijn maat';

  @override
  String get sheetJogAdds => 'Komt bij het onderdeel';

  @override
  String get sheetRoundStamp => 'Ronde persvorm';

  @override
  String get sheetRectangularStamp => 'Rechthoekige persvorm';

  @override
  String get sheetAddLouvre => 'Ventilatiesleuf';

  @override
  String sheetStamp(int number) {
    return 'Persvorm $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Ventilatiesleuf $number';
  }

  @override
  String get sheetDepth => 'Diepte';

  @override
  String get sheetCornerRadius => 'Hoekradius';

  @override
  String get sheetOpenBottom => 'Open bodem';

  @override
  String get sheetMakeStamp => 'Persvorm van maken';

  @override
  String get sheetDeleteForm => 'Verwijderen';

  @override
  String get sheetProblemFormNoRoom =>
      'Een persvorm, ventilatiesleuf of ril zit te dicht bij een rand, een zetting, een gat of een andere.';

  @override
  String get paperPortrait => 'Staand';

  @override
  String get paperLandscape => 'Liggend';

  @override
  String get solidUnion => 'Vereniging';

  @override
  String get solidSubtraction => 'Aftrekking';

  @override
  String get solidIntersection => 'Doorsnede';

  @override
  String get solidPickOther => 'Klik op de solid om mee te combineren.';

  @override
  String get solidPickTool => 'Klik op de solid die wordt weggesneden.';

  @override
  String get solidSeparate => 'Scheiden';

  @override
  String get solidPickEdges => 'Klik eerst op randen in de weergave.';

  @override
  String get solidRestoreEdges => 'Randen herstellen';

  @override
  String get view3d => '3D-weergave';

  @override
  String get backToPlan => 'Terug naar plattegrond';

  @override
  String get viewFrom => 'Bekijken vanaf';

  @override
  String get viewSouthwest => 'Isometrisch zuidwest';

  @override
  String get viewSoutheast => 'Isometrisch zuidoost';

  @override
  String get viewNortheast => 'Isometrisch noordoost';

  @override
  String get viewNorthwest => 'Isometrisch noordwest';

  @override
  String get viewBottom => 'Onder';

  @override
  String get viewBack => 'Achter';

  @override
  String get viewLeft => 'Links';

  @override
  String get styleWireframe => 'Draadmodel';

  @override
  String get styleHidden => 'Verborgen lijnen';

  @override
  String get styleShaded => 'Gearceerd';

  @override
  String get styleShadedWithEdges => 'Gearceerd met randen';

  @override
  String get importPdf => 'PDF importeren…';

  @override
  String get importPdfAsDrawing => 'Als tekening importeren…';

  @override
  String get importPdfTitle => 'PDF importeren';

  @override
  String get importButton => 'Importeren';

  @override
  String get importPdfPages => 'Pagina\'s';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Deze pagina ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Alle $countString pagina\'s';
  }

  @override
  String get importPdfScale => 'Schaal';

  @override
  String get importPdfScaleHelp =>
      'De schaal die op het blad staat, zodat lengtes hun werkelijke maat hebben.';

  @override
  String get importPdfScaleFound => 'Gevonden in de PDF.';

  @override
  String get importPdfInto => 'Importeren in';

  @override
  String get importPdfInclude => 'Opnemen';

  @override
  String get importPdfText => 'Tekst';

  @override
  String get importPdfFills => 'Gevulde vlakken';

  @override
  String get importPdfPictures => 'Afbeeldingen';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objecten geïmporteerd uit $name',
      one: '$countString object geïmporteerd uit $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Dit is een scan of afbeelding, dus de lijnen zijn niet afzonderlijk te bewerken.';

  @override
  String importPdfLeftOut(String items) {
    return 'Weggelaten: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Niets om te importeren gevonden in $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name is met een wachtwoord beveiligd en kan niet worden geopend';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Deze afbeeldingen uit de PDF zitten niet in het bestand: $files';
  }

  @override
  String get sketch => 'Schets';

  @override
  String get sketchEdit => 'Schets bewerken';

  @override
  String get sketchFinish => 'Voltooien';

  @override
  String get sketchConflict =>
      'Dat gaat niet samen met de andere beperkingen en maten.';

  @override
  String get sketchNeedless =>
      'De schets legt dat al vast, dus het is niet nodig.';

  @override
  String get sketchHintSelect =>
      'Klik op lijnen en punten om ze te beperken, of sleep ze. Shift voegt toe aan de selectie.';

  @override
  String get sketchHintLine =>
      'Klik waar elke lijn begint en eindigt. Esc stopt.';

  @override
  String get sketchHintRectangle => 'Klik op twee tegenoverliggende hoeken.';

  @override
  String get sketchHintCircle =>
      'Klik op het middelpunt en dan op een punt van de cirkel.';

  @override
  String get sketchHintArc =>
      'Klik op beide uiteinden van de boog en dan op een punt erop.';

  @override
  String get sketchHintFillet =>
      'Klik op een hoek tussen twee lijnen om die af te ronden.';

  @override
  String get sketchHintDimension =>
      'Klik op een lijn, een cirkel of twee objecten en dan waar de maat komt.';

  @override
  String get sketchCoincident => 'Samenvallend';

  @override
  String get sketchParallel => 'Evenwijdig';

  @override
  String get sketchCollinear => 'Collineair';

  @override
  String get sketchEqual => 'Gelijk';

  @override
  String get sketchSymmetric => 'Symmetrisch';

  @override
  String get sketchConcentric => 'Concentrisch';

  @override
  String get sketchFixed => 'Vast';

  @override
  String get sketchConstruction => 'Constructie';

  @override
  String get sketchConstraints => 'Beperkingen';

  @override
  String get sketchPickFirst =>
      'Selecteer lijnen, cirkels of punten om ze te beperken.';

  @override
  String get sketchDimensions => 'Maten';

  @override
  String get sketchDefined => 'Volledig bepaald';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nog $count maten of posities open',
      one: 'Nog 1 maat of positie open',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Passend op het papier';

  @override
  String get pdfScaleHelp =>
      'Voor het model. Lay-outs houden hun eigen schaal.';

  @override
  String get pdfCutOff =>
      'Op deze schaal is de tekening groter dan het papier, dus de randen vallen weg.';

  @override
  String get pdfArea => 'Deel van het model';

  @override
  String get pdfAreaAll => 'Alles';

  @override
  String get pdfAreaView => 'Wat het venster toont';

  @override
  String get workshopDrawing => 'Werkplaatstekening';

  @override
  String get workshopDrawingMenu => 'Werkplaatstekening maken…';

  @override
  String get workshopTitle => 'Titel';

  @override
  String get workshopNumber => 'Tekeningnummer';

  @override
  String get workshopRevision => 'Revisie';

  @override
  String get workshopMaterial => 'Materiaal';

  @override
  String get workshopFinish => 'Afwerking';

  @override
  String get workshopDrawnBy => 'Getekend door';

  @override
  String get workshopDate => 'Datum';

  @override
  String get workshopHidden => 'Verborgen lijnen';

  @override
  String get workshopTangent => 'Lijnen waar zettingen beginnen';

  @override
  String get workshopSection => 'Doorsnedeaanzicht';

  @override
  String workshopSectionName(String letters) {
    return 'Doorsnede $letters';
  }

  @override
  String get workshopIsometric => 'Isometrisch';

  @override
  String get workshopBend => 'Zetting';

  @override
  String get workshopSheet => 'Blad';

  @override
  String get sketchHintTrim =>
      'Klik op het stuk van een lijn, boog of cirkel dat weg moet.';

  @override
  String get viewPerspective => 'Perspectief';

  @override
  String get sketchHintNew =>
      'Teken een gesloten omtrek voor een plaat, of het open zijaanzicht van een onderdeel om het uit te vouwen.';

  @override
  String get sheetProfile => 'Profiel';

  @override
  String get sheetEditProfile => 'Profiel bewerken';

  @override
  String get sheetProfileFlip => 'Plaat aan de andere kant van de lijn';

  @override
  String get sheetProfileDrives =>
      'Het profiel bepaalt de lengte en de buiging.';

  @override
  String get assembly => 'Samenstelling';

  @override
  String assemblyPart(int number) {
    return 'Onderdeel $number';
  }

  @override
  String get assemblyNoParts => 'Deze tekening bevat geen 3D-onderdelen.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count onderdelen',
      one: '1 onderdeel',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Selecteren';

  @override
  String get assemblyDrag => 'Slepen';

  @override
  String get assemblyFit => 'Passen';

  @override
  String get assemblySelectHint =>
      'Klik op onderdelen om ze te selecteren. Houd Shift ingedrukt om er meer toe te voegen.';

  @override
  String get assemblyDragHint =>
      'Sleep een onderdeel om het te verschuiven langs het vlak waaraan u het vastpakt.';

  @override
  String get assemblyFitFirst =>
      'Klik op een vlak, gat of rand van het onderdeel dat moet bewegen.';

  @override
  String assemblyFitSecond(String part) {
    return 'Klik op de plek op een ander onderdeel waar het heen moet. $part wordt verplaatst.';
  }

  @override
  String get assemblyRefused => 'Dat kan niet samen met de eerdere passingen.';

  @override
  String get assemblyDistance => 'Afstand ertussen';

  @override
  String get assemblyFlip => 'Omdraaien';

  @override
  String get assemblyNoneSelected => 'Geen onderdelen geselecteerd';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count onderdelen geselecteerd',
      one: '1 onderdeel geselecteerd',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Verplaatsen';

  @override
  String get assemblyAngle => 'Hoek';

  @override
  String assemblyTurn(String axis) {
    return 'Draaien om $axis';
  }

  @override
  String get assemblyTurned => 'Draaien';

  @override
  String get assemblyCopies => 'Kopieën op een rij';

  @override
  String get assemblyCount => 'Aantal kopieën';

  @override
  String get assemblySpacing => 'Tussenafstand';

  @override
  String get assemblyCopy => 'Kopiëren';

  @override
  String get assemblyCheck => 'Controleren';

  @override
  String get assemblyClashes => 'Op botsingen controleren';

  @override
  String get assemblyNoClash => 'Geen onderdelen overlappen elkaar.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paren onderdelen overlappen',
      one: '1 paar onderdelen overlapt',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count onderdelen hebben gaten in het oppervlak, dus daarvoor is de controle niet zeker.',
      one: '1 onderdeel heeft gaten in het oppervlak, dus daarvoor is de controle niet zeker.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Minstens $depth diep';
  }

  @override
  String get assemblyPartsList => 'Stuklijst';

  @override
  String get assemblyItem => 'Pos.';

  @override
  String get assemblyName => 'Naam';

  @override
  String get assemblyQuantity => 'Aantal';

  @override
  String get assemblySize => 'Buitenmaten';

  @override
  String get assemblyCopyList => 'Als tekst kopiëren';

  @override
  String get lasercutMenu => 'Lasersnijbestand maken…';

  @override
  String get lasercutFile => 'Lasersnijbestand';

  @override
  String get lasercutQuantity => 'Aantal';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solids zijn weggelaten: die zijn niet uit één plaat gebogen.',
      one: '1 solid is weggelaten: die is niet uit één plaat gebogen.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Er is hier geen plaatwerkonderdeel om te snijden. Selecteer er een of ga naar de tekening met het 3D-onderdeel.';

  @override
  String get visualStyle => 'Visuele stijl';

  @override
  String get styleRealistic => 'Realistisch';

  @override
  String get styleConceptual => 'Conceptueel';

  @override
  String get styleShadesOfGray => 'Grijstinten';

  @override
  String get styleXRay => 'Röntgen';

  @override
  String get styleSketchy => 'Schetsmatig';

  @override
  String get styleNeedsViewport => 'Selecteer eerst een viewport.';

  @override
  String get editPart => 'Onderdeel bewerken';

  @override
  String get turnOffLayer => 'Uitschakelen';

  @override
  String get sheetNewPart => 'Nieuw onderdeel';

  @override
  String get sheetHistory => 'Geschiedenis';

  @override
  String get sheetExport => 'Exporteren';

  @override
  String get sheetClickEdge => 'Klik op een rand van het onderdeel.';

  @override
  String get sheetRename => 'Naam wijzigen';

  @override
  String get sheetRollBack => 'Tot hier teruggaan';

  @override
  String get sheetShowWhole => 'Hele onderdeel tonen';

  @override
  String get sheetLeaveOut => 'Onderdrukken';

  @override
  String get sheetPutBack => 'Onderdrukking opheffen';

  @override
  String get sheetFeatureMenu => 'Opties';

  @override
  String get sheetOtherStep => 'Kan hier niet worden gewijzigd';

  @override
  String get snapNextPoint => 'Snap voor volgend punt';

  @override
  String get copyHistory => 'Geschiedenis kopiëren';

  @override
  String get solidFaceAdd => 'Toevoegen op vlak';

  @override
  String get solidFaceCut => 'Uit vlak snijden';

  @override
  String get solidPickFace => 'Klik op een plat vlak om erop te schetsen.';

  @override
  String get solidFaceGone =>
      'Het vlak waarop dit was geschetst is er niet meer, dus het blijft waar het was.';

  @override
  String get solidSketchHint => 'Teken een of meer gesloten contouren.';

  @override
  String get closeTab => 'Tabblad sluiten';

  @override
  String get closeOtherTabs => 'Overige sluiten';

  @override
  String get closeTabsToRight => 'Tabbladen rechts sluiten';

  @override
  String get closeAllTabs => 'Alles sluiten';

  @override
  String get sortTabsByName => 'Tabbladen sorteren op naam';

  @override
  String get viewAllTabs => 'Alle tabbladen weergeven';

  @override
  String get openTabs => 'Open tabbladen';

  @override
  String get tabs => 'Tabbladen';

  @override
  String get selectTabs => 'Tabbladen selecteren';

  @override
  String get searchTabs => 'Tabbladen zoeken';

  @override
  String get clearTabSearch => 'Zoekopdracht wissen';

  @override
  String get noMatchingTabs => 'Geen overeenkomende tabbladen';

  @override
  String get closeSelectedTabs => 'Selectie sluiten';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString open';
  }

  @override
  String get saveCopies => 'Kopieën opslaan';

  @override
  String get saveChangesTitle => 'Wijzigingen opslaan?';

  @override
  String get dontSave => 'Niet opslaan';

  @override
  String get saveAll => 'Alles opslaan';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documenten hebben niet-opgeslagen wijzigingen.',
      one: 'Een document heeft niet-opgeslagen wijzigingen.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'In map weergeven';

  @override
  String get couldNotShowInFolder =>
      'Kan het bestand niet in de map weergeven.';

  @override
  String get sheetAddBend => 'Buiging toevoegen';

  @override
  String sheetBend(int number) {
    return 'Buiging $number';
  }

  @override
  String get sheetFromEdge => 'Afstand tot de rand';

  @override
  String get partFinishTip => 'Onderdeel in de tekening zetten en teruggaan';

  @override
  String get partSaveFile => 'Opslaan in een onderdeelbestand…';

  @override
  String get dockLeft => 'Links vastzetten';

  @override
  String get dockRight => 'Rechts vastzetten';

  @override
  String get dockTop => 'Boven vastzetten';

  @override
  String get dockBottom => 'Onder vastzetten';

  @override
  String get dockFloat => 'Zwevend maken';

  @override
  String get dockCollapse => 'Samenvouwen';

  @override
  String get dockExpand => 'Uitvouwen';

  @override
  String get dockReset => 'Indeling van panelen herstellen';

  @override
  String get panels => 'Panelen';

  @override
  String get commandLinePanel => 'Opdrachtregel';

  @override
  String get solidThroughAll => 'Door alles';

  @override
  String get assemblyFits => 'Passingen';

  @override
  String get assemblyRemoveFit => 'Passing verwijderen';

  @override
  String get assemblyFixed => 'Vastgezet';

  @override
  String get photoTitle => 'Foto overtrekken';

  @override
  String get photoSheet => 'Markeringsblad';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint => 'Druk het markeringsblad op ware grootte af.';

  @override
  String get photoStepLay =>
      'Leg het onderdeel plat tussen de vierkanten, in zacht licht van alle kanten. Harde schaduwen verschuiven randen.';

  @override
  String get photoStepTake =>
      'Neem de foto van bovenaf, met alle vierkanten in beeld.';

  @override
  String get photoRulerAcross => 'Liniaal, breedte';

  @override
  String get photoRulerDown => 'Liniaal, hoogte';

  @override
  String get photoRulerHelp =>
      'Printers houden zich zelden aan de maat. Meet de twee gedrukte lijnen en vul in wat de liniaal aangeeft.';

  @override
  String get photoEdge => 'Donkerte van rand';

  @override
  String get photoRound => 'Maten afronden op';

  @override
  String get photoLeaveOut => 'Klik op een gat om het weg te laten.';

  @override
  String get photoMakePart => 'Plaatwerkdeel maken';

  @override
  String get photoPlace => 'Aan tekening toevoegen';

  @override
  String get photoUnreadable =>
      'Deze afbeelding kan hier niet worden geopend. Probeer een JPEG of PNG.';

  @override
  String get photoNoSheet =>
      'Het markeringsblad is niet gevonden. Minstens vier vierkanten moeten scherp en helemaal zichtbaar zijn.';

  @override
  String get photoNotFlat =>
      'De vierkanten kloppen niet met elkaar. Leg het blad plat en neem de foto opnieuw.';

  @override
  String get photoNoPart =>
      'Er is geen onderdeel op het blad gevonden. Pas de donkerte van de rand aan.';

  @override
  String get photoCutOff =>
      'Het onderdeel ligt over de vierkanten. Gebruik een groter blad of leg het onderdeel in het midden.';

  @override
  String sheetCut(int number) {
    return 'Uitsnede $number';
  }

  @override
  String get scanOpen => 'Openen';

  @override
  String get scanUnits => 'Eenheden in het bestand';

  @override
  String get scanUp => 'Boven';

  @override
  String scanSize(String size) {
    return 'Afmetingen: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString punten',
      one: '1 punt',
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
      other: '$countString driehoeken',
      one: '1 driehoek',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Er zijn te veel punten, dus 1 op de $countString wordt getoond.';
  }

  @override
  String get scanCompressed =>
      'Gecomprimeerde LAZ-scans kunnen niet worden geopend. Exporteer de scan als LAS.';

  @override
  String get scanEmpty => 'Er staan geen punten in.';

  @override
  String get scanUnreadable =>
      'Het bestand is beschadigd of geen soort scan die DartCAD kent.';

  @override
  String scanKeepBeside(String files) {
    return 'Bewaar deze scan in dezelfde map als de tekening: $files';
  }

  @override
  String get ribbonHome => 'Start';

  @override
  String get ribbonInsert => 'Invoegen';

  @override
  String get ribbonAnnotate => 'Annoteren';

  @override
  String get ribbonView => 'Beeld';

  @override
  String get ribbonOutput => 'Uitvoer';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Blokeditor';

  @override
  String get ribbonCollapse => 'Lint inklappen';

  @override
  String get ribbonExpand => 'Lint uitklappen';

  @override
  String get ribbonSelection => 'Selectie';

  @override
  String get ribbonUtilities => 'Hulpmiddelen';

  @override
  String get ribbonClipboard => 'Klembord';

  @override
  String get ribbonMarkup => 'Markering';

  @override
  String get ribbonCombine => 'Combineren';

  @override
  String get ribbonEdges => 'Randen';

  @override
  String get ribbonNavigate => 'Navigeren';

  @override
  String get ribbonViews2d => '2D-aanzichten';

  @override
  String get ribbonViewports => 'Viewports';

  @override
  String get toolPolarArray => 'Polaire reeks';

  @override
  String get toolDimLinear => 'Lineair';

  @override
  String get toolDimAligned => 'Uitgelijnd';

  @override
  String get toolDimOrdinate => 'Ordinaat';

  @override
  String get toolDimContinue => 'Doorlopend';

  @override
  String get toolDimBaseline => 'Basislijn';

  @override
  String get toolLayerIsolate => 'Lagen isoleren';

  @override
  String get toolLayerRestore => 'Lagen herstellen';

  @override
  String get toolLayerOff => 'Lagen uitzetten';

  @override
  String get toolCopyClip => 'Naar klembord kopiëren';

  @override
  String get toolList => 'Lijst';

  @override
  String get toolCoordinates => 'Coördinaten';

  @override
  String get toolCalculator => 'Rekenmachine';

  @override
  String get toolFind => 'Zoeken';

  @override
  String get toolNewLayout => 'Nieuwe layout';

  @override
  String get toolModelSpace => 'Model in viewport';

  @override
  String get toolFilletEdge => 'Rand afronden';

  @override
  String get toolChamferEdge => 'Rand afschuinen';

  @override
  String get ribbonBends => 'Zettingen';

  @override
  String get ribbonCutouts => 'Gaten en persvormen';

  @override
  String get ribbonCustomize => 'Lint aanpassen';

  @override
  String get ribbonCustomizeHint =>
      'Sleep gereedschappen en secties naar de gewenste plek, of dubbelklik op een gereedschap om het toe te voegen.';

  @override
  String get ribbonFindTool => 'Gereedschap zoeken';

  @override
  String get ribbonAdd => 'Aan lint toevoegen';

  @override
  String get ribbonRemove => 'Van lint verwijderen';

  @override
  String get ribbonLarge => 'Grote knop';

  @override
  String get ribbonMoveUp => 'Omhoog';

  @override
  String get ribbonMoveDown => 'Omlaag';

  @override
  String get ribbonNewTab => 'Nieuw tabblad';

  @override
  String get ribbonNewGroup => 'Nieuwe sectie';

  @override
  String get ribbonShowTab => 'Dit tabblad tonen';

  @override
  String get ribbonHideTab => 'Dit tabblad verbergen';

  @override
  String get ribbonReset => 'Standaard herstellen';

  @override
  String get theme => 'Thema';

  @override
  String get themeLight => 'Licht';

  @override
  String get themeDark => 'Donker';

  @override
  String get sheetAddBead => 'Ril';

  @override
  String sheetBead(int number) {
    return 'Ril $number';
  }

  @override
  String get sheetSection => 'Dwarsdoorsnede';

  @override
  String get sheetSectionRound => 'Rond';

  @override
  String get sheetSectionFlat => 'Vlakke bodem';

  @override
  String get sheetSectionV => 'V-vormig';

  @override
  String get moveToNewWindow => 'Naar nieuw venster verplaatsen';

  @override
  String get newWindow => 'Nieuw venster';

  @override
  String get newView => 'Nieuwe weergave van deze tekening';

  @override
  String partEditing(String name) {
    return '$name bewerken';
  }

  @override
  String get paperTitle => 'Tekening overtrekken';

  @override
  String get paperStepTake =>
      'Open een scan, of een foto van bovenaf met alle vier de hoeken van het papier in beeld.';

  @override
  String get paperStepSize =>
      'Kies het papierformaat, of vul de ware lengte van één lijn in.';

  @override
  String get paperOther => 'Anders';

  @override
  String get paperCorners => 'Hoeken verplaatsen';

  @override
  String get paperUseCorners => 'Deze hoeken gebruiken';

  @override
  String get paperCornersHelp =>
      'Sleep elke greep naar een hoek van het papier. Hij springt dan naar de papierrand.';

  @override
  String get paperSmooth => 'Bibberige lijnen gladmaken';

  @override
  String get paperLetters => 'Letters behouden';

  @override
  String get paperLength => 'Lengte';

  @override
  String get paperDiameter => 'Diameter';

  @override
  String get paperRadius => 'Straal';

  @override
  String get paperSizeHelp =>
      'Klik op een lijn en vul de ware lengte in om de schaal te bepalen.';

  @override
  String get paperNoLines =>
      'Er zijn geen lijnen gevonden. Pas de donkerte van de rand aan.';

  @override
  String get sheetAddStiffener => 'Verstijving';

  @override
  String sheetStiffener(int number) {
    return 'Verstijving $number';
  }

  @override
  String get sheetAlongBend => 'Afstand langs de zetting';

  @override
  String get sheetStiffenerLength => 'Lengte van elke zijde';

  @override
  String get ribbonModify3d => 'Wijzigen in 3D';

  @override
  String get ribbonRotateAxis => 'Roteren om een lijn';

  @override
  String get namedSizes => 'Benoemde maten';

  @override
  String get namedSizesHint =>
      'Een maat kan een getal, een naam of een formule zijn, zoals width / 2 - 1.5. Wijzig hem hier en alles wat hem gebruikt volgt.';

  @override
  String get namedSizesFormula => 'Maat of formule';

  @override
  String get namedSizesValue => 'Waarde';

  @override
  String get sheetBendRule => 'Uitslaan volgens';

  @override
  String get sheetOtherBends => 'Andere zettingen';

  @override
  String sheetEditBendTable(int count) {
    return 'Zettabel bewerken ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Zettingen die niet in de tabel staan: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Gemeten zettingen voor elke dikte, binnenradius en hoek. Tussenliggende radii en hoeken worden berekend.';

  @override
  String get importCsv => 'CSV importeren…';

  @override
  String get exportCsv => 'CSV exporteren…';

  @override
  String get sheetBendTableColumns =>
      'De eerste regel moet de kolommen noemen: Thickness, Radius, Angle en K-factor, Allowance of Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Regel $line is geen zetting.';
  }

  @override
  String get history3d => 'Onderdelen en geschiedenis';

  @override
  String get historyFilterHint => 'Onderdelen en stappen filteren';

  @override
  String get historyNone => 'Deze tekening heeft geen 3D-onderdelen.';

  @override
  String get historyNoMatch => 'Geen onderdeel of stap komt overeen.';

  @override
  String get historyEditPart => 'Onderdeel bewerken';

  @override
  String get historyHide => 'Verbergen';

  @override
  String get historyShow => 'Tonen';

  @override
  String get scanAdd => '3D-scan toevoegen';

  @override
  String get scanFileType => '3D-scans';

  @override
  String get ribbonScans => '3D-scans';

  @override
  String get agents => 'AI-agenten (MCP)';

  @override
  String get agentsAllow => 'Agenten op deze computer DartCAD laten gebruiken';

  @override
  String get agentsAbout =>
      'Alleen programma\'s op deze computer die de sleutel hebben, kunnen verbinden. DartCAD vraagt het u voordat een agent een bestand vervangt.';

  @override
  String get agentsConnect =>
      'Voer dit één keer uit in een terminal om Claude Code te verbinden:';

  @override
  String get agentsCopy => 'Opdracht kopiëren';

  @override
  String get agentsNewKey => 'Nieuwe sleutel';

  @override
  String agentsFailed(String error) {
    return 'Agenten kunnen niet verbinden: $error';
  }

  @override
  String get agentsReplaceTitle => 'Mag de agent dit bestand vervangen?';

  @override
  String agentsReplaceBody(String path) {
    return 'Een agent wil $path overschrijven. De huidige inhoud van het bestand gaat dan verloren.';
  }

  @override
  String get viewportOtherView => 'Andere weergave';

  @override
  String get viewportCurrentView => 'Huidige 3D-weergave';

  @override
  String get viewportsFilter => 'Viewport zoeken';

  @override
  String get viewportsNone => 'Deze lay-out heeft nog geen viewports.';

  @override
  String get viewportsNoMatch => 'Geen viewport komt overeen.';

  @override
  String get viewportsOnLayout => 'Open een lay-out om de viewports te zien.';

  @override
  String get viewportShowAll => 'Hele model tonen';

  @override
  String get viewportWorkInside => 'Erin werken';

  @override
  String get solidSlant => 'Helling';

  @override
  String get solidSlantDirection => 'Hellingsrichting';

  @override
  String get solidSmooth => 'Vloeiende zijden';

  @override
  String get solidSquareStart => 'Haaks aan de onderkant';

  @override
  String get solidSquareEnd => 'Haaks aan de bovenkant';

  @override
  String get stepAdd => 'STEP/IGES/SAT-bestand toevoegen';

  @override
  String get stepFileType => 'STEP/IGES/SAT-bestanden';

  @override
  String get blockNameTaken => 'Er is al een blok met die naam.';

  @override
  String get blocksFilter => 'Blok zoeken';

  @override
  String get blocksNoMatch => 'Geen blok komt overeen.';

  @override
  String get blockOptions => 'Blokopties';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count keer geplaatst in de tekening',
      one: 'Eén keer geplaatst in de tekening',
      zero: 'Niet gebruikt in de tekening',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Hoek per zetting in bogen (°)';

  @override
  String get sheetShellSeam => 'Naad wijst naar (°)';

  @override
  String get sheetShellOutside => 'Omtrekken zijn de buitenkant';

  @override
  String get linksTitle => 'Externe referenties';

  @override
  String get linksReload => 'Alles herladen';

  @override
  String get linkOpen => 'Bestand openen';

  @override
  String get linkFind => 'Bestand zoeken…';

  @override
  String get linkBind => 'In deze tekening opnemen';

  @override
  String get linkChanged => 'Bestand is gewijzigd';

  @override
  String get linkMissing => 'Bestand niet gevonden';

  @override
  String get linkOutside =>
      'In een map die nog niet geopend is: gebruik Bestand zoeken';

  @override
  String get linkUnreadable => 'Bestand is niet leesbaar';

  @override
  String linksChanged(String names) {
    return 'Gewijzigde bestanden: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Opnieuw geladen: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Bestanden van referenties niet geladen: $names';
  }

  @override
  String get linksShow => 'Tonen';

  @override
  String get linkSelf => 'Een tekening kan zichzelf niet tonen.';

  @override
  String get chamferBy => 'Maat via';

  @override
  String get chamferEqual => 'Gelijke afstanden';

  @override
  String get chamferTwo => 'Twee afstanden';

  @override
  String get chamferAngle => 'Afstand en hoek';

  @override
  String get chamferSwap => 'Zijden omwisselen';

  @override
  String get chamferSecond => 'Tweede afstand';

  @override
  String get toolThread => 'Schroefdraad';

  @override
  String get threadSize => 'Draadmaat';

  @override
  String get threadPitch => 'Spoed';

  @override
  String get threadWhole => 'Hele lengte';

  @override
  String get threadRemove => 'Schroefdraad verwijderen';

  @override
  String get devTools => 'Hulpprogramma’s voor ontwikkelaars';

  @override
  String sheetBody(int number) {
    return 'Verbonden volume $number';
  }

  @override
  String get threadNone => 'Geen';

  @override
  String get solidPulled => 'Uitgetrokken vlak';

  @override
  String get solidPushed => 'Ingeduwd vlak';

  @override
  String get cutViewOff => 'Niet meer opensnijden';

  @override
  String get shellRemove => 'Weer opvullen';

  @override
  String get propDensity => 'Dichtheid (g/cm³)';

  @override
  String get propWeight => 'Gewicht (kg)';

  @override
  String get crashTitle => 'DartCAD is de vorige keer gecrasht';

  @override
  String get crashQuestion =>
      'Wil je deze melding verzenden om het probleem te helpen oplossen? Dit is alles wat er wordt verzonden.';

  @override
  String get crashSend => 'Verzenden';

  @override
  String get crashDecline => 'Niet verzenden';

  @override
  String get crashSent => 'Crashmelding verzonden';

  @override
  String get crashFailure =>
      'De melding kon niet worden verzonden. Controleer je verbinding en probeer het opnieuw.';

  @override
  String get privacyPolicy => 'Privacybeleid';

  @override
  String get crashWebTitle =>
      'De vorige keer is er een fout opgetreden in DartCAD';

  @override
  String get saveAsDwg => 'Opslaan als DWG…';

  @override
  String get dwgCheckFile =>
      'Opslaan als DWG is nieuw. Controleer de kopie vóór gebruik in het beoogde CAD-programma.';

  @override
  String get dwgInUse => 'Dit bestand is geopend';

  @override
  String get dwgChooseAnother => 'Andere naam kiezen';

  @override
  String get dwgTransparency =>
      'Objecten en lagen die hun transparantie verliezen';

  @override
  String get dwgClip => 'Bijsnijdgrenzen';

  @override
  String get dwgLinks => 'Koppelingen tussen objecten';

  @override
  String get dwgPartEdits =>
      'De kopie bevat niet alle wijzigingen aan het onderdeel.';

  @override
  String get dwgOtherData =>
      'Gegevens uit andere programma’s die DartCAD niet toont';

  @override
  String get dwgCopyTitle => 'Een DWG-kopie opslaan?';

  @override
  String get dwgNearestColor =>
      'Kleuren vervangen door de dichtstbijzijnde van 255 standaardkleuren';

  @override
  String get dwgRenamed => 'Hernoemde items';

  @override
  String get dwgViewportLayers => 'Laaginstellingen van het kijkvenster';

  @override
  String get dwgSolidEdges => '3D-volumes waarvan alleen de randen blijven';

  @override
  String get dwgSolidFaces => 'Vlakken van 3D-volumes';

  @override
  String dwgCheckLinks(String names) {
    return 'Deze verwijzingspaden in de kopie konden niet worden gecontroleerd\n$names';
  }
}
