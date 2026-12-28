// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class DartCadViewerLocalizationsNl extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get cancel => 'Annuleren';

  @override
  String get create => 'Maken';

  @override
  String get clear => 'Wissen';

  @override
  String get layersTitle => 'Lagen';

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
  String get newLayer => 'Nieuwe laag';

  @override
  String get layersShowAll => 'Alle';

  @override
  String get layersShowNone => 'Geen';

  @override
  String get layersFilterHint => 'Lagen filteren';

  @override
  String get noLayers => 'Geen lagen';

  @override
  String get noLayersMatch => 'Geen overeenkomende lagen';

  @override
  String get layerNameLabel => 'Naam';

  @override
  String get layerNameEmpty => 'Voer een naam in';

  @override
  String get layerNameTaken => 'Er bestaat al een laag met die naam';

  @override
  String get currentLayerTooltip => 'Huidige laag: nieuwe objecten komen hier';

  @override
  String get lockedLayerTooltip => 'Vergrendeld: niet selecteerbaar';

  @override
  String get showOnlyThisLayer => 'Alleen deze laag tonen';

  @override
  String get makeLayerCurrent => 'Huidig maken';

  @override
  String get lockLayer => 'Vergrendelen';

  @override
  String get unlockLayer => 'Ontgrendelen';

  @override
  String get layerColor => 'Kleur';

  @override
  String get layerOptions => 'Laagopties';

  @override
  String get undoLayerColor => 'Laagkleur';

  @override
  String get undoLockLayer => 'Laag vergrendelen';

  @override
  String get undoUnlockLayer => 'Laag ontgrendelen';

  @override
  String get freezeLayer => 'Bevriezen';

  @override
  String get thawLayer => 'Ontdooien';

  @override
  String get renameLayer => 'Hernoemen';

  @override
  String get deleteLayer => 'Verwijderen';

  @override
  String get deleteLayerBlocked =>
      'Laag 0, de huidige laag en lagen in gebruik kunnen niet worden verwijderd';

  @override
  String get frozenLayerTooltip =>
      'Bevroren: verborgen, met de blokken die erop geplaatst zijn';

  @override
  String get undoFreezeLayer => 'Laag bevriezen';

  @override
  String get undoThawLayer => 'Laag ontdooien';

  @override
  String get undoRenameLayer => 'Laag hernoemen';

  @override
  String get undoDeleteLayer => 'Laag verwijderen';

  @override
  String get undoLayerVisibility => 'Zichtbaarheid van lagen';

  @override
  String get colorByLayer => 'DoorLaag';

  @override
  String get colorByBlock => 'DoorBlok';

  @override
  String get colorRed => 'Rood';

  @override
  String get colorYellow => 'Geel';

  @override
  String get colorGreen => 'Groen';

  @override
  String get colorCyan => 'Cyaan';

  @override
  String get colorBlue => 'Blauw';

  @override
  String get colorMagenta => 'Magenta';

  @override
  String get colorWhite => 'Wit';

  @override
  String get colorGray => 'Grijs';

  @override
  String get colorLightGray => 'Lichtgrijs';

  @override
  String get linetypeContinuous => 'Doorgetrokken';

  @override
  String get lineweightDefault => 'Standaard';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Blok: $name';
  }

  @override
  String get formatUnknown => 'Onbekend';

  @override
  String get osnapEndpoint => 'Eindpunt';

  @override
  String get osnapMidpoint => 'Middelpunt';

  @override
  String get osnapCenter => 'Centrum';

  @override
  String get osnapQuadrant => 'Kwadrant';

  @override
  String get osnapNode => 'Knooppunt';

  @override
  String get osnapInsertion => 'Invoegpunt';

  @override
  String get osnapIntersection => 'Snijpunt';

  @override
  String get osnapPerpendicular => 'Loodrecht';

  @override
  String get osnapNearest => 'Dichtstbijzijnd';

  @override
  String polarReadout(String angle) {
    return 'Polair $angle°';
  }

  @override
  String get entityLine => 'Lijn';

  @override
  String get entityPoint => 'Punt';

  @override
  String get entityCircle => 'Cirkel';

  @override
  String get entityArc => 'Boog';

  @override
  String get entityEllipse => 'Ellips';

  @override
  String get entityPolyline => 'Polylijn';

  @override
  String get entity3dPolyline => '3D-polylijn';

  @override
  String get entitySolid => '2D-solid';

  @override
  String get entity3dFace => '3D-vlak';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Tekst';

  @override
  String get entityMText => 'MTekst';

  @override
  String get entityDimension => 'Maatvoering';

  @override
  String get entityBlockReference => 'Blokverwijzing';

  @override
  String get entityViewport => 'Viewport';

  @override
  String get entityHatch => 'Arcering';

  @override
  String get entityLeader => 'Verwijslijn';

  @override
  String get entityImage => 'Afbeelding';

  @override
  String get entityWipeout => 'Afdekking';

  @override
  String get entityMultiline => 'Multilijn';

  @override
  String get entityConstructionLine => 'Constructielijn';

  @override
  String get entityRay => 'Straal';

  @override
  String get entityTolerance => 'Tolerantie';

  @override
  String get entityAttributeDefinition => 'Attribuutdefinitie';

  @override
  String get commandLine => 'Lijn';

  @override
  String get commandPolyline => 'Polylijn';

  @override
  String get commandCircle => 'Cirkel';

  @override
  String get commandArc => 'Boog';

  @override
  String get commandRectangle => 'Rechthoek';

  @override
  String get commandText => 'Tekst';

  @override
  String get commandAttribute => 'Attribuut';

  @override
  String get commandBlock => 'Blok';

  @override
  String get commandInsert => 'Blok invoegen';

  @override
  String get commandEditBlock => 'Blok bewerken';

  @override
  String get commandUpdateAttributes => 'Attributen bijwerken';

  @override
  String get commandPoint => 'Punt';

  @override
  String get commandPolygon => 'Polygoon';

  @override
  String get commandDimension => 'Maatvoering';

  @override
  String get commandHatch => 'Arcering';

  @override
  String get commandMove => 'Verplaatsen';

  @override
  String get commandCut => 'Knippen';

  @override
  String get commandCopyBase => 'Kopiëren met basispunt';

  @override
  String get commandPaste => 'Plakken';

  @override
  String get commandPasteOriginal => 'Plakken op oorspronkelijke coördinaten';

  @override
  String get keywordOriginal => 'Oorspronkelijk';

  @override
  String get noteClipboardEmpty => 'Er is niets gekopieerd';

  @override
  String get helpCopyclip => 'Objecten naar het klembord kopiëren';

  @override
  String get helpCutclip => 'Objecten naar het klembord verplaatsen';

  @override
  String get helpCopybase =>
      'Objecten met een basispunt naar het klembord kopiëren';

  @override
  String get helpPasteclip => 'Plakken wat is gekopieerd, bij de aanwijzer';

  @override
  String get helpPasteorig => 'Plakken wat is gekopieerd, waar het was';

  @override
  String get commandCopy => 'Kopiëren';

  @override
  String get commandRotate => 'Roteren';

  @override
  String get commandScale => 'Schalen';

  @override
  String get commandMirror => 'Spiegelen';

  @override
  String get commandOffset => 'Verschuiven';

  @override
  String get commandStretch => 'Rekken';

  @override
  String get commandTrim => 'Bijsnijden';

  @override
  String get commandExtend => 'Verlengen';

  @override
  String get commandFillet => 'Afronden';

  @override
  String get commandChamfer => 'Afschuinen';

  @override
  String get commandBreak => 'Breken';

  @override
  String get commandArray => 'Reeks';

  @override
  String get commandJoin => 'Samenvoegen';

  @override
  String get commandExplode => 'Exploderen';

  @override
  String get commandMatchProperties => 'Eigenschappen overnemen';

  @override
  String get commandErase => 'Wissen';

  @override
  String get helpLine => 'Lijnsegmenten tekenen';

  @override
  String get helpPline => 'Een polylijn tekenen';

  @override
  String get helpCircle => 'Cirkel met middelpunt en straal';

  @override
  String get helpArc => 'Boog door drie punten';

  @override
  String get helpRectang => 'Rechthoek met twee hoeken';

  @override
  String get helpEllipse => 'Ellips via de assen';

  @override
  String get helpPolygon => 'Regelmatige polygoon via middelpunt of zijde';

  @override
  String get helpText => 'Tekst op één regel';

  @override
  String get helpMtext =>
      'Tekst op meerdere regels, afgebroken binnen een kader';

  @override
  String get helpPoint => 'Punt';

  @override
  String get helpAttdef =>
      'Tekst waarvoor elke blokreferentie een eigen waarde heeft';

  @override
  String get helpBlock =>
      'Maak een blok van objecten om telkens opnieuw in te voegen';

  @override
  String get helpInsert => 'Een blok invoegen';

  @override
  String get helpBedit => 'Een blok wijzigen op elke plek waar het staat';

  @override
  String get helpBclose => 'Het blok dat wordt bewerkt verlaten';

  @override
  String get helpAttsync =>
      'Geef geplaatste blokken de huidige attributen van hun blok';

  @override
  String get helpDimlinear => 'Horizontale of verticale maatvoering';

  @override
  String get helpDimaligned => 'Maatvoering uitgelijnd op twee punten';

  @override
  String get helpHatch => 'Een gebied of gesloten objecten vullen';

  @override
  String get helpStretch => 'De punten in een kruisend venster rekken';

  @override
  String get helpMatchprop =>
      'Eigenschappen van één object naar andere kopiëren';

  @override
  String get helpJoin => 'Verbonden lijnen, bogen en polylijnen samenvoegen';

  @override
  String get helpMove => 'Objecten verplaatsen';

  @override
  String get helpCopy => 'Objecten kopiëren';

  @override
  String get helpRotate => 'Objecten roteren';

  @override
  String get helpScale => 'Objecten schalen';

  @override
  String get helpMirror => 'Objecten spiegelen';

  @override
  String get helpOffset => 'Lijnen, cirkels, bogen en polylijnen verschuiven';

  @override
  String get helpTrim => 'Objecten bijsnijden op hun snijpunten';

  @override
  String get helpExtend =>
      'Lijnen, bogen en polylijnen verlengen tot de dichtstbijzijnde grens';

  @override
  String get helpFillet =>
      'De hoek tussen lijnen, bogen, cirkels of polylijnsegmenten afronden of haaks maken';

  @override
  String get helpChamfer => 'De hoek tussen twee lijnen afschuinen';

  @override
  String get helpBreak => 'Een deel van een object verwijderen of het splitsen';

  @override
  String get helpExplode => 'Blokken en polylijnen opsplitsen in hun delen';

  @override
  String get helpArray => 'Objecten in rijen en kolommen kopiëren';

  @override
  String get helpArraypolar => 'Objecten rond een middelpunt kopiëren';

  @override
  String get helpErase => 'Objecten wissen';

  @override
  String get helpUndo => 'De laatste wijziging ongedaan maken';

  @override
  String get helpRedo => 'Opnieuw';

  @override
  String get helpZoom => 'Zoom op alles of venster';

  @override
  String get helpDist => 'Een afstand meten';

  @override
  String get promptFirstPoint => 'Geef eerste punt op';

  @override
  String get promptNextPoint => 'Geef volgend punt op';

  @override
  String get promptStartPoint => 'Geef beginpunt op';

  @override
  String get promptCenterPoint => 'Geef middelpunt op';

  @override
  String get promptRadius => 'Geef straal op (typ een waarde of kies een punt)';

  @override
  String get promptArcStart => 'Geef beginpunt van boog op';

  @override
  String get promptArcSecond => 'Geef tweede punt van boog op';

  @override
  String get promptArcEnd => 'Geef eindpunt van boog op';

  @override
  String get promptFirstCorner => 'Geef eerste hoek op';

  @override
  String get promptOtherCorner => 'Geef andere hoek op (of @breedte,hoogte)';

  @override
  String get promptEllipseAxisStart => 'Geef eindpunt van as op';

  @override
  String get promptEllipseAxisEnd => 'Geef ander eindpunt van as op';

  @override
  String get promptEllipseCenter => 'Geef middelpunt van ellips op';

  @override
  String get promptEllipseOther => 'Geef afstand tot andere as op';

  @override
  String promptPolygonSides(String count) {
    return 'Voer aantal zijden in <$count>';
  }

  @override
  String get promptPolygonCenter => 'Geef middelpunt van polygoon op';

  @override
  String get promptPolygonFit =>
      'Ingeschreven in de cirkel of omgeschreven? <Ingeschreven>';

  @override
  String get promptPolygonEdgeStart => 'Geef eerste eindpunt van zijde op';

  @override
  String get promptPolygonEdgeEnd => 'Geef tweede eindpunt van zijde op';

  @override
  String get promptPoint => 'Geef een punt op';

  @override
  String get promptTextStart => 'Geef beginpunt van tekst op';

  @override
  String promptTextHeight(String height) {
    return 'Geef hoogte op <$height>';
  }

  @override
  String get promptTextRotation => 'Geef rotatiehoek van tekst op <0>';

  @override
  String promptTextStyle(String name) {
    return 'Voer naam van tekststijl in <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Er is geen tekststijl met de naam $name';
  }

  @override
  String get promptEnterText => 'Voer tekst in';

  @override
  String get promptAttributeTag =>
      'Geef de tag van het attribuut op (de naam, zonder spaties)';

  @override
  String get promptAttributeQuestion =>
      'Geef de vraag op die bij het invoegen van het blok wordt gesteld, of druk op Enter voor geen';

  @override
  String get promptAttributeDefault =>
      'Geef de standaardwaarde op, of druk op Enter voor geen';

  @override
  String get promptBlockName => 'Geef een naam voor het blok op';

  @override
  String promptRedefineBlock(String name) {
    return 'Blok \"$name\" bestaat al. Overal vervangen? <Nee>';
  }

  @override
  String get promptInsertName =>
      'Geef de naam op van het blok dat u wilt invoegen';

  @override
  String get promptEditBlock =>
      'Geef de naam op van het blok dat u wilt bewerken';

  @override
  String get promptSyncBlock =>
      'Geef de naam op van het blok waarvan de referenties moeten worden bijgewerkt';

  @override
  String get promptInsertionPoint => 'Geef het invoegpunt op';

  @override
  String get promptMtextCorner =>
      'Geef tegenoverliggende hoek op (of typ een breedte)';

  @override
  String get promptMtextNext =>
      'Voer volgende regel in (Enter om te voltooien)';

  @override
  String get promptSelectObjects => 'Selecteer objecten';

  @override
  String get promptBasePoint => 'Geef basispunt op';

  @override
  String get promptSecondPoint => 'Geef tweede punt op';

  @override
  String get promptSecondPointOrEnter =>
      'Geef tweede punt op (Enter om te voltooien)';

  @override
  String get promptRotationAngle => 'Geef rotatiehoek op';

  @override
  String get promptScaleFactor => 'Geef schaalfactor op';

  @override
  String get promptMirrorFirst => 'Geef eerste punt van spiegellijn op';

  @override
  String get promptMirrorSecond => 'Geef tweede punt van spiegellijn op';

  @override
  String get promptEraseSource => 'Bronobjecten wissen? <Nee>';

  @override
  String get promptOffsetDistance => 'Geef verschuivingsafstand op';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Geef verschuivingsafstand op <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Selecteer object om te verschuiven (Enter om te voltooien)';

  @override
  String get promptOffsetSide => 'Geef punt op aan de kant van de verschuiving';

  @override
  String get promptTrimSelect =>
      'Selecteer object om bij te snijden (Enter om te voltooien)';

  @override
  String get promptExtendSelect =>
      'Selecteer object om te verlengen (Enter om te voltooien)';

  @override
  String promptFilletRadius(String radius) {
    return 'Geef afrondingsstraal op <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Selecteer eerste object (straal $radius)';
  }

  @override
  String get promptFilletSecond => 'Selecteer tweede object';

  @override
  String get promptChamferSecond => 'Selecteer tweede lijn';

  @override
  String promptChamferDistance1(String distance) {
    return 'Geef eerste afschuinafstand op <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Geef tweede afschuinafstand op <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Selecteer eerste lijn (afstanden $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Selecteer object om te breken';

  @override
  String get promptBreakFirst => 'Geef eerste breekpunt op';

  @override
  String get promptBreakSecond =>
      'Geef tweede breekpunt op (@ splitst zonder opening)';

  @override
  String get promptArrayRows => 'Voer aantal rijen in <1>';

  @override
  String get promptArrayColumns => 'Voer aantal kolommen in <4>';

  @override
  String get promptArrayRowGap => 'Geef de afstand tussen rijen op';

  @override
  String get promptArrayColumnGap => 'Geef de afstand tussen kolommen op';

  @override
  String get promptPolarCenter => 'Geef middelpunt van reeks op';

  @override
  String get promptPolarCount => 'Voer aantal items in <6>';

  @override
  String get promptPolarAngle => 'Geef de te vullen hoek op <360>';

  @override
  String get promptDimFirst => 'Geef oorsprong van eerste maathulplijn op';

  @override
  String get promptDimSecond => 'Geef oorsprong van tweede maathulplijn op';

  @override
  String get promptDimLocation => 'Geef positie van maatlijn op';

  @override
  String promptHatchPick(String pattern) {
    return 'Klik in een gebied om te arceren ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Selecteer gesloten grenzen, Enter om te arceren ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Geef eerste hoek van kruisend venster op';

  @override
  String get promptStretchOpposite => 'Geef tegenoverliggende hoek op';

  @override
  String get promptMatchSource => 'Selecteer bronobject';

  @override
  String get promptMatchDestination =>
      'Selecteer doelobject(en) (Enter om te voltooien)';

  @override
  String get keywordClose => 'Sluiten';

  @override
  String get keywordUndo => 'Ongedaan';

  @override
  String get keywordYes => 'Ja';

  @override
  String get keywordNo => 'Nee';

  @override
  String get keywordRadius => 'Straal';

  @override
  String get keywordCenter => 'Middelpunt';

  @override
  String get keywordEdge => 'Zijde';

  @override
  String get keywordInscribed => 'Ingeschreven';

  @override
  String get keywordCircumscribed => 'Omgeschreven';

  @override
  String get keywordHeight => 'Hoogte';

  @override
  String get keywordDistance => 'Afstand';

  @override
  String get keywordFirst => 'Eerste punt';

  @override
  String get keywordSolid => 'Massief';

  @override
  String get keywordLines => 'Lijnen';

  @override
  String get keywordCross => 'Kruis';

  @override
  String get noteOffsetNothing =>
      'Op die afstand blijft er niets van het object over.';

  @override
  String get noteNoBoundary => 'Geen grens in die richting.';

  @override
  String get noteNoCuttingEdge => 'Object kruist geen snijrand.';

  @override
  String get noteFilletUnsupported =>
      'FILLET werkt op lijnen, bogen, cirkels en 2D-polylijnen.';

  @override
  String get noteFilletFailed => 'Een afronding met die straal past daar niet.';

  @override
  String get noteChamferFailed =>
      'Lijnen zijn evenwijdig of te kort voor die afstanden.';

  @override
  String get noteBreakUnsupported =>
      'BREAK werkt op lijnen, bogen, cirkels, ellipsen en polylijnen.';

  @override
  String get noteBreakFailed => 'Niets te breken tussen die punten.';

  @override
  String get noteNothingExplodes =>
      'Niets in de selectie kan worden geëxplodeerd.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objecten konden niet worden geëxplodeerd.',
      one: '1 object kon niet worden geëxplodeerd.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'De geselecteerde objecten omsluiten geen gesloten gebied.';

  @override
  String get noteHatchNoArea => 'Geen gesloten gebied rond dat punt.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'De grens heeft $countString openingen, de breedste $size bij $point.',
      one: 'De grens heeft een opening van $size bij $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'Niets in de selectie sluit eind op eind aan.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString objecten samengevoegd tot een polylijn.',
      one: '1 object samengevoegd tot een polylijn.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Dat kan geen bloknaam zijn.';

  @override
  String noteBlockInItself(String name) {
    return 'Blok \"$name\" kan zichzelf niet bevatten.';
  }

  @override
  String get noteNoBlocks =>
      'Deze tekening heeft geen blokken. Maak er een met BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Er is geen blok \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString blokreferenties bijgewerkt.',
      one: '1 blokreferentie bijgewerkt.',
      zero: 'Niets bij te werken.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Opdracht: $name';
  }

  @override
  String get historyCancel => '*Annuleren*';

  @override
  String historyUndid(String label) {
    return '$label ongedaan gemaakt';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Onbekende opdracht \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Ongeldige invoer \"$input\".';
  }

  @override
  String get undoEdit => 'Bewerken';

  @override
  String get undoAdd => 'Toevoegen';

  @override
  String get undoProperties => 'Eigenschappen';

  @override
  String get undoGripEdit => 'Gripbewerking';

  @override
  String get promptAreaObject => 'Selecteer een gesloten object';

  @override
  String get keywordObject => 'Object';

  @override
  String noteArea(String area, String perimeter) {
    return 'Oppervlakte $area, omtrek $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Totale oppervlakte $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Dat object is niet gesloten en heeft dus geen oppervlakte.';

  @override
  String get helpArea => 'Een oppervlakte en de omtrek meten';

  @override
  String get helpFind => 'Tekst zoeken in de tekening';

  @override
  String get findHint => 'Tekst zoeken';

  @override
  String get findNoMatches => 'Geen resultaten';

  @override
  String get findPrevious => 'Vorig resultaat (Shift+Enter)';

  @override
  String get findNext => 'Volgend resultaat (Enter)';

  @override
  String get findClose => 'Sluiten (Esc)';

  @override
  String get keywordAngle => 'Hoek';

  @override
  String get keywordDiameter => 'Diameter';

  @override
  String get keywordDirection => 'Richting';

  @override
  String get keywordHalfwidth => 'Halve breedte';

  @override
  String get keywordLength => 'Lengte';

  @override
  String get keywordPoints => 'Punten';

  @override
  String get keywordReference => 'Referentie';

  @override
  String get keywordSecond => 'Tweede punt';

  @override
  String get keywordWidth => 'Breedte';

  @override
  String get promptCircleFirst => 'Geef eerste punt op cirkel op';

  @override
  String get promptCircleSecond => 'Geef tweede punt op cirkel op';

  @override
  String get promptCircleThird => 'Geef derde punt op cirkel op';

  @override
  String get promptDiameter =>
      'Geef diameter op (typ een waarde of kies een punt)';

  @override
  String get promptDiameterFirst => 'Geef eerste eindpunt van diameter op';

  @override
  String get promptDiameterSecond => 'Geef tweede eindpunt van diameter op';

  @override
  String promptWidthStart(String width) {
    return 'Geef beginbreedte op <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Geef eindbreedte op <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Geef halve beginbreedte op <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Geef halve eindbreedte op <$width>';
  }

  @override
  String get promptSegmentLength => 'Geef lengte van segment op';

  @override
  String get promptArcAngle => 'Geef ingesloten hoek op';

  @override
  String get promptArcRadius => 'Geef straal van boog op';

  @override
  String get promptArcDirection => 'Geef beginrichting van boog op';

  @override
  String get promptChordLength => 'Geef lengte van koorde op';

  @override
  String get promptChordDirection => 'Geef richting van koorde op';

  @override
  String get promptReferenceAngle => 'Geef referentiehoek op <0>';

  @override
  String get promptReferenceLength => 'Geef referentielengte op <1>';

  @override
  String get promptNewAngle => 'Geef nieuwe hoek op';

  @override
  String get promptNewLength => 'Geef nieuwe lengte op';

  @override
  String notePolylineWidth(String width) {
    return 'Huidige lijnbreedte is $width';
  }

  @override
  String get keywordAll => 'Alles';

  @override
  String get keywordLast => 'Laatste';

  @override
  String get keywordPrevious => 'Vorige';

  @override
  String get keywordExtents => 'Alles tonen';

  @override
  String get promptZoom => 'Sleep een kader of typ een schaal, zoals 2x';

  @override
  String get keywordFence => 'Hek';

  @override
  String get keywordBase => 'Basis';

  @override
  String get keywordExit => 'Afsluiten';

  @override
  String get promptStretchPoint => 'Geef rekpunt op';

  @override
  String get promptRemoveObjects =>
      'Selecteer objecten om uit de selectie te verwijderen';

  @override
  String get commandLengthen => 'Verlengen';

  @override
  String get commandDivide => 'Verdelen';

  @override
  String get commandMeasure => 'Afpassen';

  @override
  String get commandAlign => 'Uitlijnen';

  @override
  String get helpLengthen => 'Lengte van lijnen, bogen en polylijnen wijzigen';

  @override
  String get helpDivide =>
      'Punten tussen gelijke delen van een object plaatsen';

  @override
  String get helpMeasure =>
      'Punten op gelijke afstanden langs een object plaatsen';

  @override
  String get helpAlign =>
      'Objecten verplaatsen en draaien om ze met punten uit te lijnen';

  @override
  String get keywordDelta => 'Delta';

  @override
  String get keywordDynamic => 'Dynamisch';

  @override
  String get keywordPercent => 'Procent';

  @override
  String get keywordTotal => 'Totaal';

  @override
  String get promptLengthenFirst =>
      'Kies hoe de lengte verandert, of selecteer een object om die te zien';

  @override
  String get promptLengthenSelect =>
      'Selecteer te wijzigen object (Enter om te voltooien)';

  @override
  String get promptLengthenEnd => 'Geef nieuw eindpunt op';

  @override
  String get promptLengthenDelta => 'Voer lengteverandering in';

  @override
  String get promptLengthenDeltaAngle => 'Voer hoekverandering in';

  @override
  String get promptLengthenPercent => 'Voer percentage van huidige lengte in';

  @override
  String get promptLengthenTotal => 'Voer totale lengte in';

  @override
  String get promptLengthenTotalAngle => 'Voer totale hoek in';

  @override
  String noteLength(String length) {
    return 'Lengte $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Lengte $length, ingesloten hoek $angle';
  }

  @override
  String get noteLengthenFailed => 'Het object kan die lengte niet krijgen';

  @override
  String get noteLengthenUnsupported =>
      'Alleen lijnen, bogen en open polylijnen kunnen worden verlengd';

  @override
  String get noteLengthenArcsOnly =>
      'Alleen bogen kunnen via de hoek worden verlengd';

  @override
  String get promptDivideSelect => 'Selecteer te verdelen object';

  @override
  String get promptDivideCount => 'Voer aantal segmenten in';

  @override
  String get promptMeasureSelect => 'Selecteer af te passen object';

  @override
  String get promptMeasureStep => 'Voer segmentlengte in';

  @override
  String get noteDivideUnsupported =>
      'Langs dat object kunnen geen punten worden geplaatst';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Punten toegevoegd: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Geef eerste bronpunt op';

  @override
  String get promptAlignTo1 => 'Geef eerste doelpunt op';

  @override
  String get promptAlignFrom2 =>
      'Geef tweede bronpunt op (Enter om alleen te verplaatsen)';

  @override
  String get promptAlignTo2 => 'Geef tweede doelpunt op';

  @override
  String get promptAlignFrom3 =>
      'Geef derde bronpunt op (Enter om door te gaan)';

  @override
  String get promptAlignTo3 => 'Geef derde doelpunt op';

  @override
  String get promptAlignScale =>
      'Objecten schalen naar de uitlijnpunten? <Nee>';

  @override
  String get helpMview => 'Het model op een layout tonen, in een viewport';

  @override
  String get keywordFit => 'Passend';

  @override
  String get noteViewportOnLayout =>
      'Viewports horen op een layout. Open eerst een layout.';

  @override
  String get commandSelectSimilar => 'Vergelijkbare selecteren';

  @override
  String get commandIsolateObjects => 'Objecten isoleren';

  @override
  String get commandHideObjects => 'Objecten verbergen';

  @override
  String get commandShowHidden => 'Verborgen objecten tonen';

  @override
  String get helpSelectSimilar =>
      'Objecten selecteren die op de gekozen objecten lijken';

  @override
  String get helpIsolateObjects =>
      'Alles verbergen behalve de gekozen objecten';

  @override
  String get helpLayiso => 'Alleen de lagen van de gekozen objecten tonen';

  @override
  String get helpLayuniso =>
      'Lagen terughalen die LAYISO verborg of vergrendelde';

  @override
  String get helpLayoff => 'Lagen van de gekozen objecten uitschakelen';

  @override
  String get keywordSettings => 'Instellingen';

  @override
  String get keywordOff => 'Uit';

  @override
  String promptSimilarBy(String properties) {
    return 'Zelfde type en: $properties';
  }

  @override
  String get promptLayisoOthers => 'Andere lagen';

  @override
  String get noteNothingHidden => 'Er zijn geen objecten verborgen';

  @override
  String get noteNoIsolatedLayers => 'Geen lagen om terug te halen';

  @override
  String get keywordLayer => 'Laag';

  @override
  String get keywordColor => 'Kleur';

  @override
  String get keywordLinetype => 'Lijntype';

  @override
  String get keywordLineweight => 'Lijndikte';

  @override
  String get keywordName => 'Naam';

  @override
  String get keywordLock => 'Vergrendelen';

  @override
  String get commandDonut => 'Ring';

  @override
  String get helpSpline => 'Vloeiende kromme door punten';

  @override
  String get helpXline => 'Hulplijn zonder uiteinden';

  @override
  String get helpRay => 'Lijn die bij een punt begint en nooit eindigt';

  @override
  String get helpDonut => 'Gevulde ring of schijf';

  @override
  String get helpList => 'Laag, positie en grootte van objecten tonen';

  @override
  String get helpId => 'Coördinaten van een punt tonen';

  @override
  String get helpCal => 'Een berekening uitvoeren';

  @override
  String get promptExpression => 'Typ een berekening';

  @override
  String get keywordHorizontal => 'Horizontaal';

  @override
  String get keywordVertical => 'Verticaal';

  @override
  String get keywordBisect => 'Bissectrice';

  @override
  String get keywordThrough => 'Door punt';

  @override
  String get keywordMethod => 'Methode';

  @override
  String get keywordFitPoints => 'Passend';

  @override
  String get keywordControl => 'Controlepunten';

  @override
  String get promptThroughPoint => 'Geef doorgaand punt op';

  @override
  String get promptXlineAngle => 'Voer hoek van lijn in <0>';

  @override
  String get promptSelectLine => 'Selecteer een rechte lijn';

  @override
  String get promptAngleVertex => 'Geef hoekpunt op';

  @override
  String get promptAngleStart => 'Geef beginpunt van hoek op';

  @override
  String get promptAngleEnd => 'Geef eindpunt van hoek op';

  @override
  String get promptOffsetOrThrough =>
      'Geef verschuivingsafstand op <Door punt>';

  @override
  String get noteNotALine => 'Dat object is geen rechte lijn';

  @override
  String get promptSplineMethod =>
      'Tekenen door paspunten of met controlepunten?';

  @override
  String get promptFirstControlPoint => 'Geef eerste controlepunt op';

  @override
  String get promptNextControlPoint => 'Geef volgend controlepunt op';

  @override
  String get promptStartTangent =>
      'Geef beginraaklijn op (Enter voor een natuurlijk einde)';

  @override
  String get promptEndTangent =>
      'Geef eindraaklijn op (Enter voor een natuurlijk einde)';

  @override
  String promptDonutInner(String diameter) {
    return 'Geef binnendiameter op <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Geef buitendiameter op <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Geef middelpunt van ring op (Enter om te voltooien)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Objecten: $countString, totale lengte $length';
  }

  @override
  String get helpDimradius => 'Straal van een cirkel of boog';

  @override
  String get helpDimdiameter => 'Diameter van een cirkel of boog';

  @override
  String get helpDimangular =>
      'Hoek tussen lijnen, van een boog of bij een hoekpunt';

  @override
  String get helpDimordinate => 'X- of Y-coördinaat van een punt';

  @override
  String get helpDimcontinue => 'Maatvoeringen op een rij vanaf de laatste';

  @override
  String get helpDimbaseline =>
      'Maatvoeringen met hetzelfde begin als de laatste';

  @override
  String get keywordAligned => 'Uitgelijnd';

  @override
  String get keywordAngular => 'Hoekmaat';

  @override
  String get keywordOrdinate => 'Coördinaat';

  @override
  String get keywordContinue => 'Doorgaan';

  @override
  String get keywordBaseline => 'Basislijn';

  @override
  String get keywordSelect => 'Selecteren';

  @override
  String get keywordXdatum => 'X-coördinaat';

  @override
  String get keywordYdatum => 'Y-coördinaat';

  @override
  String get promptDimArc => 'Selecteer boog of cirkel';

  @override
  String get promptDimAngle =>
      'Selecteer boog, cirkel of lijn (Enter om een hoekpunt op te geven)';

  @override
  String get promptDimSecondLine => 'Selecteer tweede lijn';

  @override
  String get promptDimVertex => 'Geef hoekpunt op';

  @override
  String get promptDimAngleFirst => 'Geef eerste eindpunt van hoek op';

  @override
  String get promptDimAngleSecond => 'Geef tweede eindpunt van hoek op';

  @override
  String get promptDimArcLocation => 'Geef positie van maatboog op';

  @override
  String get promptDimFeature => 'Geef het te bematen punt op';

  @override
  String get promptDimLeaderEnd => 'Geef eindpunt van aanhaallijn op';

  @override
  String get promptDimSelect =>
      'Selecteer de maatvoering om mee door te gaan, bij het te gebruiken uiteinde';

  @override
  String get noteDimArc => 'Kies een boog of cirkel.';

  @override
  String get noteDimAngle => 'Kies een boog, cirkel of lijn.';

  @override
  String get noteDimLine => 'Kies een lijn.';

  @override
  String get noteDimParallel =>
      'Die lijnen zijn evenwijdig, dus er is geen hoek tussen.';

  @override
  String get noteDimNone => 'Er is nog geen maatvoering om mee door te gaan.';

  @override
  String get noteDimContinue =>
      'Straal- en diametermaten kunnen niet worden voortgezet.';

  @override
  String get commandPedit => 'Polylijn bewerken';

  @override
  String get helpPedit =>
      'Een polylijn bewerken: samenvoegen, breedte, hoekpunten, krommen';

  @override
  String get keywordOpen => 'Openen';

  @override
  String get keywordDecurve => 'Rechttrekken';

  @override
  String get keywordReverse => 'Omkeren';

  @override
  String get keywordAddVertex => 'Hoekpunt toevoegen';

  @override
  String get keywordRemoveVertex => 'Hoekpunt verwijderen';

  @override
  String get keywordMultiple => 'Meerdere';

  @override
  String get promptPedit => 'Selecteer een polylijn, lijn of boog';

  @override
  String get promptPeditOption =>
      'Kies wat u wilt wijzigen (Enter om te voltooien)';

  @override
  String get promptPeditWidth => 'Geef nieuwe breedte voor alle segmenten op';

  @override
  String get promptAddVertex =>
      'Klik op de polylijn waar een hoekpunt moet komen (Enter als u klaar bent)';

  @override
  String get promptPlaceVertex => 'Geef de plaats van het nieuwe hoekpunt op';

  @override
  String get promptRemoveVertex =>
      'Klik op een hoekpunt om het te verwijderen (Enter als u klaar bent)';

  @override
  String get notePeditUnsupported =>
      'Alleen polylijnen, lijnen en bogen kunnen zo worden bewerkt';

  @override
  String get notePeditNoCurve => 'Een kromme heeft minstens drie punten nodig';

  @override
  String get noteVertexNeeded =>
      'De polylijn heeft de overige hoekpunten nodig';

  @override
  String get osnapTangent => 'Raaklijn';

  @override
  String get osnapNone => 'Geen';

  @override
  String noteNoSnap(String snap) {
    return 'Hier niet gevonden: $snap';
  }

  @override
  String get noteHeightIgnored => 'De Z-waarde is genegeerd';

  @override
  String get helpMspace => 'In een viewport van de layout aan het model werken';

  @override
  String get helpPspace => 'Van een viewport terug naar de layout';

  @override
  String get noteNoViewport =>
      'Deze layout heeft geen viewport om in te werken. Teken er een met MVIEW.';

  @override
  String get freezeInViewport => 'Bevriezen in deze viewport';

  @override
  String get thawInViewport => 'Ontdooien in deze viewport';

  @override
  String get keywordStyle => 'Stijl';

  @override
  String get newLayout => 'Nieuwe layout';

  @override
  String get copyLayout => 'Layout kopiëren';

  @override
  String get renameLayout => 'Layout hernoemen';

  @override
  String get deleteLayout => 'Layout verwijderen';

  @override
  String get pageSetup => 'Pagina-instelling';

  @override
  String get layoutMenu => 'Layoutopties';

  @override
  String get layoutNameTaken => 'Er bestaat al een layout met die naam';

  @override
  String get layoutNameInvalid =>
      'Een naam mag niet langer zijn dan 255 tekens en geen van deze tekens bevatten: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Revisiewolk';

  @override
  String get commandOverkill => 'Duplicaten verwijderen';

  @override
  String get commandPurge => 'Opschonen';

  @override
  String get helpCloud => 'Revisiewolk rond een wijziging';

  @override
  String get helpOverkill => 'Dubbele en overlappende objecten verwijderen';

  @override
  String get helpPurge =>
      'Blokken, lagen en stijlen verwijderen die nergens worden gebruikt';

  @override
  String get keywordArcLength => 'Booglengte';

  @override
  String get keywordRectangular => 'Rechthoekig';

  @override
  String get keywordPolygonal => 'Veelhoekig';

  @override
  String get keywordBlocks => 'Blokken';

  @override
  String get keywordLayers => 'Lagen';

  @override
  String get keywordLinetypes => 'Lijntypen';

  @override
  String get keywordTextStyles => 'Tekststijlen';

  @override
  String get keywordDimStyles => 'Maatstijlen';

  @override
  String promptCloudArc(String length) {
    return 'Geef booglengte op <$length>';
  }

  @override
  String get promptCloudObject => 'Selecteer het object dat een wolk wordt';

  @override
  String get promptPurge =>
      'Kies wat u wilt verwijderen (Enter om te voltooien)';

  @override
  String get noteCloudUnsupported => 'Dat object kan geen wolk worden';

  @override
  String get noteNoDuplicates =>
      'Geen dubbele of overlappende objecten gevonden';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Duplicaten verwijderd: $duplicatesString, samengevoegd met andere: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Niets ongebruikts om te verwijderen';

  @override
  String noteUnused(String list) {
    return 'Ongebruikt: $list';
  }

  @override
  String notePurged(String list) {
    return 'Verwijderd: $list';
  }

  @override
  String get promptBlocksAlong => 'Blokken met het object meedraaien? <Ja>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Blokken toegevoegd: $countString';
  }

  @override
  String get commandClipViewport => 'Viewport bijsnijden';

  @override
  String get helpVpclip => 'Een viewport in een andere vorm bijsnijden';

  @override
  String get promptViewport => 'Selecteer een viewport';

  @override
  String get promptViewportShape =>
      'Selecteer een gesloten object als rand van de viewport';

  @override
  String get noteViewportShape =>
      'Een viewport kan worden bijgesneden tot een gesloten polylijn, cirkel, ellips of gesloten spline die plat op het blad ligt.';

  @override
  String get keywordDelete => 'Verwijderen';

  @override
  String get promptLeaderStart => 'Geef op waar de pijl naar wijst';

  @override
  String get promptLeaderNext =>
      'Geef volgend punt op (Enter om de notitie te typen)';

  @override
  String get promptLeaderText => 'Voer de notitie in (Enter voor geen)';

  @override
  String get helpLeader => 'Pijl met een notitie';

  @override
  String get promptPolyline2d => 'Selecteer een 2D-polylijn';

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

    return 'Gewijzigde hoeken: $doneString, ongewijzigd: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER werkt op lijnen en op twee segmenten van dezelfde 2D-polylijn.';

  @override
  String get keywordArea => 'Oppervlakte';

  @override
  String get keywordDimensions => 'Afmetingen';

  @override
  String promptLineWidth(String width) {
    return 'Geef lijnbreedte op <$width>';
  }

  @override
  String get promptRectArea => 'Voer oppervlakte van de rechthoek in';

  @override
  String get promptRectWidth => 'Geef breedte van de rechthoek op';

  @override
  String get promptRectHeight => 'Geef hoogte van de rechthoek op';

  @override
  String get promptRectSide =>
      'Klik aan de kant van de hoek waar de rechthoek komt';

  @override
  String get keywordTwoTangents => '2 raaklijnen, straal';

  @override
  String get keywordThreeTangents => '3 raaklijnen';

  @override
  String get promptTangentFirst =>
      'Selecteer eerste object dat de cirkel raakt';

  @override
  String get promptTangentSecond =>
      'Selecteer tweede object dat de cirkel raakt';

  @override
  String get promptTangentThird => 'Selecteer derde object dat de cirkel raakt';

  @override
  String promptTangentRadius(String radius) {
    return 'Geef straal van cirkel op <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Een cirkel kan lijnen, bogen, cirkels en 2D-polylijnen raken.';

  @override
  String get noteNoTangentCircle => 'Zo\'n cirkel raakt deze objecten niet.';

  @override
  String get commandExtrude => 'Extruderen';

  @override
  String get commandRevolve => 'Wentelen';

  @override
  String get commandSweep => 'Sweep';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude =>
      'Een lichaam maken door een omtrek omhoog te trekken';

  @override
  String get helpRevolve =>
      'Een lichaam maken door een omtrek om een as te draaien';

  @override
  String get helpSweep =>
      'Een lichaam maken door een omtrek langs een pad te voeren';

  @override
  String get helpLoft => 'Een lichaam maken tussen omtrekken boven elkaar';

  @override
  String get keywordTaper => 'Afschuining';

  @override
  String promptExtrudeHeight(String height) {
    return 'Geef hoogte van extrusie op <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Geef hoek van afschuining op <$angle>';
  }

  @override
  String get promptAxisStart => 'Geef begin van as op';

  @override
  String get promptAxisEnd => 'Geef einde van as op';

  @override
  String get promptAxisObject => 'Selecteer een lijn als as';

  @override
  String promptRevolveAngle(String angle) {
    return 'Geef omwentelingshoek op <$angle>';
  }

  @override
  String get promptSweepPath => 'Selecteer het pad om te volgen';

  @override
  String get notePathUnsupported =>
      'Een pad kan een lijn, een kromme, een helix of een 2D-polylijn zijn. 3D-polylijnen en hellende lijnen werken nog niet.';

  @override
  String get promptLoftSection =>
      'Selecteer gesloten omtrekken van onder naar boven (Enter als u klaar bent)';

  @override
  String get promptLoftTip => 'Geef punt op waar het lichaam eindigt';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Geef hoogte van omtrek $number boven de vorige op <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Er is een gesloten omtrek nodig: een cirkel, een gesloten polylijn, of lijnen en bogen die op elkaar aansluiten.';

  @override
  String noteSolidFailed(String reason) {
    return 'Het lichaam kan niet worden gemaakt: $reason';
  }

  @override
  String get commandUnion => 'Vereniging';

  @override
  String get commandSubtract => 'Aftrekking';

  @override
  String get commandIntersect => 'Doorsnede';

  @override
  String get helpUnion => 'Solids tot één samenvoegen';

  @override
  String get helpSubtract => 'Solids van andere aftrekken';

  @override
  String get helpIntersect => 'Alleen behouden wat solids gemeen hebben';

  @override
  String get promptSolidsToCombine =>
      'Selecteer de solids om te combineren (Enter als u klaar bent)';

  @override
  String get promptSolidsToCutAway =>
      'Selecteer de solids die worden afgetrokken (Enter als u klaar bent)';

  @override
  String get noteNeedsSolids => 'Er zijn niet genoeg solids geselecteerd.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Overgeslagen: $countString. Plaatwerk, gespiegelde of uitgerekte onderdelen en andere objecten kunnen niet worden gecombineerd.';
  }

  @override
  String get noteSeenFromEdge =>
      'Draai de weergave iets: het tekenvlak is vanaf de rand te zien';

  @override
  String get showAllLayers => 'Alle lagen tonen';

  @override
  String get hideAllLayers => 'Alle lagen verbergen';

  @override
  String get promptPartsToCutFrom =>
      'Selecteer solids of een plaatwerkdeel om uit te snijden (Enter als u klaar bent)';

  @override
  String get noteSheetAlone =>
      'Plaatwerk wordt deel voor deel gesneden. De andere delen zijn overgeslagen.';

  @override
  String get commandScanAlign => 'Scan uitlijnen';

  @override
  String get helpScanAlign => 'Een 3D-scan waterpas, haaks en op nul zetten';

  @override
  String get promptScanLevel =>
      'Klik op de vloer of een ander vlak om waterpas te zetten, of druk op Enter om over te slaan';

  @override
  String get promptScanSquare =>
      'Klik op een muur of zijkant om haaks op X en Y te zetten, of druk op Enter om over te slaan';

  @override
  String get promptScanZero =>
      'Klik op het punt voor X 0, Y 0, of druk op Enter om te stoppen';

  @override
  String get promptScanLooking => 'Vloer en muren zoeken…';

  @override
  String get keywordAutomatic => 'Automatisch';

  @override
  String get noteNeedsScan => 'Klik op een 3D-scan, in de 3D-weergave';

  @override
  String get noteScanNotFlat => 'Daar is geen vlak oppervlak gevonden';

  @override
  String get noteScanNotUpright =>
      'Dat ligt horizontaal. Klik op iets dat rechtop staat.';

  @override
  String measureGap(String length) {
    return 'Tussen de vlakken $length';
  }

  @override
  String get helpMove3d =>
      'Objecten in elke richting verplaatsen, ook omhoog en omlaag';

  @override
  String get helpRotate3d => 'Objecten roteren om een as door een punt';

  @override
  String get helpRotateAxis =>
      'Objecten roteren om een willekeurige lijn in de ruimte';

  @override
  String get helpScale3d =>
      'Objecten schalen ten opzichte van een punt in de ruimte';

  @override
  String get helpMirror3d => 'Objecten spiegelen in een willekeurig vlak';

  @override
  String get helpArray3d =>
      'Objecten kopiëren in rijen, kolommen en niveaus, of rond een as';

  @override
  String get promptAxisThrough => 'Geef een punt op de as op';

  @override
  String get promptAxisCurve => 'Selecteer een lijn, cirkel of boog';

  @override
  String get promptAxisDirection => 'Geef de richting van de as op';

  @override
  String get promptAngleOrStart => 'Geef rotatiehoek of beginpunt op';

  @override
  String get promptPlaneFirst => 'Geef eerste punt op het spiegelvlak op';

  @override
  String get promptPlaneSecond => 'Geef tweede punt op het spiegelvlak op';

  @override
  String get promptPlaneThird => 'Geef derde punt op het spiegelvlak op';

  @override
  String get promptPlaneThrough => 'Geef een punt op het vlak op';

  @override
  String get promptPlaneFacing =>
      'Geef een punt op waar het vlak naartoe wijst';

  @override
  String get promptPlaneObject =>
      'Selecteer een cirkel, boog, vlakke polylijn of vlak';

  @override
  String get promptArrayType => 'Geef het type reeks op';

  @override
  String get promptArrayLevels => 'Voer aantal niveaus in <1>';

  @override
  String get promptArrayLevelGap => 'Geef de afstand tussen niveaus op';

  @override
  String get promptArrayTurn => 'Kopieën meedraaien?';

  @override
  String get noteNoAxis => 'Dat heeft geen as';

  @override
  String get noteNoPlane => 'Dat is niet vlak';

  @override
  String get keywordXaxis => 'X-as';

  @override
  String get keywordYaxis => 'Y-as';

  @override
  String get keywordZaxis => 'Z-as';

  @override
  String get keywordFree => 'Vrij';

  @override
  String get keywordView => 'Aanzicht';

  @override
  String get keywordPolar => 'Polair';

  @override
  String get commandScanSlice => 'Scan doorsnijden';

  @override
  String get helpScanSlice =>
      'Een 3D-scan doorsnijden tot lijnen, bogen en cirkels';

  @override
  String get promptScanSlice =>
      'Klik op de scan op de hoogte van de snede, of typ de hoogte';

  @override
  String get promptScanSliceFrom =>
      'Klik op een punt waar de verticale snede doorheen gaat';

  @override
  String get promptScanSliceTo =>
      'Klik op een tweede punt voor de verticale snede';

  @override
  String get promptScanThickness =>
      'Typ de dikte van de laag punten, of druk op Enter voor automatisch';

  @override
  String get promptScanCutting => 'Lijnen en bogen zoeken…';

  @override
  String get keywordUpright => 'Verticaal';

  @override
  String get keywordLevel => 'Horizontaal';

  @override
  String get keywordThickness => 'Dikte';

  @override
  String get noteScanNothingCut =>
      'Daar zijn geen lijnen gevonden. Probeer een andere hoogte of plek.';

  @override
  String noteScanCut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count omtrekken',
      one: '1 omtrek',
    );
    return '$_temp0 getekend op de laag Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Plaatwerk wordt niet geschaald: wijzig in plaats daarvan de maten';

  @override
  String get noteDimUnsure =>
      'De werkelijke maat tussen deze punten is uit dit aanzicht niet op te maken, dus de maat toont een rood vraagteken. Kies punten op randen van het onderdeel, of een aanzicht dat het recht van voren toont.';

  @override
  String get noteDimAtAngle =>
      'Deze weergave staat schuin, dus de maat is die op het blad. Kies beide punten op randen van het model voor de ware maat.';

  @override
  String get commandHelix => 'Helix';

  @override
  String get helpHelix =>
      'Teken een helix om een veer of schroefdraad langs te sweepen';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Geef de bovenste straal op <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Geef de bovenste diameter op <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Geef de hoogte van de helix op <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Geef het aantal windingen op <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Geef de hoogte van elke winding op <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Een helix kan hoogstens 500 windingen hebben.';

  @override
  String get keywordTurns => 'Windingen';

  @override
  String get keywordPitch => 'Spoed';

  @override
  String get keywordLeftHand => 'Linksom';

  @override
  String get keywordRightHand => 'Rechtsom';

  @override
  String get noteFitsRefuse =>
      'De passingen laten dat niet toe, er is niets verplaatst';

  @override
  String get noteFitsShort => 'Door de passingen kwam het niet helemaal daar';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Meebewogen passende onderdelen: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Onderdelen die hun passingen kwijt zijn: $countString';
  }

  @override
  String get commandViewportSettings => 'Viewportinstellingen';

  @override
  String get helpVpset =>
      'Naam, schaal, weergave en vergrendeling van een viewport';

  @override
  String get promptViewportSetting => 'Wat wijzigen';

  @override
  String get promptViewportName => 'Naam van de viewport';

  @override
  String get promptViewportScale => 'Schaal, bijvoorbeeld 1:50';

  @override
  String get promptViewportView => 'Van waaruit kijken';

  @override
  String get noteViewportLocked =>
      'De viewport is vergrendeld. Ontgrendel deze om de schaal of weergave te wijzigen.';

  @override
  String get keywordOn => 'Aan';

  @override
  String get keywordUnlock => 'Ontgrendelen';

  @override
  String get viewCurrent => 'Huidige 3D-weergave';

  @override
  String get viewTop => 'Boven';

  @override
  String get viewBottom => 'Onder';

  @override
  String get viewFront => 'Voor';

  @override
  String get viewBack => 'Achter';

  @override
  String get viewLeft => 'Links';

  @override
  String get viewRight => 'Rechts';

  @override
  String get viewSouthwest => 'Isometrisch zuidwest';

  @override
  String get viewSoutheast => 'Isometrisch zuidoost';

  @override
  String get viewNortheast => 'Isometrisch noordoost';

  @override
  String get viewNorthwest => 'Isometrisch noordwest';

  @override
  String get commandViewBase => '2D-aanzicht';

  @override
  String get commandViewProj => 'Geprojecteerd aanzicht';

  @override
  String get commandFlatshot => 'Platte lijnen';

  @override
  String get helpViewBase =>
      '3D-onderdelen van één kant tekenen, daarna de kanten ernaast';

  @override
  String get helpViewProj => 'De kanten naast een 2D-aanzicht tekenen';

  @override
  String get helpFlatshot =>
      '3D-onderdelen zoals nu te zien als gewone lijnen tekenen';

  @override
  String get promptSelectParts =>
      'Selecteer 3D-onderdelen of druk op Enter voor het hele model';

  @override
  String get promptViewSide => 'Kies de kant om naar te kijken';

  @override
  String promptViewScale(String scale) {
    return 'Geef de schaal van het aanzicht op, zoals 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Selecteer een 2D-aanzicht';

  @override
  String get promptViewPosition => 'Geef de positie van het aanzicht op';

  @override
  String get promptProjectedView =>
      'Geef de positie van een geprojecteerd aanzicht op of druk op Enter om te stoppen';

  @override
  String get noteNoParts => 'Er zijn geen 3D-onderdelen om te tekenen';

  @override
  String get noteHiddenLinesOn => 'Verborgen lijnen worden getoond';

  @override
  String get noteHiddenLinesOff => 'Verborgen lijnen worden niet getoond';

  @override
  String get noteTangentLinesOn => 'Raaklijnen worden getoond';

  @override
  String get noteTangentLinesOff => 'Raaklijnen worden niet getoond';

  @override
  String noteNotAScale(String text) {
    return '$text is geen schaal';
  }

  @override
  String get keywordOrientation => 'Oriëntatie';

  @override
  String get keywordHidden => 'Verborgen lijnen';

  @override
  String get keywordTangent => 'Raaklijnen';

  @override
  String get keywordThirdAngle => 'Derde hoek';

  @override
  String get keywordFirstAngle => 'Eerste hoek';

  @override
  String get keywordSwIso => 'Isometrisch zuidwest';

  @override
  String get keywordSeIso => 'Isometrisch zuidoost';

  @override
  String get keywordNeIso => 'Isometrisch noordoost';

  @override
  String get keywordNwIso => 'Isometrisch noordwest';

  @override
  String get promptExtrudeFrom =>
      'Geef een punt op, en dan hoe ver het andere uiteinde opzij gaat';

  @override
  String get promptExtrudeTo =>
      'Geef op waar het andere uiteinde heen gaat vanaf dat punt';

  @override
  String get promptExtrudePath =>
      'Selecteer een hellende lijn of een kromme om te volgen';

  @override
  String get keywordPath => 'Pad';

  @override
  String get keywordSmooth => 'Vloeiend';

  @override
  String get keywordStraight => 'Recht';

  @override
  String get keywordNormal => 'Haakse uiteinden';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count maten op lay-outs kloppen niet meer met het model. Ze zijn rood gemarkeerd: sleep de uiteinden naar de juiste plek.',
      one: '1 maat op een lay-out klopt niet meer met het model. Die is rood gemarkeerd: sleep de uiteinden naar de juiste plek.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Doorsnede';

  @override
  String get helpViewSection =>
      'De onderdelen snijden langs een lijn op een 2D-aanzicht';

  @override
  String get promptSectionStart => 'Geef het begin van de snijlijn op';

  @override
  String get promptSectionNext => 'Geef het volgende punt van de snijlijn op';

  @override
  String get promptSectionMiddle =>
      'Geef op waar de snede eindigt, midden in de onderdelen';

  @override
  String get promptSectionPosition => 'Geef de positie van de doorsnede op';

  @override
  String get keywordFullSection => 'Volledige doorsnede';

  @override
  String get keywordHalfSection => 'Halve doorsnede';

  @override
  String get keywordSteppedSection => 'Getrapte doorsnede';

  @override
  String get commandScanFit => 'Onderdeel op scan passen';

  @override
  String get helpScanFit =>
      'Een bewerkbaar plaatwerkonderdeel op zijn 3D-scan passen';

  @override
  String get commandScanCompare => 'Scan met onderdelen vergelijken';

  @override
  String get helpScanCompare =>
      'In kleur tonen hoe ver een 3D-scan van de onderdelen af ligt';

  @override
  String get keywordRound => 'Afronden';

  @override
  String get keywordOtherside => 'Andere kant';

  @override
  String promptScanFit(String size) {
    return 'Druk op Enter om een plaatwerkonderdeel op de scan te passen, met maten afgerond op $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Klik op de scan waarop een plaatwerkonderdeel moet passen, met maten afgerond op $size';
  }

  @override
  String get promptScanFitRound =>
      'Typ waarop maten worden afgerond, of 0 om ze te houden zoals gemeten';

  @override
  String get promptScanFitThickness =>
      'Typ de dikte van de plaat, of druk op Enter om die te meten';

  @override
  String get promptScanFitting => 'Vlakke zijden, zettingen en gaten zoeken…';

  @override
  String get promptScanComparing =>
      'Afstand van de scan tot de onderdelen meten…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Plaat van $thickness dik (gemeten $measured), zettingen: $bends, gaten: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Plaat van $thickness dik, zettingen: $bends, gaten: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'De helft van de scan ligt binnen $half van het onderdeel, 95% binnen $most';
  }

  @override
  String get noteScanUnproven =>
      'Nog niet bewezen met echte scans. Controleer de maten op het echte onderdeel voordat u iets maakt.';

  @override
  String get noteScanSideUnknown =>
      'De scan laat niet zien aan welke kant het materiaal zit. Als het verkeerd is, maak het ongedaan en gebruik ‘Andere kant’.';

  @override
  String get noteScanOtherSideOn =>
      'Het materiaal komt aan de andere kant van de scan';

  @override
  String get noteScanOtherSideOff =>
      'Het materiaal komt aan de waarschijnlijke kant van de scan';

  @override
  String noteScanLeftOut(int count) {
    return 'Vlakke stukken weggelaten omdat er geen verbindende zetting is gevonden: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Gevulde gaten in de scan: $count. Controleer dat er geen echt gat bij is.';
  }

  @override
  String get noteScanFewEdges =>
      'De randen van de plaat staan nauwelijks in de scan, dus de omtrek is minder zeker';

  @override
  String get noteScanOneSide =>
      'Slechts één kant van de plaat staat in de scan, dus de dikte kan niet worden gemeten';

  @override
  String get noteScanNoSheet => 'Geen vlakke plaat gevonden in de scan';

  @override
  String get noteScanNoFit => 'Geen plaatwerkonderdeel past op de scan';

  @override
  String get noteScanNoPart => 'Geen onderdeel is in de buurt van de scan';

  @override
  String get scanLegendInside => 'Binnen';

  @override
  String get scanLegendOutside => 'Buiten';

  @override
  String get scanLegendFar => 'Grijs is niet in de buurt van een onderdeel';

  @override
  String get commandViewEdit => 'Aanzicht bewerken';

  @override
  String get helpViewEdit =>
      'De lijnen en de schaal van 2D-aanzichten wijzigen';

  @override
  String get promptSelectViews => 'Selecteer 2D-aanzichten';

  @override
  String get promptEditView =>
      'Kies wat u wilt wijzigen of druk op Enter om te stoppen';

  @override
  String get noteNoViews => 'Hier zit geen 2D-aanzicht van 3D-onderdelen bij';

  @override
  String get noteCenterLinesOn => 'Hartlijnen worden getoond';

  @override
  String get noteCenterLinesOff => 'Hartlijnen worden niet getoond';

  @override
  String get keywordCenterLines => 'Hartlijnen';

  @override
  String get commandFourViews => 'Vier aanzichten';

  @override
  String get helpVports =>
      'Voor-, boven-, zij- en hoekaanzicht van het model op een lay-out';

  @override
  String promptFourViews(String projection) {
    return 'Eerste hoek voor de vier aanzichten ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Er is niets in het model om te tonen, of geen ruimte voor de aanzichten.';

  @override
  String get commandAlignViewport => 'Viewports uitlijnen';

  @override
  String get helpVpalign =>
      'Lijn de inhoud van een viewport uit met een andere';

  @override
  String get promptAlignViewportTo => 'Viewport om mee uit te lijnen';

  @override
  String get promptAlignViewport => 'Viewport die wordt uitgelijnd';

  @override
  String get noteViewportsNotInLine =>
      'Deze twee aanzichten hebben geen gemeenschappelijke richting om uit te lijnen.';

  @override
  String get selectLayerObjects => 'Objecten erop selecteren';

  @override
  String get zoomToLayer => 'Naar laag zoomen';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Op laag $layer is hier niets te tonen of te selecteren.';
  }

  @override
  String get commandLayerCurrent => 'Laag huidig maken';

  @override
  String get commandToCurrentLayer => 'Naar huidige laag verplaatsen';

  @override
  String get commandThawLayers => 'Alle lagen ontdooien';

  @override
  String get commandTurnOnLayers => 'Alle lagen inschakelen';

  @override
  String get promptLayerObject => 'Selecteer een object op de laag';

  @override
  String noteCurrentLayer(String name) {
    return 'Huidige laag: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen =>
      'De huidige laag kan niet worden bevroren';

  @override
  String get commandViewportLayers => 'Viewportlagen';

  @override
  String get helpVplayer =>
      'Lagen in slechts één viewport verbergen of een andere kleur geven';

  @override
  String get promptViewportLayers =>
      'Klik op een object op de laag of typ laagnamen';

  @override
  String promptViewportLayer(String layers) {
    return '$layers in deze viewport';
  }

  @override
  String get promptLayerColor => 'Kleurnummer (1 tot 255) of rood,groen,blauw';

  @override
  String noteNoSuchLayer(String name) {
    return 'Geen laag heet $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name is geen kleur';
  }

  @override
  String get keywordReset => 'Herstellen';

  @override
  String onlyInViewport(String viewport) {
    return 'Alleen in $viewport';
  }

  @override
  String get colorInViewport => 'Kleur in deze viewport';

  @override
  String get colorAsLayer => 'Zelfde als de laag';

  @override
  String get undoRenameBlock => 'Blok hernoemen';

  @override
  String get undoDeleteBlock => 'Blok verwijderen';

  @override
  String get selectBlockCopies => 'Kopieën selecteren';

  @override
  String get zoomToBlockCopies => 'Zoomen naar kopieën';

  @override
  String noteBlockNotHere(String name) {
    return 'Blok \"$name\" heeft hier geen kopie om te tonen of te selecteren.';
  }

  @override
  String get commandViewDetail => 'Detailaanzicht';

  @override
  String get helpViewDetail =>
      'Een deel van een 2D-aanzicht op grotere schaal tekenen';

  @override
  String get promptDetailCenter => 'Geef het middelpunt van het detail op';

  @override
  String get promptDetailRadius => 'Geef de straal van het detail op';

  @override
  String get promptDetailPosition =>
      'Geef de positie van het detailaanzicht op';

  @override
  String get commandViewBreak => 'Aanzicht onderbreken';

  @override
  String get helpViewBreak => 'Het midden van een lang 2D-aanzicht weglaten';

  @override
  String get promptBreakStart => 'Geef op waar de onderbreking begint';

  @override
  String get promptBreakEnd => 'Geef op waar de onderbreking eindigt';

  @override
  String get noteBreakTooShort =>
      'De onderbreking is te kort om iets weg te laten';

  @override
  String get keywordRestoreView => 'Herstellen';

  @override
  String get commandViewUpdate => 'Aanzichten bijwerken';

  @override
  String get helpViewUpdate =>
      '2D-aanzichten opnieuw tekenen nadat onderdelen zijn gewijzigd';

  @override
  String get promptUpdateViews =>
      'Selecteer 2D-aanzichten of druk op Enter voor alle';

  @override
  String get noteViewsUpdated => 'De aanzichten zijn bijgewerkt';

  @override
  String get noteViewsKept =>
      'Aanzichten van onderdelen die er niet meer zijn, zijn gelaten zoals ze waren. De andere zijn bijgewerkt.';

  @override
  String get commandRuledShell => 'Overgangsstuk';

  @override
  String get helpRuledShell =>
      'Een plaat zetten tussen twee omtrekken, zoals voor een kanaal';

  @override
  String get keywordInside => 'Binnen';

  @override
  String get keywordOutside => 'Buiten';

  @override
  String get promptRuledLower =>
      'Selecteer de onderste omtrek, gesloten of open';

  @override
  String get promptRuledUpper => 'Selecteer de bovenste omtrek';

  @override
  String promptRuledHeight(String distance) {
    return 'Geef hoogte van de bovenste omtrek boven de onderste op <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Geef plaatdikte op <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Geef binnenradius van de zettingen op <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Kies een cirkel, een boog of een polylijn zonder vrije krommen.';

  @override
  String get noteRuledMixed =>
      'Beide omtrekken moeten gesloten zijn, of beide open.';

  @override
  String get commandXattach => 'Tekening koppelen';

  @override
  String get commandXref => 'Externe referentie';

  @override
  String get helpXref =>
      'Een externe referentie herladen, ontkoppelen of inbinden';

  @override
  String promptXrefPlace(String name) {
    return 'Geef aan waar $name komt';
  }

  @override
  String get promptXrefName => 'Voer de naam van de referentie in';

  @override
  String promptXrefAction(String name) {
    return 'Wat moet er met $name gebeuren?';
  }

  @override
  String get noteNoXrefs => 'Deze tekening toont geen andere bestanden.';

  @override
  String noteXrefNotRead(String name) {
    return 'Het bestand van $name is niet gelezen.';
  }

  @override
  String get keywordReload => 'Herladen';

  @override
  String get keywordDetach => 'Ontkoppelen';

  @override
  String get keywordBind => 'Inbinden';

  @override
  String get noteSheetJoinAlone =>
      'Volumes worden met één plaatwerkdeel tegelijk verbonden. De andere delen zijn weggelaten.';

  @override
  String get commandPull => 'Duwen en trekken';

  @override
  String get helpPull =>
      'Een vlak van een volume naar buiten trekken of naar binnen duwen';

  @override
  String get promptPullFace => 'Selecteer een plat vlak van een volume';

  @override
  String get promptPullDistance =>
      'Geef op hoe ver het vlak naar buiten gaat, onder nul om het in te duwen';

  @override
  String get notePullFlat =>
      'Alleen platte vlakken van volumes kunnen worden getrokken.';

  @override
  String get notePullSheet =>
      'Vlakken van plaatwerkdelen kunnen niet worden getrokken. Wijzig in plaats daarvan de lengte van de flenzen.';

  @override
  String get notePullLinked =>
      'Dat deel hoort bij een ander bestand. Wijzig het daar.';

  @override
  String get notePullNone => 'Op dat punt is geen volume.';

  @override
  String get commandCutView => 'Opensnijden';

  @override
  String get helpCutView =>
      'De 3D-weergave met een vlak opensnijden om erin te kijken';

  @override
  String get promptCutFace =>
      'Klik op een vlak om daarlangs te snijden, of in een gat om door het midden te snijden';

  @override
  String get promptCutAt => 'Klik of typ waar er gesneden wordt';

  @override
  String get noteCutNothing => 'Er is niets in 3D om open te snijden.';

  @override
  String get keywordFlip => 'Omkeren';

  @override
  String get commandShell => 'Uithollen';

  @override
  String get helpShell => 'Een solid uithollen, met enkele vlakken open';

  @override
  String get promptShellFaces =>
      'Klik op de vlakken van een solid die open blijven';

  @override
  String promptShellWall(String thickness) {
    return 'Klik op meer open vlakken, of typ de wanddikte, onder nul voor wanden aan de buitenkant <$thickness>';
  }

  @override
  String get noteShellOther => 'Alle vlakken moeten bij één solid horen.';

  @override
  String get noteShellSheet =>
      'Plaatwerkonderdelen kunnen niet worden uitgehold.';

  @override
  String get keywordClosed => 'Gesloten';

  @override
  String get commandMaterial => 'Materiaal';

  @override
  String get helpMaterial =>
      'Aangeven waarvan onderdelen gemaakt zijn, voor uiterlijk en gewicht';

  @override
  String get promptMaterialParts => 'Selecteer onderdelen';

  @override
  String promptMaterialNow(String material) {
    return 'Kies een materiaal, nu $material';
  }

  @override
  String get promptMaterial => 'Kies een materiaal';

  @override
  String get promptMaterialName => 'Typ de naam van het materiaal';

  @override
  String promptMaterialDensity(String density) {
    return 'Typ de dichtheid in g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Kies hoe het oppervlak glanst';

  @override
  String get noteMaterialNone =>
      'Geen van deze is een onderdeel dat een materiaal kan hebben.';

  @override
  String get noteMaterialDensity => 'Een dichtheid moet boven nul liggen.';

  @override
  String noteMaterialMass(String mass) {
    return 'Gewicht: $mass kg';
  }

  @override
  String get keywordOther => 'Ander';

  @override
  String get keywordNone => 'Geen';

  @override
  String get keywordFinish => 'Afwerking';

  @override
  String get materialSteel => 'Staal';

  @override
  String get materialStainless => 'Roestvast staal';

  @override
  String get materialGalvanized => 'Verzinkt staal';

  @override
  String get materialPainted => 'Gelakt staal';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Messing';

  @override
  String get materialCopper => 'Koper';

  @override
  String get materialPlastic => 'Kunststof';

  @override
  String get materialRubber => 'Rubber';

  @override
  String get materialWood => 'Hout';

  @override
  String get finishPlain => 'Gewoon';

  @override
  String get finishMatte => 'Mat';

  @override
  String get finishGlossy => 'Glanzend';

  @override
  String get finishBrushed => 'Geborsteld';

  @override
  String get finishPolished => 'Gepolijst';

  @override
  String get commandLight => 'Licht';

  @override
  String get helpLight =>
      'Kiezen waar het licht in de 3D-weergave vandaan komt';

  @override
  String get promptLight => 'Klik waar het licht vandaan komt';

  @override
  String promptLightSide(String angle) {
    return 'Typ hoe ver het van rechts komt, in graden, onder nul voor links <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Typ de richting in het bovenaanzicht, in graden vanaf X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Typ hoe ver het van boven komt, in graden <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Typ de helderheid in procenten <$percent>';
  }

  @override
  String get noteLightNoView => 'Draai de tekening eerst in 3D.';

  @override
  String get noteLightBrightness =>
      'De helderheid moet tussen 20 en 300 procent liggen.';

  @override
  String get keywordBrightness => 'Helderheid';

  @override
  String get keywordViewer => 'Kijker';

  @override
  String get keywordModel => 'Model';
}
