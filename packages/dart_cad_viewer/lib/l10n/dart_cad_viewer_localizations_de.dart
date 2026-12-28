// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class DartCadViewerLocalizationsDe extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get cancel => 'Abbrechen';

  @override
  String get create => 'Erstellen';

  @override
  String get clear => 'Leeren';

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
  String get newLayer => 'Neuer Layer';

  @override
  String get layersShowAll => 'Alle';

  @override
  String get layersShowNone => 'Keine';

  @override
  String get layersFilterHint => 'Layer filtern';

  @override
  String get noLayers => 'Keine Layer';

  @override
  String get noLayersMatch => 'Keine passenden Layer';

  @override
  String get layerNameLabel => 'Name';

  @override
  String get layerNameEmpty => 'Namen eingeben';

  @override
  String get layerNameTaken => 'Ein Layer mit diesem Namen existiert';

  @override
  String get currentLayerTooltip => 'Aktueller Layer: für neue Objekte';

  @override
  String get lockedLayerTooltip => 'Gesperrt: nicht wählbar';

  @override
  String get showOnlyThisLayer => 'Nur diesen Layer anzeigen';

  @override
  String get makeLayerCurrent => 'Aktuell setzen';

  @override
  String get lockLayer => 'Sperren';

  @override
  String get unlockLayer => 'Entsperren';

  @override
  String get layerColor => 'Farbe';

  @override
  String get layerOptions => 'Layer-Optionen';

  @override
  String get undoLayerColor => 'Layerfarbe';

  @override
  String get undoLockLayer => 'Layer sperren';

  @override
  String get undoUnlockLayer => 'Layer entsperren';

  @override
  String get freezeLayer => 'Frieren';

  @override
  String get thawLayer => 'Tauen';

  @override
  String get renameLayer => 'Umbenennen';

  @override
  String get deleteLayer => 'Löschen';

  @override
  String get deleteLayerBlocked =>
      'Layer 0, der aktuelle Layer und verwendete Layer können nicht gelöscht werden';

  @override
  String get frozenLayerTooltip =>
      'Gefroren: ausgeblendet, samt den darauf platzierten Blöcken';

  @override
  String get undoFreezeLayer => 'Layer frieren';

  @override
  String get undoThawLayer => 'Layer tauen';

  @override
  String get undoRenameLayer => 'Layer umbenennen';

  @override
  String get undoDeleteLayer => 'Layer löschen';

  @override
  String get undoLayerVisibility => 'Layersichtbarkeit';

  @override
  String get colorByLayer => 'VonLayer';

  @override
  String get colorByBlock => 'VonBlock';

  @override
  String get colorRed => 'Rot';

  @override
  String get colorYellow => 'Gelb';

  @override
  String get colorGreen => 'Grün';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorBlue => 'Blau';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Weiß';

  @override
  String get colorGray => 'Grau';

  @override
  String get colorLightGray => 'Hellgrau';

  @override
  String get linetypeContinuous => 'Durchgehend';

  @override
  String get lineweightDefault => 'Vorgabe';

  @override
  String get modelSpace => 'Modell';

  @override
  String blockSpace(String name) {
    return 'Block: $name';
  }

  @override
  String get formatUnknown => 'Unbekannt';

  @override
  String get osnapEndpoint => 'Endpunkt';

  @override
  String get osnapMidpoint => 'Mittelpunkt';

  @override
  String get osnapCenter => 'Zentrum';

  @override
  String get osnapQuadrant => 'Quadrant';

  @override
  String get osnapNode => 'Knoten';

  @override
  String get osnapInsertion => 'Einfügepunkt';

  @override
  String get osnapIntersection => 'Schnittpunkt';

  @override
  String get osnapPerpendicular => 'Lot';

  @override
  String get osnapNearest => 'Nächster';

  @override
  String polarReadout(String angle) {
    return 'Polar $angle°';
  }

  @override
  String get entityLine => 'Linie';

  @override
  String get entityPoint => 'Punkt';

  @override
  String get entityCircle => 'Kreis';

  @override
  String get entityArc => 'Bogen';

  @override
  String get entityEllipse => 'Ellipse';

  @override
  String get entityPolyline => 'Polylinie';

  @override
  String get entity3dPolyline => '3D-Polylinie';

  @override
  String get entitySolid => '2D-Volumenkörper';

  @override
  String get entity3dFace => '3D-Fläche';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Text';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Bemaßung';

  @override
  String get entityBlockReference => 'Blockreferenz';

  @override
  String get entityViewport => 'Ansichtsfenster';

  @override
  String get entityHatch => 'Schraffur';

  @override
  String get entityLeader => 'Führung';

  @override
  String get entityImage => 'Bild';

  @override
  String get entityWipeout => 'Abdeckung';

  @override
  String get entityMultiline => 'Multilinie';

  @override
  String get entityConstructionLine => 'Konstruktionslinie';

  @override
  String get entityRay => 'Strahl';

  @override
  String get entityTolerance => 'Toleranz';

  @override
  String get entityAttributeDefinition => 'Attributdefinition';

  @override
  String get commandLine => 'Linie';

  @override
  String get commandPolyline => 'Polylinie';

  @override
  String get commandCircle => 'Kreis';

  @override
  String get commandArc => 'Bogen';

  @override
  String get commandRectangle => 'Rechteck';

  @override
  String get commandText => 'Text';

  @override
  String get commandAttribute => 'Attribut';

  @override
  String get commandBlock => 'Block';

  @override
  String get commandInsert => 'Block einfügen';

  @override
  String get commandEditBlock => 'Block bearbeiten';

  @override
  String get commandUpdateAttributes => 'Attribute aktualisieren';

  @override
  String get commandPoint => 'Punkt';

  @override
  String get commandPolygon => 'Polygon';

  @override
  String get commandDimension => 'Bemaßung';

  @override
  String get commandHatch => 'Schraffur';

  @override
  String get commandMove => 'Schieben';

  @override
  String get commandCut => 'Ausschneiden';

  @override
  String get commandCopyBase => 'Mit Basispunkt kopieren';

  @override
  String get commandPaste => 'Einfügen';

  @override
  String get commandPasteOriginal => 'An Originalkoordinaten einfügen';

  @override
  String get keywordOriginal => 'Original';

  @override
  String get noteClipboardEmpty => 'Es wurde nichts kopiert';

  @override
  String get helpCopyclip => 'Objekte in die Zwischenablage kopieren';

  @override
  String get helpCutclip => 'Objekte in die Zwischenablage verschieben';

  @override
  String get helpCopybase =>
      'Objekte mit Basispunkt in die Zwischenablage kopieren';

  @override
  String get helpPasteclip => 'Kopiertes am Zeiger einfügen';

  @override
  String get helpPasteorig => 'Kopiertes an der ursprünglichen Stelle einfügen';

  @override
  String get commandCopy => 'Kopieren';

  @override
  String get commandRotate => 'Drehen';

  @override
  String get commandScale => 'Varia';

  @override
  String get commandMirror => 'Spiegeln';

  @override
  String get commandOffset => 'Versetz';

  @override
  String get commandStretch => 'Strecken';

  @override
  String get commandTrim => 'Stutzen';

  @override
  String get commandExtend => 'Dehnen';

  @override
  String get commandFillet => 'Abrunden';

  @override
  String get commandChamfer => 'Fasen';

  @override
  String get commandBreak => 'Bruch';

  @override
  String get commandArray => 'Reihe';

  @override
  String get commandJoin => 'Verbinden';

  @override
  String get commandExplode => 'Ursprung';

  @override
  String get commandMatchProperties => 'Eigenschaften anpassen';

  @override
  String get commandErase => 'Löschen';

  @override
  String get helpLine => 'Liniensegmente zeichnen';

  @override
  String get helpPline => 'Polylinie zeichnen';

  @override
  String get helpCircle => 'Kreis über Zentrum und Radius';

  @override
  String get helpArc => 'Bogen durch drei Punkte';

  @override
  String get helpRectang => 'Rechteck über zwei Ecken';

  @override
  String get helpEllipse => 'Ellipse über ihre Achsen';

  @override
  String get helpPolygon => 'Regelmäßiges Polygon über Zentrum oder Seite';

  @override
  String get helpText => 'Einzeiliger Text';

  @override
  String get helpMtext => 'Mehrzeiliger Text, in einem Feld umbrochen';

  @override
  String get helpPoint => 'Punkt';

  @override
  String get helpAttdef =>
      'Text, für den jede Blockreferenz einen eigenen Wert hat';

  @override
  String get helpBlock =>
      'Objekte zu einem Block zusammenfassen, der beliebig oft eingefügt werden kann';

  @override
  String get helpInsert => 'Einen Block einfügen';

  @override
  String get helpBedit => 'Einen Block überall ändern, wo er eingefügt ist';

  @override
  String get helpBclose => 'Den bearbeiteten Block verlassen';

  @override
  String get helpAttsync =>
      'Eingefügten Blöcken die aktuellen Attribute ihres Blocks geben';

  @override
  String get helpDimlinear => 'Horizontale oder vertikale Bemaßung';

  @override
  String get helpDimaligned => 'Ausgerichtete Bemaßung über zwei Punkte';

  @override
  String get helpHatch => 'Fläche oder geschlossene Objekte füllen';

  @override
  String get helpStretch => 'Punkte in einem Kreuzen-Fenster strecken';

  @override
  String get helpMatchprop =>
      'Eigenschaften eines Objekts auf andere übertragen';

  @override
  String get helpJoin => 'Verbundene Linien, Bögen und Polylinien verbinden';

  @override
  String get helpMove => 'Objekte schieben';

  @override
  String get helpCopy => 'Objekte kopieren';

  @override
  String get helpRotate => 'Objekte drehen';

  @override
  String get helpScale => 'Objekte skalieren';

  @override
  String get helpMirror => 'Objekte spiegeln';

  @override
  String get helpOffset => 'Linien, Kreise, Bögen und Polylinien versetzen';

  @override
  String get helpTrim => 'Objekte an Schnittpunkten stutzen';

  @override
  String get helpExtend =>
      'Linien, Bögen und Polylinien bis zur nächsten Grenze dehnen';

  @override
  String get helpFillet =>
      'Ecke zwischen Linien, Bögen, Kreisen oder Polyliniensegmenten runden oder scharf schließen';

  @override
  String get helpChamfer => 'Ecke zwischen zwei Linien abschrägen';

  @override
  String get helpBreak => 'Teil eines Objekts entfernen oder es teilen';

  @override
  String get helpExplode => 'Blöcke und Polylinien in Einzelteile zerlegen';

  @override
  String get helpArray => 'Objekte in Zeilen und Spalten kopieren';

  @override
  String get helpArraypolar => 'Objekte um ein Zentrum kopieren';

  @override
  String get helpErase => 'Objekte löschen';

  @override
  String get helpUndo => 'Letzte Änderung zurücknehmen';

  @override
  String get helpRedo => 'Wiederherstellen';

  @override
  String get helpZoom => 'Zoom Grenzen oder Fenster';

  @override
  String get helpDist => 'Abstand messen';

  @override
  String get promptFirstPoint => 'Ersten Punkt angeben';

  @override
  String get promptNextPoint => 'Nächsten Punkt angeben';

  @override
  String get promptStartPoint => 'Startpunkt angeben';

  @override
  String get promptCenterPoint => 'Zentrum angeben';

  @override
  String get promptRadius => 'Radius angeben (Wert eingeben oder Punkt wählen)';

  @override
  String get promptArcStart => 'Startpunkt des Bogens angeben';

  @override
  String get promptArcSecond => 'Zweiten Punkt des Bogens angeben';

  @override
  String get promptArcEnd => 'Endpunkt des Bogens angeben';

  @override
  String get promptFirstCorner => 'Erste Ecke angeben';

  @override
  String get promptOtherCorner => 'Andere Ecke angeben (oder @Breite,Höhe)';

  @override
  String get promptEllipseAxisStart => 'Achsenendpunkt angeben';

  @override
  String get promptEllipseAxisEnd => 'Anderen Achsenendpunkt angeben';

  @override
  String get promptEllipseCenter => 'Zentrum der Ellipse angeben';

  @override
  String get promptEllipseOther => 'Abstand zur anderen Achse angeben';

  @override
  String promptPolygonSides(String count) {
    return 'Anzahl der Seiten eingeben <$count>';
  }

  @override
  String get promptPolygonCenter => 'Zentrum des Polygons angeben';

  @override
  String get promptPolygonFit =>
      'Dem Kreis einbeschrieben oder umbeschrieben? <Einbeschrieben>';

  @override
  String get promptPolygonEdgeStart => 'Ersten Endpunkt der Seite angeben';

  @override
  String get promptPolygonEdgeEnd => 'Zweiten Endpunkt der Seite angeben';

  @override
  String get promptPoint => 'Punkt angeben';

  @override
  String get promptTextStart => 'Startpunkt des Texts angeben';

  @override
  String promptTextHeight(String height) {
    return 'Höhe angeben <$height>';
  }

  @override
  String get promptTextRotation => 'Drehwinkel des Texts angeben <0>';

  @override
  String promptTextStyle(String name) {
    return 'Name des Textstils eingeben <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Es gibt keinen Textstil namens $name';
  }

  @override
  String get promptEnterText => 'Text eingeben';

  @override
  String get promptAttributeTag =>
      'Attributbezeichnung eingeben (Name ohne Leerzeichen)';

  @override
  String get promptAttributeQuestion =>
      'Frage eingeben, die beim Einfügen des Blocks gestellt wird, oder Enter für keine';

  @override
  String get promptAttributeDefault =>
      'Vorgabewert eingeben oder Enter für keinen';

  @override
  String get promptBlockName => 'Namen für den Block eingeben';

  @override
  String promptRedefineBlock(String name) {
    return 'Block \"$name\" ist bereits vorhanden. Überall ersetzen? <Nein>';
  }

  @override
  String get promptInsertName => 'Namen des einzufügenden Blocks eingeben';

  @override
  String get promptEditBlock => 'Namen des zu bearbeitenden Blocks eingeben';

  @override
  String get promptSyncBlock =>
      'Namen des Blocks eingeben, dessen Referenzen aktualisiert werden sollen';

  @override
  String get promptInsertionPoint => 'Einfügepunkt angeben';

  @override
  String get promptMtextCorner =>
      'Gegenüberliegende Ecke angeben (oder Breite eingeben)';

  @override
  String get promptMtextNext => 'Nächste Zeile eingeben (Enter zum Beenden)';

  @override
  String get promptSelectObjects => 'Objekte wählen';

  @override
  String get promptBasePoint => 'Basispunkt angeben';

  @override
  String get promptSecondPoint => 'Zweiten Punkt angeben';

  @override
  String get promptSecondPointOrEnter =>
      'Zweiten Punkt angeben (Enter zum Beenden)';

  @override
  String get promptRotationAngle => 'Drehwinkel angeben';

  @override
  String get promptScaleFactor => 'Skalierfaktor angeben';

  @override
  String get promptMirrorFirst => 'Ersten Punkt der Spiegelachse angeben';

  @override
  String get promptMirrorSecond => 'Zweiten Punkt der Spiegelachse angeben';

  @override
  String get promptEraseSource => 'Quellobjekte löschen? <Nein>';

  @override
  String get promptOffsetDistance => 'Abstand angeben';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Abstand angeben <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Zu versetzendes Objekt wählen (Enter zum Beenden)';

  @override
  String get promptOffsetSide =>
      'Punkt auf der Seite angeben, zu der versetzt wird';

  @override
  String get promptTrimSelect =>
      'Zu stutzendes Objekt wählen (Enter zum Beenden)';

  @override
  String get promptExtendSelect =>
      'Zu dehnendes Objekt wählen (Enter zum Beenden)';

  @override
  String promptFilletRadius(String radius) {
    return 'Rundungsradius angeben <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Erstes Objekt wählen (Radius $radius)';
  }

  @override
  String get promptFilletSecond => 'Zweites Objekt wählen';

  @override
  String get promptChamferSecond => 'Zweite Linie wählen';

  @override
  String promptChamferDistance1(String distance) {
    return 'Ersten Fasenabstand angeben <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Zweiten Fasenabstand angeben <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Erste Linie wählen (Abstände $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Zu brechendes Objekt wählen';

  @override
  String get promptBreakFirst => 'Ersten Bruchpunkt angeben';

  @override
  String get promptBreakSecond =>
      'Zweiten Bruchpunkt angeben (@ teilt ohne Lücke)';

  @override
  String get promptArrayRows => 'Anzahl der Zeilen eingeben <1>';

  @override
  String get promptArrayColumns => 'Anzahl der Spalten eingeben <4>';

  @override
  String get promptArrayRowGap => 'Abstand zwischen den Zeilen angeben';

  @override
  String get promptArrayColumnGap => 'Abstand zwischen den Spalten angeben';

  @override
  String get promptPolarCenter => 'Zentrum der Reihe angeben';

  @override
  String get promptPolarCount => 'Anzahl der Elemente eingeben <6>';

  @override
  String get promptPolarAngle => 'Auszufüllenden Winkel angeben <360>';

  @override
  String get promptDimFirst => 'Ursprung der ersten Hilfslinie angeben';

  @override
  String get promptDimSecond => 'Ursprung der zweiten Hilfslinie angeben';

  @override
  String get promptDimLocation => 'Position der Maßlinie angeben';

  @override
  String promptHatchPick(String pattern) {
    return 'In eine Fläche klicken, um sie zu schraffieren ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Geschlossene Umgrenzungen wählen, Enter zum Schraffieren ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Erste Ecke des Kreuzen-Fensters angeben';

  @override
  String get promptStretchOpposite => 'Gegenüberliegende Ecke angeben';

  @override
  String get promptMatchSource => 'Quellobjekt wählen';

  @override
  String get promptMatchDestination =>
      'Zielobjekt(e) wählen (Enter zum Beenden)';

  @override
  String get keywordClose => 'Schließen';

  @override
  String get keywordUndo => 'Zurück';

  @override
  String get keywordYes => 'Ja';

  @override
  String get keywordNo => 'Nein';

  @override
  String get keywordRadius => 'Radius';

  @override
  String get keywordCenter => 'Zentrum';

  @override
  String get keywordEdge => 'Seite';

  @override
  String get keywordInscribed => 'Einbeschrieben';

  @override
  String get keywordCircumscribed => 'Umbeschrieben';

  @override
  String get keywordHeight => 'Höhe';

  @override
  String get keywordDistance => 'Abstand';

  @override
  String get keywordFirst => 'Erster Punkt';

  @override
  String get keywordSolid => 'Voll';

  @override
  String get keywordLines => 'Linien';

  @override
  String get keywordCross => 'Kreuz';

  @override
  String get noteOffsetNothing =>
      'Bei diesem Abstand bleibt vom Objekt nichts übrig.';

  @override
  String get noteNoBoundary => 'Keine Grenze in dieser Richtung.';

  @override
  String get noteNoCuttingEdge => 'Objekt kreuzt keine Schnittkante.';

  @override
  String get noteFilletUnsupported =>
      'FILLET funktioniert mit Linien, Bögen, Kreisen und 2D-Polylinien.';

  @override
  String get noteFilletFailed =>
      'Eine Abrundung mit diesem Radius passt dort nicht.';

  @override
  String get noteChamferFailed =>
      'Linien sind parallel oder zu kurz für diese Abstände.';

  @override
  String get noteBreakUnsupported =>
      'BREAK funktioniert mit Linien, Bögen, Kreisen, Ellipsen und Polylinien.';

  @override
  String get noteBreakFailed =>
      'Zwischen diesen Punkten gibt es nichts zu brechen.';

  @override
  String get noteNothingExplodes =>
      'Nichts in der Auswahl lässt sich zerlegen.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Objekte konnten nicht zerlegt werden.',
      one: '1 Objekt konnte nicht zerlegt werden.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Die gewählten Objekte umschließen keine geschlossene Fläche.';

  @override
  String get noteHatchNoArea => 'Keine geschlossene Fläche um diesen Punkt.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Die Umgrenzung hat $countString Lücken, die größte $size bei $point.',
      one: 'Die Umgrenzung hat eine Lücke von $size bei $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Nichts in der Auswahl ist Ende an Ende verbunden.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Objekte zu einer Polylinie verbunden.',
      one: '1 Objekt zu einer Polylinie verbunden.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Dies ist als Blockname nicht möglich.';

  @override
  String noteBlockInItself(String name) {
    return 'Block \"$name\" kann sich nicht selbst enthalten.';
  }

  @override
  String get noteNoBlocks =>
      'Diese Zeichnung enthält keine Blöcke. Mit BLOCK einen erstellen.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Es gibt keinen Block \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString Blockreferenzen aktualisiert.',
      one: '1 Blockreferenz aktualisiert.',
      zero: 'Nichts zu aktualisieren.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Befehl: $name';
  }

  @override
  String get historyCancel => '*Abbruch*';

  @override
  String historyUndid(String label) {
    return '$label zurückgenommen';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Unbekannter Befehl „$name“.';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Ungültige Eingabe „$input“.';
  }

  @override
  String get undoEdit => 'Bearbeiten';

  @override
  String get undoAdd => 'Hinzufügen';

  @override
  String get undoProperties => 'Eigenschaften';

  @override
  String get undoGripEdit => 'Griffbearbeitung';

  @override
  String get promptAreaObject => 'Geschlossenes Objekt wählen';

  @override
  String get keywordObject => 'Objekt';

  @override
  String noteArea(String area, String perimeter) {
    return 'Fläche $area, Umfang $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Gesamtfläche $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Dieses Objekt ist nicht geschlossen und hat daher keine Fläche.';

  @override
  String get helpArea => 'Fläche und Umfang messen';

  @override
  String get helpFind => 'Text in der Zeichnung suchen';

  @override
  String get findHint => 'Text suchen';

  @override
  String get findNoMatches => 'Keine Treffer';

  @override
  String get findPrevious => 'Vorheriger Treffer (Shift+Enter)';

  @override
  String get findNext => 'Nächster Treffer (Enter)';

  @override
  String get findClose => 'Schließen (Esc)';

  @override
  String get keywordAngle => 'Winkel';

  @override
  String get keywordDiameter => 'Durchmesser';

  @override
  String get keywordDirection => 'Richtung';

  @override
  String get keywordHalfwidth => 'Halbbreite';

  @override
  String get keywordLength => 'Länge';

  @override
  String get keywordPoints => 'Punkte';

  @override
  String get keywordReference => 'Bezug';

  @override
  String get keywordSecond => 'Zweiter Punkt';

  @override
  String get keywordWidth => 'Breite';

  @override
  String get promptCircleFirst => 'Ersten Punkt auf Kreis angeben';

  @override
  String get promptCircleSecond => 'Zweiten Punkt auf Kreis angeben';

  @override
  String get promptCircleThird => 'Dritten Punkt auf Kreis angeben';

  @override
  String get promptDiameter =>
      'Durchmesser angeben (Wert eingeben oder Punkt wählen)';

  @override
  String get promptDiameterFirst => 'Ersten Endpunkt des Durchmessers angeben';

  @override
  String get promptDiameterSecond =>
      'Zweiten Endpunkt des Durchmessers angeben';

  @override
  String promptWidthStart(String width) {
    return 'Startbreite angeben <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Endbreite angeben <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Start-Halbbreite angeben <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'End-Halbbreite angeben <$width>';
  }

  @override
  String get promptSegmentLength => 'Länge des Segments angeben';

  @override
  String get promptArcAngle => 'Eingeschlossenen Winkel angeben';

  @override
  String get promptArcRadius => 'Radius des Bogens angeben';

  @override
  String get promptArcDirection => 'Startrichtung des Bogens angeben';

  @override
  String get promptChordLength => 'Sehnenlänge angeben';

  @override
  String get promptChordDirection => 'Sehnenrichtung angeben';

  @override
  String get promptReferenceAngle => 'Bezugswinkel angeben <0>';

  @override
  String get promptReferenceLength => 'Bezugslänge angeben <1>';

  @override
  String get promptNewAngle => 'Neuen Winkel angeben';

  @override
  String get promptNewLength => 'Neue Länge angeben';

  @override
  String notePolylineWidth(String width) {
    return 'Aktuelle Linienbreite: $width';
  }

  @override
  String get keywordAll => 'Alle';

  @override
  String get keywordLast => 'Letztes';

  @override
  String get keywordPrevious => 'Vorher';

  @override
  String get keywordExtents => 'Grenzen';

  @override
  String get promptZoom => 'Rahmen aufziehen oder Faktor eingeben, z. B. 2x';

  @override
  String get keywordFence => 'Zaun';

  @override
  String get keywordBase => 'Basispunkt';

  @override
  String get keywordExit => 'Exit';

  @override
  String get promptStretchPoint => 'Streckungspunkt angeben';

  @override
  String get promptRemoveObjects => 'Objekte aus der Auswahl entfernen';

  @override
  String get commandLengthen => 'Längenänderung';

  @override
  String get commandDivide => 'Teilen';

  @override
  String get commandMeasure => 'Messen';

  @override
  String get commandAlign => 'Ausrichten';

  @override
  String get helpLengthen => 'Länge von Linien, Bögen und Polylinien ändern';

  @override
  String get helpDivide =>
      'Punkte zwischen gleich lange Teile eines Objekts setzen';

  @override
  String get helpMeasure =>
      'Punkte in gleichen Abständen entlang eines Objekts setzen';

  @override
  String get helpAlign =>
      'Objekte verschieben und drehen, bis sie an Punkten liegen';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamisch';

  @override
  String get keywordPercent => 'Prozent';

  @override
  String get keywordTotal => 'Gesamt';

  @override
  String get promptLengthenFirst =>
      'Art der Längenänderung wählen oder Objekt für dessen Länge wählen';

  @override
  String get promptLengthenSelect =>
      'Zu änderndes Objekt wählen (Enter zum Beenden)';

  @override
  String get promptLengthenEnd => 'Neuen Endpunkt angeben';

  @override
  String get promptLengthenDelta => 'Längenänderung eingeben';

  @override
  String get promptLengthenDeltaAngle => 'Winkeländerung eingeben';

  @override
  String get promptLengthenPercent => 'Prozentsatz der jetzigen Länge eingeben';

  @override
  String get promptLengthenTotal => 'Gesamtlänge eingeben';

  @override
  String get promptLengthenTotalAngle => 'Gesamtwinkel eingeben';

  @override
  String noteLength(String length) {
    return 'Länge $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Länge $length, eingeschlossener Winkel $angle';
  }

  @override
  String get noteLengthenFailed => 'Das Objekt kann diese Länge nicht annehmen';

  @override
  String get noteLengthenUnsupported =>
      'Nur Linien, Bögen und offene Polylinien können verlängert werden';

  @override
  String get noteLengthenArcsOnly =>
      'Nur Bögen können über den Winkel verlängert werden';

  @override
  String get promptDivideSelect => 'Zu teilendes Objekt wählen';

  @override
  String get promptDivideCount => 'Anzahl der Segmente eingeben';

  @override
  String get promptMeasureSelect => 'Zu messendes Objekt wählen';

  @override
  String get promptMeasureStep => 'Segmentlänge eingeben';

  @override
  String get noteDivideUnsupported =>
      'Entlang dieses Objekts können keine Punkte gesetzt werden';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Hinzugefügte Punkte: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Ersten Ursprungspunkt angeben';

  @override
  String get promptAlignTo1 => 'Ersten Zielpunkt angeben';

  @override
  String get promptAlignFrom2 =>
      'Zweiten Ursprungspunkt angeben (Enter, um nur zu verschieben)';

  @override
  String get promptAlignTo2 => 'Zweiten Zielpunkt angeben';

  @override
  String get promptAlignFrom3 =>
      'Dritten Ursprungspunkt angeben (Enter zum Fortfahren)';

  @override
  String get promptAlignTo3 => 'Dritten Zielpunkt angeben';

  @override
  String get promptAlignScale =>
      'Objekte anhand der Ausrichtepunkte skalieren? <Nein>';

  @override
  String get helpMview =>
      'Das Modell auf einem Layout in einem Ansichtsfenster zeigen';

  @override
  String get keywordFit => 'Einpassen';

  @override
  String get noteViewportOnLayout =>
      'Ansichtsfenster gehören auf ein Layout. Öffnen Sie zuerst ein Layout.';

  @override
  String get commandSelectSimilar => 'Ähnliche auswählen';

  @override
  String get commandIsolateObjects => 'Objekte isolieren';

  @override
  String get commandHideObjects => 'Objekte ausblenden';

  @override
  String get commandShowHidden => 'Ausgeblendete Objekte anzeigen';

  @override
  String get helpSelectSimilar => 'Objekte auswählen, die den gewählten ähneln';

  @override
  String get helpIsolateObjects =>
      'Alles außer den gewählten Objekten ausblenden';

  @override
  String get helpLayiso => 'Nur die Layer der gewählten Objekte anzeigen';

  @override
  String get helpLayuniso =>
      'Von LAYISO ausgeblendete oder gesperrte Layer zurückholen';

  @override
  String get helpLayoff => 'Layer der gewählten Objekte ausschalten';

  @override
  String get keywordSettings => 'Einstellungen';

  @override
  String get keywordOff => 'Aus';

  @override
  String promptSimilarBy(String properties) {
    return 'Gleicher Typ und: $properties';
  }

  @override
  String get promptLayisoOthers => 'Andere Layer';

  @override
  String get noteNothingHidden => 'Keine Objekte ausgeblendet';

  @override
  String get noteNoIsolatedLayers => 'Keine Layer zurückzuholen';

  @override
  String get keywordLayer => 'Layer';

  @override
  String get keywordColor => 'Farbe';

  @override
  String get keywordLinetype => 'Linientyp';

  @override
  String get keywordLineweight => 'Linienstärke';

  @override
  String get keywordName => 'Name';

  @override
  String get keywordLock => 'Sperren';

  @override
  String get commandDonut => 'Ring';

  @override
  String get helpSpline => 'Glatte Kurve durch Punkte';

  @override
  String get helpXline => 'Konstruktionslinie ohne Enden';

  @override
  String get helpRay => 'Linie, die an einem Punkt beginnt und nie endet';

  @override
  String get helpDonut => 'Gefüllter Ring oder gefüllte Scheibe';

  @override
  String get helpList => 'Layer, Position und Größe von Objekten anzeigen';

  @override
  String get helpId => 'Koordinaten eines Punkts anzeigen';

  @override
  String get helpCal => 'Eine Rechnung ausrechnen';

  @override
  String get promptExpression => 'Rechnung eingeben';

  @override
  String get keywordHorizontal => 'Horizontal';

  @override
  String get keywordVertical => 'Vertikal';

  @override
  String get keywordBisect => 'Winkelhalbierende';

  @override
  String get keywordThrough => 'Durch Punkt';

  @override
  String get keywordMethod => 'Methode';

  @override
  String get keywordFitPoints => 'Anpassen';

  @override
  String get keywordControl => 'Kontrollpunkte';

  @override
  String get promptThroughPoint => 'Durch Punkt angeben';

  @override
  String get promptXlineAngle => 'Winkel der Linie eingeben <0>';

  @override
  String get promptSelectLine => 'Gerade Linie wählen';

  @override
  String get promptAngleVertex => 'Scheitelpunkt des Winkels angeben';

  @override
  String get promptAngleStart => 'Startpunkt des Winkels angeben';

  @override
  String get promptAngleEnd => 'Endpunkt des Winkels angeben';

  @override
  String get promptOffsetOrThrough => 'Abstand angeben <Durch Punkt>';

  @override
  String get noteNotALine => 'Dieses Objekt ist keine gerade Linie';

  @override
  String get promptSplineMethod =>
      'Durch Anpassungspunkte oder mit Kontrollpunkten zeichnen?';

  @override
  String get promptFirstControlPoint => 'Ersten Kontrollpunkt angeben';

  @override
  String get promptNextControlPoint => 'Nächsten Kontrollpunkt angeben';

  @override
  String get promptStartTangent =>
      'Starttangente angeben (Enter für natürliches Ende)';

  @override
  String get promptEndTangent =>
      'Endtangente angeben (Enter für natürliches Ende)';

  @override
  String promptDonutInner(String diameter) {
    return 'Innendurchmesser angeben <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Außendurchmesser angeben <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Zentrum des Rings angeben (Enter zum Beenden)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objekte: $countString, Gesamtlänge $length';
  }

  @override
  String get helpDimradius => 'Radius eines Kreises oder Bogens';

  @override
  String get helpDimdiameter => 'Durchmesser eines Kreises oder Bogens';

  @override
  String get helpDimangular =>
      'Winkel zwischen Linien, eines Bogens oder an einem Scheitelpunkt';

  @override
  String get helpDimordinate => 'X- oder Y-Koordinate eines Punkts';

  @override
  String get helpDimcontinue => 'Bemaßungen in Reihe ab der letzten';

  @override
  String get helpDimbaseline =>
      'Bemaßungen mit demselben Ursprung wie die letzte';

  @override
  String get keywordAligned => 'Ausgerichtet';

  @override
  String get keywordAngular => 'Winkelbemaßung';

  @override
  String get keywordOrdinate => 'Koordinate';

  @override
  String get keywordContinue => 'Weiter';

  @override
  String get keywordBaseline => 'Basislinie';

  @override
  String get keywordSelect => 'Wählen';

  @override
  String get keywordXdatum => 'X-Koordinate';

  @override
  String get keywordYdatum => 'Y-Koordinate';

  @override
  String get promptDimArc => 'Bogen oder Kreis wählen';

  @override
  String get promptDimAngle =>
      'Bogen, Kreis oder Linie wählen (Eingabetaste für Scheitelpunkt)';

  @override
  String get promptDimSecondLine => 'Zweite Linie wählen';

  @override
  String get promptDimVertex => 'Scheitelpunkt des Winkels angeben';

  @override
  String get promptDimAngleFirst => 'Ersten Winkelendpunkt angeben';

  @override
  String get promptDimAngleSecond => 'Zweiten Winkelendpunkt angeben';

  @override
  String get promptDimArcLocation => 'Position des Maßbogens angeben';

  @override
  String get promptDimFeature => 'Zu bemaßenden Punkt angeben';

  @override
  String get promptDimLeaderEnd => 'Endpunkt der Führungslinie angeben';

  @override
  String get promptDimSelect =>
      'Bemaßung zum Fortsetzen nahe dem gewünschten Ende wählen';

  @override
  String get noteDimArc => 'Einen Bogen oder Kreis wählen.';

  @override
  String get noteDimAngle => 'Einen Bogen, einen Kreis oder eine Linie wählen.';

  @override
  String get noteDimLine => 'Eine Linie wählen.';

  @override
  String get noteDimParallel =>
      'Diese Linien sind parallel, daher gibt es keinen Winkel zwischen ihnen.';

  @override
  String get noteDimNone =>
      'Es gibt noch keine Bemaßung, die fortgesetzt werden kann.';

  @override
  String get noteDimContinue =>
      'Radius- und Durchmesserbemaßungen können nicht fortgesetzt werden.';

  @override
  String get commandPedit => 'Polylinie bearbeiten';

  @override
  String get helpPedit =>
      'Polylinie bearbeiten: verbinden, Breite, Ecken, Kurven';

  @override
  String get keywordOpen => 'Öffnen';

  @override
  String get keywordDecurve => 'Begradigen';

  @override
  String get keywordReverse => 'Umkehren';

  @override
  String get keywordAddVertex => 'Scheitelpunkt hinzufügen';

  @override
  String get keywordRemoveVertex => 'Scheitelpunkt entfernen';

  @override
  String get keywordMultiple => 'Mehrere';

  @override
  String get promptPedit => 'Polylinie, Linie oder Bogen wählen';

  @override
  String get promptPeditOption => 'Änderung wählen (Enter zum Beenden)';

  @override
  String get promptPeditWidth => 'Neue Breite für alle Segmente angeben';

  @override
  String get promptAddVertex =>
      'Auf die Polylinie klicken, um einen Scheitelpunkt hinzuzufügen (Enter, wenn fertig)';

  @override
  String get promptPlaceVertex => 'Position des neuen Scheitelpunkts angeben';

  @override
  String get promptRemoveVertex =>
      'Auf einen Scheitelpunkt klicken, um ihn zu entfernen (Enter, wenn fertig)';

  @override
  String get notePeditUnsupported =>
      'Nur Polylinien, Linien und Bögen können so bearbeitet werden';

  @override
  String get notePeditNoCurve => 'Eine Kurve braucht mindestens drei Punkte';

  @override
  String get noteVertexNeeded =>
      'Die Polylinie braucht ihre übrigen Scheitelpunkte';

  @override
  String get osnapTangent => 'Tangente';

  @override
  String get osnapNone => 'Keiner';

  @override
  String noteNoSnap(String snap) {
    return 'Hier nicht gefunden: $snap';
  }

  @override
  String get noteHeightIgnored => 'Der Z-Wert wurde ignoriert';

  @override
  String get helpMspace =>
      'Im Modell in einem Ansichtsfenster des Layouts arbeiten';

  @override
  String get helpPspace => 'Vom Ansichtsfenster zum Layout zurückkehren';

  @override
  String get noteNoViewport =>
      'Dieses Layout hat kein Ansichtsfenster zum Arbeiten. Zeichnen Sie eines mit MVIEW.';

  @override
  String get freezeInViewport => 'In diesem Ansichtsfenster frieren';

  @override
  String get thawInViewport => 'In diesem Ansichtsfenster tauen';

  @override
  String get keywordStyle => 'Stil';

  @override
  String get newLayout => 'Neues Layout';

  @override
  String get copyLayout => 'Layout kopieren';

  @override
  String get renameLayout => 'Layout umbenennen';

  @override
  String get deleteLayout => 'Layout löschen';

  @override
  String get pageSetup => 'Seite einrichten';

  @override
  String get layoutMenu => 'Layoutoptionen';

  @override
  String get layoutNameTaken => 'Ein Layout mit diesem Namen ist vorhanden';

  @override
  String get layoutNameInvalid =>
      'Ein Name darf höchstens 255 Zeichen lang sein und keines dieser Zeichen enthalten: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revisionswolke';

  @override
  String get commandOverkill => 'Duplikate entfernen';

  @override
  String get commandPurge => 'Bereinigen';

  @override
  String get helpCloud => 'Revisionswolke um eine Änderung';

  @override
  String get helpOverkill => 'Doppelte und überlappende Objekte entfernen';

  @override
  String get helpPurge =>
      'Blöcke, Layer und Stile entfernen, die nichts verwendet';

  @override
  String get keywordArcLength => 'Bogenlänge';

  @override
  String get keywordRectangular => 'Rechteckig';

  @override
  String get keywordPolygonal => 'Polygonal';

  @override
  String get keywordBlocks => 'Blöcke';

  @override
  String get keywordLayers => 'Layer';

  @override
  String get keywordLinetypes => 'Linientypen';

  @override
  String get keywordTextStyles => 'Textstile';

  @override
  String get keywordDimStyles => 'Bemaßungsstile';

  @override
  String promptCloudArc(String length) {
    return 'Bogenlänge angeben <$length>';
  }

  @override
  String get promptCloudObject => 'Objekt wählen, das zur Wolke wird';

  @override
  String get promptPurge => 'Wählen, was entfernt wird (Enter zum Beenden)';

  @override
  String get noteCloudUnsupported =>
      'Dieses Objekt kann nicht zur Wolke werden';

  @override
  String get noteNoDuplicates =>
      'Keine doppelten oder überlappenden Objekte gefunden';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Entfernte Duplikate: $duplicatesString, mit anderen verbunden: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nichts Unbenutztes zu entfernen';

  @override
  String noteUnused(String list) {
    return 'Unbenutzt: $list';
  }

  @override
  String notePurged(String list) {
    return 'Entfernt: $list';
  }

  @override
  String get promptBlocksAlong => 'Blöcke am Objekt ausrichten? <Ja>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Eingefügte Blöcke: $countString';
  }

  @override
  String get commandClipViewport => 'Ansichtsfenster zuschneiden';

  @override
  String get helpVpclip => 'Ansichtsfenster auf eine andere Form zuschneiden';

  @override
  String get promptViewport => 'Ansichtsfenster wählen';

  @override
  String get promptViewportShape =>
      'Geschlossenes Objekt als Rand des Ansichtsfensters wählen';

  @override
  String get noteViewportShape =>
      'Ein Ansichtsfenster lässt sich auf eine geschlossene Polylinie, einen Kreis, eine Ellipse oder einen geschlossenen Spline zuschneiden, die flach auf dem Blatt liegen.';

  @override
  String get keywordDelete => 'Löschen';

  @override
  String get promptLeaderStart => 'Punkt angeben, auf den der Pfeil zeigt';

  @override
  String get promptLeaderNext =>
      'Nächsten Punkt angeben (Enter, um die Notiz einzugeben)';

  @override
  String get promptLeaderText => 'Notiz eingeben (Enter für keine)';

  @override
  String get helpLeader => 'Pfeil mit einer Notiz';

  @override
  String get promptPolyline2d => '2D-Polylinie wählen';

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

    return 'Geänderte Ecken: $doneString, unverändert: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER funktioniert mit Linien und mit zwei Segmenten einer 2D-Polylinie.';

  @override
  String get keywordArea => 'Fläche';

  @override
  String get keywordDimensions => 'Abmessungen';

  @override
  String promptLineWidth(String width) {
    return 'Linienbreite angeben <$width>';
  }

  @override
  String get promptRectArea => 'Fläche des Rechtecks eingeben';

  @override
  String get promptRectWidth => 'Breite des Rechtecks angeben';

  @override
  String get promptRectHeight => 'Höhe des Rechtecks angeben';

  @override
  String get promptRectSide =>
      'Auf die Seite der Ecke klicken, auf der das Rechteck liegen soll';

  @override
  String get keywordTwoTangents => '2 Tangenten, Radius';

  @override
  String get keywordThreeTangents => '3 Tangenten';

  @override
  String get promptTangentFirst =>
      'Erstes Objekt wählen, das der Kreis berührt';

  @override
  String get promptTangentSecond =>
      'Zweites Objekt wählen, das der Kreis berührt';

  @override
  String get promptTangentThird =>
      'Drittes Objekt wählen, das der Kreis berührt';

  @override
  String promptTangentRadius(String radius) {
    return 'Radius des Kreises angeben <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Ein Kreis kann Linien, Bögen, Kreise und 2D-Polylinien berühren.';

  @override
  String get noteNoTangentCircle => 'Kein solcher Kreis berührt diese Objekte.';

  @override
  String get commandExtrude => 'Extrudieren';

  @override
  String get commandRevolve => 'Rotieren';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude =>
      'Volumenkörper durch Anheben einer Kontur erstellen';

  @override
  String get helpRevolve =>
      'Volumenkörper durch Drehen einer Kontur um eine Achse erstellen';

  @override
  String get helpSweep =>
      'Volumenkörper durch Führen einer Kontur entlang eines Pfads erstellen';

  @override
  String get helpLoft =>
      'Volumenkörper zwischen übereinanderliegenden Konturen erstellen';

  @override
  String get keywordTaper => 'Verjüngung';

  @override
  String promptExtrudeHeight(String height) {
    return 'Höhe der Extrusion angeben <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Verjüngungswinkel angeben <$angle>';
  }

  @override
  String get promptAxisStart => 'Anfang der Achse angeben';

  @override
  String get promptAxisEnd => 'Ende der Achse angeben';

  @override
  String get promptAxisObject => 'Linie als Achse wählen';

  @override
  String promptRevolveAngle(String angle) {
    return 'Drehwinkel des Körpers angeben <$angle>';
  }

  @override
  String get promptSweepPath => 'Pfad für den Sweep wählen';

  @override
  String get notePathUnsupported =>
      'Ein Pfad kann eine Linie, eine Kurve, eine Helix oder eine 2D-Polylinie sein. 3D-Polylinien und geneigte Linien gehen noch nicht.';

  @override
  String get promptLoftSection =>
      'Geschlossene Konturen von unten nach oben wählen (Eingabe zum Beenden)';

  @override
  String get promptLoftTip => 'Punkt angeben, an dem der Körper spitz zuläuft';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Höhe von Kontur $number über der vorherigen angeben <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Eine geschlossene Kontur ist nötig: ein Kreis, eine geschlossene Polylinie oder Linien und Bögen, die sich treffen.';

  @override
  String noteSolidFailed(String reason) {
    return 'Der Volumenkörper lässt sich nicht erstellen: $reason';
  }

  @override
  String get commandUnion => 'Vereinigung';

  @override
  String get commandSubtract => 'Differenz';

  @override
  String get commandIntersect => 'Schnittmenge';

  @override
  String get helpUnion => 'Volumenkörper zu einem verbinden';

  @override
  String get helpSubtract => 'Volumenkörper von anderen abziehen';

  @override
  String get helpIntersect => 'Nur behalten, was Volumenkörper gemeinsam haben';

  @override
  String get promptSolidsToCombine =>
      'Zu kombinierende Volumenkörper wählen (Eingabe zum Beenden)';

  @override
  String get promptSolidsToCutAway =>
      'Abzuziehende Volumenkörper wählen (Eingabe zum Beenden)';

  @override
  String get noteNeedsSolids => 'Es wurden nicht genug Volumenkörper gewählt.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ausgelassen: $countString. Blechteile, gespiegelte oder verzerrte Teile und andere Objekte lassen sich nicht kombinieren.';
  }

  @override
  String get noteSeenFromEdge =>
      'Drehen Sie die Ansicht etwas: Die Zeichenebene ist nur von der Kante zu sehen';

  @override
  String get showAllLayers => 'Alle Layer anzeigen';

  @override
  String get hideAllLayers => 'Alle Layer ausblenden';

  @override
  String get promptPartsToCutFrom =>
      'Volumenkörper oder ein Blechteil wählen, von dem abgezogen wird (Enter, wenn fertig)';

  @override
  String get noteSheetAlone =>
      'Blechteile werden einzeln geschnitten. Die anderen Teile wurden ausgelassen.';

  @override
  String get commandScanAlign => 'Scan ausrichten';

  @override
  String get helpScanAlign =>
      'Einen 3D-Scan waagerecht, rechtwinklig und auf null setzen';

  @override
  String get promptScanLevel =>
      'Boden oder andere Fläche anklicken, die waagerecht werden soll, oder Eingabetaste zum Überspringen';

  @override
  String get promptScanSquare =>
      'Wand oder Seite anklicken, die parallel zu X oder Y werden soll, oder Eingabetaste zum Überspringen';

  @override
  String get promptScanZero =>
      'Punkt für X 0, Y 0 anklicken oder Eingabetaste zum Beenden';

  @override
  String get promptScanLooking => 'Boden und Wände werden gesucht…';

  @override
  String get keywordAutomatic => 'Automatisch';

  @override
  String get noteNeedsScan => 'Klicken Sie in der 3D-Ansicht auf einen 3D-Scan';

  @override
  String get noteScanNotFlat => 'Dort wurde keine ebene Fläche gefunden';

  @override
  String get noteScanNotUpright =>
      'Das ist waagerecht. Klicken Sie auf etwas Senkrechtes.';

  @override
  String measureGap(String length) {
    return 'Zwischen den Flächen $length';
  }

  @override
  String get helpMove3d =>
      'Objekte in jede Richtung verschieben, auch nach oben und unten';

  @override
  String get helpRotate3d => 'Objekte um eine Achse durch einen Punkt drehen';

  @override
  String get helpRotateAxis =>
      'Objekte um eine beliebige Gerade im Raum drehen';

  @override
  String get helpScale3d => 'Objekte um einen Punkt im Raum skalieren';

  @override
  String get helpMirror3d => 'Objekte an einer beliebigen Ebene spiegeln';

  @override
  String get helpArray3d =>
      'Objekte in Zeilen, Spalten und Ebenen oder um eine Achse kopieren';

  @override
  String get promptAxisThrough => 'Punkt auf der Achse angeben';

  @override
  String get promptAxisCurve => 'Linie, Kreis oder Bogen wählen';

  @override
  String get promptAxisDirection => 'Richtung der Achse angeben';

  @override
  String get promptAngleOrStart => 'Drehwinkel oder Startpunkt angeben';

  @override
  String get promptPlaneFirst => 'Ersten Punkt auf der Spiegelebene angeben';

  @override
  String get promptPlaneSecond => 'Zweiten Punkt auf der Spiegelebene angeben';

  @override
  String get promptPlaneThird => 'Dritten Punkt auf der Spiegelebene angeben';

  @override
  String get promptPlaneThrough => 'Punkt auf der Ebene angeben';

  @override
  String get promptPlaneFacing => 'Punkt angeben, zu dem die Ebene zeigt';

  @override
  String get promptPlaneObject =>
      'Kreis, Bogen, ebene Polylinie oder Fläche wählen';

  @override
  String get promptArrayType => 'Art der Anordnung angeben';

  @override
  String get promptArrayLevels => 'Anzahl der Ebenen eingeben <1>';

  @override
  String get promptArrayLevelGap => 'Abstand zwischen den Ebenen angeben';

  @override
  String get promptArrayTurn => 'Kopien mitdrehen?';

  @override
  String get noteNoAxis => 'Dieses Objekt hat keine Achse';

  @override
  String get noteNoPlane => 'Dieses Objekt ist nicht eben';

  @override
  String get keywordXaxis => 'X-Achse';

  @override
  String get keywordYaxis => 'Y-Achse';

  @override
  String get keywordZaxis => 'Z-Achse';

  @override
  String get keywordFree => 'Frei';

  @override
  String get keywordView => 'Ansicht';

  @override
  String get keywordPolar => 'Polar';

  @override
  String get commandScanSlice => 'Scan schneiden';

  @override
  String get helpScanSlice =>
      'Einen 3D-Scan in Linien, Bögen und Kreise schneiden';

  @override
  String get promptScanSlice =>
      'Scan auf der gewünschten Höhe anklicken oder Höhe eingeben';

  @override
  String get promptScanSliceFrom =>
      'Punkt anklicken, durch den der senkrechte Schnitt geht';

  @override
  String get promptScanSliceTo =>
      'Zweiten Punkt für den senkrechten Schnitt anklicken';

  @override
  String get promptScanThickness =>
      'Dicke der Punktschicht eingeben oder Eingabetaste für automatisch';

  @override
  String get promptScanCutting => 'Linien und Bögen werden gesucht…';

  @override
  String get keywordUpright => 'Senkrecht';

  @override
  String get keywordLevel => 'Waagerecht';

  @override
  String get keywordThickness => 'Dicke';

  @override
  String get noteScanNothingCut =>
      'Dort wurden keine Linien gefunden. Versuchen Sie eine andere Höhe oder Stelle.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Umrisse',
      one: '1 Umriss',
    );
    return '$_temp0 auf dem Layer Scan slice gezeichnet';
  }

  @override
  String get noteSheetMetalSize =>
      'Blechteile werden nicht skaliert: ändern Sie stattdessen ihre Maße';

  @override
  String get noteDimUnsure =>
      'Das wahre Maß zwischen diesen Punkten lässt sich in dieser Ansicht nicht bestimmen, deshalb zeigt die Bemaßung ein rotes Fragezeichen. Wählen Sie Punkte auf Kanten des Teils oder eine Ansicht, die es gerade von vorn zeigt.';

  @override
  String get noteDimAtAngle =>
      'Diese Ansicht ist schräg, daher gilt das Maß für das Blatt. Wählen Sie beide Punkte auf Kanten des Modells, um das wahre Maß zu erhalten.';

  @override
  String get commandHelix => 'Helix';

  @override
  String get helpHelix =>
      'Eine Helix zeichnen, um eine Feder oder ein Gewinde daran entlang zu ziehen';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Oberen Radius angeben <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Oberen Durchmesser angeben <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Höhe der Helix angeben <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Anzahl der Windungen angeben <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Höhe jeder Windung angeben <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Eine Helix kann höchstens 500 Windungen haben.';

  @override
  String get keywordTurns => 'Windungen';

  @override
  String get keywordPitch => 'Steigung';

  @override
  String get keywordLeftHand => 'Linksgängig';

  @override
  String get keywordRightHand => 'Rechtsgängig';

  @override
  String get noteFitsRefuse =>
      'Das lassen die Anfügungen nicht zu, es wurde nichts verschoben';

  @override
  String get noteFitsShort =>
      'Die Anfügungen haben es nicht ganz bis dorthin gelassen';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Mitbewegte angefügte Teile: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Teile, die ihre Anfügungen verloren haben: $countString';
  }

  @override
  String get commandViewportSettings => 'Ansichtsfenster-Einstellungen';

  @override
  String get helpVpset =>
      'Name, Maßstab, Ansicht und Sperre eines Ansichtsfensters';

  @override
  String get promptViewportSetting => 'Was soll geändert werden';

  @override
  String get promptViewportName => 'Name des Ansichtsfensters';

  @override
  String get promptViewportScale => 'Maßstab, zum Beispiel 1:50';

  @override
  String get promptViewportView => 'Blickrichtung';

  @override
  String get noteViewportLocked =>
      'Das Ansichtsfenster ist gesperrt. Entsperren Sie es, um Maßstab oder Ansicht zu ändern.';

  @override
  String get keywordOn => 'Ein';

  @override
  String get keywordUnlock => 'Entsperren';

  @override
  String get viewCurrent => 'Aktuelle 3D-Ansicht';

  @override
  String get viewTop => 'Oben';

  @override
  String get viewBottom => 'Unten';

  @override
  String get viewFront => 'Vorne';

  @override
  String get viewBack => 'Hinten';

  @override
  String get viewLeft => 'Links';

  @override
  String get viewRight => 'Rechts';

  @override
  String get viewSouthwest => 'Isometrie Südwest';

  @override
  String get viewSoutheast => 'Isometrie Südost';

  @override
  String get viewNortheast => 'Isometrie Nordost';

  @override
  String get viewNorthwest => 'Isometrie Nordwest';

  @override
  String get commandViewBase => '2D-Ansicht';

  @override
  String get commandViewProj => 'Projizierte Ansicht';

  @override
  String get commandFlatshot => 'Flache Linien';

  @override
  String get helpViewBase =>
      '3D-Teile von einer Seite zeichnen, dann die Seiten daneben';

  @override
  String get helpViewProj => 'Die Seiten neben einer 2D-Ansicht zeichnen';

  @override
  String get helpFlatshot =>
      '3D-Teile wie jetzt zu sehen als einfache Linien zeichnen';

  @override
  String get promptSelectParts =>
      '3D-Teile wählen oder Eingabetaste für das ganze Modell drücken';

  @override
  String get promptViewSide => 'Seite wählen, auf die geblickt wird';

  @override
  String promptViewScale(String scale) {
    return 'Maßstab der Ansicht angeben, etwa 1:10 <$scale>';
  }

  @override
  String get promptSelectView => '2D-Ansicht wählen';

  @override
  String get promptViewPosition => 'Position der Ansicht angeben';

  @override
  String get promptProjectedView =>
      'Position einer projizierten Ansicht angeben oder mit Eingabetaste beenden';

  @override
  String get noteNoParts => 'Es gibt keine 3D-Teile zum Zeichnen';

  @override
  String get noteHiddenLinesOn => 'Verdeckte Linien werden angezeigt';

  @override
  String get noteHiddenLinesOff => 'Verdeckte Linien werden nicht angezeigt';

  @override
  String get noteTangentLinesOn => 'Tangentiallinien werden angezeigt';

  @override
  String get noteTangentLinesOff => 'Tangentiallinien werden nicht angezeigt';

  @override
  String noteNotAScale(String text) {
    return '$text ist kein Maßstab';
  }

  @override
  String get keywordOrientation => 'Ausrichtung';

  @override
  String get keywordHidden => 'Verdeckte Linien';

  @override
  String get keywordTangent => 'Tangentiallinien';

  @override
  String get keywordThirdAngle => 'Dritter Winkel';

  @override
  String get keywordFirstAngle => 'Erster Winkel';

  @override
  String get keywordSwIso => 'Isometrie Südwest';

  @override
  String get keywordSeIso => 'Isometrie Südost';

  @override
  String get keywordNeIso => 'Isometrie Nordost';

  @override
  String get keywordNwIso => 'Isometrie Nordwest';

  @override
  String get promptExtrudeFrom =>
      'Punkt angeben, dann wie weit das andere Ende seitlich liegt';

  @override
  String get promptExtrudeTo =>
      'Angeben, wohin das andere Ende von diesem Punkt aus geht';

  @override
  String get promptExtrudePath =>
      'Eine geneigte Linie oder Kurve wählen, der gefolgt wird';

  @override
  String get keywordPath => 'Pfad';

  @override
  String get keywordSmooth => 'Glatt';

  @override
  String get keywordStraight => 'Gerade';

  @override
  String get keywordNormal => 'Rechtwinklige Enden';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Bemaßungen in Layouts passen nicht mehr zum Modell. Sie sind rot markiert: Ziehen Sie ihre Enden an die richtige Stelle.',
      one: '1 Bemaßung in einem Layout passt nicht mehr zum Modell. Sie ist rot markiert: Ziehen Sie ihre Enden an die richtige Stelle.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Schnittansicht';

  @override
  String get helpViewSection =>
      'Die Teile entlang einer Linie auf einer 2D-Ansicht schneiden';

  @override
  String get promptSectionStart => 'Anfang der Schnittlinie angeben';

  @override
  String get promptSectionNext => 'Nächsten Punkt der Schnittlinie angeben';

  @override
  String get promptSectionMiddle =>
      'Angeben, wo der Schnitt in der Mitte der Teile endet';

  @override
  String get promptSectionPosition => 'Position der Schnittansicht angeben';

  @override
  String get keywordFullSection => 'Vollschnitt';

  @override
  String get keywordHalfSection => 'Halbschnitt';

  @override
  String get keywordSteppedSection => 'Stufenschnitt';

  @override
  String get commandScanFit => 'Teil an Scan anpassen';

  @override
  String get helpScanFit =>
      'Ein bearbeitbares Blechteil an seinen 3D-Scan anpassen';

  @override
  String get commandScanCompare => 'Scan mit Teilen vergleichen';

  @override
  String get helpScanCompare =>
      'Farbig zeigen, wie weit ein 3D-Scan von den Teilen entfernt ist';

  @override
  String get keywordRound => 'Runden';

  @override
  String get keywordOtherside => 'Andere Seite';

  @override
  String promptScanFit(String size) {
    return 'Eingabetaste drücken, um ein Blechteil an den Scan anzupassen, Maße auf $size gerundet';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Klicken Sie auf den Scan, an den ein Blechteil angepasst werden soll, Maße auf $size gerundet';
  }

  @override
  String get promptScanFitRound =>
      'Geben Sie ein, worauf Maße gerundet werden, oder 0, um sie wie gemessen zu lassen';

  @override
  String get promptScanFitThickness =>
      'Geben Sie die Blechdicke ein, oder drücken Sie die Eingabetaste, um sie zu messen';

  @override
  String get promptScanFitting =>
      'Ebene Seiten, Biegungen und Löcher werden gesucht…';

  @override
  String get promptScanComparing =>
      'Abstand vom Scan zu den Teilen wird gemessen…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Blech $thickness dick (gemessen $measured), Biegungen: $bends, Löcher: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Blech $thickness dick, Biegungen: $bends, Löcher: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Die Hälfte des Scans liegt innerhalb von $half am Teil, 95 % innerhalb von $most';
  }

  @override
  String get noteScanUnproven =>
      'Noch nicht an echten Scans erprobt. Prüfen Sie die Maße am echten Teil, bevor Sie etwas fertigen.';

  @override
  String get noteScanSideUnknown =>
      'Der Scan zeigt nicht, auf welcher Seite das Material liegt. Wenn es falsch ist, machen Sie es rückgängig und verwenden Sie „Andere Seite“.';

  @override
  String get noteScanOtherSideOn =>
      'Das Material kommt auf die andere Seite des Scans';

  @override
  String get noteScanOtherSideOff =>
      'Das Material kommt auf die wahrscheinliche Seite des Scans';

  @override
  String noteScanLeftOut(int count) {
    return 'Weggelassene ebene Stücke, weil keine Biegung zum Verbinden gefunden wurde: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Gefüllte Lücken im Scan: $count. Prüfen Sie, dass keine davon ein Loch ist.';
  }

  @override
  String get noteScanFewEdges =>
      'Die Kanten des Blechs sind kaum im Scan, daher ist der Umriss weniger sicher';

  @override
  String get noteScanOneSide =>
      'Nur eine Seite des Blechs ist im Scan, daher kann die Dicke nicht gemessen werden';

  @override
  String get noteScanNoSheet => 'Kein ebenes Blech im Scan gefunden';

  @override
  String get noteScanNoFit => 'Kein Blechteil passt zum Scan';

  @override
  String get noteScanNoPart => 'Kein Teil ist in der Nähe des Scans';

  @override
  String get scanLegendInside => 'Innen';

  @override
  String get scanLegendOutside => 'Außen';

  @override
  String get scanLegendFar => 'Grau ist nicht in der Nähe eines Teils';

  @override
  String get commandViewEdit => 'Ansicht bearbeiten';

  @override
  String get helpViewEdit => 'Linien und Maßstab von 2D-Ansichten ändern';

  @override
  String get promptSelectViews => '2D-Ansichten wählen';

  @override
  String get promptEditView =>
      'Wählen, was geändert werden soll, oder Eingabetaste zum Beenden';

  @override
  String get noteNoViews => 'Darunter ist keine 2D-Ansicht von 3D-Teilen';

  @override
  String get noteCenterLinesOn => 'Mittellinien werden angezeigt';

  @override
  String get noteCenterLinesOff => 'Mittellinien werden nicht angezeigt';

  @override
  String get keywordCenterLines => 'Mittellinien';

  @override
  String get commandFourViews => 'Vier Ansichten';

  @override
  String get helpVports =>
      'Vorder-, Drauf-, Seiten- und Eckansicht des Modells in einem Layout';

  @override
  String promptFourViews(String projection) {
    return 'Erste Ecke für die vier Ansichten ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Im Modell ist nichts zu zeigen, oder es ist kein Platz für die Ansichten.';

  @override
  String get commandAlignViewport => 'Ansichtsfenster ausrichten';

  @override
  String get helpVpalign =>
      'Den Inhalt eines Ansichtsfensters an einem anderen ausrichten';

  @override
  String get promptAlignViewportTo =>
      'Ansichtsfenster, an dem ausgerichtet wird';

  @override
  String get promptAlignViewport => 'Ansichtsfenster, das ausgerichtet wird';

  @override
  String get noteViewportsNotInLine =>
      'Diese beiden Ansichten haben keine gemeinsame Richtung zum Ausrichten.';

  @override
  String get selectLayerObjects => 'Objekte darauf auswählen';

  @override
  String get zoomToLayer => 'Auf Layer zoomen';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Auf dem Layer $layer gibt es hier nichts zu zeigen oder auszuwählen.';
  }

  @override
  String get commandLayerCurrent => 'Layer aktuell setzen';

  @override
  String get commandToCurrentLayer => 'Auf aktuellen Layer verschieben';

  @override
  String get commandThawLayers => 'Alle Layer tauen';

  @override
  String get commandTurnOnLayers => 'Alle Layer einschalten';

  @override
  String get promptLayerObject => 'Objekt auf dem Layer wählen';

  @override
  String noteCurrentLayer(String name) {
    return 'Aktueller Layer: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'Der aktuelle Layer kann nicht gefroren werden';

  @override
  String get commandViewportLayers => 'Ansichtsfenster-Layer';

  @override
  String get helpVplayer =>
      'Layer nur in einem Ansichtsfenster ausblenden oder umfärben';

  @override
  String get promptViewportLayers =>
      'Objekt auf dem Layer anklicken oder Layernamen eingeben';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in diesem Ansichtsfenster';
  }

  @override
  String get promptLayerColor => 'Farbnummer (1 bis 255) oder Rot,Grün,Blau';

  @override
  String noteNoSuchLayer(String name) {
    return 'Kein Layer heißt $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name ist keine Farbe';
  }

  @override
  String get keywordReset => 'Zurücksetzen';

  @override
  String onlyInViewport(String viewport) {
    return 'Nur in $viewport';
  }

  @override
  String get colorInViewport => 'Farbe in diesem Ansichtsfenster';

  @override
  String get colorAsLayer => 'Wie der Layer';

  @override
  String get undoRenameBlock => 'Block umbenennen';

  @override
  String get undoDeleteBlock => 'Block löschen';

  @override
  String get selectBlockCopies => 'Kopien auswählen';

  @override
  String get zoomToBlockCopies => 'Auf Kopien zoomen';

  @override
  String noteBlockNotHere(String name) {
    return 'Vom Block \"$name\" gibt es hier keine Kopie zum Zeigen oder Auswählen.';
  }

  @override
  String get commandViewDetail => 'Detailansicht';

  @override
  String get helpViewDetail =>
      'Einen Teil einer 2D-Ansicht in größerem Maßstab zeichnen';

  @override
  String get promptDetailCenter => 'Mittelpunkt des Details angeben';

  @override
  String get promptDetailRadius => 'Radius des Details angeben';

  @override
  String get promptDetailPosition => 'Position der Detailansicht angeben';

  @override
  String get commandViewBreak => 'Ansicht unterbrechen';

  @override
  String get helpViewBreak => 'Die Mitte einer langen 2D-Ansicht auslassen';

  @override
  String get promptBreakStart => 'Anfang der Unterbrechung angeben';

  @override
  String get promptBreakEnd => 'Ende der Unterbrechung angeben';

  @override
  String get noteBreakTooShort =>
      'Die Unterbrechung ist zu kurz, um etwas auszulassen';

  @override
  String get keywordRestoreView => 'Wiederherstellen';

  @override
  String get commandViewUpdate => 'Ansichten aktualisieren';

  @override
  String get helpViewUpdate =>
      '2D-Ansichten nach Änderungen an Teilen neu zeichnen';

  @override
  String get promptUpdateViews =>
      '2D-Ansichten wählen oder Eingabetaste für alle';

  @override
  String get noteViewsUpdated => 'Die Ansichten sind aktuell';

  @override
  String get noteViewsKept =>
      'Ansichten von Teilen, die es nicht mehr gibt, blieben unverändert. Die anderen sind aktuell.';

  @override
  String get commandRuledShell => 'Regelschale';

  @override
  String get helpRuledShell =>
      'Ein Blech zwischen zwei Konturen biegen, etwa für einen Kanal';

  @override
  String get keywordInside => 'Innen';

  @override
  String get keywordOutside => 'Außen';

  @override
  String get promptRuledLower => 'Untere Kontur wählen, geschlossen oder offen';

  @override
  String get promptRuledUpper => 'Obere Kontur wählen';

  @override
  String promptRuledHeight(String distance) {
    return 'Höhe der oberen Kontur über der unteren angeben <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Blechdicke angeben <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Innenradius der Biegungen angeben <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Wählen Sie einen Kreis, einen Bogen oder eine Polylinie ohne freie Kurven.';

  @override
  String get noteRuledMixed =>
      'Beide Konturen müssen geschlossen oder beide offen sein.';

  @override
  String get commandXattach => 'Zeichnung anhängen';

  @override
  String get commandXref => 'Externe Referenz';

  @override
  String get helpXref => 'Externe Referenz neu laden, lösen oder binden';

  @override
  String promptXrefPlace(String name) {
    return 'Einfügepunkt für $name angeben';
  }

  @override
  String get promptXrefName => 'Namen der Referenz eingeben';

  @override
  String promptXrefAction(String name) {
    return 'Was soll mit $name geschehen?';
  }

  @override
  String get noteNoXrefs => 'Diese Zeichnung zeigt keine anderen Dateien.';

  @override
  String noteXrefNotRead(String name) {
    return 'Die Datei von $name wurde nicht gelesen.';
  }

  @override
  String get keywordReload => 'Neu laden';

  @override
  String get keywordDetach => 'Lösen';

  @override
  String get keywordBind => 'Binden';

  @override
  String get noteSheetJoinAlone =>
      'Körper werden immer nur mit einem Blechteil verbunden. Die anderen Teile wurden ausgelassen.';

  @override
  String get commandPull => 'Drücken und Ziehen';

  @override
  String get helpPull =>
      'Eine ebene Fläche eines Körpers herausziehen oder hineindrücken';

  @override
  String get promptPullFace => 'Ebene Fläche eines Körpers wählen';

  @override
  String get promptPullDistance =>
      'Angeben, wie weit die Fläche herausgezogen wird, unter null zum Hineindrücken';

  @override
  String get notePullFlat =>
      'Nur ebene Flächen von Körpern können gezogen werden.';

  @override
  String get notePullSheet =>
      'Flächen von Blechteilen können nicht gezogen werden. Ändern Sie stattdessen die Längen der Laschen.';

  @override
  String get notePullLinked =>
      'Dieses Teil gehört zu einer anderen Datei. Ändern Sie es dort.';

  @override
  String get notePullNone => 'An diesem Punkt ist kein Körper.';

  @override
  String get commandCutView => 'Aufschneiden';

  @override
  String get helpCutView =>
      'Die 3D-Ansicht mit einer Ebene aufschneiden, um hineinzusehen';

  @override
  String get promptCutFace =>
      'Auf eine Fläche klicken, um entlang ihr zu schneiden, oder in eine Bohrung, um durch ihre Mitte zu schneiden';

  @override
  String get promptCutAt => 'Schnittstelle anklicken oder eingeben';

  @override
  String get noteCutNothing => 'In 3D gibt es nichts zum Aufschneiden.';

  @override
  String get keywordFlip => 'Umkehren';

  @override
  String get commandShell => 'Aushöhlen';

  @override
  String get helpShell =>
      'Einen Volumenkörper aushöhlen und dabei Flächen offen lassen';

  @override
  String get promptShellFaces =>
      'Auf die Flächen eines Volumenkörpers klicken, die offen bleiben sollen';

  @override
  String promptShellWall(String thickness) {
    return 'Weitere offene Flächen anklicken oder die Wandstärke eingeben, unter null für Wände außen <$thickness>';
  }

  @override
  String get noteShellOther =>
      'Alle Flächen müssen zu einem Volumenkörper gehören.';

  @override
  String get noteShellSheet => 'Blechteile können nicht ausgehöhlt werden.';

  @override
  String get keywordClosed => 'Geschlossen';

  @override
  String get commandMaterial => 'Material';

  @override
  String get helpMaterial =>
      'Festlegen, woraus Teile bestehen, für Aussehen und Gewicht';

  @override
  String get promptMaterialParts => 'Teile wählen';

  @override
  String promptMaterialNow(String material) {
    return 'Material wählen, jetzt $material';
  }

  @override
  String get promptMaterial => 'Material wählen';

  @override
  String get promptMaterialName => 'Namen des Materials eingeben';

  @override
  String promptMaterialDensity(String density) {
    return 'Dichte in g/cm³ eingeben <$density>';
  }

  @override
  String get promptMaterialFinish => 'Glanz der Oberfläche wählen';

  @override
  String get noteMaterialNone =>
      'Keines davon ist ein Teil, das ein Material haben kann.';

  @override
  String get noteMaterialDensity => 'Eine Dichte muss über null liegen.';

  @override
  String noteMaterialMass(String mass) {
    return 'Gewicht: $mass kg';
  }

  @override
  String get keywordOther => 'Anderes';

  @override
  String get keywordNone => 'Keines';

  @override
  String get keywordFinish => 'Oberfläche';

  @override
  String get materialSteel => 'Stahl';

  @override
  String get materialStainless => 'Edelstahl';

  @override
  String get materialGalvanized => 'Verzinkter Stahl';

  @override
  String get materialPainted => 'Lackierter Stahl';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Messing';

  @override
  String get materialCopper => 'Kupfer';

  @override
  String get materialPlastic => 'Kunststoff';

  @override
  String get materialRubber => 'Gummi';

  @override
  String get materialWood => 'Holz';

  @override
  String get finishPlain => 'Einfach';

  @override
  String get finishMatte => 'Matt';

  @override
  String get finishGlossy => 'Glänzend';

  @override
  String get finishBrushed => 'Gebürstet';

  @override
  String get finishPolished => 'Poliert';

  @override
  String get commandLight => 'Licht';

  @override
  String get helpLight => 'Festlegen, woher das Licht in der 3D-Ansicht kommt';

  @override
  String get promptLight => 'Klicken, woher das Licht kommt';

  @override
  String promptLightSide(String angle) {
    return 'Eingeben, wie weit es von rechts kommt, in Grad, unter null für links <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Richtung im Grundriss eingeben, in Grad von X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Eingeben, wie weit es von oben kommt, in Grad <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Helligkeit in Prozent eingeben <$percent>';
  }

  @override
  String get noteLightNoView => 'Zuerst die Zeichnung in 3D drehen.';

  @override
  String get noteLightBrightness =>
      'Die Helligkeit muss zwischen 20 und 300 Prozent liegen.';

  @override
  String get keywordBrightness => 'Helligkeit';

  @override
  String get keywordViewer => 'Betrachter';

  @override
  String get keywordModel => 'Modell';
}
