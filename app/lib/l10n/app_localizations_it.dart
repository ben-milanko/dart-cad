// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Visualizza e modifica disegni DWG, DXF e DGN';

  @override
  String get openDrawing => 'Apri disegno';

  @override
  String get newDrawing => 'Nuovo disegno';

  @override
  String get sampleModel => 'Modello di esempio';

  @override
  String dropHint(String shortcut) {
    return 'o trascina qui un file · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 e V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Recenti';

  @override
  String get clearRecent => 'Cancella';

  @override
  String get removeFromList => 'Rimuovi dall\'elenco';

  @override
  String get cancel => 'Annulla';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Chiudi';

  @override
  String get discardTitle => 'Ignorare le modifiche?';

  @override
  String discardBody(String name) {
    return '$name contiene modifiche non salvate.';
  }

  @override
  String get discard => 'Ignora';

  @override
  String overwriteTitle(String name) {
    return 'Sovrascrivere $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Verrà rimosso dal file: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Verrà salvato in forma semplificata: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Alcune parti di questo file non sono state lette e andranno perse.';

  @override
  String dgnUnsaved(String items) {
    return 'Modifiche che non possono essere salvate in DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Il salvataggio in DGN è una novità. Controlla il file salvato in MicroStation prima di farvi affidamento.';

  @override
  String get saveCopy => 'Salva una copia…';

  @override
  String get overwrite => 'Sovrascrivi';

  @override
  String get untitled => 'Senza titolo';

  @override
  String get drawing => 'Disegno';

  @override
  String get dxfFileType => 'Disegno DXF';

  @override
  String get dgnFileType => 'Disegno DGN';

  @override
  String get drawingsFileType => 'Disegni';

  @override
  String couldNotSave(String name, String error) {
    return 'Impossibile salvare $name: $error';
  }

  @override
  String saved(String name) {
    return '$name salvato';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Impossibile aprire la selezione file: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Impossibile leggere $name. Potrebbe essere stato spostato o eliminato.';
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
          'Non è stato possibile leggere alcune parti del disegno ($countString errori). Vedere le info del disegno.',
      one: 'Non è stato possibile leggere alcune parti del disegno (1 errore). Vedere le info del disegno.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Non è un file DWG, DXF, DGN, STEP, IGES, SAT o PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Impossibile leggere $name: $error';
  }

  @override
  String opening(String name) {
    return 'Apertura di $name…';
  }

  @override
  String get dropToOpen =>
      'Trascina un file DWG, DXF, DGN, STEP, IGES, SAT o PDF per aprirlo';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Chiudi';

  @override
  String repeatCommand(String command) {
    return 'Ripeti $command';
  }

  @override
  String get undo => 'Annulla';

  @override
  String undoNamed(String label) {
    return 'Annulla $label';
  }

  @override
  String get redo => 'Ripristina';

  @override
  String redoNamed(String label) {
    return 'Ripristina $label';
  }

  @override
  String get deselectAll => 'Deseleziona tutto';

  @override
  String get selectAll => 'Seleziona tutto';

  @override
  String get undoPaste => 'Incolla';

  @override
  String get propertiesTab => 'Proprietà';

  @override
  String get layersTab => 'Layer';

  @override
  String get zoomOut => 'Zoom indietro (−)';

  @override
  String get zoomIn => 'Zoom avanti (+)';

  @override
  String get zoomExtentsHome => 'Zoom estensioni (Home)';

  @override
  String get zoomExtents => 'Zoom estensioni';

  @override
  String get zoomSelection => 'Zoom sulla selezione';

  @override
  String get propertiesAndLayers => 'Proprietà e layer';

  @override
  String get fileMenu => 'File';

  @override
  String get openFile => 'Apri…';

  @override
  String get save => 'Salva';

  @override
  String get saveAsDxf => 'Salva come DXF…';

  @override
  String get saveAsDgn => 'Salva come DGN…';

  @override
  String get addShxFonts => 'Aggiungi font…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString font aggiunti',
      one: '1 font aggiunto',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Nessuno di questi file è un font';

  @override
  String get language => 'Lingua';

  @override
  String get languageSystem => 'Lingua di sistema';

  @override
  String get toolSelect => 'Seleziona';

  @override
  String get toolPan => 'Pan';

  @override
  String get toolZoomWindow => 'Zoom finestra (Z)';

  @override
  String get toolMeasure => 'Misura (DI)';

  @override
  String get showLineweights => 'Mostra spessori di linea';

  @override
  String get darkBackground => 'Sfondo scuro';

  @override
  String get backgroundColors => 'Colori di sfondo';

  @override
  String get colorTypedHint =>
      'Scegli un colore o scrivine uno, come #F5F0E1 o 245,240,225. I disegni e le stampe non cambiano.';

  @override
  String get colorBlack => 'Nero';

  @override
  String get colorCream => 'Crema';

  @override
  String get displayMenu => 'Visualizza';

  @override
  String get drawingInfo => 'Info disegno';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Info disegno ($countString messaggi di lettura)',
      one: 'Info disegno (1 messaggio di lettura)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Disegna e modifica';

  @override
  String get paletteDraw => 'Disegna';

  @override
  String get paletteModify => 'Modifica';

  @override
  String get hintDragZoomBox => 'Trascina un riquadro per ingrandirlo';

  @override
  String get hintMeasureFirstClick =>
      'Fai clic sul primo punto · snap ai vertici';

  @override
  String get hintMeasureFirstTap => 'Tocca il primo punto · snap ai vertici';

  @override
  String get hintMeasureSecondClick => 'Fai clic sul secondo punto';

  @override
  String get hintMeasureSecondTap => 'Tocca il secondo punto';

  @override
  String get doneEsc => 'Fine (Esc)';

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
      other: '$visibleString/$totalString layer',
      one: '$visibleString/1 layer',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selezionati';
  }

  @override
  String get statusGrid => 'GRIGLIA';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLARE';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTO';

  @override
  String get statusGridTooltip => 'Visualizzazione griglia (F7)';

  @override
  String get statusSnapTooltip => 'Snap alla griglia (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Puntamento polare, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Snap ad oggetto (F3)';

  @override
  String get statusOrthoTooltip => 'Modalità Orto (F8)';

  @override
  String get typeACommand => 'Digitare un comando';

  @override
  String get typeAValue => 'Digitare un valore';

  @override
  String get valueHint => 'Valore, x,y o @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Formato';

  @override
  String get infoVersion => 'Versione';

  @override
  String get infoUnits => 'Unità';

  @override
  String get infoModelEntities => 'Entità del modello';

  @override
  String get infoLayers => 'Layer';

  @override
  String get infoBlocks => 'Blocchi';

  @override
  String get infoLayouts => 'Layout';

  @override
  String get infoNone => 'Nessuno';

  @override
  String get unitsNotSet => 'Non impostate';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Pollici',
      'feet': 'Piedi',
      'miles': 'Miglia',
      'millimeters': 'Millimetri',
      'centimeters': 'Centimetri',
      'meters': 'Metri',
      'kilometers': 'Chilometri',
      'other': 'Senza unità',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Letto senza problemi.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Messaggi di lettura ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…e altri $countString';
  }

  @override
  String get noSelection => 'Nessuna selezione';

  @override
  String get currentLayer => 'Layer corrente';

  @override
  String get selectionHelp =>
      'Seleziona gli oggetti per vederne e modificarne le proprietà. Fai clic per selezionare, trascina da sinistra a destra per una finestra o da destra a sinistra per una selezione intersecante.';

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

    return 'Tutto ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Generale';

  @override
  String get sectionGeometry => 'Geometria';

  @override
  String get sectionAttributes => 'Attributi';

  @override
  String get propLayer => 'Layer';

  @override
  String get propColor => 'Colore';

  @override
  String get propLinetype => 'Tipo di linea';

  @override
  String get propLineweight => 'Spessore di linea';

  @override
  String get varies => '*VARIA*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Inizio X';

  @override
  String get propStartY => 'Inizio Y';

  @override
  String get propEndX => 'Fine X';

  @override
  String get propEndY => 'Fine Y';

  @override
  String get propLength => 'Lunghezza';

  @override
  String get propAngle => 'Angolo';

  @override
  String get propCenterX => 'Centro X';

  @override
  String get propCenterY => 'Centro Y';

  @override
  String get propRadius => 'Raggio';

  @override
  String get propDiameter => 'Diametro';

  @override
  String get propCircumference => 'Circonferenza';

  @override
  String get propArea => 'Area';

  @override
  String get propStartAngle => 'Angolo iniziale';

  @override
  String get propEndAngle => 'Angolo finale';

  @override
  String get propArcLength => 'Lunghezza arco';

  @override
  String get propVertices => 'Vertici';

  @override
  String get propClosed => 'Chiusa';

  @override
  String get propGlobalWidth => 'Larghezza globale';

  @override
  String get propContents => 'Contenuto';

  @override
  String get propHeight => 'Altezza';

  @override
  String get propRotation => 'Rotazione';

  @override
  String get propPosition => 'Posizione';

  @override
  String get propName => 'Nome';

  @override
  String get propScale => 'Scala';

  @override
  String get propScaleX => 'Scala X';

  @override
  String get propScaleY => 'Scala Y';

  @override
  String get propAttribute => 'Attributo';

  @override
  String get propTag => 'Etichetta';

  @override
  String get propPrompt => 'Richiesta';

  @override
  String get propDefault => 'Predefinito';

  @override
  String get propInvisible => 'Invisibile';

  @override
  String get propConstant => 'Costante';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Estensioni min';

  @override
  String get propExtentsMax => 'Estensioni max';

  @override
  String get editText => 'Modifica testo';

  @override
  String get editAttributes => 'Modifica attributi';

  @override
  String get editDefinition => 'Modifica definizione attributo';

  @override
  String hintEditingBlock(String name) {
    return 'Modifica del blocco $name. Le modifiche appaiono ovunque sia inserito.';
  }

  @override
  String get closeBlock => 'Chiudi blocco';

  @override
  String get attributesNeedBlock => 'Seleziona prima un blocco con attributi.';

  @override
  String get editNeedsText => 'Seleziona prima un testo.';

  @override
  String get cut => 'Taglia';

  @override
  String get sheetMetal => 'Lamiera';

  @override
  String get sheetNeedsOutline =>
      'Selezionare prima un contorno chiuso. Le forme chiuse al suo interno diventano fori.';

  @override
  String get sheetPart => 'Parte';

  @override
  String get sheetThickness => 'Spessore';

  @override
  String get sheetBendRadius => 'Raggio di piega';

  @override
  String get sheetKFactor => 'Fattore K';

  @override
  String get sheetAddFlange => 'Aggiungi flangia';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Flangia $numberString';
  }

  @override
  String get sheetDirection => 'Direzione';

  @override
  String get sheetUp => 'Su';

  @override
  String get sheetDown => 'Giù';

  @override
  String get sheetBendOutside => 'Piega esterna';

  @override
  String get sheetMaterialOutside => 'Materiale esterno';

  @override
  String get sheetMaterialInside => 'Materiale interno';

  @override
  String get sheetStartInset => 'Rientro iniziale';

  @override
  String get sheetEndInset => 'Rientro finale';

  @override
  String get sheetRelief => 'Scarico di piega';

  @override
  String get sheetReliefNone => 'Nessuno';

  @override
  String get sheetReliefRectangular => 'Rettangolare';

  @override
  String get sheetReliefRound => 'Arrotondato';

  @override
  String get sheetUnbend => 'Dispiega';

  @override
  String get sheetFlat => 'Piatto';

  @override
  String get sheetFolded => 'Piegato';

  @override
  String get sheetFlatPattern => 'Sviluppo';

  @override
  String get sheetFlatSize => 'Dimensioni';

  @override
  String get sheetBendTable => 'Tabella pieghe';

  @override
  String get sheetAllowance => 'Aggiunta';

  @override
  String get sheetDeduction => 'Deduzione';

  @override
  String get sheetProblemOverlap =>
      'Le flange si sovrappongono nello sviluppo.';

  @override
  String get sheetProblemHoleOutside => 'Un foro supera il bordo.';

  @override
  String get sheetProblemHoleNearBend =>
      'Un foro è così vicino a una piega che si deformerà.';

  @override
  String get sheetSquared =>
      'Le pareti di questo pezzo si uniscono con un taglio inclinato attraverso la lamiera. Qui sono tagliate a squadra, larghe quanto il loro lato interno.';

  @override
  String sheetCantMake(String reason) {
    return 'Impossibile da realizzare: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Alto';

  @override
  String get sheetViewFront => 'Fronte';

  @override
  String get sheetViewRight => 'Destra';

  @override
  String get sheetOpenPart => 'Apri parte…';

  @override
  String get sheetPlaceFlat => 'Inserisci sviluppo nel disegno';

  @override
  String get sheetExportStl => 'Esporta parte piegata (STL)…';

  @override
  String get sheetPartFileType => 'Parti in lamiera';

  @override
  String get exportPdf => 'Esporta come PDF…';

  @override
  String get print => 'Stampa…';

  @override
  String get exportPdfTitle => 'Esporta come PDF';

  @override
  String get printTitle => 'Stampa';

  @override
  String get exportButton => 'Esporta';

  @override
  String get printPreview => 'Anteprima';

  @override
  String get pdfSheets => 'Tavole';

  @override
  String get pdfPaper => 'Formato carta';

  @override
  String get pdfPaperFromDrawing => 'Dal disegno';

  @override
  String get pdfPaperFit => 'Il disegno viene adattato al foglio.';

  @override
  String get pdfColors => 'Colori';

  @override
  String get pdfColorsDrawn => 'Come nel disegno';

  @override
  String get pdfColorsGray => 'Scala di grigi';

  @override
  String get pdfColorsBlack => 'Tutto nero';

  @override
  String get pdfFileType => 'Documento PDF';

  @override
  String get preparingPdf => 'Preparazione del PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Non è stato possibile includere questi caratteri, che appaiono come ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Immagini omesse: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Impossibile stampare: $error';
  }

  @override
  String get sheetBase => 'Base';

  @override
  String get sheetAddHem => 'Aggiungi orlo';

  @override
  String get sheetStartMiter => 'Taglio obliquo iniziale';

  @override
  String get sheetEndMiter => 'Taglio obliquo finale';

  @override
  String get sheetReliefWidth => 'Larghezza scarico';

  @override
  String get sheetReliefDepth => 'Profondità scarico';

  @override
  String get sheetMeasure => 'Lunghezza da';

  @override
  String get sheetMeasureOutside => 'Facce esterne';

  @override
  String get sheetMeasureTangent => 'Fine della piega';

  @override
  String get sheetMeasureInside => 'Facce interne';

  @override
  String get sheetBendOffset => 'Offset';

  @override
  String get sheetEdgeOptions => 'Opzioni del bordo';

  @override
  String get sheetRadiusType => 'Tipo di raggio';

  @override
  String get sheetRadiusInside => 'Interno';

  @override
  String get sheetRadiusOutside => 'Esterno';

  @override
  String get sheetAngleType => 'Tipo di angolo';

  @override
  String get sheetAngleBend => 'Angolo di piega';

  @override
  String get sheetAngleIncluded => 'Angolo compreso';

  @override
  String get sheetBendTangent => 'Tangente alla piega';

  @override
  String get sheetStartExtension => 'Estensione iniziale';

  @override
  String get sheetEndExtension => 'Estensione finale';

  @override
  String get sheetAsPart => 'Come la parte';

  @override
  String get sheetAddEdge => 'Piega un altro bordo';

  @override
  String sheetHole(int number) {
    return 'Foro $number';
  }

  @override
  String get sheetRoundHole => 'Foro tondo';

  @override
  String get sheetRectangularHole => 'Foro rettangolare';

  @override
  String get sheetWidth => 'Larghezza';

  @override
  String get sheetStartCorner => 'Angolo iniziale';

  @override
  String get sheetEndCorner => 'Angolo finale';

  @override
  String get sheetCornerOpen => 'Aperto';

  @override
  String get sheetCornerMeet => 'Bordi a contatto';

  @override
  String get sheetCornerCovers => 'Copre l\'altra';

  @override
  String get sheetCornerCovered => 'Coperta dall\'altra';

  @override
  String get sheetGap => 'Gioco';

  @override
  String get sheetCloseCorners => 'Chiudi angoli';

  @override
  String get propWidth => 'Larghezza';

  @override
  String get propViewLocked => 'Vista bloccata';

  @override
  String get propViewOn => 'Attiva';

  @override
  String get propFrozenLayers => 'Layer congelati';

  @override
  String statusHidden(int count) {
    return '$count nascosti';
  }

  @override
  String get solids => 'Solidi';

  @override
  String get solidAdd => 'Aggiungi';

  @override
  String get solidBox => 'Parallelepipedo';

  @override
  String get solidWedge => 'Cuneo';

  @override
  String get solidCylinder => 'Cilindro';

  @override
  String get solidCone => 'Cono';

  @override
  String get solidSphere => 'Sfera';

  @override
  String get solidTorus => 'Toro';

  @override
  String get solidExtrusion => 'Estrusione';

  @override
  String get solidRevolution => 'Rivoluzione';

  @override
  String get solidExtrude => 'Estrudi contorno';

  @override
  String get solidRevolve => 'Ruota contorno';

  @override
  String get solidOutlineHint =>
      'Per estrudere o ruotare, selezionare prima dei contorni chiusi nel disegno. Una linea singola selezionata con essi è l\'asse di rotazione.';

  @override
  String get solidTopRadius => 'Raggio superiore';

  @override
  String get solidTubeRadius => 'Raggio del tubo';

  @override
  String get solidVolume => 'Volume';

  @override
  String get solidDelete => 'Elimina solido';

  @override
  String get solidOpen => 'Apri solidi…';

  @override
  String get solidExportStep => 'Esporta STEP…';

  @override
  String get solidExportStl => 'Esporta STL…';

  @override
  String get solidNeedsOutline => 'Selezionare prima un contorno chiuso.';

  @override
  String get statusTrack => 'OPUNTAM';

  @override
  String get statusTrackTooltip => 'Puntamento snap ad oggetto (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Clic destro per le impostazioni';
  }

  @override
  String get viewportLeave => 'Torna al foglio';

  @override
  String get textStyles => 'Stili di testo';

  @override
  String get textStyle => 'Stile di testo';

  @override
  String get textStyleEdit => 'Modifica stili di testo';

  @override
  String get propFont => 'Font';

  @override
  String get fontDefault => 'Font predefinito';

  @override
  String get fontsOfComputer => 'Usa i font di questo computer…';

  @override
  String get fontBold => 'Grassetto';

  @override
  String get fontItalic => 'Corsivo';

  @override
  String get textFixedHeight => 'Altezza fissa (0: chiedi)';

  @override
  String get textWidthFactor => 'Fattore di larghezza';

  @override
  String get textSlant => 'Inclinazione (°)';

  @override
  String get dimStyles => 'Stili di quota';

  @override
  String get dimStyle => 'Stile di quota';

  @override
  String get dimStyleAuto => 'Automatico';

  @override
  String get dimStyleNew => 'Nuovo stile';

  @override
  String get dimStyleTaken => 'Esiste già uno stile con questo nome.';

  @override
  String get dimStyleEdit => 'Modifica stili di quota';

  @override
  String get dimTextHeight => 'Altezza del testo';

  @override
  String get dimArrowSize => 'Dimensione freccia';

  @override
  String get dimDecimals => 'Decimali';

  @override
  String get dimTrailingZeros => 'Mostra zeri finali';

  @override
  String get dimScale => 'Scala generale';

  @override
  String get dimFactor => 'Fattore di misura';

  @override
  String get dimPrefix => 'Prefisso';

  @override
  String get dimSuffix => 'Suffisso';

  @override
  String get dimArrowheads => 'Punte di freccia';

  @override
  String get dimArrow => 'Freccia';

  @override
  String get dimTick => 'Tratto obliquo';

  @override
  String get dimTextPlace => 'Posizione del testo';

  @override
  String get dimTextAbove => 'Sopra la linea';

  @override
  String get dimTextInLine => 'Nella linea';

  @override
  String get dimTextBelow => 'Sotto la linea';

  @override
  String get dimTextTurn => 'Direzione del testo';

  @override
  String get dimTextAlong => 'Lungo la linea';

  @override
  String get dimTextLevel => 'Orizzontale';

  @override
  String get dimLineGap => 'Distanza dall’oggetto';

  @override
  String get dimLinePast => 'Estensione oltre la linea';

  @override
  String get sheetAddJog => 'Aggiungi scalino';

  @override
  String sheetJog(int number) {
    return 'Scalino $number';
  }

  @override
  String get sheetJogKeeps => 'Il pezzo mantiene le dimensioni';

  @override
  String get sheetJogAdds => 'Si aggiunge al pezzo';

  @override
  String get sheetRoundStamp => 'Imbutitura tonda';

  @override
  String get sheetRectangularStamp => 'Imbutitura rettangolare';

  @override
  String get sheetAddLouvre => 'Feritoia';

  @override
  String sheetStamp(int number) {
    return 'Imbutitura $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Feritoia $number';
  }

  @override
  String get sheetDepth => 'Profondità';

  @override
  String get sheetCornerRadius => 'Raggio angoli';

  @override
  String get sheetOpenBottom => 'Fondo aperto';

  @override
  String get sheetMakeStamp => 'Trasforma in imbutitura';

  @override
  String get sheetDeleteForm => 'Elimina';

  @override
  String get sheetProblemFormNoRoom =>
      'Un\'imbutitura, una feritoia o una nervatura è troppo vicina a un bordo, una piega, un foro o un altro elemento.';

  @override
  String get paperPortrait => 'Verticale';

  @override
  String get paperLandscape => 'Orizzontale';

  @override
  String get solidUnion => 'Unione';

  @override
  String get solidSubtraction => 'Sottrazione';

  @override
  String get solidIntersection => 'Intersezione';

  @override
  String get solidPickOther => 'Fare clic sul solido con cui combinarlo.';

  @override
  String get solidPickTool => 'Fare clic sul solido da sottrarre.';

  @override
  String get solidSeparate => 'Separa';

  @override
  String get solidPickEdges => 'Fare prima clic sugli spigoli nella vista.';

  @override
  String get solidRestoreEdges => 'Ripristina spigoli';

  @override
  String get view3d => 'Vista 3D';

  @override
  String get backToPlan => 'Torna alla pianta';

  @override
  String get viewFrom => 'Vista da';

  @override
  String get viewSouthwest => 'Isometrica sud-ovest';

  @override
  String get viewSoutheast => 'Isometrica sud-est';

  @override
  String get viewNortheast => 'Isometrica nord-est';

  @override
  String get viewNorthwest => 'Isometrica nord-ovest';

  @override
  String get viewBottom => 'Basso';

  @override
  String get viewBack => 'Retro';

  @override
  String get viewLeft => 'Sinistra';

  @override
  String get styleWireframe => 'Wireframe';

  @override
  String get styleHidden => 'Linee nascoste';

  @override
  String get styleShaded => 'Ombreggiato';

  @override
  String get styleShadedWithEdges => 'Ombreggiato con spigoli';

  @override
  String get importPdf => 'Importa PDF…';

  @override
  String get importPdfAsDrawing => 'Importa come disegno…';

  @override
  String get importPdfTitle => 'Importa PDF';

  @override
  String get importButton => 'Importa';

  @override
  String get importPdfPages => 'Pagine';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Questa pagina ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tutte le $countString pagine';
  }

  @override
  String get importPdfScale => 'Scala';

  @override
  String get importPdfScaleHelp =>
      'La scala indicata sul foglio, così le lunghezze hanno la misura reale.';

  @override
  String get importPdfScaleFound => 'Trovata nel PDF.';

  @override
  String get importPdfInto => 'Importa in';

  @override
  String get importPdfInclude => 'Includi';

  @override
  String get importPdfText => 'Testo';

  @override
  String get importPdfFills => 'Aree riempite';

  @override
  String get importPdfPictures => 'Immagini';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString oggetti importati da $name',
      many: '$countString di oggetti importati da $name',
      one: '$countString oggetto importato da $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'È una scansione o un\'immagine, quindi le linee non si possono modificare una per una.';

  @override
  String importPdfLeftOut(String items) {
    return 'Omesso: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Nessun contenuto da importare in $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name è protetto da password e non può essere aperto';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Queste immagini del PDF non sono nel file: $files';
  }

  @override
  String get sketch => 'Schizzo';

  @override
  String get sketchEdit => 'Modifica schizzo';

  @override
  String get sketchFinish => 'Fine';

  @override
  String get sketchConflict =>
      'Non è compatibile con gli altri vincoli e quote.';

  @override
  String get sketchNeedless => 'Lo schizzo lo impone già, quindi non serve.';

  @override
  String get sketchHintSelect =>
      'Fai clic su linee e punti per vincolarli, oppure trascinali. Maiusc aggiunge alla selezione.';

  @override
  String get sketchHintLine =>
      'Fai clic dove inizia e finisce ogni linea. Esc per terminare.';

  @override
  String get sketchHintRectangle => 'Fai clic su due angoli opposti.';

  @override
  String get sketchHintCircle =>
      'Fai clic sul centro, poi su un punto del cerchio.';

  @override
  String get sketchHintArc =>
      'Fai clic sulle due estremità dell\'arco, poi su un suo punto.';

  @override
  String get sketchHintFillet =>
      'Fai clic su un angolo tra due linee per arrotondarlo.';

  @override
  String get sketchHintDimension =>
      'Fai clic su una linea, un cerchio o due oggetti, poi dove va la quota.';

  @override
  String get sketchCoincident => 'Coincidente';

  @override
  String get sketchParallel => 'Parallelo';

  @override
  String get sketchCollinear => 'Collineare';

  @override
  String get sketchEqual => 'Uguale';

  @override
  String get sketchSymmetric => 'Simmetrico';

  @override
  String get sketchConcentric => 'Concentrico';

  @override
  String get sketchFixed => 'Fisso';

  @override
  String get sketchConstruction => 'Costruzione';

  @override
  String get sketchConstraints => 'Vincoli';

  @override
  String get sketchPickFirst =>
      'Seleziona linee, cerchi o punti per vincolarli.';

  @override
  String get sketchDimensions => 'Quote';

  @override
  String get sketchDefined => 'Completamente definito';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ancora $count dimensioni o posizioni libere',
      one: 'Ancora 1 dimensione o posizione libera',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Adatta al foglio';

  @override
  String get pdfScaleHelp =>
      'Per il modello. I layout mantengono la propria scala.';

  @override
  String get pdfCutOff =>
      'A questa scala il disegno è più grande del foglio, quindi i bordi sono tagliati.';

  @override
  String get pdfArea => 'Parte del modello';

  @override
  String get pdfAreaAll => 'Tutto';

  @override
  String get pdfAreaView => 'Ciò che mostra la finestra';

  @override
  String get workshopDrawing => 'Disegno d\'officina';

  @override
  String get workshopDrawingMenu => 'Crea disegno d\'officina…';

  @override
  String get workshopTitle => 'Titolo';

  @override
  String get workshopNumber => 'Numero disegno';

  @override
  String get workshopRevision => 'Revisione';

  @override
  String get workshopMaterial => 'Materiale';

  @override
  String get workshopFinish => 'Finitura';

  @override
  String get workshopDrawnBy => 'Disegnato da';

  @override
  String get workshopDate => 'Data';

  @override
  String get workshopHidden => 'Linee nascoste';

  @override
  String get workshopTangent => 'Linee di inizio piega';

  @override
  String get workshopSection => 'Vista in sezione';

  @override
  String workshopSectionName(String letters) {
    return 'Sezione $letters';
  }

  @override
  String get workshopIsometric => 'Isometrica';

  @override
  String get workshopBend => 'Piega';

  @override
  String get workshopSheet => 'Foglio';

  @override
  String get sketchHintTrim =>
      'Fai clic sul tratto di linea, arco o cerchio da tagliare via.';

  @override
  String get viewPerspective => 'Prospettiva';

  @override
  String get sketchHintNew =>
      'Disegna un contorno chiuso per una piastra, o la vista laterale aperta di un pezzo da piegare.';

  @override
  String get sheetProfile => 'Profilo';

  @override
  String get sheetEditProfile => 'Modifica profilo';

  @override
  String get sheetProfileFlip => 'Lamiera dall\'altro lato della linea';

  @override
  String get sheetProfileDrives => 'Il profilo ne determina lunghezza e piega.';

  @override
  String get assembly => 'Assieme';

  @override
  String assemblyPart(int number) {
    return 'Parte $number';
  }

  @override
  String get assemblyNoParts => 'Questo disegno non contiene parti 3D.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parti',
      many: '$count parti',
      one: '1 parte',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Seleziona';

  @override
  String get assemblyDrag => 'Trascina';

  @override
  String get assemblyFit => 'Accoppia';

  @override
  String get assemblySelectHint =>
      'Fai clic sulle parti per selezionarle. Tieni premuto Maiusc per aggiungerne altre.';

  @override
  String get assemblyDragHint =>
      'Trascina una parte per farla scorrere lungo la faccia da cui la prendi.';

  @override
  String get assemblyFitFirst =>
      'Fai clic su una faccia, un foro o uno spigolo della parte da spostare.';

  @override
  String assemblyFitSecond(String part) {
    return 'Fai clic sul punto di un’altra parte in cui deve andare. Verrà spostata $part.';
  }

  @override
  String get assemblyRefused =>
      'Non è possibile insieme agli accoppiamenti precedenti.';

  @override
  String get assemblyDistance => 'Distanza tra i due';

  @override
  String get assemblyFlip => 'Capovolgi';

  @override
  String get assemblyNoneSelected => 'Nessuna parte selezionata';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count parti selezionate',
      many: '$count parti selezionate',
      one: '1 parte selezionata',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Sposta';

  @override
  String get assemblyAngle => 'Angolo';

  @override
  String assemblyTurn(String axis) {
    return 'Ruota attorno a $axis';
  }

  @override
  String get assemblyTurned => 'Ruota';

  @override
  String get assemblyCopies => 'Copie in fila';

  @override
  String get assemblyCount => 'Numero di copie';

  @override
  String get assemblySpacing => 'Spaziatura';

  @override
  String get assemblyCopy => 'Copia';

  @override
  String get assemblyCheck => 'Controllo';

  @override
  String get assemblyClashes => 'Cerca interferenze';

  @override
  String get assemblyNoClash => 'Nessuna parte si sovrappone.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count coppie di parti si sovrappongono',
      many: '$count coppie di parti si sovrappongono',
      one: '1 coppia di parti si sovrappone',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count parti hanno lacune nella superficie, quindi per esse il controllo non è certo.',
      many:
          '$count parti hanno lacune nella superficie, quindi per esse il controllo non è certo.',
      one: '1 parte ha lacune nella superficie, quindi per essa il controllo non è certo.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Profondità di almeno $depth';
  }

  @override
  String get assemblyPartsList => 'Distinta parti';

  @override
  String get assemblyItem => 'N.';

  @override
  String get assemblyName => 'Nome';

  @override
  String get assemblyQuantity => 'Quantità';

  @override
  String get assemblySize => 'Dimensioni d’ingombro';

  @override
  String get assemblyCopyList => 'Copia come testo';

  @override
  String get lasercutMenu => 'Crea file per taglio laser…';

  @override
  String get lasercutFile => 'File per taglio laser';

  @override
  String get lasercutQuantity => 'Quantità';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString solidi sono esclusi: non sono piegati da un\'unica lamiera.',
      one: '1 solido è escluso: non è piegato da un\'unica lamiera.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Qui non c\'è nessuna parte in lamiera da tagliare. Selezionane una o apri il disegno che contiene la parte 3D.';

  @override
  String get visualStyle => 'Stile di visualizzazione';

  @override
  String get styleRealistic => 'Realistico';

  @override
  String get styleConceptual => 'Concettuale';

  @override
  String get styleShadesOfGray => 'Toni di grigio';

  @override
  String get styleXRay => 'Raggi X';

  @override
  String get styleSketchy => 'Schizzo';

  @override
  String get styleNeedsViewport => 'Selezionare prima una finestra.';

  @override
  String get editPart => 'Modifica parte';

  @override
  String get turnOffLayer => 'Disattiva';

  @override
  String get sheetNewPart => 'Nuova parte';

  @override
  String get sheetHistory => 'Cronologia';

  @override
  String get sheetExport => 'Esporta';

  @override
  String get sheetClickEdge => 'Fare clic su uno spigolo della parte.';

  @override
  String get sheetRename => 'Rinomina';

  @override
  String get sheetRollBack => 'Torna fino a qui';

  @override
  String get sheetShowWhole => 'Mostra la parte intera';

  @override
  String get sheetLeaveOut => 'Sopprimi';

  @override
  String get sheetPutBack => 'Annulla soppressione';

  @override
  String get sheetFeatureMenu => 'Opzioni';

  @override
  String get sheetOtherStep => 'Non modificabile qui';

  @override
  String get snapNextPoint => 'Snap per il punto successivo';

  @override
  String get copyHistory => 'Copia cronologia';

  @override
  String get solidFaceAdd => 'Aggiungi sulla faccia';

  @override
  String get solidFaceCut => 'Taglia dalla faccia';

  @override
  String get solidPickFace =>
      'Fai clic su una faccia piana per disegnarvi uno schizzo.';

  @override
  String get solidFaceGone =>
      'La faccia su cui era disegnato non esiste più, quindi resta dov\'era.';

  @override
  String get solidSketchHint => 'Disegna uno o più contorni chiusi.';

  @override
  String get closeTab => 'Chiudi scheda';

  @override
  String get closeOtherTabs => 'Chiudi le altre';

  @override
  String get closeTabsToRight => 'Chiudi le schede a destra';

  @override
  String get closeAllTabs => 'Chiudi tutto';

  @override
  String get sortTabsByName => 'Ordina schede per nome';

  @override
  String get viewAllTabs => 'Visualizza tutte le schede';

  @override
  String get openTabs => 'Schede aperte';

  @override
  String get tabs => 'Schede';

  @override
  String get selectTabs => 'Seleziona schede';

  @override
  String get searchTabs => 'Cerca nelle schede';

  @override
  String get clearTabSearch => 'Cancella ricerca';

  @override
  String get noMatchingTabs => 'Nessuna scheda corrispondente';

  @override
  String get closeSelectedTabs => 'Chiudi selezionate';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString aperte';
  }

  @override
  String get saveCopies => 'Salva copie';

  @override
  String get saveChangesTitle => 'Salvare le modifiche?';

  @override
  String get dontSave => 'Non salvare';

  @override
  String get saveAll => 'Salva tutto';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString documenti hanno modifiche non salvate.',
      one: 'Un documento ha modifiche non salvate.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Mostra nella cartella';

  @override
  String get couldNotShowInFolder =>
      'Impossibile mostrare il file nella sua cartella.';

  @override
  String get sheetAddBend => 'Aggiungi piega';

  @override
  String sheetBend(int number) {
    return 'Piega $number';
  }

  @override
  String get sheetFromEdge => 'Distanza dallo spigolo';

  @override
  String get partFinishTip => 'Inserisci la parte nel disegno e torna indietro';

  @override
  String get partSaveFile => 'Salva in un file di parte…';

  @override
  String get dockLeft => 'Ancora a sinistra';

  @override
  String get dockRight => 'Ancora a destra';

  @override
  String get dockTop => 'Ancora in alto';

  @override
  String get dockBottom => 'Ancora in basso';

  @override
  String get dockFloat => 'Rendi mobile';

  @override
  String get dockCollapse => 'Comprimi';

  @override
  String get dockExpand => 'Espandi';

  @override
  String get dockReset => 'Ripristina disposizione pannelli';

  @override
  String get panels => 'Pannelli';

  @override
  String get commandLinePanel => 'Riga di comando';

  @override
  String get solidThroughAll => 'Passante per tutto';

  @override
  String get assemblyFits => 'Accoppiamenti';

  @override
  String get assemblyRemoveFit => 'Rimuovi accoppiamento';

  @override
  String get assemblyFixed => 'Bloccata in posizione';

  @override
  String get photoTitle => 'Ricalca una foto';

  @override
  String get photoSheet => 'Foglio di riferimento';

  @override
  String get photoFile => 'Foto';

  @override
  String get photoStepPrint =>
      'Stampa il foglio di riferimento a grandezza reale.';

  @override
  String get photoStepLay =>
      'Appoggia il pezzo in piano tra i quadrati, con luce morbida da ogni lato. Le ombre nette spostano i bordi.';

  @override
  String get photoStepTake =>
      'Scatta la foto dall\'alto, con tutti i quadrati visibili.';

  @override
  String get photoRulerAcross => 'Righello, larghezza';

  @override
  String get photoRulerDown => 'Righello, altezza';

  @override
  String get photoRulerHelp =>
      'Le stampanti rispettano di rado le dimensioni. Misura le due linee stampate e inserisci i valori letti.';

  @override
  String get photoEdge => 'Oscurità del bordo';

  @override
  String get photoRound => 'Arrotonda le misure a';

  @override
  String get photoLeaveOut => 'Fai clic su un foro per escluderlo.';

  @override
  String get photoMakePart => 'Crea pezzo in lamiera';

  @override
  String get photoPlace => 'Aggiungi al disegno';

  @override
  String get photoUnreadable =>
      'Questa immagine non può essere aperta qui. Prova con un JPEG o PNG.';

  @override
  String get photoNoSheet =>
      'Il foglio di riferimento non è stato trovato. Almeno quattro quadrati devono essere nitidi e interi.';

  @override
  String get photoNotFlat =>
      'I quadrati non sono allineati. Stendi il foglio e rifai la foto.';

  @override
  String get photoNoPart =>
      'Nessun pezzo trovato sul foglio. Prova a cambiare l\'oscurità del bordo.';

  @override
  String get photoCutOff =>
      'Il pezzo copre i quadrati. Usa un foglio più grande o sposta il pezzo al centro.';

  @override
  String sheetCut(int number) {
    return 'Taglio $number';
  }

  @override
  String get scanOpen => 'Apri';

  @override
  String get scanUnits => 'Unità del file';

  @override
  String get scanUp => 'Alto';

  @override
  String scanSize(String size) {
    return 'Dimensioni: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString punti',
      one: '1 punto',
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
      other: '$countString triangoli',
      one: '1 triangolo',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ci sono troppi punti, quindi ne viene mostrato 1 su $countString.';
  }

  @override
  String get scanCompressed =>
      'Le scansioni LAZ compresse non si possono aprire. Esportala come LAS.';

  @override
  String get scanEmpty => 'Non contiene punti.';

  @override
  String get scanUnreadable =>
      'È danneggiata o non è un tipo di scansione che DartCAD conosce.';

  @override
  String scanKeepBeside(String files) {
    return 'Tieni questa scansione nella stessa cartella del disegno: $files';
  }

  @override
  String get ribbonHome => 'Home';

  @override
  String get ribbonInsert => 'Inserisci';

  @override
  String get ribbonAnnotate => 'Annota';

  @override
  String get ribbonView => 'Vista';

  @override
  String get ribbonOutput => 'Output';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Editor blocchi';

  @override
  String get ribbonCollapse => 'Comprimi la barra multifunzione';

  @override
  String get ribbonExpand => 'Espandi la barra multifunzione';

  @override
  String get ribbonSelection => 'Selezione';

  @override
  String get ribbonUtilities => 'Utilità';

  @override
  String get ribbonClipboard => 'Appunti';

  @override
  String get ribbonMarkup => 'Marcatura';

  @override
  String get ribbonCombine => 'Combina';

  @override
  String get ribbonEdges => 'Spigoli';

  @override
  String get ribbonNavigate => 'Naviga';

  @override
  String get ribbonViews2d => 'Viste 2D';

  @override
  String get ribbonViewports => 'Finestre';

  @override
  String get toolPolarArray => 'Serie polare';

  @override
  String get toolDimLinear => 'Lineare';

  @override
  String get toolDimAligned => 'Allineata';

  @override
  String get toolDimOrdinate => 'Coordinata';

  @override
  String get toolDimContinue => 'Continua';

  @override
  String get toolDimBaseline => 'Linea di base';

  @override
  String get toolLayerIsolate => 'Isola layer';

  @override
  String get toolLayerRestore => 'Ripristina layer';

  @override
  String get toolLayerOff => 'Disattiva layer';

  @override
  String get toolCopyClip => 'Copia negli appunti';

  @override
  String get toolList => 'Lista';

  @override
  String get toolCoordinates => 'Coordinate';

  @override
  String get toolCalculator => 'Calcolatrice';

  @override
  String get toolFind => 'Trova';

  @override
  String get toolNewLayout => 'Nuovo layout';

  @override
  String get toolModelSpace => 'Modello nella finestra';

  @override
  String get toolFilletEdge => 'Raccorda spigolo';

  @override
  String get toolChamferEdge => 'Cima spigolo';

  @override
  String get ribbonBends => 'Pieghe';

  @override
  String get ribbonCutouts => 'Fori e imbutiture';

  @override
  String get ribbonCustomize => 'Personalizza la barra multifunzione';

  @override
  String get ribbonCustomizeHint =>
      'Trascina strumenti e sezioni dove vuoi, o fai doppio clic su uno strumento per aggiungerlo.';

  @override
  String get ribbonFindTool => 'Trova uno strumento';

  @override
  String get ribbonAdd => 'Aggiungi alla barra multifunzione';

  @override
  String get ribbonRemove => 'Rimuovi dalla barra multifunzione';

  @override
  String get ribbonLarge => 'Pulsante grande';

  @override
  String get ribbonMoveUp => 'Sposta su';

  @override
  String get ribbonMoveDown => 'Sposta giù';

  @override
  String get ribbonNewTab => 'Nuova scheda';

  @override
  String get ribbonNewGroup => 'Nuova sezione';

  @override
  String get ribbonShowTab => 'Mostra questa scheda';

  @override
  String get ribbonHideTab => 'Nascondi questa scheda';

  @override
  String get ribbonReset => 'Ripristina standard';

  @override
  String get theme => 'Tema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get sheetAddBead => 'Nervatura';

  @override
  String sheetBead(int number) {
    return 'Nervatura $number';
  }

  @override
  String get sheetSection => 'Sezione trasversale';

  @override
  String get sheetSectionRound => 'Tonda';

  @override
  String get sheetSectionFlat => 'Fondo piatto';

  @override
  String get sheetSectionV => 'A V';

  @override
  String get moveToNewWindow => 'Sposta in una nuova finestra';

  @override
  String get newWindow => 'Nuova finestra';

  @override
  String get newView => 'Nuova vista di questo disegno';

  @override
  String partEditing(String name) {
    return 'Modifica di $name';
  }

  @override
  String get paperTitle => 'Ricalca un disegno';

  @override
  String get paperStepTake =>
      'Apri una scansione, o una foto scattata dall\'alto con tutti e quattro gli angoli del foglio.';

  @override
  String get paperStepSize =>
      'Scegli il formato del foglio, o inserisci la lunghezza reale di una linea.';

  @override
  String get paperOther => 'Altro';

  @override
  String get paperCorners => 'Sposta gli angoli';

  @override
  String get paperUseCorners => 'Usa questi angoli';

  @override
  String get paperCornersHelp =>
      'Trascina ogni maniglia vicino a un angolo del foglio. Poi si allinea al bordo.';

  @override
  String get paperSmooth => 'Raddrizza linee tremolanti';

  @override
  String get paperLetters => 'Mantieni le lettere';

  @override
  String get paperLength => 'Lunghezza';

  @override
  String get paperDiameter => 'Diametro';

  @override
  String get paperRadius => 'Raggio';

  @override
  String get paperSizeHelp =>
      'Fai clic su una linea e inserisci la sua lunghezza reale per impostare la scala.';

  @override
  String get paperNoLines =>
      'Nessuna linea trovata. Prova a cambiare l\'oscurità del bordo.';

  @override
  String get sheetAddStiffener => 'Irrigidimento';

  @override
  String sheetStiffener(int number) {
    return 'Irrigidimento $number';
  }

  @override
  String get sheetAlongBend => 'Distanza lungo la piega';

  @override
  String get sheetStiffenerLength => 'Lunghezza di ogni lato';

  @override
  String get ribbonModify3d => 'Modifica in 3D';

  @override
  String get ribbonRotateAxis => 'Ruota attorno a una retta';

  @override
  String get namedSizes => 'Misure con nome';

  @override
  String get namedSizesHint =>
      'Una misura può essere un numero, un nome o una formula, come width / 2 - 1.5. Modificala qui e tutto ciò che la usa si aggiorna.';

  @override
  String get namedSizesFormula => 'Misura o formula';

  @override
  String get namedSizesValue => 'Valore';

  @override
  String get sheetBendRule => 'Sviluppa secondo';

  @override
  String get sheetOtherBends => 'Altre pieghe';

  @override
  String sheetEditBendTable(int count) {
    return 'Modifica tabella pieghe ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Pieghe non presenti nella tabella: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Pieghe misurate per ogni spessore, raggio interno e angolo. I raggi e gli angoli intermedi vengono calcolati.';

  @override
  String get importCsv => 'Importa CSV…';

  @override
  String get exportCsv => 'Esporta CSV…';

  @override
  String get sheetBendTableColumns =>
      'La prima riga deve indicare le colonne: Thickness, Radius, Angle e K-factor, Allowance o Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'La riga $line non è una piega.';
  }

  @override
  String get history3d => 'Parti e cronologia';

  @override
  String get historyFilterHint => 'Filtra parti e passaggi';

  @override
  String get historyNone => 'Questo disegno non contiene parti 3D.';

  @override
  String get historyNoMatch => 'Nessuna parte o passaggio corrisponde.';

  @override
  String get historyEditPart => 'Modifica parte';

  @override
  String get historyHide => 'Nascondi';

  @override
  String get historyShow => 'Mostra';

  @override
  String get scanAdd => 'Aggiungi una scansione 3D';

  @override
  String get scanFileType => 'Scansioni 3D';

  @override
  String get ribbonScans => 'Scansioni 3D';

  @override
  String get agents => 'Agenti IA (MCP)';

  @override
  String get agentsAllow =>
      'Consenti agli agenti su questo computer di usare DartCAD';

  @override
  String get agentsAbout =>
      'Possono connettersi solo i programmi di questo computer che hanno la chiave. DartCAD chiede conferma prima che un agente sostituisca un file.';

  @override
  String get agentsConnect =>
      'Per collegare Claude Code, esegui questo una volta in un terminale:';

  @override
  String get agentsCopy => 'Copia comando';

  @override
  String get agentsNewKey => 'Nuova chiave';

  @override
  String agentsFailed(String error) {
    return 'Gli agenti non possono connettersi: $error';
  }

  @override
  String get agentsReplaceTitle =>
      'Consentire all’agente di sostituire questo file?';

  @override
  String agentsReplaceBody(String path) {
    return 'Un agente vuole sovrascrivere $path. Il contenuto attuale del file andrebbe perso.';
  }

  @override
  String get viewportOtherView => 'Altra vista';

  @override
  String get viewportCurrentView => 'Vista 3D corrente';

  @override
  String get viewportsFilter => 'Trova una finestra';

  @override
  String get viewportsNone => 'Questo layout non ha ancora finestre.';

  @override
  String get viewportsNoMatch => 'Nessuna finestra corrisponde.';

  @override
  String get viewportsOnLayout => 'Apri un layout per vederne le finestre.';

  @override
  String get viewportShowAll => 'Mostra tutto il modello';

  @override
  String get viewportWorkInside => 'Lavora all\'interno';

  @override
  String get solidSlant => 'Inclinazione';

  @override
  String get solidSlantDirection => 'Direzione dell’inclinazione';

  @override
  String get solidSmooth => 'Lati lisci';

  @override
  String get solidSquareStart => 'Perpendicolare in basso';

  @override
  String get solidSquareEnd => 'Perpendicolare in alto';

  @override
  String get stepAdd => 'Aggiungi un file STEP/IGES/SAT';

  @override
  String get stepFileType => 'File STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Esiste già un blocco con quel nome.';

  @override
  String get blocksFilter => 'Trova un blocco';

  @override
  String get blocksNoMatch => 'Nessun blocco corrisponde.';

  @override
  String get blockOptions => 'Opzioni del blocco';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Inserito $count volte nel disegno',
      one: 'Inserito una volta nel disegno',
      zero: 'Non usato nel disegno',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Angolo per piega negli archi (°)';

  @override
  String get sheetShellSeam => 'Orientamento della giunzione (°)';

  @override
  String get sheetShellOutside => 'I contorni sono il lato esterno';

  @override
  String get linksTitle => 'Riferimenti esterni';

  @override
  String get linksReload => 'Ricarica tutto';

  @override
  String get linkOpen => 'Apri file';

  @override
  String get linkFind => 'Trova file…';

  @override
  String get linkBind => 'Incorpora in questo disegno';

  @override
  String get linkChanged => 'Il file è cambiato';

  @override
  String get linkMissing => 'File non trovato';

  @override
  String get linkOutside => 'In una cartella mai aperta: usare Trova file';

  @override
  String get linkUnreadable => 'File illeggibile';

  @override
  String linksChanged(String names) {
    return 'File modificati: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Ricaricato: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'File di riferimento non caricati: $names';
  }

  @override
  String get linksShow => 'Mostra';

  @override
  String get linkSelf => 'Un disegno non può mostrare sé stesso.';

  @override
  String get chamferBy => 'Dimensione per';

  @override
  String get chamferEqual => 'Distanze uguali';

  @override
  String get chamferTwo => 'Due distanze';

  @override
  String get chamferAngle => 'Distanza e angolo';

  @override
  String get chamferSwap => 'Scambia i lati';

  @override
  String get chamferSecond => 'Seconda distanza';

  @override
  String get toolThread => 'Filettatura';

  @override
  String get threadSize => 'Misura filettatura';

  @override
  String get threadPitch => 'Passo';

  @override
  String get threadWhole => 'Tutta la lunghezza';

  @override
  String get threadRemove => 'Rimuovi filettatura';

  @override
  String get devTools => 'Strumenti per sviluppatori';

  @override
  String sheetBody(int number) {
    return 'Solido unito $number';
  }

  @override
  String get threadNone => 'Nessuna';

  @override
  String get solidPulled => 'Faccia tirata';

  @override
  String get solidPushed => 'Faccia spinta';

  @override
  String get cutViewOff => 'Non tagliare più';

  @override
  String get shellRemove => 'Riempi di nuovo';

  @override
  String get propDensity => 'Densità (g/cm³)';

  @override
  String get propWeight => 'Peso (kg)';

  @override
  String get crashTitle => 'L’ultima volta DartCAD si è chiuso in modo anomalo';

  @override
  String get crashQuestion =>
      'Vuoi inviare questa segnalazione per aiutarci a risolvere il problema? Verranno inviati solo questi dati.';

  @override
  String get crashSend => 'Invia';

  @override
  String get crashDecline => 'Non inviare';

  @override
  String get crashSent => 'Segnalazione inviata';

  @override
  String get crashFailure =>
      'Impossibile inviare la segnalazione. Controlla la connessione e riprova.';

  @override
  String get privacyPolicy => 'Informativa sulla privacy';

  @override
  String get crashWebTitle =>
      'L’ultima volta si è verificato un errore in DartCAD';

  @override
  String get saveAsDwg => 'Salva come DWG…';

  @override
  String get dwgCheckFile =>
      'Il salvataggio in DWG è nuovo. Controlla la copia nel programma CAD di destinazione prima di usarla.';

  @override
  String get dwgInUse => 'Questo file è aperto';

  @override
  String get dwgChooseAnother => 'Scegli un altro nome';

  @override
  String get dwgTransparency => 'Oggetti e layer che perdono la trasparenza';

  @override
  String get dwgClip => 'Contorni di ritaglio';

  @override
  String get dwgLinks => 'Collegamenti tra oggetti';

  @override
  String get dwgPartEdits =>
      'La copia non includerà tutte le modifiche alla parte.';

  @override
  String get dwgOtherData =>
      'Dati salvati da altri programmi che DartCAD non mostra';

  @override
  String get dwgCopyTitle => 'Salvare una copia DWG?';

  @override
  String get dwgNearestColor =>
      'Colori sostituiti con il più vicino tra i 255 colori standard';

  @override
  String get dwgRenamed => 'Elementi rinominati';

  @override
  String get dwgViewportLayers => 'Impostazioni dei layer della finestra';

  @override
  String get dwgSolidEdges => 'Solidi 3D di cui restano solo gli spigoli';

  @override
  String get dwgSolidFaces => 'Facce dei solidi 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Impossibile verificare questi percorsi dei riferimenti nella copia\n$names';
  }
}
