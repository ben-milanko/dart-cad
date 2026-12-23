// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class DartCadViewerLocalizationsIt extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get cancel => 'Annulla';

  @override
  String get create => 'Crea';

  @override
  String get clear => 'Cancella';

  @override
  String get layersTitle => 'Layer';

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
  String get newLayer => 'Nuovo layer';

  @override
  String get layersShowAll => 'Tutti';

  @override
  String get layersShowNone => 'Nessuno';

  @override
  String get layersFilterHint => 'Filtra layer';

  @override
  String get noLayers => 'Nessun layer';

  @override
  String get noLayersMatch => 'Nessun layer corrispondente';

  @override
  String get layerNameLabel => 'Nome';

  @override
  String get layerNameEmpty => 'Immettere un nome';

  @override
  String get layerNameTaken => 'Esiste già un layer con questo nome';

  @override
  String get currentLayerTooltip => 'Layer corrente: i nuovi oggetti vanno qui';

  @override
  String get lockedLayerTooltip => 'Bloccato: non selezionabile';

  @override
  String get showOnlyThisLayer => 'Mostra solo questo layer';

  @override
  String get makeLayerCurrent => 'Imposta corrente';

  @override
  String get lockLayer => 'Blocca';

  @override
  String get unlockLayer => 'Sblocca';

  @override
  String get layerColor => 'Colore';

  @override
  String get layerOptions => 'Opzioni layer';

  @override
  String get undoLayerColor => 'Colore layer';

  @override
  String get undoLockLayer => 'Blocca layer';

  @override
  String get undoUnlockLayer => 'Sblocca layer';

  @override
  String get freezeLayer => 'Congela';

  @override
  String get thawLayer => 'Scongela';

  @override
  String get renameLayer => 'Rinomina';

  @override
  String get deleteLayer => 'Elimina';

  @override
  String get deleteLayerBlocked =>
      'Il layer 0, il layer corrente e i layer in uso non possono essere eliminati';

  @override
  String get frozenLayerTooltip =>
      'Congelato: nascosto, insieme ai blocchi posizionati su di esso';

  @override
  String get undoFreezeLayer => 'Congela layer';

  @override
  String get undoThawLayer => 'Scongela layer';

  @override
  String get undoRenameLayer => 'Rinomina layer';

  @override
  String get undoDeleteLayer => 'Elimina layer';

  @override
  String get undoLayerVisibility => 'Visibilità layer';

  @override
  String get colorByLayer => 'DALAYER';

  @override
  String get colorByBlock => 'DABLOCCO';

  @override
  String get colorRed => 'Rosso';

  @override
  String get colorYellow => 'Giallo';

  @override
  String get colorGreen => 'Verde';

  @override
  String get colorCyan => 'Ciano';

  @override
  String get colorBlue => 'Blu';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Bianco';

  @override
  String get colorGray => 'Grigio';

  @override
  String get colorLightGray => 'Grigio chiaro';

  @override
  String get linetypeContinuous => 'Continuo';

  @override
  String get lineweightDefault => 'Predefinito';

  @override
  String get modelSpace => 'Modello';

  @override
  String blockSpace(String name) {
    return 'Blocco: $name';
  }

  @override
  String get formatUnknown => 'Sconosciuto';

  @override
  String get osnapEndpoint => 'Finale';

  @override
  String get osnapMidpoint => 'Punto medio';

  @override
  String get osnapCenter => 'Centro';

  @override
  String get osnapQuadrant => 'Quadrante';

  @override
  String get osnapNode => 'Nodo';

  @override
  String get osnapInsertion => 'Inserimento';

  @override
  String get osnapIntersection => 'Intersezione';

  @override
  String get osnapPerpendicular => 'Perpendicolare';

  @override
  String get osnapNearest => 'Vicino';

  @override
  String polarReadout(String angle) {
    return 'Polare $angle°';
  }

  @override
  String get entityLine => 'Linea';

  @override
  String get entityPoint => 'Punto';

  @override
  String get entityCircle => 'Cerchio';

  @override
  String get entityArc => 'Arco';

  @override
  String get entityEllipse => 'Ellisse';

  @override
  String get entityPolyline => 'Polilinea';

  @override
  String get entity3dPolyline => 'Polilinea 3D';

  @override
  String get entitySolid => 'Solido';

  @override
  String get entity3dFace => 'Faccia 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Testo';

  @override
  String get entityMText => 'Testo multilinea';

  @override
  String get entityDimension => 'Quota';

  @override
  String get entityBlockReference => 'Riferimento di blocco';

  @override
  String get entityViewport => 'Finestra';

  @override
  String get entityHatch => 'Tratteggio';

  @override
  String get entityLeader => 'Direttrice';

  @override
  String get entityImage => 'Immagine';

  @override
  String get entityWipeout => 'Coprente';

  @override
  String get entityMultiline => 'Multilinea';

  @override
  String get entityConstructionLine => 'Linea di costruzione';

  @override
  String get entityRay => 'Raggio';

  @override
  String get entityTolerance => 'Tolleranza';

  @override
  String get entityAttributeDefinition => 'Definizione attributo';

  @override
  String get commandLine => 'Linea';

  @override
  String get commandPolyline => 'Polilinea';

  @override
  String get commandCircle => 'Cerchio';

  @override
  String get commandArc => 'Arco';

  @override
  String get commandRectangle => 'Rettangolo';

  @override
  String get commandText => 'Testo';

  @override
  String get commandAttribute => 'Attributo';

  @override
  String get commandBlock => 'Blocco';

  @override
  String get commandInsert => 'Inserisci blocco';

  @override
  String get commandEditBlock => 'Modifica blocco';

  @override
  String get commandUpdateAttributes => 'Aggiorna attributi';

  @override
  String get commandPoint => 'Punto';

  @override
  String get commandPolygon => 'Poligono';

  @override
  String get commandDimension => 'Quota';

  @override
  String get commandHatch => 'Tratteggio';

  @override
  String get commandMove => 'Sposta';

  @override
  String get commandCut => 'Taglia';

  @override
  String get commandCopyBase => 'Copia con punto base';

  @override
  String get commandPaste => 'Incolla';

  @override
  String get commandPasteOriginal => 'Incolla alle coordinate originali';

  @override
  String get keywordOriginal => 'Originale';

  @override
  String get noteClipboardEmpty => 'Non è stato copiato nulla';

  @override
  String get helpCopyclip => 'Copia oggetti negli Appunti';

  @override
  String get helpCutclip => 'Sposta oggetti negli Appunti';

  @override
  String get helpCopybase => 'Copia oggetti negli Appunti con un punto base';

  @override
  String get helpPasteclip => 'Incolla ciò che è stato copiato sul puntatore';

  @override
  String get helpPasteorig => 'Incolla ciò che è stato copiato dove si trovava';

  @override
  String get commandCopy => 'Copia';

  @override
  String get commandRotate => 'Ruota';

  @override
  String get commandScale => 'Scala';

  @override
  String get commandMirror => 'Specchio';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Stira';

  @override
  String get commandTrim => 'Taglia';

  @override
  String get commandExtend => 'Estendi';

  @override
  String get commandFillet => 'Raccordo';

  @override
  String get commandChamfer => 'Cima';

  @override
  String get commandBreak => 'Spezza';

  @override
  String get commandArray => 'Serie';

  @override
  String get commandJoin => 'Unisci';

  @override
  String get commandExplode => 'Esplodi';

  @override
  String get commandMatchProperties => 'Corrispondenza proprietà';

  @override
  String get commandErase => 'Cancella';

  @override
  String get helpLine => 'Disegna segmenti di linea';

  @override
  String get helpPline => 'Disegna una polilinea';

  @override
  String get helpCircle => 'Cerchio per centro e raggio';

  @override
  String get helpArc => 'Arco per tre punti';

  @override
  String get helpRectang => 'Rettangolo per due angoli';

  @override
  String get helpEllipse => 'Ellisse tramite i suoi assi';

  @override
  String get helpPolygon => 'Poligono regolare per centro o lato';

  @override
  String get helpText => 'Testo su una riga';

  @override
  String get helpMtext => 'Testo su più righe, a capo in un riquadro';

  @override
  String get helpPoint => 'Punto';

  @override
  String get helpAttdef =>
      'Testo con un valore proprio in ogni riferimento di un blocco';

  @override
  String get helpBlock =>
      'Creare un blocco da oggetti, da inserire quante volte si vuole';

  @override
  String get helpInsert => 'Inserire un blocco';

  @override
  String get helpBedit => 'Modificare un blocco ovunque sia inserito';

  @override
  String get helpBclose => 'Uscire dal blocco in modifica';

  @override
  String get helpAttsync =>
      'Dare ai blocchi inseriti gli attributi attuali del loro blocco';

  @override
  String get helpDimlinear => 'Quota orizzontale o verticale';

  @override
  String get helpDimaligned => 'Quota allineata a due punti';

  @override
  String get helpHatch => 'Riempie un\'area o oggetti chiusi';

  @override
  String get helpStretch =>
      'Stira i punti all\'interno di una finestra di intersezione';

  @override
  String get helpMatchprop => 'Copia le proprietà di un oggetto su altri';

  @override
  String get helpJoin => 'Unisce linee, archi e polilinee collegati';

  @override
  String get helpMove => 'Sposta oggetti';

  @override
  String get helpCopy => 'Copia oggetti';

  @override
  String get helpRotate => 'Ruota oggetti';

  @override
  String get helpScale => 'Scala oggetti';

  @override
  String get helpMirror => 'Crea una copia speculare di oggetti';

  @override
  String get helpOffset => 'Offset di linee, cerchi, archi e polilinee';

  @override
  String get helpTrim => 'Taglia oggetti alle loro intersezioni';

  @override
  String get helpExtend =>
      'Estende linee, archi e polilinee fino al contorno più vicino';

  @override
  String get helpFillet =>
      'Arrotonda o squadra l\'angolo tra linee, archi, cerchi o segmenti di polilinea';

  @override
  String get helpChamfer => 'Smussa l\'angolo tra due linee';

  @override
  String get helpBreak => 'Rimuove parte di un oggetto o lo divide';

  @override
  String get helpExplode => 'Scompone blocchi e polilinee nelle loro parti';

  @override
  String get helpArray => 'Copia oggetti in righe e colonne';

  @override
  String get helpArraypolar => 'Copia oggetti attorno a un centro';

  @override
  String get helpErase => 'Cancella oggetti';

  @override
  String get helpUndo => 'Annulla l\'ultima modifica';

  @override
  String get helpRedo => 'Ripristina';

  @override
  String get helpZoom => 'Zoom estensioni o finestra';

  @override
  String get helpDist => 'Misura una distanza';

  @override
  String get promptFirstPoint => 'Specificare primo punto';

  @override
  String get promptNextPoint => 'Specificare punto successivo';

  @override
  String get promptStartPoint => 'Specificare punto iniziale';

  @override
  String get promptCenterPoint => 'Specificare punto centrale';

  @override
  String get promptRadius =>
      'Specificare raggio (digitare un valore o selezionare un punto)';

  @override
  String get promptArcStart => 'Specificare punto iniziale dell\'arco';

  @override
  String get promptArcSecond => 'Specificare secondo punto dell\'arco';

  @override
  String get promptArcEnd => 'Specificare punto finale dell\'arco';

  @override
  String get promptFirstCorner => 'Specificare primo angolo';

  @override
  String get promptOtherCorner =>
      'Specificare altro angolo (o @larghezza,altezza)';

  @override
  String get promptEllipseAxisStart => 'Specificare punto finale dell\'asse';

  @override
  String get promptEllipseAxisEnd =>
      'Specificare altro punto finale dell\'asse';

  @override
  String get promptEllipseCenter => 'Specificare centro dell\'ellisse';

  @override
  String get promptEllipseOther => 'Specificare distanza dall\'altro asse';

  @override
  String promptPolygonSides(String count) {
    return 'Immettere numero di lati <$count>';
  }

  @override
  String get promptPolygonCenter => 'Specificare centro del poligono';

  @override
  String get promptPolygonFit =>
      'Inscritto nel cerchio o circoscritto al cerchio? <Inscritto>';

  @override
  String get promptPolygonEdgeStart =>
      'Specificare primo punto finale del lato';

  @override
  String get promptPolygonEdgeEnd =>
      'Specificare secondo punto finale del lato';

  @override
  String get promptPoint => 'Specificare un punto';

  @override
  String get promptTextStart => 'Specificare punto iniziale del testo';

  @override
  String promptTextHeight(String height) {
    return 'Specificare altezza <$height>';
  }

  @override
  String get promptTextRotation =>
      'Specificare angolo di rotazione del testo <0>';

  @override
  String promptTextStyle(String name) {
    return 'Immettere il nome dello stile di testo <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Non esiste uno stile di testo chiamato $name';
  }

  @override
  String get promptEnterText => 'Immettere testo';

  @override
  String get promptAttributeTag =>
      'Immettere l\'etichetta dell\'attributo (il nome, senza spazi)';

  @override
  String get promptAttributeQuestion =>
      'Immettere la domanda da porre all\'inserimento del blocco, o premere Enter per nessuna';

  @override
  String get promptAttributeDefault =>
      'Immettere il valore predefinito, o premere Enter per nessuno';

  @override
  String get promptBlockName => 'Immettere un nome per il blocco';

  @override
  String promptRedefineBlock(String name) {
    return 'Il blocco \"$name\" esiste già. Sostituirlo ovunque? <No>';
  }

  @override
  String get promptInsertName => 'Immettere il nome del blocco da inserire';

  @override
  String get promptEditBlock => 'Immettere il nome del blocco da modificare';

  @override
  String get promptSyncBlock =>
      'Immettere il nome del blocco di cui aggiornare i riferimenti';

  @override
  String get promptInsertionPoint => 'Specificare il punto di inserimento';

  @override
  String get promptMtextCorner =>
      'Specificare angolo opposto (o digitare una larghezza)';

  @override
  String get promptMtextNext =>
      'Immettere riga successiva (Enter per terminare)';

  @override
  String get promptSelectObjects => 'Selezionare oggetti';

  @override
  String get promptBasePoint => 'Specificare punto base';

  @override
  String get promptSecondPoint => 'Specificare secondo punto';

  @override
  String get promptSecondPointOrEnter =>
      'Specificare secondo punto (Enter per terminare)';

  @override
  String get promptRotationAngle => 'Specificare angolo di rotazione';

  @override
  String get promptScaleFactor => 'Specificare fattore di scala';

  @override
  String get promptMirrorFirst =>
      'Specificare primo punto della linea di specchio';

  @override
  String get promptMirrorSecond =>
      'Specificare secondo punto della linea di specchio';

  @override
  String get promptEraseSource => 'Cancellare gli oggetti originali? <No>';

  @override
  String get promptOffsetDistance => 'Specificare distanza di offset';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Specificare distanza di offset <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Selezionare oggetto di cui eseguire l\'offset (Enter per terminare)';

  @override
  String get promptOffsetSide => 'Specificare punto sul lato dell\'offset';

  @override
  String get promptTrimSelect =>
      'Selezionare oggetto da tagliare (Enter per terminare)';

  @override
  String get promptExtendSelect =>
      'Selezionare oggetto da estendere (Enter per terminare)';

  @override
  String promptFilletRadius(String radius) {
    return 'Specificare raggio di raccordo <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Selezionare primo oggetto (raggio $radius)';
  }

  @override
  String get promptFilletSecond => 'Selezionare secondo oggetto';

  @override
  String get promptChamferSecond => 'Selezionare seconda linea';

  @override
  String promptChamferDistance1(String distance) {
    return 'Specificare prima distanza di cimatura <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Specificare seconda distanza di cimatura <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Selezionare prima linea (distanze $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Selezionare oggetto da spezzare';

  @override
  String get promptBreakFirst => 'Specificare primo punto di spezzatura';

  @override
  String get promptBreakSecond =>
      'Specificare secondo punto di spezzatura (@ divide senza spazio)';

  @override
  String get promptArrayRows => 'Immettere numero di righe <1>';

  @override
  String get promptArrayColumns => 'Immettere numero di colonne <4>';

  @override
  String get promptArrayRowGap => 'Specificare la distanza tra le righe';

  @override
  String get promptArrayColumnGap => 'Specificare la distanza tra le colonne';

  @override
  String get promptPolarCenter => 'Specificare punto centrale della serie';

  @override
  String get promptPolarCount => 'Immettere numero di elementi <6>';

  @override
  String get promptPolarAngle => 'Specificare l\'angolo da riempire <360>';

  @override
  String get promptDimFirst =>
      'Specificare origine della prima linea di estensione';

  @override
  String get promptDimSecond =>
      'Specificare origine della seconda linea di estensione';

  @override
  String get promptDimLocation => 'Specificare posizione della linea di quota';

  @override
  String promptHatchPick(String pattern) {
    return 'Fare clic all\'interno di un\'area da tratteggiare ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Selezionare contorni chiusi, Enter per tratteggiare ($pattern)';
  }

  @override
  String get promptStretchFirst =>
      'Specificare primo angolo della finestra di intersezione';

  @override
  String get promptStretchOpposite => 'Specificare angolo opposto';

  @override
  String get promptMatchSource => 'Selezionare oggetto di origine';

  @override
  String get promptMatchDestination =>
      'Selezionare oggetti di destinazione (Enter per terminare)';

  @override
  String get keywordClose => 'Chiudi';

  @override
  String get keywordUndo => 'Annulla';

  @override
  String get keywordYes => 'Sì';

  @override
  String get keywordNo => 'No';

  @override
  String get keywordRadius => 'Raggio';

  @override
  String get keywordCenter => 'Centro';

  @override
  String get keywordEdge => 'Lato';

  @override
  String get keywordInscribed => 'Inscritto';

  @override
  String get keywordCircumscribed => 'Circoscritto';

  @override
  String get keywordHeight => 'Altezza';

  @override
  String get keywordDistance => 'Distanza';

  @override
  String get keywordFirst => 'Primo punto';

  @override
  String get keywordSolid => 'Pieno';

  @override
  String get keywordLines => 'Linee';

  @override
  String get keywordCross => 'Incrociato';

  @override
  String get noteOffsetNothing =>
      'A quella distanza non resta nulla dell\'oggetto.';

  @override
  String get noteNoBoundary => 'Nessun contorno in quella direzione.';

  @override
  String get noteNoCuttingEdge =>
      'L\'oggetto non interseca alcun bordo di taglio.';

  @override
  String get noteFilletUnsupported =>
      'FILLET funziona con linee, archi, cerchi e polilinee 2D.';

  @override
  String get noteFilletFailed =>
      'Un raccordo con quel raggio non entra in quel punto.';

  @override
  String get noteChamferFailed =>
      'Le linee sono parallele o troppo corte per quelle distanze.';

  @override
  String get noteBreakUnsupported =>
      'BREAK funziona con linee, archi, cerchi, ellissi e polilinee.';

  @override
  String get noteBreakFailed => 'Niente da spezzare tra quei punti.';

  @override
  String get noteNothingExplodes =>
      'Nella selezione non c\'è nulla da esplodere.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Impossibile esplodere $countString oggetti.',
      one: 'Impossibile esplodere 1 oggetto.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Gli oggetti selezionati non racchiudono un\'area chiusa.';

  @override
  String get noteHatchNoArea => 'Nessuna area chiusa attorno a quel punto.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Il contorno ha $countString aperture, la più larga di $size in $point.',
      one: 'Il contorno ha un\'apertura di $size in $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nella selezione non ci sono oggetti collegati alle estremità.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString oggetti uniti in una polilinea.',
      one: '1 oggetto unito in una polilinea.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Questo nome non può essere usato per un blocco.';

  @override
  String noteBlockInItself(String name) {
    return 'Il blocco \"$name\" non può contenere se stesso.';
  }

  @override
  String get noteNoBlocks =>
      'Questo disegno non ha blocchi. Crearne uno con BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Non esiste alcun blocco \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString riferimenti di blocco aggiornati.',
      one: '1 riferimento di blocco aggiornato.',
      zero: 'Niente da aggiornare.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Comando: $name';
  }

  @override
  String get historyCancel => '*Annulla*';

  @override
  String historyUndid(String label) {
    return 'Annullato: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Comando sconosciuto \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Input non valido \"$input\".';
  }

  @override
  String get undoEdit => 'Modifica';

  @override
  String get undoAdd => 'Aggiungi';

  @override
  String get undoProperties => 'Proprietà';

  @override
  String get undoGripEdit => 'Modifica con grip';

  @override
  String get promptAreaObject => 'Seleziona un oggetto chiuso';

  @override
  String get keywordObject => 'Oggetto';

  @override
  String noteArea(String area, String perimeter) {
    return 'Area $area, perimetro $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Area totale $area';
  }

  @override
  String get noteAreaNotClosed =>
      'L’oggetto non è chiuso, quindi non ha un’area.';

  @override
  String get helpArea => 'Misura un’area e il suo perimetro';

  @override
  String get helpFind => 'Trova testo nel disegno';

  @override
  String get findHint => 'Trova testo';

  @override
  String get findNoMatches => 'Nessun risultato';

  @override
  String get findPrevious => 'Risultato precedente (Shift+Enter)';

  @override
  String get findNext => 'Risultato successivo (Enter)';

  @override
  String get findClose => 'Chiudi (Esc)';

  @override
  String get keywordAngle => 'Angolo';

  @override
  String get keywordDiameter => 'Diametro';

  @override
  String get keywordDirection => 'Direzione';

  @override
  String get keywordHalfwidth => 'Mezza larghezza';

  @override
  String get keywordLength => 'Lunghezza';

  @override
  String get keywordPoints => 'Punti';

  @override
  String get keywordReference => 'Riferimento';

  @override
  String get keywordSecond => 'Secondo punto';

  @override
  String get keywordWidth => 'Larghezza';

  @override
  String get promptCircleFirst => 'Specificare primo punto sul cerchio';

  @override
  String get promptCircleSecond => 'Specificare secondo punto sul cerchio';

  @override
  String get promptCircleThird => 'Specificare terzo punto sul cerchio';

  @override
  String get promptDiameter =>
      'Specificare diametro (digitare un valore o selezionare un punto)';

  @override
  String get promptDiameterFirst =>
      'Specificare primo punto finale del diametro';

  @override
  String get promptDiameterSecond =>
      'Specificare secondo punto finale del diametro';

  @override
  String promptWidthStart(String width) {
    return 'Specificare larghezza iniziale <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Specificare larghezza finale <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Specificare mezza larghezza iniziale <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Specificare mezza larghezza finale <$width>';
  }

  @override
  String get promptSegmentLength => 'Specificare lunghezza del segmento';

  @override
  String get promptArcAngle => 'Specificare angolo inscritto';

  @override
  String get promptArcRadius => 'Specificare raggio dell\'arco';

  @override
  String get promptArcDirection => 'Specificare direzione iniziale dell\'arco';

  @override
  String get promptChordLength => 'Specificare lunghezza della corda';

  @override
  String get promptChordDirection => 'Specificare direzione della corda';

  @override
  String get promptReferenceAngle => 'Specificare angolo di riferimento <0>';

  @override
  String get promptReferenceLength =>
      'Specificare lunghezza di riferimento <1>';

  @override
  String get promptNewAngle => 'Specificare nuovo angolo';

  @override
  String get promptNewLength => 'Specificare nuova lunghezza';

  @override
  String notePolylineWidth(String width) {
    return 'La larghezza corrente della linea è $width';
  }

  @override
  String get keywordAll => 'Tutto';

  @override
  String get keywordLast => 'Ultimo';

  @override
  String get keywordPrevious => 'Precedente';

  @override
  String get keywordExtents => 'Estensioni';

  @override
  String get promptZoom =>
      'Trascina un riquadro o digita una scala, ad esempio 2x';

  @override
  String get keywordFence => 'Intercetta';

  @override
  String get keywordBase => 'Base';

  @override
  String get keywordExit => 'Esci';

  @override
  String get promptStretchPoint => 'Specificare punto di stiramento';

  @override
  String get promptRemoveObjects =>
      'Selezionare oggetti da rimuovere dalla selezione';

  @override
  String get commandLengthen => 'Allunga';

  @override
  String get commandDivide => 'Dividi';

  @override
  String get commandMeasure => 'Misura';

  @override
  String get commandAlign => 'Allinea';

  @override
  String get helpLengthen =>
      'Modificare la lunghezza di linee, archi e polilinee';

  @override
  String get helpDivide => 'Inserire punti tra parti uguali di un oggetto';

  @override
  String get helpMeasure => 'Inserire punti a distanze uguali lungo un oggetto';

  @override
  String get helpAlign => 'Spostare e ruotare oggetti per allinearli a punti';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dinamico';

  @override
  String get keywordPercent => 'Percentuale';

  @override
  String get keywordTotal => 'Totale';

  @override
  String get promptLengthenFirst =>
      'Scegliere come modificare la lunghezza o selezionare un oggetto per vederla';

  @override
  String get promptLengthenSelect =>
      'Selezionare oggetto da modificare (Enter per finire)';

  @override
  String get promptLengthenEnd => 'Specificare nuovo punto finale';

  @override
  String get promptLengthenDelta => 'Immettere variazione di lunghezza';

  @override
  String get promptLengthenDeltaAngle => 'Immettere variazione di angolo';

  @override
  String get promptLengthenPercent =>
      'Immettere percentuale della lunghezza attuale';

  @override
  String get promptLengthenTotal => 'Immettere lunghezza totale';

  @override
  String get promptLengthenTotalAngle => 'Immettere angolo totale';

  @override
  String noteLength(String length) {
    return 'Lunghezza $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Lunghezza $length, angolo inscritto $angle';
  }

  @override
  String get noteLengthenFailed => 'L\'oggetto non può avere quella lunghezza';

  @override
  String get noteLengthenUnsupported =>
      'Si possono allungare solo linee, archi e polilinee aperte';

  @override
  String get noteLengthenArcsOnly =>
      'Solo gli archi si possono allungare per angolo';

  @override
  String get promptDivideSelect => 'Selezionare oggetto da dividere';

  @override
  String get promptDivideCount => 'Immettere numero di segmenti';

  @override
  String get promptMeasureSelect => 'Selezionare oggetto da misurare';

  @override
  String get promptMeasureStep => 'Immettere lunghezza del segmento';

  @override
  String get noteDivideUnsupported =>
      'Impossibile inserire punti lungo quell\'oggetto';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Punti aggiunti: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Specificare primo punto di origine';

  @override
  String get promptAlignTo1 => 'Specificare primo punto di destinazione';

  @override
  String get promptAlignFrom2 =>
      'Specificare secondo punto di origine (Enter per spostare soltanto)';

  @override
  String get promptAlignTo2 => 'Specificare secondo punto di destinazione';

  @override
  String get promptAlignFrom3 =>
      'Specificare terzo punto di origine (Enter per continuare)';

  @override
  String get promptAlignTo3 => 'Specificare terzo punto di destinazione';

  @override
  String get promptAlignScale =>
      'Scalare gli oggetti in base ai punti di allineamento? <No>';

  @override
  String get helpMview => 'Mostra il modello su un layout, in una finestra';

  @override
  String get keywordFit => 'Adatta';

  @override
  String get noteViewportOnLayout =>
      'Le finestre vanno su un layout. Aprire prima un layout.';

  @override
  String get commandSelectSimilar => 'Seleziona simili';

  @override
  String get commandIsolateObjects => 'Isola oggetti';

  @override
  String get commandHideObjects => 'Nascondi oggetti';

  @override
  String get commandShowHidden => 'Mostra oggetti nascosti';

  @override
  String get helpSelectSimilar => 'Seleziona oggetti simili a quelli scelti';

  @override
  String get helpIsolateObjects => 'Nasconde tutto tranne gli oggetti scelti';

  @override
  String get helpLayiso => 'Mostra solo i layer degli oggetti scelti';

  @override
  String get helpLayuniso => 'Ripristina i layer nascosti o bloccati da LAYISO';

  @override
  String get helpLayoff => 'Disattiva i layer degli oggetti scelti';

  @override
  String get keywordSettings => 'Impostazioni';

  @override
  String get keywordOff => 'Disattiva';

  @override
  String promptSimilarBy(String properties) {
    return 'Stesso tipo e: $properties';
  }

  @override
  String get promptLayisoOthers => 'Altri layer';

  @override
  String get noteNothingHidden => 'Nessun oggetto nascosto';

  @override
  String get noteNoIsolatedLayers => 'Nessun layer da ripristinare';

  @override
  String get keywordLayer => 'Layer';

  @override
  String get keywordColor => 'Colore';

  @override
  String get keywordLinetype => 'Tipo di linea';

  @override
  String get keywordLineweight => 'Spessore di linea';

  @override
  String get keywordName => 'Nome';

  @override
  String get keywordLock => 'Blocca';

  @override
  String get commandDonut => 'Anello';

  @override
  String get helpSpline => 'Curva morbida per punti';

  @override
  String get helpXline => 'Linea di costruzione senza estremi';

  @override
  String get helpRay => 'Linea che parte da un punto e non finisce';

  @override
  String get helpDonut => 'Anello o disco pieno';

  @override
  String get helpList => 'Mostrare layer, posizione e dimensioni di oggetti';

  @override
  String get helpId => 'Mostrare le coordinate di un punto';

  @override
  String get helpCal => 'Eseguire un calcolo';

  @override
  String get promptExpression => 'Digitare un calcolo';

  @override
  String get keywordHorizontal => 'Orizzontale';

  @override
  String get keywordVertical => 'Verticale';

  @override
  String get keywordBisect => 'Bisettrice';

  @override
  String get keywordThrough => 'Punto di passaggio';

  @override
  String get keywordMethod => 'Metodo';

  @override
  String get keywordFitPoints => 'Adatta';

  @override
  String get keywordControl => 'Controllo';

  @override
  String get promptThroughPoint => 'Specificare punto di passaggio';

  @override
  String get promptXlineAngle => 'Immettere angolo della linea <0>';

  @override
  String get promptSelectLine => 'Selezionare una linea retta';

  @override
  String get promptAngleVertex => 'Specificare vertice dell\'angolo';

  @override
  String get promptAngleStart => 'Specificare punto iniziale dell\'angolo';

  @override
  String get promptAngleEnd => 'Specificare punto finale dell\'angolo';

  @override
  String get promptOffsetOrThrough =>
      'Specificare distanza di offset <Punto di passaggio>';

  @override
  String get noteNotALine => 'Quell\'oggetto non è una linea retta';

  @override
  String get promptSplineMethod =>
      'Disegnare per punti di adattamento o con vertici di controllo?';

  @override
  String get promptFirstControlPoint =>
      'Specificare primo vertice di controllo';

  @override
  String get promptNextControlPoint =>
      'Specificare vertice di controllo successivo';

  @override
  String get promptStartTangent =>
      'Specificare tangente iniziale (Enter per un\'estremità naturale)';

  @override
  String get promptEndTangent =>
      'Specificare tangente finale (Enter per un\'estremità naturale)';

  @override
  String promptDonutInner(String diameter) {
    return 'Specificare diametro interno <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Specificare diametro esterno <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Specificare centro dell\'anello (Enter per finire)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Oggetti: $countString, lunghezza totale $length';
  }

  @override
  String get helpDimradius => 'Raggio di un cerchio o arco';

  @override
  String get helpDimdiameter => 'Diametro di un cerchio o arco';

  @override
  String get helpDimangular => 'Angolo tra linee, di un arco o in un vertice';

  @override
  String get helpDimordinate => 'Coordinata X o Y di un punto';

  @override
  String get helpDimcontinue => 'Quote in serie a partire dall\'ultima';

  @override
  String get helpDimbaseline => 'Quote con la stessa origine dell\'ultima';

  @override
  String get keywordAligned => 'Allineata';

  @override
  String get keywordAngular => 'Angolare';

  @override
  String get keywordOrdinate => 'Coordinata';

  @override
  String get keywordContinue => 'Continua';

  @override
  String get keywordBaseline => 'Linea base';

  @override
  String get keywordSelect => 'Seleziona';

  @override
  String get keywordXdatum => 'Coordinata X';

  @override
  String get keywordYdatum => 'Coordinata Y';

  @override
  String get promptDimArc => 'Selezionare arco o cerchio';

  @override
  String get promptDimAngle =>
      'Selezionare arco, cerchio o linea (Invio per indicare un vertice)';

  @override
  String get promptDimSecondLine => 'Selezionare seconda linea';

  @override
  String get promptDimVertex => 'Specificare vertice dell\'angolo';

  @override
  String get promptDimAngleFirst =>
      'Specificare primo punto finale dell\'angolo';

  @override
  String get promptDimAngleSecond =>
      'Specificare secondo punto finale dell\'angolo';

  @override
  String get promptDimArcLocation =>
      'Specificare posizione dell\'arco di quota';

  @override
  String get promptDimFeature => 'Specificare il punto da quotare';

  @override
  String get promptDimLeaderEnd => 'Specificare punto finale della direttrice';

  @override
  String get promptDimSelect =>
      'Selezionare la quota da cui continuare, vicino all\'estremità da usare';

  @override
  String get noteDimArc => 'Selezionare un arco o un cerchio.';

  @override
  String get noteDimAngle => 'Selezionare un arco, un cerchio o una linea.';

  @override
  String get noteDimLine => 'Selezionare una linea.';

  @override
  String get noteDimParallel =>
      'Queste linee sono parallele, quindi non formano un angolo.';

  @override
  String get noteDimNone => 'Non c\'è ancora una quota da cui continuare.';

  @override
  String get noteDimContinue =>
      'Le quote di raggio e diametro non possono essere continuate.';

  @override
  String get commandPedit => 'Modifica polilinea';

  @override
  String get helpPedit =>
      'Modificare una polilinea: unire, larghezza, vertici, curve';

  @override
  String get keywordOpen => 'Apri';

  @override
  String get keywordDecurve => 'Raddrizza';

  @override
  String get keywordReverse => 'Inverti';

  @override
  String get keywordAddVertex => 'Aggiungi vertice';

  @override
  String get keywordRemoveVertex => 'Rimuovi vertice';

  @override
  String get keywordMultiple => 'Multiplo';

  @override
  String get promptPedit => 'Selezionare una polilinea, linea o arco';

  @override
  String get promptPeditOption =>
      'Scegliere cosa modificare (Enter per finire)';

  @override
  String get promptPeditWidth =>
      'Specificare nuova larghezza per tutti i segmenti';

  @override
  String get promptAddVertex =>
      'Fare clic sulla polilinea dove aggiungere un vertice (Enter per finire)';

  @override
  String get promptPlaceVertex => 'Specificare posizione del nuovo vertice';

  @override
  String get promptRemoveVertex =>
      'Fare clic su un vertice da rimuovere (Enter per finire)';

  @override
  String get notePeditUnsupported =>
      'Solo polilinee, linee e archi si possono modificare così';

  @override
  String get notePeditNoCurve => 'Una curva richiede almeno tre punti';

  @override
  String get noteVertexNeeded => 'La polilinea ha bisogno dei vertici rimasti';

  @override
  String get osnapTangent => 'Tangente';

  @override
  String get osnapNone => 'Nessuno';

  @override
  String noteNoSnap(String snap) {
    return 'Non trovato qui: $snap';
  }

  @override
  String get noteHeightIgnored => 'Il valore Z è stato ignorato';

  @override
  String get helpMspace => 'Lavora sul modello in una finestra del layout';

  @override
  String get helpPspace => 'Torna da una finestra al layout';

  @override
  String get noteNoViewport =>
      'Questo layout non ha finestre in cui lavorare. Disegnarne una con MVIEW.';

  @override
  String get freezeInViewport => 'Congela in questa finestra';

  @override
  String get thawInViewport => 'Scongela in questa finestra';

  @override
  String get keywordStyle => 'Stile';

  @override
  String get newLayout => 'Nuovo layout';

  @override
  String get copyLayout => 'Copia layout';

  @override
  String get renameLayout => 'Rinomina layout';

  @override
  String get deleteLayout => 'Elimina layout';

  @override
  String get pageSetup => 'Imposta pagina';

  @override
  String get layoutMenu => 'Opzioni layout';

  @override
  String get layoutNameTaken => 'Esiste già un layout con questo nome';

  @override
  String get layoutNameInvalid =>
      'Un nome non può superare 255 caratteri né contenere < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Nuvola di revisione';

  @override
  String get commandOverkill => 'Rimuovi duplicati';

  @override
  String get commandPurge => 'Elimina';

  @override
  String get helpCloud => 'Nuvola di revisione attorno a una modifica';

  @override
  String get helpOverkill => 'Rimuovere oggetti duplicati e sovrapposti';

  @override
  String get helpPurge => 'Rimuovere blocchi, layer e stili non usati';

  @override
  String get keywordArcLength => 'Lunghezza arco';

  @override
  String get keywordRectangular => 'Rettangolare';

  @override
  String get keywordPolygonal => 'Poligonale';

  @override
  String get keywordBlocks => 'Blocchi';

  @override
  String get keywordLayers => 'Layer';

  @override
  String get keywordLinetypes => 'Tipi di linea';

  @override
  String get keywordTextStyles => 'Stili di testo';

  @override
  String get keywordDimStyles => 'Stili di quota';

  @override
  String promptCloudArc(String length) {
    return 'Specificare lunghezza arco <$length>';
  }

  @override
  String get promptCloudObject =>
      'Selezionare l\'oggetto da trasformare in nuvola';

  @override
  String get promptPurge => 'Scegliere cosa rimuovere (Enter per finire)';

  @override
  String get noteCloudUnsupported =>
      'Quell\'oggetto non può diventare una nuvola';

  @override
  String get noteNoDuplicates => 'Nessun oggetto duplicato o sovrapposto';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicati rimossi: $duplicatesString, uniti ad altri: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Niente di inutilizzato da rimuovere';

  @override
  String noteUnused(String list) {
    return 'Non usati: $list';
  }

  @override
  String notePurged(String list) {
    return 'Rimossi: $list';
  }

  @override
  String get promptBlocksAlong => 'Allineare i blocchi all\'oggetto? <Sì>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blocchi aggiunti: $countString';
  }

  @override
  String get commandClipViewport => 'Ritaglia finestra';

  @override
  String get helpVpclip => 'Ritaglia una finestra con un\'altra forma';

  @override
  String get promptViewport => 'Seleziona una finestra';

  @override
  String get promptViewportShape =>
      'Seleziona un oggetto chiuso come bordo della finestra';

  @override
  String get noteViewportShape =>
      'Una finestra può essere ritagliata con una polilinea chiusa, un cerchio, un\'ellisse o una spline chiusa che giace piana sul foglio.';

  @override
  String get keywordDelete => 'Elimina';

  @override
  String get promptLeaderStart => 'Specificare cosa indica la freccia';

  @override
  String get promptLeaderNext =>
      'Specificare punto successivo (Invio per scrivere la nota)';

  @override
  String get promptLeaderText => 'Immettere la nota (Invio per nessuna)';

  @override
  String get helpLeader => 'Freccia con una nota';

  @override
  String get promptPolyline2d => 'Selezionare una polilinea 2D';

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

    return 'Angoli modificati: $doneString, lasciati invariati: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER funziona con le linee e con due segmenti della stessa polilinea 2D.';

  @override
  String get keywordArea => 'Area';

  @override
  String get keywordDimensions => 'Dimensioni';

  @override
  String promptLineWidth(String width) {
    return 'Specificare larghezza linea <$width>';
  }

  @override
  String get promptRectArea => 'Digitare l\'area del rettangolo';

  @override
  String get promptRectWidth => 'Specificare la larghezza del rettangolo';

  @override
  String get promptRectHeight => 'Specificare l\'altezza del rettangolo';

  @override
  String get promptRectSide =>
      'Fare clic sul lato dell\'angolo in cui va il rettangolo';

  @override
  String get keywordTwoTangents => '2 tangenti, raggio';

  @override
  String get keywordThreeTangents => '3 tangenti';

  @override
  String get promptTangentFirst =>
      'Selezionare il primo oggetto toccato dal cerchio';

  @override
  String get promptTangentSecond =>
      'Selezionare il secondo oggetto toccato dal cerchio';

  @override
  String get promptTangentThird =>
      'Selezionare il terzo oggetto toccato dal cerchio';

  @override
  String promptTangentRadius(String radius) {
    return 'Specificare raggio del cerchio <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Un cerchio può toccare linee, archi, cerchi e polilinee 2D.';

  @override
  String get noteNoTangentCircle =>
      'Nessun cerchio di questo tipo tocca questi oggetti.';

  @override
  String get commandExtrude => 'Estrudi';

  @override
  String get commandRevolve => 'Rivoluzione';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Creare un solido sollevando un contorno';

  @override
  String get helpRevolve =>
      'Creare un solido ruotando un contorno attorno a un asse';

  @override
  String get helpSweep =>
      'Creare un solido portando un contorno lungo un percorso';

  @override
  String get helpLoft => 'Creare un solido tra contorni sovrapposti';

  @override
  String get keywordTaper => 'Rastremazione';

  @override
  String promptExtrudeHeight(String height) {
    return 'Specificare altezza di estrusione <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Specificare angolo di rastremazione <$angle>';
  }

  @override
  String get promptAxisStart => 'Specificare inizio dell\'asse';

  @override
  String get promptAxisEnd => 'Specificare fine dell\'asse';

  @override
  String get promptAxisObject => 'Selezionare una linea come asse';

  @override
  String promptRevolveAngle(String angle) {
    return 'Specificare angolo di rivoluzione <$angle>';
  }

  @override
  String get promptSweepPath => 'Selezionare il percorso da seguire';

  @override
  String get notePathUnsupported =>
      'Un percorso può essere una linea, una curva, un’elica o una polilinea 2D. Le polilinee 3D e le linee inclinate non funzionano ancora.';

  @override
  String get promptLoftSection =>
      'Selezionare contorni chiusi dal basso verso l\'alto (Invio per terminare)';

  @override
  String get promptLoftTip => 'Specificare il punto in cui termina il solido';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Specificare altezza del contorno $number sopra il precedente <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Serve un contorno chiuso: un cerchio, una polilinea chiusa o linee e archi che si toccano.';

  @override
  String noteSolidFailed(String reason) {
    return 'Impossibile creare il solido: $reason';
  }

  @override
  String get commandUnion => 'Unione';

  @override
  String get commandSubtract => 'Sottrazione';

  @override
  String get commandIntersect => 'Intersezione';

  @override
  String get helpUnion => 'Unire più solidi in uno';

  @override
  String get helpSubtract => 'Sottrarre solidi da altri';

  @override
  String get helpIntersect => 'Mantenere solo ciò che i solidi hanno in comune';

  @override
  String get promptSolidsToCombine =>
      'Selezionare i solidi da combinare (Invio per terminare)';

  @override
  String get promptSolidsToCutAway =>
      'Selezionare i solidi da sottrarre (Invio per terminare)';

  @override
  String get noteNeedsSolids => 'Non sono stati selezionati abbastanza solidi.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Esclusi: $countString. Non si possono combinare lamiere, parti specchiate o stirate e altri oggetti.';
  }

  @override
  String get noteSeenFromEdge =>
      'Ruotare un po\' la vista: il piano di disegno è visto di taglio';

  @override
  String get showAllLayers => 'Mostra tutti i layer';

  @override
  String get hideAllLayers => 'Nascondi tutti i layer';

  @override
  String get promptPartsToCutFrom =>
      'Selezionare i solidi o una parte in lamiera da cui sottrarre (Invio per terminare)';

  @override
  String get noteSheetAlone =>
      'La lamiera si taglia una parte alla volta. Le altre parti sono state escluse.';

  @override
  String get commandScanAlign => 'Allinea scansione';

  @override
  String get helpScanAlign =>
      'Mettere una scansione 3D in piano, in squadra e a zero';

  @override
  String get promptScanLevel =>
      'Fare clic sul pavimento o su un’altra superficie da mettere in piano, o premere Invio per saltare';

  @override
  String get promptScanSquare =>
      'Fare clic su una parete o un lato da mettere in squadra con X e Y, o premere Invio per saltare';

  @override
  String get promptScanZero =>
      'Fare clic sul punto da portare a X 0, Y 0, o premere Invio per terminare';

  @override
  String get promptScanLooking => 'Ricerca del pavimento e delle pareti…';

  @override
  String get keywordAutomatic => 'Automatico';

  @override
  String get noteNeedsScan => 'Fare clic su una scansione 3D, nella vista 3D';

  @override
  String get noteScanNotFlat =>
      'Nessuna superficie piana trovata in quel punto';

  @override
  String get noteScanNotUpright =>
      'Questa è orizzontale. Fare clic su qualcosa di verticale.';

  @override
  String measureGap(String length) {
    return 'Tra le superfici $length';
  }

  @override
  String get helpMove3d =>
      'Spostare oggetti in qualsiasi direzione, anche in alto e in basso';

  @override
  String get helpRotate3d =>
      'Ruotare oggetti attorno a un asse passante per un punto';

  @override
  String get helpRotateAxis =>
      'Ruotare oggetti attorno a una retta qualsiasi nello spazio';

  @override
  String get helpScale3d => 'Scalare oggetti rispetto a un punto nello spazio';

  @override
  String get helpMirror3d => 'Specchiare oggetti rispetto a un piano qualsiasi';

  @override
  String get helpArray3d =>
      'Copiare oggetti in righe, colonne e livelli, o attorno a un asse';

  @override
  String get promptAxisThrough => 'Specificare un punto sull\'asse';

  @override
  String get promptAxisCurve => 'Selezionare una linea, un cerchio o un arco';

  @override
  String get promptAxisDirection => 'Specificare la direzione dell\'asse';

  @override
  String get promptAngleOrStart =>
      'Specificare angolo di rotazione o punto iniziale';

  @override
  String get promptPlaneFirst =>
      'Specificare primo punto sul piano di simmetria';

  @override
  String get promptPlaneSecond =>
      'Specificare secondo punto sul piano di simmetria';

  @override
  String get promptPlaneThird =>
      'Specificare terzo punto sul piano di simmetria';

  @override
  String get promptPlaneThrough => 'Specificare un punto sul piano';

  @override
  String get promptPlaneFacing =>
      'Specificare un punto verso cui è rivolto il piano';

  @override
  String get promptPlaneObject =>
      'Selezionare un cerchio, un arco, una polilinea piana o una faccia';

  @override
  String get promptArrayType => 'Specificare il tipo di serie';

  @override
  String get promptArrayLevels => 'Immettere numero di livelli <1>';

  @override
  String get promptArrayLevelGap => 'Specificare la distanza tra i livelli';

  @override
  String get promptArrayTurn => 'Ruotare le copie?';

  @override
  String get noteNoAxis => 'L\'oggetto non ha un asse';

  @override
  String get noteNoPlane => 'L\'oggetto non è piano';

  @override
  String get keywordXaxis => 'Asse X';

  @override
  String get keywordYaxis => 'Asse Y';

  @override
  String get keywordZaxis => 'Asse Z';

  @override
  String get keywordFree => 'Libero';

  @override
  String get keywordView => 'Vista';

  @override
  String get keywordPolar => 'Polare';

  @override
  String get commandScanSlice => 'Taglia scansione';

  @override
  String get helpScanSlice =>
      'Tagliare una scansione 3D in linee, archi e cerchi';

  @override
  String get promptScanSlice =>
      'Fare clic sulla scansione all’altezza del taglio, o digitare l’altezza';

  @override
  String get promptScanSliceFrom =>
      'Fare clic su un punto per cui passa il taglio verticale';

  @override
  String get promptScanSliceTo =>
      'Fare clic su un secondo punto per il taglio verticale';

  @override
  String get promptScanThickness =>
      'Digitare lo spessore della fetta di punti, o premere Invio per automatico';

  @override
  String get promptScanCutting => 'Ricerca di linee e archi…';

  @override
  String get keywordUpright => 'Verticale';

  @override
  String get keywordLevel => 'Orizzontale';

  @override
  String get keywordThickness => 'Spessore';

  @override
  String get noteScanNothingCut =>
      'Nessuna linea trovata in quel punto. Provare un’altra altezza o posizione.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count contorni disegnati',
      one: '1 contorno disegnato',
    );
    return '$_temp0 sul layer Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'I pezzi in lamiera non vengono scalati: modificarne invece le misure';

  @override
  String get noteDimUnsure =>
      'Da questa vista non si può sapere la misura reale tra questi punti, quindi la quota mostra un punto interrogativo rosso. Scegli punti sui bordi del pezzo o una vista che lo mostri di fronte.';

  @override
  String get noteDimAtAngle =>
      'Questa vista è inclinata, quindi la misura è quella sul foglio. Scegli entrambi i punti su spigoli del modello per la misura reale.';

  @override
  String get commandHelix => 'Elica';

  @override
  String get helpHelix =>
      'Disegna un’elica lungo cui estrudere una molla o una filettatura';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Specifica il raggio superiore <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Specifica il diametro superiore <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Specifica l’altezza dell’elica <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Specifica il numero di giri <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Specifica l’altezza di ogni giro <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Un’elica può avere fino a 500 giri.';

  @override
  String get keywordTurns => 'Giri';

  @override
  String get keywordPitch => 'Passo';

  @override
  String get keywordLeftHand => 'Sinistrorsa';

  @override
  String get keywordRightHand => 'Destrorsa';

  @override
  String get noteFitsRefuse =>
      'Gli accoppiamenti non lo consentono: nulla è stato spostato';

  @override
  String get noteFitsShort =>
      'Gli accoppiamenti non gli hanno permesso di arrivare fin lì';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pezzi accoppiati spostati insieme: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pezzi che hanno perso gli accoppiamenti: $countString';
  }

  @override
  String get commandViewportSettings => 'Impostazioni finestra';

  @override
  String get helpVpset => 'Nome, scala, vista e blocco di una finestra';

  @override
  String get promptViewportSetting => 'Cosa modificare';

  @override
  String get promptViewportName => 'Nome della finestra';

  @override
  String get promptViewportScale => 'Scala, ad esempio 1:50';

  @override
  String get promptViewportView => 'Da dove guardare';

  @override
  String get noteViewportLocked =>
      'La finestra è bloccata. Sbloccala per cambiarne la scala o la vista.';

  @override
  String get keywordOn => 'Attiva';

  @override
  String get keywordUnlock => 'Sblocca';

  @override
  String get viewCurrent => 'Vista 3D corrente';

  @override
  String get viewTop => 'Alto';

  @override
  String get viewBottom => 'Basso';

  @override
  String get viewFront => 'Fronte';

  @override
  String get viewBack => 'Retro';

  @override
  String get viewLeft => 'Sinistra';

  @override
  String get viewRight => 'Destra';

  @override
  String get viewSouthwest => 'Isometrica sud-ovest';

  @override
  String get viewSoutheast => 'Isometrica sud-est';

  @override
  String get viewNortheast => 'Isometrica nord-est';

  @override
  String get viewNorthwest => 'Isometrica nord-ovest';

  @override
  String get commandViewBase => 'Vista 2D';

  @override
  String get commandViewProj => 'Vista proiettata';

  @override
  String get commandFlatshot => 'Linee piatte';

  @override
  String get helpViewBase => 'Disegna parti 3D da un lato, poi i lati accanto';

  @override
  String get helpViewProj => 'Disegna i lati accanto a una vista 2D';

  @override
  String get helpFlatshot =>
      'Disegna le parti 3D come si vedono ora, in linee semplici';

  @override
  String get promptSelectParts =>
      'Selezionare parti 3D o premere Invio per tutto il modello';

  @override
  String get promptViewSide => 'Scegliere il lato da guardare';

  @override
  String promptViewScale(String scale) {
    return 'Specificare la scala della vista, ad esempio 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Selezionare una vista 2D';

  @override
  String get promptViewPosition => 'Specificare la posizione della vista';

  @override
  String get promptProjectedView =>
      'Specificare la posizione di una vista proiettata o premere Invio per terminare';

  @override
  String get noteNoParts => 'Non ci sono parti 3D da disegnare';

  @override
  String get noteHiddenLinesOn => 'Le linee nascoste saranno visibili';

  @override
  String get noteHiddenLinesOff => 'Le linee nascoste non saranno visibili';

  @override
  String get noteTangentLinesOn => 'Le linee tangenti saranno visibili';

  @override
  String get noteTangentLinesOff => 'Le linee tangenti non saranno visibili';

  @override
  String noteNotAScale(String text) {
    return '$text non è una scala';
  }

  @override
  String get keywordOrientation => 'Orientamento';

  @override
  String get keywordHidden => 'Linee nascoste';

  @override
  String get keywordTangent => 'Linee tangenti';

  @override
  String get keywordThirdAngle => 'Terzo diedro';

  @override
  String get keywordFirstAngle => 'Primo diedro';

  @override
  String get keywordSwIso => 'Isometrica sud-ovest';

  @override
  String get keywordSeIso => 'Isometrica sud-est';

  @override
  String get keywordNeIso => 'Isometrica nord-est';

  @override
  String get keywordNwIso => 'Isometrica nord-ovest';

  @override
  String get promptExtrudeFrom =>
      'Specifica un punto, poi di quanto si sposta di lato l’altra estremità';

  @override
  String get promptExtrudeTo =>
      'Specifica dove va l’altra estremità da quel punto';

  @override
  String get promptExtrudePath =>
      'Seleziona una linea inclinata o una curva da seguire';

  @override
  String get keywordPath => 'Percorso';

  @override
  String get keywordSmooth => 'Liscio';

  @override
  String get keywordStraight => 'Dritto';

  @override
  String get keywordNormal => 'Estremità perpendicolari';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count quote dei layout non corrispondono più al modello. Sono segnate in rosso: trascina le loro estremità al posto giusto.',
      one: '1 quota di un layout non corrisponde più al modello. È segnata in rosso: trascina le sue estremità al posto giusto.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Vista in sezione';

  @override
  String get helpViewSection =>
      'Taglia le parti lungo una linea su una vista 2D';

  @override
  String get promptSectionStart => 'Specificare l’inizio della linea di taglio';

  @override
  String get promptSectionNext =>
      'Specificare il punto successivo della linea di taglio';

  @override
  String get promptSectionMiddle =>
      'Specificare dove finisce il taglio, al centro delle parti';

  @override
  String get promptSectionPosition =>
      'Specificare la posizione della vista in sezione';

  @override
  String get keywordFullSection => 'Sezione completa';

  @override
  String get keywordHalfSection => 'Semisezione';

  @override
  String get keywordSteppedSection => 'Sezione a gradini';

  @override
  String get commandScanFit => 'Adatta parte alla scansione';

  @override
  String get helpScanFit =>
      'Adattare una parte in lamiera modificabile alla sua scansione 3D';

  @override
  String get commandScanCompare => 'Confronta scansione con parti';

  @override
  String get helpScanCompare =>
      'Mostrare a colori quanto una scansione 3D dista dalle parti';

  @override
  String get keywordRound => 'Arrotonda';

  @override
  String get keywordOtherside => 'Altro lato';

  @override
  String promptScanFit(String size) {
    return 'Premere Invio per adattare una parte in lamiera alla scansione, con misure arrotondate a $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Fare clic sulla scansione a cui adattare una parte in lamiera, con misure arrotondate a $size';
  }

  @override
  String get promptScanFitRound =>
      'Digitare a quanto arrotondare le misure, o 0 per lasciarle come misurate';

  @override
  String get promptScanFitThickness =>
      'Digitare lo spessore della lamiera, o premere Invio per misurarlo';

  @override
  String get promptScanFitting => 'Ricerca di facce piane, pieghe e fori…';

  @override
  String get promptScanComparing =>
      'Misura della distanza dalla scansione alle parti…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Lamiera spessa $thickness (misurato $measured), pieghe: $bends, fori: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Lamiera spessa $thickness, pieghe: $bends, fori: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Metà della scansione è entro $half dalla parte, il 95% entro $most';
  }

  @override
  String get noteScanUnproven =>
      'Non ancora provato su scansioni reali. Controllare le misure sulla parte reale prima di produrre qualcosa.';

  @override
  String get noteScanSideUnknown =>
      'La scansione non mostra da che lato è il materiale. Se è sbagliato, annullare e usare «Altro lato».';

  @override
  String get noteScanOtherSideOn =>
      'Il materiale va sull\'altro lato della scansione';

  @override
  String get noteScanOtherSideOff =>
      'Il materiale va sul lato probabile della scansione';

  @override
  String noteScanLeftOut(int count) {
    return 'Pezzi piani esclusi perché non è stata trovata una piega che li unisca: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Lacune della scansione riempite: $count. Controllare che nessuna sia un foro.';
  }

  @override
  String get noteScanFewEdges =>
      'I bordi della lamiera sono appena nella scansione, quindi il contorno è meno sicuro';

  @override
  String get noteScanOneSide =>
      'Solo un lato della lamiera è nella scansione, quindi lo spessore non può essere misurato';

  @override
  String get noteScanNoSheet => 'Nessuna lamiera piana trovata nella scansione';

  @override
  String get noteScanNoFit =>
      'Nessuna parte in lamiera si adatta alla scansione';

  @override
  String get noteScanNoPart => 'Nessuna parte è vicina alla scansione';

  @override
  String get scanLegendInside => 'Dentro';

  @override
  String get scanLegendOutside => 'Fuori';

  @override
  String get scanLegendFar => 'Il grigio non è vicino a una parte';

  @override
  String get commandViewEdit => 'Modifica vista';

  @override
  String get helpViewEdit => 'Cambia le linee e la scala delle viste 2D';

  @override
  String get promptSelectViews => 'Selezionare viste 2D';

  @override
  String get promptEditView =>
      'Scegliere cosa cambiare o premere Invio per terminare';

  @override
  String get noteNoViews =>
      'Tra questi oggetti non c’è alcuna vista 2D di parti 3D';

  @override
  String get noteCenterLinesOn => 'Gli assi saranno visibili';

  @override
  String get noteCenterLinesOff => 'Gli assi non saranno visibili';

  @override
  String get keywordCenterLines => 'Assi';

  @override
  String get commandFourViews => 'Quattro viste';

  @override
  String get helpVports =>
      'Viste frontale, dall\'alto, laterale e d\'angolo del modello in un layout';

  @override
  String promptFourViews(String projection) {
    return 'Primo angolo per le quattro viste ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Non c\'è nulla da mostrare nel modello, o non c\'è spazio per le viste.';

  @override
  String get commandAlignViewport => 'Allinea finestre';

  @override
  String get helpVpalign => 'Allinea ciò che mostra una finestra con un\'altra';

  @override
  String get promptAlignViewportTo => 'Finestra con cui allineare';

  @override
  String get promptAlignViewport => 'Finestra da allineare';

  @override
  String get noteViewportsNotInLine =>
      'Queste due viste non hanno una direzione in comune su cui allinearle.';

  @override
  String get selectLayerObjects => 'Seleziona i suoi oggetti';

  @override
  String get zoomToLayer => 'Zoom sul layer';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Qui non c’è nulla da mostrare o selezionare sul layer $layer.';
  }

  @override
  String get commandLayerCurrent => 'Imposta layer corrente';

  @override
  String get commandToCurrentLayer => 'Sposta nel layer corrente';

  @override
  String get commandThawLayers => 'Scongela tutti i layer';

  @override
  String get commandTurnOnLayers => 'Attiva tutti i layer';

  @override
  String get promptLayerObject => 'Selezionare un oggetto sul layer';

  @override
  String noteCurrentLayer(String name) {
    return 'Layer corrente: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'Il layer corrente non può essere congelato';

  @override
  String get commandViewportLayers => 'Layer della finestra';

  @override
  String get helpVplayer => 'Nascondi o ricolora i layer in una sola finestra';

  @override
  String get promptViewportLayers =>
      'Fai clic su un oggetto del layer o digita i nomi dei layer';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in questa finestra';
  }

  @override
  String get promptLayerColor =>
      'Numero del colore (da 1 a 255) o rosso,verde,blu';

  @override
  String noteNoSuchLayer(String name) {
    return 'Nessun layer si chiama $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name non è un colore';
  }

  @override
  String get keywordReset => 'Reimposta';

  @override
  String onlyInViewport(String viewport) {
    return 'Solo in $viewport';
  }

  @override
  String get colorInViewport => 'Colore in questa finestra';

  @override
  String get colorAsLayer => 'Come il layer';

  @override
  String get undoRenameBlock => 'Rinomina blocco';

  @override
  String get undoDeleteBlock => 'Elimina blocco';

  @override
  String get selectBlockCopies => 'Seleziona le sue copie';

  @override
  String get zoomToBlockCopies => 'Zoom sulle sue copie';

  @override
  String noteBlockNotHere(String name) {
    return 'Il blocco \"$name\" non ha qui copie da mostrare o selezionare.';
  }

  @override
  String get commandViewDetail => 'Vista di dettaglio';

  @override
  String get helpViewDetail =>
      'Disegna una parte di una vista 2D in scala maggiore';

  @override
  String get promptDetailCenter => 'Specificare il centro del dettaglio';

  @override
  String get promptDetailRadius => 'Specificare il raggio del dettaglio';

  @override
  String get promptDetailPosition =>
      'Specificare la posizione della vista di dettaglio';

  @override
  String get commandViewBreak => 'Vista interrotta';

  @override
  String get helpViewBreak =>
      'Omettere la parte centrale di una vista 2D lunga';

  @override
  String get promptBreakStart => 'Specificare l’inizio dell’interruzione';

  @override
  String get promptBreakEnd => 'Specificare la fine dell’interruzione';

  @override
  String get noteBreakTooShort =>
      'L’interruzione è troppo corta per omettere qualcosa';

  @override
  String get keywordRestoreView => 'Ripristina';

  @override
  String get commandViewUpdate => 'Aggiorna viste';

  @override
  String get helpViewUpdate =>
      'Ridisegna le viste 2D dopo la modifica delle parti';

  @override
  String get promptUpdateViews =>
      'Selezionare viste 2D o premere Invio per tutte';

  @override
  String get noteViewsUpdated => 'Le viste sono aggiornate';

  @override
  String get noteViewsKept =>
      'Le viste di parti che non esistono più sono rimaste com’erano. Le altre sono aggiornate.';

  @override
  String get commandRuledShell => 'Guscio rigato';

  @override
  String get helpRuledShell =>
      'Piegare una lamiera tra due contorni, come per un condotto';

  @override
  String get keywordInside => 'Interno';

  @override
  String get keywordOutside => 'Esterno';

  @override
  String get promptRuledLower =>
      'Selezionare il contorno inferiore, chiuso o aperto';

  @override
  String get promptRuledUpper => 'Selezionare il contorno superiore';

  @override
  String promptRuledHeight(String distance) {
    return 'Specificare altezza del contorno superiore sopra quello inferiore <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Specificare spessore della lamiera <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Specificare raggio di piega interno <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Scegliere un cerchio, un arco o una polilinea senza curve libere.';

  @override
  String get noteRuledMixed =>
      'I due contorni devono essere entrambi chiusi o entrambi aperti.';

  @override
  String get commandXattach => 'Attacca disegno';

  @override
  String get commandXref => 'Riferimento esterno';

  @override
  String get helpXref =>
      'Ricaricare, distaccare o unire un riferimento esterno';

  @override
  String promptXrefPlace(String name) {
    return 'Specificare la posizione di $name';
  }

  @override
  String get promptXrefName => 'Immettere il nome del riferimento';

  @override
  String promptXrefAction(String name) {
    return 'Cosa fare con $name?';
  }

  @override
  String get noteNoXrefs => 'Questo disegno non mostra altri file.';

  @override
  String noteXrefNotRead(String name) {
    return 'Il file di $name non è stato letto.';
  }

  @override
  String get keywordReload => 'Ricarica';

  @override
  String get keywordDetach => 'Distacca';

  @override
  String get keywordBind => 'Unisci';

  @override
  String get noteSheetJoinAlone =>
      'I solidi si uniscono a una sola parte in lamiera alla volta. Le altre parti sono state escluse.';

  @override
  String get commandPull => 'Spingi e tira';

  @override
  String get helpPull =>
      'Tira fuori una faccia piana di un solido o spingila dentro';

  @override
  String get promptPullFace => 'Seleziona una faccia piana di un solido';

  @override
  String get promptPullDistance =>
      'Specifica di quanto tirare la faccia, sotto zero per spingerla';

  @override
  String get notePullFlat =>
      'Si possono tirare solo le facce piane dei solidi.';

  @override
  String get notePullSheet =>
      'Le facce delle parti in lamiera non si possono tirare. Modifica invece la lunghezza delle flange.';

  @override
  String get notePullLinked =>
      'Questa parte appartiene a un altro file. Modificala lì.';

  @override
  String get notePullNone => 'In quel punto non c’è nessun solido.';

  @override
  String get commandCutView => 'Vista tagliata';

  @override
  String get helpCutView =>
      'Taglia la vista 3D con un piano per guardare all’interno';

  @override
  String get promptCutFace =>
      'Fai clic su una faccia per tagliare lungo di essa, o dentro un foro per tagliarlo a metà';

  @override
  String get promptCutAt => 'Fai clic o digita dove tagliare';

  @override
  String get noteCutNothing => 'Non c’è nulla in 3D da tagliare.';

  @override
  String get keywordFlip => 'Inverti';

  @override
  String get commandShell => 'Svuota';

  @override
  String get helpShell => 'Svuota un solido lasciando aperte alcune facce';

  @override
  String get promptShellFaces =>
      'Fai clic sulle facce di un solido da lasciare aperte';

  @override
  String promptShellWall(String thickness) {
    return 'Fai clic su altre facce da lasciare aperte, o digita lo spessore delle pareti, sotto zero per pareti esterne <$thickness>';
  }

  @override
  String get noteShellOther =>
      'Tutte le facce devono essere dello stesso solido.';

  @override
  String get noteShellSheet =>
      'Le parti in lamiera non possono essere svuotate.';

  @override
  String get keywordClosed => 'Chiuso';

  @override
  String get commandMaterial => 'Materiale';

  @override
  String get helpMaterial =>
      'Indica di cosa sono fatte le parti, per aspetto e peso';

  @override
  String get promptMaterialParts => 'Seleziona le parti';

  @override
  String promptMaterialNow(String material) {
    return 'Scegli un materiale, ora $material';
  }

  @override
  String get promptMaterial => 'Scegli un materiale';

  @override
  String get promptMaterialName => 'Digita il nome del materiale';

  @override
  String promptMaterialDensity(String density) {
    return 'Digita la densità in g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Scegli la lucentezza della superficie';

  @override
  String get noteMaterialNone =>
      'Nessuno di questi è una parte che può avere un materiale.';

  @override
  String get noteMaterialDensity => 'La densità deve essere maggiore di zero.';

  @override
  String noteMaterialMass(String mass) {
    return 'Peso: $mass kg';
  }

  @override
  String get keywordOther => 'Altro';

  @override
  String get keywordNone => 'Nessuno';

  @override
  String get keywordFinish => 'Finitura';

  @override
  String get materialSteel => 'Acciaio';

  @override
  String get materialStainless => 'Acciaio inox';

  @override
  String get materialGalvanized => 'Acciaio zincato';

  @override
  String get materialPainted => 'Acciaio verniciato';

  @override
  String get materialAluminum => 'Alluminio';

  @override
  String get materialBrass => 'Ottone';

  @override
  String get materialCopper => 'Rame';

  @override
  String get materialPlastic => 'Plastica';

  @override
  String get materialRubber => 'Gomma';

  @override
  String get materialWood => 'Legno';

  @override
  String get finishPlain => 'Semplice';

  @override
  String get finishMatte => 'Opaco';

  @override
  String get finishGlossy => 'Lucido';

  @override
  String get finishBrushed => 'Spazzolato';

  @override
  String get finishPolished => 'Lucidato a specchio';

  @override
  String get commandLight => 'Luce';

  @override
  String get helpLight => 'Scegli da dove viene la luce nella vista 3D';

  @override
  String get promptLight => 'Fai clic da dove viene la luce';

  @override
  String promptLightSide(String angle) {
    return 'Digita quanto viene da destra, in gradi, negativo per la sinistra <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Digita la direzione in pianta, in gradi da X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Digita quanto viene dall’alto, in gradi <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Digita la luminosità in percentuale <$percent>';
  }

  @override
  String get noteLightNoView => 'Prima ruota il disegno in 3D.';

  @override
  String get noteLightBrightness =>
      'La luminosità deve essere tra il 20 e il 300 per cento.';

  @override
  String get keywordBrightness => 'Luminosità';

  @override
  String get keywordViewer => 'Osservatore';

  @override
  String get keywordModel => 'Modello';
}
