// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class DartCadViewerLocalizationsPl extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get cancel => 'Anuluj';

  @override
  String get create => 'Utwórz';

  @override
  String get clear => 'Wyczyść';

  @override
  String get layersTitle => 'Warstwy';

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
  String get newLayer => 'Nowa warstwa';

  @override
  String get layersShowAll => 'Wszystkie';

  @override
  String get layersShowNone => 'Żadne';

  @override
  String get layersFilterHint => 'Filtruj warstwy';

  @override
  String get noLayers => 'Brak warstw';

  @override
  String get noLayersMatch => 'Brak pasujących warstw';

  @override
  String get layerNameLabel => 'Nazwa';

  @override
  String get layerNameEmpty => 'Wpisz nazwę';

  @override
  String get layerNameTaken => 'Warstwa o tej nazwie już istnieje';

  @override
  String get currentLayerTooltip => 'Bieżąca warstwa: tu trafiają nowe obiekty';

  @override
  String get lockedLayerTooltip => 'Zablokowana: nie można wybrać';

  @override
  String get showOnlyThisLayer => 'Pokaż tylko tę warstwę';

  @override
  String get makeLayerCurrent => 'Ustaw jako bieżącą';

  @override
  String get lockLayer => 'Zablokuj';

  @override
  String get unlockLayer => 'Odblokuj';

  @override
  String get layerColor => 'Kolor';

  @override
  String get layerOptions => 'Opcje warstwy';

  @override
  String get undoLayerColor => 'Kolor warstwy';

  @override
  String get undoLockLayer => 'Zablokuj warstwę';

  @override
  String get undoUnlockLayer => 'Odblokuj warstwę';

  @override
  String get freezeLayer => 'Zamroź';

  @override
  String get thawLayer => 'Odmroź';

  @override
  String get renameLayer => 'Zmień nazwę';

  @override
  String get deleteLayer => 'Usuń';

  @override
  String get deleteLayerBlocked =>
      'Nie można usunąć warstwy 0, warstwy bieżącej ani warstw używanych';

  @override
  String get frozenLayerTooltip =>
      'Zamrożona: ukryta wraz z umieszczonymi na niej blokami';

  @override
  String get undoFreezeLayer => 'Zamroź warstwę';

  @override
  String get undoThawLayer => 'Odmroź warstwę';

  @override
  String get undoRenameLayer => 'Zmień nazwę warstwy';

  @override
  String get undoDeleteLayer => 'Usuń warstwę';

  @override
  String get undoLayerVisibility => 'Widoczność warstw';

  @override
  String get colorByLayer => 'JakWarstwa';

  @override
  String get colorByBlock => 'JakBlok';

  @override
  String get colorRed => 'Czerwony';

  @override
  String get colorYellow => 'Żółty';

  @override
  String get colorGreen => 'Zielony';

  @override
  String get colorCyan => 'Cyjan';

  @override
  String get colorBlue => 'Niebieski';

  @override
  String get colorMagenta => 'Karmazynowy';

  @override
  String get colorWhite => 'Biały';

  @override
  String get colorGray => 'Szary';

  @override
  String get colorLightGray => 'Jasnoszary';

  @override
  String get linetypeContinuous => 'Ciągła';

  @override
  String get lineweightDefault => 'Domyślna';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Blok: $name';
  }

  @override
  String get formatUnknown => 'Nieznany';

  @override
  String get osnapEndpoint => 'Punkt końcowy';

  @override
  String get osnapMidpoint => 'Punkt środkowy';

  @override
  String get osnapCenter => 'Środek';

  @override
  String get osnapQuadrant => 'Kwadrant';

  @override
  String get osnapNode => 'Węzeł';

  @override
  String get osnapInsertion => 'Wstawienie';

  @override
  String get osnapIntersection => 'Przecięcie';

  @override
  String get osnapPerpendicular => 'Prostopadły';

  @override
  String get osnapNearest => 'Bliski';

  @override
  String polarReadout(String angle) {
    return 'Biegunowe $angle°';
  }

  @override
  String get entityLine => 'Linia';

  @override
  String get entityPoint => 'Punkt';

  @override
  String get entityCircle => 'Okrąg';

  @override
  String get entityArc => 'Łuk';

  @override
  String get entityEllipse => 'Elipsa';

  @override
  String get entityPolyline => 'Polilinia';

  @override
  String get entity3dPolyline => 'Polilinia 3D';

  @override
  String get entitySolid => 'Solid 2D';

  @override
  String get entity3dFace => 'Powierzchnia 3D';

  @override
  String get entitySpline => 'Splajn';

  @override
  String get entityText => 'Tekst';

  @override
  String get entityMText => 'Tekst wielowierszowy';

  @override
  String get entityDimension => 'Wymiar';

  @override
  String get entityBlockReference => 'Odniesienie bloku';

  @override
  String get entityViewport => 'Rzutnia';

  @override
  String get entityHatch => 'Kreskowanie';

  @override
  String get entityLeader => 'Linia odniesienia';

  @override
  String get entityImage => 'Obraz';

  @override
  String get entityWipeout => 'Przykrycie';

  @override
  String get entityMultiline => 'Multilinia';

  @override
  String get entityConstructionLine => 'Linia konstrukcyjna';

  @override
  String get entityRay => 'Półprosta';

  @override
  String get entityTolerance => 'Tolerancja';

  @override
  String get entityAttributeDefinition => 'Definicja atrybutu';

  @override
  String get commandLine => 'Linia';

  @override
  String get commandPolyline => 'Polilinia';

  @override
  String get commandCircle => 'Okrąg';

  @override
  String get commandArc => 'Łuk';

  @override
  String get commandRectangle => 'Prostokąt';

  @override
  String get commandText => 'Tekst';

  @override
  String get commandAttribute => 'Atrybut';

  @override
  String get commandBlock => 'Blok';

  @override
  String get commandInsert => 'Wstaw blok';

  @override
  String get commandEditBlock => 'Edytuj blok';

  @override
  String get commandUpdateAttributes => 'Aktualizuj atrybuty';

  @override
  String get commandPoint => 'Punkt';

  @override
  String get commandPolygon => 'Wielobok';

  @override
  String get commandDimension => 'Wymiar';

  @override
  String get commandHatch => 'Kreskowanie';

  @override
  String get commandMove => 'Przesuń';

  @override
  String get commandCut => 'Wytnij';

  @override
  String get commandCopyBase => 'Kopiuj z punktem bazowym';

  @override
  String get commandPaste => 'Wklej';

  @override
  String get commandPasteOriginal => 'Wklej we współrzędnych oryginału';

  @override
  String get keywordOriginal => 'Oryginał';

  @override
  String get noteClipboardEmpty => 'Nic nie skopiowano';

  @override
  String get helpCopyclip => 'Kopiuje obiekty do schowka';

  @override
  String get helpCutclip => 'Przenosi obiekty do schowka';

  @override
  String get helpCopybase => 'Kopiuje obiekty do schowka z punktem bazowym';

  @override
  String get helpPasteclip => 'Wkleja skopiowane obiekty przy wskaźniku';

  @override
  String get helpPasteorig => 'Wkleja skopiowane obiekty w pierwotnym miejscu';

  @override
  String get commandCopy => 'Kopiuj';

  @override
  String get commandRotate => 'Obróć';

  @override
  String get commandScale => 'Skala';

  @override
  String get commandMirror => 'Lustro';

  @override
  String get commandOffset => 'Odsuń';

  @override
  String get commandStretch => 'Rozciągnij';

  @override
  String get commandTrim => 'Utnij';

  @override
  String get commandExtend => 'Wydłuż';

  @override
  String get commandFillet => 'Zaokrąglij';

  @override
  String get commandChamfer => 'Fazuj';

  @override
  String get commandBreak => 'Przerwij';

  @override
  String get commandArray => 'Szyk';

  @override
  String get commandJoin => 'Połącz';

  @override
  String get commandExplode => 'Rozbij';

  @override
  String get commandMatchProperties => 'Dopasuj właściwości';

  @override
  String get commandErase => 'Wymaż';

  @override
  String get helpLine => 'Rysuj odcinki linii';

  @override
  String get helpPline => 'Rysuj polilinię';

  @override
  String get helpCircle => 'Okrąg przez środek i promień';

  @override
  String get helpArc => 'Łuk przez trzy punkty';

  @override
  String get helpRectang => 'Prostokąt przez dwa narożniki';

  @override
  String get helpEllipse => 'Elipsa według osi';

  @override
  String get helpPolygon => 'Wielobok foremny według środka lub boku';

  @override
  String get helpText => 'Tekst jednowierszowy';

  @override
  String get helpMtext => 'Tekst w wielu wierszach, zawijany w ramce';

  @override
  String get helpPoint => 'Punkt';

  @override
  String get helpAttdef =>
      'Tekst, dla którego każde odniesienie do bloku ma własną wartość';

  @override
  String get helpBlock =>
      'Utwórz blok z obiektów, aby wstawiać go wielokrotnie';

  @override
  String get helpInsert => 'Wstaw blok';

  @override
  String get helpBedit => 'Zmień blok wszędzie, gdzie jest wstawiony';

  @override
  String get helpBclose => 'Opuść edytowany blok';

  @override
  String get helpAttsync =>
      'Nadaj wstawionym blokom bieżące atrybuty ich bloku';

  @override
  String get helpDimlinear => 'Wymiar poziomy lub pionowy';

  @override
  String get helpDimaligned => 'Wymiar wyrównany do dwóch punktów';

  @override
  String get helpHatch => 'Wypełnij obszar lub zamknięte obiekty';

  @override
  String get helpStretch => 'Rozciągnij punkty wewnątrz okna przecinającego';

  @override
  String get helpMatchprop => 'Kopiuj właściwości z jednego obiektu na inne';

  @override
  String get helpJoin => 'Połącz stykające się linie, łuki i polilinie';

  @override
  String get helpMove => 'Przesuń obiekty';

  @override
  String get helpCopy => 'Kopiuj obiekty';

  @override
  String get helpRotate => 'Obróć obiekty';

  @override
  String get helpScale => 'Skaluj obiekty';

  @override
  String get helpMirror => 'Odbij obiekty lustrzanie';

  @override
  String get helpOffset => 'Odsuń linie, okręgi, łuki i polilinie';

  @override
  String get helpTrim => 'Utnij obiekty w miejscach przecięć';

  @override
  String get helpExtend =>
      'Wydłuż linie, łuki i polilinie do najbliższej krawędzi';

  @override
  String get helpFillet =>
      'Zaokrąglij lub wyostrz narożnik między liniami, łukami, okręgami lub segmentami polilinii';

  @override
  String get helpChamfer => 'Zetnij narożnik między dwiema liniami';

  @override
  String get helpBreak => 'Usuń część obiektu lub go podziel';

  @override
  String get helpExplode => 'Rozbij bloki i polilinie na części';

  @override
  String get helpArray => 'Kopiuj obiekty w wierszach i kolumnach';

  @override
  String get helpArraypolar => 'Kopiuj obiekty wokół środka';

  @override
  String get helpErase => 'Wymaż obiekty';

  @override
  String get helpUndo => 'Cofnij ostatnią zmianę';

  @override
  String get helpRedo => 'Ponów';

  @override
  String get helpZoom => 'Zoom zakres lub okno';

  @override
  String get helpDist => 'Zmierz odległość';

  @override
  String get promptFirstPoint => 'Określ pierwszy punkt';

  @override
  String get promptNextPoint => 'Określ następny punkt';

  @override
  String get promptStartPoint => 'Określ punkt początkowy';

  @override
  String get promptCenterPoint => 'Określ środek';

  @override
  String get promptRadius => 'Określ promień (wpisz wartość lub wskaż punkt)';

  @override
  String get promptArcStart => 'Określ punkt początkowy łuku';

  @override
  String get promptArcSecond => 'Określ drugi punkt łuku';

  @override
  String get promptArcEnd => 'Określ punkt końcowy łuku';

  @override
  String get promptFirstCorner => 'Określ pierwszy narożnik';

  @override
  String get promptOtherCorner =>
      'Określ drugi narożnik (lub @szerokość,wysokość)';

  @override
  String get promptEllipseAxisStart => 'Określ koniec osi';

  @override
  String get promptEllipseAxisEnd => 'Określ drugi koniec osi';

  @override
  String get promptEllipseCenter => 'Określ środek elipsy';

  @override
  String get promptEllipseOther => 'Określ odległość do drugiej osi';

  @override
  String promptPolygonSides(String count) {
    return 'Wpisz liczbę boków <$count>';
  }

  @override
  String get promptPolygonCenter => 'Określ środek wieloboku';

  @override
  String get promptPolygonFit =>
      'Wpisany w okrąg czy opisany na okręgu? <Wpisany>';

  @override
  String get promptPolygonEdgeStart => 'Określ pierwszy koniec boku';

  @override
  String get promptPolygonEdgeEnd => 'Określ drugi koniec boku';

  @override
  String get promptPoint => 'Określ punkt';

  @override
  String get promptTextStart => 'Określ punkt początkowy tekstu';

  @override
  String promptTextHeight(String height) {
    return 'Określ wysokość <$height>';
  }

  @override
  String get promptTextRotation => 'Określ kąt obrotu tekstu <0>';

  @override
  String promptTextStyle(String name) {
    return 'Podaj nazwę stylu tekstu <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Nie ma stylu tekstu o nazwie $name';
  }

  @override
  String get promptEnterText => 'Wpisz tekst';

  @override
  String get promptAttributeTag => 'Podaj etykietę atrybutu (nazwę bez spacji)';

  @override
  String get promptAttributeQuestion =>
      'Podaj pytanie zadawane przy wstawianiu bloku lub naciśnij Enter, aby je pominąć';

  @override
  String get promptAttributeDefault =>
      'Podaj wartość domyślną lub naciśnij Enter, aby ją pominąć';

  @override
  String get promptBlockName => 'Podaj nazwę bloku';

  @override
  String promptRedefineBlock(String name) {
    return 'Blok \"$name\" już istnieje. Zastąpić go wszędzie? <Nie>';
  }

  @override
  String get promptInsertName => 'Podaj nazwę bloku do wstawienia';

  @override
  String get promptEditBlock => 'Podaj nazwę bloku do edycji';

  @override
  String get promptSyncBlock =>
      'Podaj nazwę bloku, którego odniesienia mają zostać zaktualizowane';

  @override
  String get promptInsertionPoint => 'Wskaż punkt wstawienia';

  @override
  String get promptMtextCorner =>
      'Określ przeciwległy narożnik (lub wpisz szerokość)';

  @override
  String get promptMtextNext => 'Wpisz następny wiersz (Enter, aby zakończyć)';

  @override
  String get promptSelectObjects => 'Wybierz obiekty';

  @override
  String get promptBasePoint => 'Określ punkt bazowy';

  @override
  String get promptSecondPoint => 'Określ drugi punkt';

  @override
  String get promptSecondPointOrEnter =>
      'Określ drugi punkt (Enter, aby zakończyć)';

  @override
  String get promptRotationAngle => 'Określ kąt obrotu';

  @override
  String get promptScaleFactor => 'Określ współczynnik skali';

  @override
  String get promptMirrorFirst => 'Określ pierwszy punkt osi odbicia';

  @override
  String get promptMirrorSecond => 'Określ drugi punkt osi odbicia';

  @override
  String get promptEraseSource => 'Wymazać obiekty źródłowe? <Nie>';

  @override
  String get promptOffsetDistance => 'Określ odległość odsunięcia';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Określ odległość odsunięcia <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Wybierz obiekt do odsunięcia (Enter, aby zakończyć)';

  @override
  String get promptOffsetSide => 'Określ punkt po stronie odsunięcia';

  @override
  String get promptTrimSelect =>
      'Wybierz obiekt do ucięcia (Enter, aby zakończyć)';

  @override
  String get promptExtendSelect =>
      'Wybierz obiekt do wydłużenia (Enter, aby zakończyć)';

  @override
  String promptFilletRadius(String radius) {
    return 'Określ promień zaokrąglenia <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Wybierz pierwszy obiekt (promień $radius)';
  }

  @override
  String get promptFilletSecond => 'Wybierz drugi obiekt';

  @override
  String get promptChamferSecond => 'Wybierz drugą linię';

  @override
  String promptChamferDistance1(String distance) {
    return 'Określ pierwszą odległość fazowania <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Określ drugą odległość fazowania <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Wybierz pierwszą linię (odległości $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Wybierz obiekt do przerwania';

  @override
  String get promptBreakFirst => 'Określ pierwszy punkt przerwania';

  @override
  String get promptBreakSecond =>
      'Określ drugi punkt przerwania (@ dzieli bez przerwy)';

  @override
  String get promptArrayRows => 'Wpisz liczbę wierszy <1>';

  @override
  String get promptArrayColumns => 'Wpisz liczbę kolumn <4>';

  @override
  String get promptArrayRowGap => 'Określ odległość między wierszami';

  @override
  String get promptArrayColumnGap => 'Określ odległość między kolumnami';

  @override
  String get promptPolarCenter => 'Określ środek szyku';

  @override
  String get promptPolarCount => 'Wpisz liczbę elementów <6>';

  @override
  String get promptPolarAngle => 'Określ kąt wypełnienia <360>';

  @override
  String get promptDimFirst => 'Określ początek pierwszej linii pomocniczej';

  @override
  String get promptDimSecond => 'Określ początek drugiej linii pomocniczej';

  @override
  String get promptDimLocation => 'Określ położenie linii wymiarowej';

  @override
  String promptHatchPick(String pattern) {
    return 'Kliknij wewnątrz obszaru do kreskowania ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Wybierz zamknięte obwiednie, Enter, aby kreskować ($pattern)';
  }

  @override
  String get promptStretchFirst =>
      'Określ pierwszy narożnik okna przecinającego';

  @override
  String get promptStretchOpposite => 'Określ przeciwległy narożnik';

  @override
  String get promptMatchSource => 'Wybierz obiekt źródłowy';

  @override
  String get promptMatchDestination =>
      'Wybierz obiekty docelowe (Enter, aby zakończyć)';

  @override
  String get keywordClose => 'Zamknij';

  @override
  String get keywordUndo => 'Cofaj';

  @override
  String get keywordYes => 'Tak';

  @override
  String get keywordNo => 'Nie';

  @override
  String get keywordRadius => 'Promień';

  @override
  String get keywordCenter => 'Środek';

  @override
  String get keywordEdge => 'Bok';

  @override
  String get keywordInscribed => 'Wpisany';

  @override
  String get keywordCircumscribed => 'Opisany';

  @override
  String get keywordHeight => 'Wysokość';

  @override
  String get keywordDistance => 'Odległość';

  @override
  String get keywordFirst => 'Pierwszy punkt';

  @override
  String get keywordSolid => 'Pełne';

  @override
  String get keywordLines => 'Linie';

  @override
  String get keywordCross => 'Krzyżowe';

  @override
  String get noteOffsetNothing =>
      'Przy tej odległości nic nie zostaje z obiektu.';

  @override
  String get noteNoBoundary => 'Brak krawędzi w tym kierunku.';

  @override
  String get noteNoCuttingEdge => 'Obiekt nie przecina krawędzi tnącej.';

  @override
  String get noteFilletUnsupported =>
      'FILLET działa na liniach, łukach, okręgach i poliliniach 2D.';

  @override
  String get noteFilletFailed =>
      'Zaokrąglenie o tym promieniu nie mieści się w tym miejscu.';

  @override
  String get noteChamferFailed =>
      'Linie są równoległe lub za krótkie dla tych odległości.';

  @override
  String get noteBreakUnsupported =>
      'BREAK działa na liniach, łukach, okręgach, elipsach i poliliniach.';

  @override
  String get noteBreakFailed => 'Między tymi punktami nie ma czego przerwać.';

  @override
  String get noteNothingExplodes => 'Nic w wyborze nie da się rozbić.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nie udało się rozbić $countString obiektu.',
      many: 'Nie udało się rozbić $countString obiektów.',
      few: 'Nie udało się rozbić $countString obiektów.',
      one: 'Nie udało się rozbić $countString obiektu.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Wybrane obiekty nie otaczają zamkniętego obszaru.';

  @override
  String get noteHatchNoArea => 'Brak zamkniętego obszaru wokół tego punktu.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Przerwy w obwiedni: $countString. Najszersza: $size w punkcie $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'Nic w wyborze nie łączy się końcami.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Połączono $countString obiektu w polilinię.',
      many: 'Połączono $countString obiektów w polilinię.',
      few: 'Połączono $countString obiekty w polilinię.',
      one: 'Połączono $countString obiekt w polilinię.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Ta nazwa nie może być nazwą bloku.';

  @override
  String noteBlockInItself(String name) {
    return 'Blok \"$name\" nie może zawierać samego siebie.';
  }

  @override
  String get noteNoBlocks =>
      'Ten rysunek nie ma bloków. Utwórz blok poleceniem BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Nie ma bloku \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaktualizowano $countString odniesienia do bloku.',
      many: 'Zaktualizowano $countString odniesień do bloku.',
      few: 'Zaktualizowano $countString odniesienia do bloku.',
      one: 'Zaktualizowano $countString odniesienie do bloku.',
      zero: 'Nie ma nic do zaktualizowania.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Polecenie: $name';
  }

  @override
  String get historyCancel => '*Anuluj*';

  @override
  String historyUndid(String label) {
    return 'Cofnięto: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Nieznane polecenie „$name”.';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Nieprawidłowe dane „$input”.';
  }

  @override
  String get undoEdit => 'Edycja';

  @override
  String get undoAdd => 'Dodanie';

  @override
  String get undoProperties => 'Właściwości';

  @override
  String get undoGripEdit => 'Edycja uchwytem';

  @override
  String get promptAreaObject => 'Wybierz obiekt zamknięty';

  @override
  String get keywordObject => 'Obiekt';

  @override
  String noteArea(String area, String perimeter) {
    return 'Pole $area, obwód $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Pole łączne $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Ten obiekt nie jest zamknięty, więc nie ma pola.';

  @override
  String get helpArea => 'Zmierz pole i obwód';

  @override
  String get helpFind => 'Znajdź tekst na rysunku';

  @override
  String get findHint => 'Znajdź tekst';

  @override
  String get findNoMatches => 'Brak wyników';

  @override
  String get findPrevious => 'Poprzedni wynik (Shift+Enter)';

  @override
  String get findNext => 'Następny wynik (Enter)';

  @override
  String get findClose => 'Zamknij (Esc)';

  @override
  String get keywordAngle => 'Kąt';

  @override
  String get keywordDiameter => 'Średnica';

  @override
  String get keywordDirection => 'Kierunek';

  @override
  String get keywordHalfwidth => 'Półszerokość';

  @override
  String get keywordLength => 'Długość';

  @override
  String get keywordPoints => 'Punkty';

  @override
  String get keywordReference => 'Odniesienie';

  @override
  String get keywordSecond => 'Drugi punkt';

  @override
  String get keywordWidth => 'Szerokość';

  @override
  String get promptCircleFirst => 'Określ pierwszy punkt na okręgu';

  @override
  String get promptCircleSecond => 'Określ drugi punkt na okręgu';

  @override
  String get promptCircleThird => 'Określ trzeci punkt na okręgu';

  @override
  String get promptDiameter =>
      'Określ średnicę (wpisz wartość lub wskaż punkt)';

  @override
  String get promptDiameterFirst => 'Określ pierwszy koniec średnicy';

  @override
  String get promptDiameterSecond => 'Określ drugi koniec średnicy';

  @override
  String promptWidthStart(String width) {
    return 'Określ szerokość początkową <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Określ szerokość końcową <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Określ półszerokość początkową <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Określ półszerokość końcową <$width>';
  }

  @override
  String get promptSegmentLength => 'Określ długość segmentu';

  @override
  String get promptArcAngle => 'Określ kąt rozwarcia';

  @override
  String get promptArcRadius => 'Określ promień łuku';

  @override
  String get promptArcDirection => 'Określ kierunek początkowy łuku';

  @override
  String get promptChordLength => 'Określ długość cięciwy';

  @override
  String get promptChordDirection => 'Określ kierunek cięciwy';

  @override
  String get promptReferenceAngle => 'Określ kąt odniesienia <0>';

  @override
  String get promptReferenceLength => 'Określ długość odniesienia <1>';

  @override
  String get promptNewAngle => 'Określ nowy kąt';

  @override
  String get promptNewLength => 'Określ nową długość';

  @override
  String notePolylineWidth(String width) {
    return 'Bieżąca szerokość linii: $width';
  }

  @override
  String get keywordAll => 'Wszystko';

  @override
  String get keywordLast => 'Ostatni';

  @override
  String get keywordPrevious => 'Poprzedni';

  @override
  String get keywordExtents => 'Zakres';

  @override
  String get promptZoom => 'Przeciągnij ramkę lub wpisz skalę, np. 2x';

  @override
  String get keywordFence => 'Krawędź';

  @override
  String get keywordBase => 'Baza';

  @override
  String get keywordExit => 'Zakończ';

  @override
  String get promptStretchPoint => 'Określ punkt rozciągania';

  @override
  String get promptRemoveObjects => 'Wybierz obiekty do usunięcia z wyboru';

  @override
  String get commandLengthen => 'Wydłuż';

  @override
  String get commandDivide => 'Podziel';

  @override
  String get commandMeasure => 'Zmierz';

  @override
  String get commandAlign => 'Dopasuj';

  @override
  String get helpLengthen => 'Zmiana długości linii, łuków i polilinii';

  @override
  String get helpDivide => 'Punkty między równymi częściami obiektu';

  @override
  String get helpMeasure => 'Punkty w równych odstępach wzdłuż obiektu';

  @override
  String get helpAlign => 'Przesunięcie i obrót obiektów do wskazanych punktów';

  @override
  String get keywordDelta => 'Przyrost';

  @override
  String get keywordDynamic => 'Dynamicznie';

  @override
  String get keywordPercent => 'Procent';

  @override
  String get keywordTotal => 'Całość';

  @override
  String get promptLengthenFirst =>
      'Wybierz sposób zmiany długości lub obiekt, aby ją zobaczyć';

  @override
  String get promptLengthenSelect =>
      'Wybierz obiekt do zmiany (Enter, aby zakończyć)';

  @override
  String get promptLengthenEnd => 'Określ nowy koniec';

  @override
  String get promptLengthenDelta => 'Podaj zmianę długości';

  @override
  String get promptLengthenDeltaAngle => 'Podaj zmianę kąta';

  @override
  String get promptLengthenPercent => 'Podaj procent obecnej długości';

  @override
  String get promptLengthenTotal => 'Podaj długość całkowitą';

  @override
  String get promptLengthenTotalAngle => 'Podaj kąt całkowity';

  @override
  String noteLength(String length) {
    return 'Długość $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Długość $length, kąt rozwarcia $angle';
  }

  @override
  String get noteLengthenFailed => 'Obiekt nie może mieć takiej długości';

  @override
  String get noteLengthenUnsupported =>
      'Wydłużać można tylko linie, łuki i otwarte polilinie';

  @override
  String get noteLengthenArcsOnly => 'Tylko łuki można wydłużać o kąt';

  @override
  String get promptDivideSelect => 'Wybierz obiekt do podzielenia';

  @override
  String get promptDivideCount => 'Podaj liczbę segmentów';

  @override
  String get promptMeasureSelect => 'Wybierz obiekt do zmierzenia';

  @override
  String get promptMeasureStep => 'Podaj długość segmentu';

  @override
  String get noteDivideUnsupported =>
      'Wzdłuż tego obiektu nie można umieścić punktów';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dodane punkty: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Określ pierwszy punkt źródłowy';

  @override
  String get promptAlignTo1 => 'Określ pierwszy punkt docelowy';

  @override
  String get promptAlignFrom2 =>
      'Określ drugi punkt źródłowy (Enter, aby tylko przesunąć)';

  @override
  String get promptAlignTo2 => 'Określ drugi punkt docelowy';

  @override
  String get promptAlignFrom3 =>
      'Określ trzeci punkt źródłowy (Enter, aby kontynuować)';

  @override
  String get promptAlignTo3 => 'Określ trzeci punkt docelowy';

  @override
  String get promptAlignScale =>
      'Skalować obiekty do punktów dopasowania? <Nie>';

  @override
  String get helpMview => 'Pokaż model na układzie, w rzutni';

  @override
  String get keywordFit => 'Dopasuj';

  @override
  String get noteViewportOnLayout =>
      'Rzutnie umieszcza się na układzie. Najpierw otwórz układ.';

  @override
  String get commandSelectSimilar => 'Wybierz podobne';

  @override
  String get commandIsolateObjects => 'Izoluj obiekty';

  @override
  String get commandHideObjects => 'Ukryj obiekty';

  @override
  String get commandShowHidden => 'Pokaż ukryte obiekty';

  @override
  String get helpSelectSimilar => 'Wybierz obiekty podobne do wskazanych';

  @override
  String get helpIsolateObjects => 'Ukryj wszystko oprócz wskazanych obiektów';

  @override
  String get helpLayiso => 'Pokaż tylko warstwy wskazanych obiektów';

  @override
  String get helpLayuniso =>
      'Przywróć warstwy ukryte lub zablokowane przez LAYISO';

  @override
  String get helpLayoff => 'Wyłącz warstwy wskazanych obiektów';

  @override
  String get keywordSettings => 'Ustawienia';

  @override
  String get keywordOff => 'Wyłącz';

  @override
  String promptSimilarBy(String properties) {
    return 'Ten sam typ oraz: $properties';
  }

  @override
  String get promptLayisoOthers => 'Inne warstwy';

  @override
  String get noteNothingHidden => 'Brak ukrytych obiektów';

  @override
  String get noteNoIsolatedLayers => 'Brak warstw do przywrócenia';

  @override
  String get keywordLayer => 'Warstwa';

  @override
  String get keywordColor => 'Kolor';

  @override
  String get keywordLinetype => 'Rodzaj linii';

  @override
  String get keywordLineweight => 'Szerokość linii';

  @override
  String get keywordName => 'Nazwa';

  @override
  String get keywordLock => 'Zablokuj';

  @override
  String get commandDonut => 'Pierścień';

  @override
  String get helpSpline => 'Gładka krzywa przez punkty';

  @override
  String get helpXline => 'Linia konstrukcyjna bez końców';

  @override
  String get helpRay => 'Linia, która zaczyna się w punkcie i nie ma końca';

  @override
  String get helpDonut => 'Wypełniony pierścień lub koło';

  @override
  String get helpList => 'Pokaż warstwę, położenie i rozmiar obiektów';

  @override
  String get helpId => 'Pokaż współrzędne punktu';

  @override
  String get helpCal => 'Wykonaj obliczenie';

  @override
  String get promptExpression => 'Wpisz działanie';

  @override
  String get keywordHorizontal => 'Pozioma';

  @override
  String get keywordVertical => 'Wertykalna';

  @override
  String get keywordBisect => 'Dwusieczna';

  @override
  String get keywordThrough => 'Przez punkt';

  @override
  String get keywordMethod => 'Metoda';

  @override
  String get keywordFitPoints => 'Dopasowanie';

  @override
  String get keywordControl => 'Sterowanie';

  @override
  String get promptThroughPoint => 'Określ punkt przejścia';

  @override
  String get promptXlineAngle => 'Podaj kąt linii <0>';

  @override
  String get promptSelectLine => 'Wybierz linię prostą';

  @override
  String get promptAngleVertex => 'Określ wierzchołek kąta';

  @override
  String get promptAngleStart => 'Określ punkt początkowy kąta';

  @override
  String get promptAngleEnd => 'Określ punkt końcowy kąta';

  @override
  String get promptOffsetOrThrough =>
      'Określ odległość odsunięcia <Przez punkt>';

  @override
  String get noteNotALine => 'Ten obiekt nie jest linią prostą';

  @override
  String get promptSplineMethod =>
      'Rysować przez punkty dopasowania czy z punktami sterującymi?';

  @override
  String get promptFirstControlPoint => 'Określ pierwszy punkt sterujący';

  @override
  String get promptNextControlPoint => 'Określ następny punkt sterujący';

  @override
  String get promptStartTangent =>
      'Określ styczną początkową (Enter: naturalny koniec)';

  @override
  String get promptEndTangent =>
      'Określ styczną końcową (Enter: naturalny koniec)';

  @override
  String promptDonutInner(String diameter) {
    return 'Określ średnicę wewnętrzną <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Określ średnicę zewnętrzną <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Określ środek pierścienia (Enter, aby zakończyć)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Obiekty: $countString, łączna długość $length';
  }

  @override
  String get helpDimradius => 'Promień okręgu lub łuku';

  @override
  String get helpDimdiameter => 'Średnica okręgu lub łuku';

  @override
  String get helpDimangular => 'Kąt między liniami, łuku lub przy wierzchołku';

  @override
  String get helpDimordinate => 'Współrzędna X lub Y punktu';

  @override
  String get helpDimcontinue => 'Wymiary szeregowe od ostatniego';

  @override
  String get helpDimbaseline => 'Wymiary o tym samym początku co ostatni';

  @override
  String get keywordAligned => 'Wyrównany';

  @override
  String get keywordAngular => 'Kątowy';

  @override
  String get keywordOrdinate => 'Współrzędna';

  @override
  String get keywordContinue => 'Szeregowy';

  @override
  String get keywordBaseline => 'Od bazy';

  @override
  String get keywordSelect => 'Wybierz';

  @override
  String get keywordXdatum => 'Współrzędna X';

  @override
  String get keywordYdatum => 'Współrzędna Y';

  @override
  String get promptDimArc => 'Wybierz łuk lub okrąg';

  @override
  String get promptDimAngle =>
      'Wybierz łuk, okrąg lub linię (Enter, aby wskazać wierzchołek)';

  @override
  String get promptDimSecondLine => 'Wybierz drugą linię';

  @override
  String get promptDimVertex => 'Określ wierzchołek kąta';

  @override
  String get promptDimAngleFirst => 'Określ pierwszy punkt końcowy kąta';

  @override
  String get promptDimAngleSecond => 'Określ drugi punkt końcowy kąta';

  @override
  String get promptDimArcLocation => 'Określ położenie łuku wymiarowego';

  @override
  String get promptDimFeature => 'Określ punkt do zwymiarowania';

  @override
  String get promptDimLeaderEnd => 'Określ punkt końcowy linii odniesienia';

  @override
  String get promptDimSelect =>
      'Wybierz wymiar do kontynuowania, blisko używanego końca';

  @override
  String get noteDimArc => 'Wskaż łuk lub okrąg.';

  @override
  String get noteDimAngle => 'Wskaż łuk, okrąg lub linię.';

  @override
  String get noteDimLine => 'Wskaż linię.';

  @override
  String get noteDimParallel => 'Te linie są równoległe, więc nie tworzą kąta.';

  @override
  String get noteDimNone => 'Nie ma jeszcze wymiaru do kontynuowania.';

  @override
  String get noteDimContinue =>
      'Wymiarów promienia i średnicy nie można kontynuować.';

  @override
  String get commandPedit => 'Edytuj polilinię';

  @override
  String get helpPedit =>
      'Edytuj polilinię: łączenie, szerokość, wierzchołki, krzywe';

  @override
  String get keywordOpen => 'Otwórz';

  @override
  String get keywordDecurve => 'Wyprostuj';

  @override
  String get keywordReverse => 'Odwróć';

  @override
  String get keywordAddVertex => 'Dodaj wierzchołek';

  @override
  String get keywordRemoveVertex => 'Usuń wierzchołek';

  @override
  String get keywordMultiple => 'Wiele';

  @override
  String get promptPedit => 'Wybierz polilinię, linię lub łuk';

  @override
  String get promptPeditOption => 'Wybierz, co zmienić (Enter, aby zakończyć)';

  @override
  String get promptPeditWidth => 'Określ nową szerokość wszystkich segmentów';

  @override
  String get promptAddVertex =>
      'Kliknij polilinię w miejscu nowego wierzchołka (Enter, gdy gotowe)';

  @override
  String get promptPlaceVertex => 'Określ położenie nowego wierzchołka';

  @override
  String get promptRemoveVertex =>
      'Kliknij wierzchołek do usunięcia (Enter, gdy gotowe)';

  @override
  String get notePeditUnsupported =>
      'Tak można edytować tylko polilinie, linie i łuki';

  @override
  String get notePeditNoCurve => 'Krzywa wymaga co najmniej trzech punktów';

  @override
  String get noteVertexNeeded =>
      'Polilinia potrzebuje pozostałych wierzchołków';

  @override
  String get osnapTangent => 'Styczny';

  @override
  String get osnapNone => 'Brak';

  @override
  String noteNoSnap(String snap) {
    return 'Nie znaleziono tutaj: $snap';
  }

  @override
  String get noteHeightIgnored => 'Wartość Z została zignorowana';

  @override
  String get helpMspace => 'Pracuj na modelu w rzutni układu';

  @override
  String get helpPspace => 'Wróć z rzutni do układu';

  @override
  String get noteNoViewport =>
      'Ten układ nie ma rzutni, w której można pracować. Narysuj ją poleceniem MVIEW.';

  @override
  String get freezeInViewport => 'Zamroź w tej rzutni';

  @override
  String get thawInViewport => 'Odmroź w tej rzutni';

  @override
  String get keywordStyle => 'Styl';

  @override
  String get newLayout => 'Nowy układ';

  @override
  String get copyLayout => 'Kopiuj układ';

  @override
  String get renameLayout => 'Zmień nazwę układu';

  @override
  String get deleteLayout => 'Usuń układ';

  @override
  String get pageSetup => 'Ustawienia strony';

  @override
  String get layoutMenu => 'Opcje układu';

  @override
  String get layoutNameTaken => 'Układ o tej nazwie już istnieje';

  @override
  String get layoutNameInvalid =>
      'Nazwa nie może mieć więcej niż 255 znaków ani zawierać < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Chmurka rewizji';

  @override
  String get commandOverkill => 'Usuń duplikaty';

  @override
  String get commandPurge => 'Wyczyść';

  @override
  String get helpCloud => 'Chmurka rewizji wokół zmiany';

  @override
  String get helpOverkill => 'Usuń zduplikowane i nakładające się obiekty';

  @override
  String get helpPurge => 'Usuń nieużywane bloki, warstwy i style';

  @override
  String get keywordArcLength => 'Długość łuku';

  @override
  String get keywordRectangular => 'Prostokątna';

  @override
  String get keywordPolygonal => 'Wieloboczna';

  @override
  String get keywordBlocks => 'Bloki';

  @override
  String get keywordLayers => 'Warstwy';

  @override
  String get keywordLinetypes => 'Rodzaje linii';

  @override
  String get keywordTextStyles => 'Style tekstu';

  @override
  String get keywordDimStyles => 'Style wymiarowania';

  @override
  String promptCloudArc(String length) {
    return 'Określ długość łuku <$length>';
  }

  @override
  String get promptCloudObject => 'Wybierz obiekt do zamiany w chmurkę';

  @override
  String get promptPurge => 'Wybierz, co usunąć (Enter, aby zakończyć)';

  @override
  String get noteCloudUnsupported =>
      'Tego obiektu nie można zamienić w chmurkę';

  @override
  String get noteNoDuplicates =>
      'Nie znaleziono zduplikowanych ani nakładających się obiektów';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Usunięte duplikaty: $duplicatesString, połączone z innymi: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Nie ma nic nieużywanego do usunięcia';

  @override
  String noteUnused(String list) {
    return 'Nieużywane: $list';
  }

  @override
  String notePurged(String list) {
    return 'Usunięte: $list';
  }

  @override
  String get promptBlocksAlong => 'Obrócić bloki zgodnie z obiektem? <Tak>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dodane bloki: $countString';
  }

  @override
  String get commandClipViewport => 'Przytnij rzutnię';

  @override
  String get helpVpclip => 'Przytnij rzutnię do innego kształtu';

  @override
  String get promptViewport => 'Wybierz rzutnię';

  @override
  String get promptViewportShape =>
      'Wybierz zamknięty obiekt jako krawędź rzutni';

  @override
  String get noteViewportShape =>
      'Rzutnię można przyciąć do zamkniętej polilinii, okręgu, elipsy lub zamkniętego splajnu leżącego płasko na arkuszu.';

  @override
  String get keywordDelete => 'Usuń';

  @override
  String get promptLeaderStart => 'Określ, na co wskazuje strzałka';

  @override
  String get promptLeaderNext =>
      'Określ następny punkt (Enter, aby wpisać notatkę)';

  @override
  String get promptLeaderText => 'Wpisz notatkę (Enter, aby pominąć)';

  @override
  String get helpLeader => 'Strzałka z notatką';

  @override
  String get promptPolyline2d => 'Wybierz polilinię 2D';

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

    return 'Zmienione narożniki: $doneString, bez zmian: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER działa na liniach i na dwóch segmentach jednej polilinii 2D.';

  @override
  String get keywordArea => 'Pole';

  @override
  String get keywordDimensions => 'Wymiary';

  @override
  String promptLineWidth(String width) {
    return 'Określ szerokość linii <$width>';
  }

  @override
  String get promptRectArea => 'Podaj pole prostokąta';

  @override
  String get promptRectWidth => 'Określ szerokość prostokąta';

  @override
  String get promptRectHeight => 'Określ wysokość prostokąta';

  @override
  String get promptRectSide =>
      'Kliknij po tej stronie narożnika, po której ma leżeć prostokąt';

  @override
  String get keywordTwoTangents => '2 styczne, promień';

  @override
  String get keywordThreeTangents => '3 styczne';

  @override
  String get promptTangentFirst => 'Wybierz pierwszy obiekt styczny do okręgu';

  @override
  String get promptTangentSecond => 'Wybierz drugi obiekt styczny do okręgu';

  @override
  String get promptTangentThird => 'Wybierz trzeci obiekt styczny do okręgu';

  @override
  String promptTangentRadius(String radius) {
    return 'Określ promień okręgu <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Okrąg może być styczny do linii, łuków, okręgów i polilinii 2D.';

  @override
  String get noteNoTangentCircle =>
      'Żaden taki okrąg nie jest styczny do tych obiektów.';

  @override
  String get commandExtrude => 'Wyciągnij';

  @override
  String get commandRevolve => 'Obróć wokół osi';

  @override
  String get commandSweep => 'Przeciągnij';

  @override
  String get commandLoft => 'Wyciągnij złożone';

  @override
  String get helpExtrude => 'Utwórz bryłę przez uniesienie konturu';

  @override
  String get helpRevolve => 'Utwórz bryłę przez obrót konturu wokół osi';

  @override
  String get helpSweep =>
      'Utwórz bryłę przez przeciągnięcie konturu wzdłuż ścieżki';

  @override
  String get helpLoft => 'Utwórz bryłę między konturami leżącymi nad sobą';

  @override
  String get keywordTaper => 'Zbieżność';

  @override
  String promptExtrudeHeight(String height) {
    return 'Określ wysokość wyciągnięcia <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Określ kąt zbieżności <$angle>';
  }

  @override
  String get promptAxisStart => 'Określ początek osi';

  @override
  String get promptAxisEnd => 'Określ koniec osi';

  @override
  String get promptAxisObject => 'Wybierz linię jako oś';

  @override
  String promptRevolveAngle(String angle) {
    return 'Określ kąt obrotu bryły <$angle>';
  }

  @override
  String get promptSweepPath => 'Wybierz ścieżkę przeciągnięcia';

  @override
  String get notePathUnsupported =>
      'Ścieżką może być linia, krzywa, helisa lub polilinia 2D. Polilinie 3D i linie pochyłe jeszcze nie działają.';

  @override
  String get promptLoftSection =>
      'Wybierz zamknięte kontury od dołu do góry (Enter kończy)';

  @override
  String get promptLoftTip => 'Określ punkt, w którym kończy się bryła';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Określ wysokość konturu $number nad poprzednim <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Potrzebny jest zamknięty kontur: okrąg, zamknięta polilinia albo stykające się linie i łuki.';

  @override
  String noteSolidFailed(String reason) {
    return 'Nie można utworzyć bryły: $reason';
  }

  @override
  String get commandUnion => 'Suma';

  @override
  String get commandSubtract => 'Różnica';

  @override
  String get commandIntersect => 'Część wspólna';

  @override
  String get helpUnion => 'Połącz bryły w jedną';

  @override
  String get helpSubtract => 'Odejmij bryły od innych';

  @override
  String get helpIntersect => 'Zostaw tylko część wspólną brył';

  @override
  String get promptSolidsToCombine =>
      'Wybierz bryły do połączenia (Enter kończy)';

  @override
  String get promptSolidsToCutAway => 'Wybierz bryły do odjęcia (Enter kończy)';

  @override
  String get noteNeedsSolids => 'Wybrano za mało brył.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Pominięto: $countString. Nie można łączyć części z blachy, części odbitych lub rozciągniętych ani innych obiektów.';
  }

  @override
  String get noteSeenFromEdge =>
      'Obróć nieco widok: płaszczyzna rysunku jest widoczna z krawędzi';

  @override
  String get showAllLayers => 'Pokaż wszystkie warstwy';

  @override
  String get hideAllLayers => 'Ukryj wszystkie warstwy';

  @override
  String get promptPartsToCutFrom =>
      'Wybierz bryły lub część blaszaną, od których odjąć (Enter, gdy gotowe)';

  @override
  String get noteSheetAlone =>
      'Blachę wycina się po jednej części. Pozostałe części pominięto.';

  @override
  String get commandScanAlign => 'Wyrównaj skan';

  @override
  String get helpScanAlign => 'Ustaw skan 3D poziomo, prostopadle i w zerze';

  @override
  String get promptScanLevel =>
      'Kliknij podłogę lub inną powierzchnię, aby ją wypoziomować, albo naciśnij Enter, aby pominąć';

  @override
  String get promptScanSquare =>
      'Kliknij ścianę lub bok, aby ustawić zgodnie z X i Y, albo naciśnij Enter, aby pominąć';

  @override
  String get promptScanZero =>
      'Kliknij punkt, który ma być w X 0, Y 0, albo naciśnij Enter, aby zakończyć';

  @override
  String get promptScanLooking => 'Szukanie podłogi i ścian…';

  @override
  String get keywordAutomatic => 'Automatycznie';

  @override
  String get noteNeedsScan => 'Kliknij skan 3D w widoku 3D';

  @override
  String get noteScanNotFlat => 'Nie znaleziono tam płaskiej powierzchni';

  @override
  String get noteScanNotUpright => 'To jest poziome. Kliknij coś pionowego.';

  @override
  String measureGap(String length) {
    return 'Między powierzchniami $length';
  }

  @override
  String get helpMove3d =>
      'Przesuwanie obiektów w dowolnym kierunku, także w górę i w dół';

  @override
  String get helpRotate3d =>
      'Obracanie obiektów wokół osi przechodzącej przez punkt';

  @override
  String get helpRotateAxis =>
      'Obracanie obiektów wokół dowolnej prostej w przestrzeni';

  @override
  String get helpScale3d => 'Skalowanie obiektów względem punktu w przestrzeni';

  @override
  String get helpMirror3d => 'Odbicie obiektów względem dowolnej płaszczyzny';

  @override
  String get helpArray3d =>
      'Kopiowanie obiektów w wierszach, kolumnach i poziomach lub wokół osi';

  @override
  String get promptAxisThrough => 'Określ punkt na osi';

  @override
  String get promptAxisCurve => 'Wybierz linię, okrąg lub łuk';

  @override
  String get promptAxisDirection => 'Określ kierunek osi';

  @override
  String get promptAngleOrStart => 'Określ kąt obrotu lub punkt początkowy';

  @override
  String get promptPlaneFirst => 'Określ pierwszy punkt płaszczyzny odbicia';

  @override
  String get promptPlaneSecond => 'Określ drugi punkt płaszczyzny odbicia';

  @override
  String get promptPlaneThird => 'Określ trzeci punkt płaszczyzny odbicia';

  @override
  String get promptPlaneThrough => 'Określ punkt na płaszczyźnie';

  @override
  String get promptPlaneFacing =>
      'Określ punkt, w którego stronę zwrócona jest płaszczyzna';

  @override
  String get promptPlaneObject =>
      'Wybierz okrąg, łuk, płaską polilinię lub ścianę';

  @override
  String get promptArrayType => 'Określ typ szyku';

  @override
  String get promptArrayLevels => 'Wpisz liczbę poziomów <1>';

  @override
  String get promptArrayLevelGap => 'Określ odległość między poziomami';

  @override
  String get promptArrayTurn => 'Obracać kopie?';

  @override
  String get noteNoAxis => 'Ten obiekt nie ma osi';

  @override
  String get noteNoPlane => 'Ten obiekt nie jest płaski';

  @override
  String get keywordXaxis => 'Oś X';

  @override
  String get keywordYaxis => 'Oś Y';

  @override
  String get keywordZaxis => 'Oś Z';

  @override
  String get keywordFree => 'Dowolnie';

  @override
  String get keywordView => 'Widok';

  @override
  String get keywordPolar => 'Biegunowy';

  @override
  String get commandScanSlice => 'Przetnij skan';

  @override
  String get helpScanSlice => 'Przetnij skan 3D na linie, łuki i okręgi';

  @override
  String get promptScanSlice =>
      'Kliknij skan na wysokości cięcia albo wpisz wysokość';

  @override
  String get promptScanSliceFrom =>
      'Kliknij punkt, przez który przejdzie cięcie pionowe';

  @override
  String get promptScanSliceTo => 'Kliknij drugi punkt cięcia pionowego';

  @override
  String get promptScanThickness =>
      'Wpisz grubość warstwy punktów albo naciśnij Enter, aby ustawić automatycznie';

  @override
  String get promptScanCutting => 'Szukanie linii i łuków…';

  @override
  String get keywordUpright => 'Pionowo';

  @override
  String get keywordLevel => 'Poziomo';

  @override
  String get keywordThickness => 'Grubość';

  @override
  String get noteScanNothingCut =>
      'Nie znaleziono tam linii. Spróbuj na innej wysokości lub w innym miejscu.';

  @override
  String noteScanCut(int count) {
    return 'Obrysy narysowane na warstwie Scan slice: $count';
  }

  @override
  String get noteSheetMetalSize =>
      'Części z blachy nie są skalowane: zmień zamiast tego ich wymiary';

  @override
  String get noteDimUnsure =>
      'Z tego widoku nie da się ustalić rzeczywistego wymiaru między tymi punktami, dlatego wymiar pokazuje czerwony znak zapytania. Wskaż punkty na krawędziach części albo użyj widoku, który pokazuje ją na wprost.';

  @override
  String get noteDimAtAngle =>
      'Ten widok jest ukośny, więc wymiar dotyczy arkusza. Wskaż oba punkty na krawędziach modelu, aby uzyskać rzeczywisty wymiar.';

  @override
  String get commandHelix => 'Helisa';

  @override
  String get helpHelix =>
      'Narysuj helisę, aby przeciągnąć po niej sprężynę lub gwint';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Podaj górny promień <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Podaj górną średnicę <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Podaj wysokość helisy <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Podaj liczbę zwojów <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Podaj wysokość każdego zwoju <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Helisa może mieć do 500 zwojów.';

  @override
  String get keywordTurns => 'Zwoje';

  @override
  String get keywordPitch => 'Skok';

  @override
  String get keywordLeftHand => 'Lewoskrętna';

  @override
  String get keywordRightHand => 'Prawoskrętna';

  @override
  String get noteFitsRefuse =>
      'Dopasowania na to nie pozwalają, nic nie przesunięto';

  @override
  String get noteFitsShort => 'Dopasowania nie pozwoliły dotrzeć aż tam';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Dopasowane części przesunięte razem: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Części, które straciły dopasowania: $countString';
  }

  @override
  String get commandViewportSettings => 'Ustawienia rzutni';

  @override
  String get helpVpset => 'Nazwa, skala, widok i blokada rzutni';

  @override
  String get promptViewportSetting => 'Co zmienić';

  @override
  String get promptViewportName => 'Nazwa rzutni';

  @override
  String get promptViewportScale => 'Skala, na przykład 1:50';

  @override
  String get promptViewportView => 'Skąd patrzeć';

  @override
  String get noteViewportLocked =>
      'Rzutnia jest zablokowana. Odblokuj ją, aby zmienić skalę lub widok.';

  @override
  String get keywordOn => 'Włącz';

  @override
  String get keywordUnlock => 'Odblokuj';

  @override
  String get viewCurrent => 'Bieżący widok 3D';

  @override
  String get viewTop => 'Góra';

  @override
  String get viewBottom => 'Dół';

  @override
  String get viewFront => 'Przód';

  @override
  String get viewBack => 'Tył';

  @override
  String get viewLeft => 'Lewa';

  @override
  String get viewRight => 'Prawo';

  @override
  String get viewSouthwest => 'Izometria płd.-zach.';

  @override
  String get viewSoutheast => 'Izometria płd.-wsch.';

  @override
  String get viewNortheast => 'Izometria płn.-wsch.';

  @override
  String get viewNorthwest => 'Izometria płn.-zach.';

  @override
  String get commandViewBase => 'Widok 2D';

  @override
  String get commandViewProj => 'Widok rzutowany';

  @override
  String get commandFlatshot => 'Płaskie linie';

  @override
  String get helpViewBase =>
      'Narysuj części 3D z jednej strony, a potem strony obok';

  @override
  String get helpViewProj => 'Narysuj strony obok widoku 2D';

  @override
  String get helpFlatshot =>
      'Narysuj części 3D tak, jak je teraz widać, zwykłymi liniami';

  @override
  String get promptSelectParts =>
      'Wybierz części 3D lub naciśnij Enter, aby użyć całego modelu';

  @override
  String get promptViewSide => 'Wybierz stronę, na którą patrzysz';

  @override
  String promptViewScale(String scale) {
    return 'Określ skalę widoku, na przykład 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Wybierz widok 2D';

  @override
  String get promptViewPosition => 'Określ położenie widoku';

  @override
  String get promptProjectedView =>
      'Określ położenie widoku rzutowanego lub naciśnij Enter, aby zakończyć';

  @override
  String get noteNoParts => 'Nie ma części 3D do narysowania';

  @override
  String get noteHiddenLinesOn => 'Linie niewidoczne będą pokazane';

  @override
  String get noteHiddenLinesOff => 'Linie niewidoczne nie będą pokazane';

  @override
  String get noteTangentLinesOn => 'Linie styczne będą pokazane';

  @override
  String get noteTangentLinesOff => 'Linie styczne nie będą pokazane';

  @override
  String noteNotAScale(String text) {
    return '$text nie jest skalą';
  }

  @override
  String get keywordOrientation => 'Orientacja';

  @override
  String get keywordHidden => 'Linie niewidoczne';

  @override
  String get keywordTangent => 'Linie styczne';

  @override
  String get keywordThirdAngle => 'Metoda amerykańska';

  @override
  String get keywordFirstAngle => 'Metoda europejska';

  @override
  String get keywordSwIso => 'Izometria płd.-zach.';

  @override
  String get keywordSeIso => 'Izometria płd.-wsch.';

  @override
  String get keywordNeIso => 'Izometria płn.-wsch.';

  @override
  String get keywordNwIso => 'Izometria płn.-zach.';

  @override
  String get promptExtrudeFrom =>
      'Podaj punkt, a potem jak daleko w bok przesuwa się drugi koniec';

  @override
  String get promptExtrudeTo =>
      'Podaj, dokąd od tego punktu idzie drugi koniec';

  @override
  String get promptExtrudePath =>
      'Wybierz pochyłą linię lub krzywą, wzdłuż której wyciągnąć';

  @override
  String get keywordPath => 'Ścieżka';

  @override
  String get keywordSmooth => 'Gładko';

  @override
  String get keywordStraight => 'Prosto';

  @override
  String get keywordNormal => 'Prostopadłe końce';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count wymiaru na układach nie pasuje już do modelu. Są oznaczone na czerwono: przeciągnij ich końce we właściwe miejsce.',
      many:
          '$count wymiarów na układach nie pasuje już do modelu. Są oznaczone na czerwono: przeciągnij ich końce we właściwe miejsce.',
      few:
          '$count wymiary na układach nie pasują już do modelu. Są oznaczone na czerwono: przeciągnij ich końce we właściwe miejsce.',
      one:
          '$count wymiar na układzie nie pasuje już do modelu. Jest oznaczony na czerwono: przeciągnij jego końce we właściwe miejsce.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Przekrój';

  @override
  String get helpViewSection => 'Przetnij części wzdłuż linii na widoku 2D';

  @override
  String get promptSectionStart => 'Określ początek linii cięcia';

  @override
  String get promptSectionNext => 'Określ następny punkt linii cięcia';

  @override
  String get promptSectionMiddle =>
      'Określ, gdzie kończy się cięcie, w środku części';

  @override
  String get promptSectionPosition => 'Określ położenie przekroju';

  @override
  String get keywordFullSection => 'Przekrój pełny';

  @override
  String get keywordHalfSection => 'Półprzekrój';

  @override
  String get keywordSteppedSection => 'Przekrój stopniowy';

  @override
  String get commandScanFit => 'Dopasuj część do skanu';

  @override
  String get helpScanFit => 'Dopasuj edytowalną część z blachy do jej skanu 3D';

  @override
  String get commandScanCompare => 'Porównaj skan z częściami';

  @override
  String get helpScanCompare =>
      'Pokaż kolorami, jak daleko skan 3D jest od części';

  @override
  String get keywordRound => 'Zaokrąglij';

  @override
  String get keywordOtherside => 'Druga strona';

  @override
  String promptScanFit(String size) {
    return 'Naciśnij Enter, aby dopasować część z blachy do skanu, z wymiarami zaokrąglonymi do $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Kliknij skan, do którego dopasować część z blachy, z wymiarami zaokrąglonymi do $size';
  }

  @override
  String get promptScanFitRound =>
      'Wpisz, do ilu zaokrąglać wymiary, lub 0, aby zostawić je zmierzone';

  @override
  String get promptScanFitThickness =>
      'Wpisz grubość blachy lub naciśnij Enter, aby ją zmierzyć';

  @override
  String get promptScanFitting => 'Szukanie płaskich ścian, gięć i otworów…';

  @override
  String get promptScanComparing => 'Mierzenie odległości skanu od części…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Blacha o grubości $thickness (zmierzono $measured), gięcia: $bends, otwory: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Blacha o grubości $thickness, gięcia: $bends, otwory: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Połowa skanu leży w odległości do $half od części, 95% do $most';
  }

  @override
  String get noteScanUnproven =>
      'Jeszcze niesprawdzone na prawdziwych skanach. Sprawdź wymiary na prawdziwej części, zanim coś wykonasz.';

  @override
  String get noteScanSideUnknown =>
      'Skan nie pokazuje, po której stronie jest materiał. Jeśli jest źle, cofnij i użyj opcji „Druga strona”.';

  @override
  String get noteScanOtherSideOn => 'Materiał będzie po drugiej stronie skanu';

  @override
  String get noteScanOtherSideOff =>
      'Materiał będzie po prawdopodobnej stronie skanu';

  @override
  String noteScanLeftOut(int count) {
    return 'Pominięte płaskie kawałki, bo nie znaleziono łączącego gięcia: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Wypełnione luki w skanie: $count. Sprawdź, czy żadna nie jest otworem.';
  }

  @override
  String get noteScanFewEdges =>
      'Krawędzi blachy prawie nie ma w skanie, więc jej obrys jest mniej pewny';

  @override
  String get noteScanOneSide =>
      'W skanie jest tylko jedna strona blachy, więc nie można zmierzyć grubości';

  @override
  String get noteScanNoSheet => 'Nie znaleziono płaskiej blachy w skanie';

  @override
  String get noteScanNoFit => 'Żadna część z blachy nie pasuje do skanu';

  @override
  String get noteScanNoPart => 'W pobliżu skanu nie ma części';

  @override
  String get scanLegendInside => 'Wewnątrz';

  @override
  String get scanLegendOutside => 'Na zewnątrz';

  @override
  String get scanLegendFar => 'Szare nie są blisko części';

  @override
  String get commandViewEdit => 'Edytuj widok';

  @override
  String get helpViewEdit => 'Zmień linie i skalę widoków 2D';

  @override
  String get promptSelectViews => 'Wybierz widoki 2D';

  @override
  String get promptEditView =>
      'Wybierz, co zmienić, lub naciśnij Enter, aby zakończyć';

  @override
  String get noteNoViews => 'Wśród tych obiektów nie ma widoku 2D części 3D';

  @override
  String get noteCenterLinesOn => 'Osie będą widoczne';

  @override
  String get noteCenterLinesOff => 'Osie nie będą widoczne';

  @override
  String get keywordCenterLines => 'Osie';

  @override
  String get commandFourViews => 'Cztery widoki';

  @override
  String get helpVports =>
      'Widoki modelu z przodu, z góry, z boku i z narożnika na układzie';

  @override
  String promptFourViews(String projection) {
    return 'Pierwszy narożnik dla czterech widoków ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'W modelu nie ma nic do pokazania albo brakuje miejsca na widoki.';

  @override
  String get commandAlignViewport => 'Wyrównaj rzutnie';

  @override
  String get helpVpalign => 'Wyrównaj zawartość rzutni z inną';

  @override
  String get promptAlignViewportTo => 'Rzutnia, z którą wyrównać';

  @override
  String get promptAlignViewport => 'Rzutnia do wyrównania';

  @override
  String get noteViewportsNotInLine =>
      'Te dwa widoki nie mają wspólnego kierunku do wyrównania.';

  @override
  String get selectLayerObjects => 'Zaznacz jej obiekty';

  @override
  String get zoomToLayer => 'Powiększ do warstwy';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Na warstwie $layer nie ma tu nic do pokazania ani zaznaczenia.';
  }

  @override
  String get commandLayerCurrent => 'Ustaw warstwę jako bieżącą';

  @override
  String get commandToCurrentLayer => 'Przenieś na bieżącą warstwę';

  @override
  String get commandThawLayers => 'Odmroź wszystkie warstwy';

  @override
  String get commandTurnOnLayers => 'Włącz wszystkie warstwy';

  @override
  String get promptLayerObject => 'Wybierz obiekt na warstwie';

  @override
  String noteCurrentLayer(String name) {
    return 'Bieżąca warstwa: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Bieżącej warstwy nie można zamrozić';

  @override
  String get commandViewportLayers => 'Warstwy rzutni';

  @override
  String get helpVplayer =>
      'Ukryj warstwy lub zmień ich kolor tylko w jednej rzutni';

  @override
  String get promptViewportLayers =>
      'Kliknij obiekt na warstwie lub wpisz nazwy warstw';

  @override
  String promptViewportLayer(String layers) {
    return '$layers w tej rzutni';
  }

  @override
  String get promptLayerColor =>
      'Numer koloru (1 do 255) lub czerwony,zielony,niebieski';

  @override
  String noteNoSuchLayer(String name) {
    return 'Żadna warstwa nie nazywa się $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name to nie jest kolor';
  }

  @override
  String get keywordReset => 'Resetuj';

  @override
  String onlyInViewport(String viewport) {
    return 'Tylko w: $viewport';
  }

  @override
  String get colorInViewport => 'Kolor w tej rzutni';

  @override
  String get colorAsLayer => 'Taki jak warstwa';

  @override
  String get undoRenameBlock => 'Zmień nazwę bloku';

  @override
  String get undoDeleteBlock => 'Usuń blok';

  @override
  String get selectBlockCopies => 'Zaznacz jego kopie';

  @override
  String get zoomToBlockCopies => 'Powiększ do jego kopii';

  @override
  String noteBlockNotHere(String name) {
    return 'Blok \"$name\" nie ma tu kopii do pokazania ani zaznaczenia.';
  }

  @override
  String get commandViewDetail => 'Widok szczegółu';

  @override
  String get helpViewDetail => 'Narysuj część widoku 2D w większej skali';

  @override
  String get promptDetailCenter => 'Określ środek szczegółu';

  @override
  String get promptDetailRadius => 'Określ promień szczegółu';

  @override
  String get promptDetailPosition => 'Określ położenie widoku szczegółu';

  @override
  String get commandViewBreak => 'Przerwij widok';

  @override
  String get helpViewBreak => 'Pomiń środek długiego widoku 2D';

  @override
  String get promptBreakStart => 'Określ początek przerwania';

  @override
  String get promptBreakEnd => 'Określ koniec przerwania';

  @override
  String get noteBreakTooShort =>
      'Przerwanie jest za krótkie, aby cokolwiek pominąć';

  @override
  String get keywordRestoreView => 'Przywróć';

  @override
  String get commandViewUpdate => 'Zaktualizuj widoki';

  @override
  String get helpViewUpdate => 'Narysuj widoki 2D ponownie po zmianie części';

  @override
  String get promptUpdateViews =>
      'Wybierz widoki 2D lub naciśnij Enter, aby wybrać wszystkie';

  @override
  String get noteViewsUpdated => 'Widoki są aktualne';

  @override
  String get noteViewsKept =>
      'Widoki części, których już nie ma, pozostawiono bez zmian. Pozostałe są aktualne.';

  @override
  String get commandRuledShell => 'Powłoka prostokreślna';

  @override
  String get helpRuledShell =>
      'Zegnij blachę między dwoma konturami, np. na kanał';

  @override
  String get keywordInside => 'Wewnątrz';

  @override
  String get keywordOutside => 'Na zewnątrz';

  @override
  String get promptRuledLower => 'Wybierz dolny kontur, zamknięty lub otwarty';

  @override
  String get promptRuledUpper => 'Wybierz górny kontur';

  @override
  String promptRuledHeight(String distance) {
    return 'Określ wysokość górnego konturu nad dolnym <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Określ grubość blachy <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Określ wewnętrzny promień gięcia <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Wskaż okrąg, łuk lub polilinię bez krzywych swobodnych.';

  @override
  String get noteRuledMixed =>
      'Oba kontury muszą być zamknięte albo oba otwarte.';

  @override
  String get commandXattach => 'Dołącz rysunek';

  @override
  String get commandXref => 'Odnośnik zewnętrzny';

  @override
  String get helpXref =>
      'Wczytaj ponownie, odłącz lub zwiąż odnośnik zewnętrzny';

  @override
  String promptXrefPlace(String name) {
    return 'Określ położenie $name';
  }

  @override
  String get promptXrefName => 'Podaj nazwę odnośnika';

  @override
  String promptXrefAction(String name) {
    return 'Co zrobić z $name?';
  }

  @override
  String get noteNoXrefs => 'Ten rysunek nie pokazuje innych plików.';

  @override
  String noteXrefNotRead(String name) {
    return 'Plik $name nie został odczytany.';
  }

  @override
  String get keywordReload => 'Wczytaj ponownie';

  @override
  String get keywordDetach => 'Odłącz';

  @override
  String get keywordBind => 'Zwiąż';

  @override
  String get noteSheetJoinAlone =>
      'Bryły łączy się z jedną częścią blaszaną naraz. Pozostałe części pominięto.';

  @override
  String get commandPull => 'Wciskanie i wyciąganie';

  @override
  String get helpPull => 'Wyciągnij płaską ścianę bryły albo wciśnij ją';

  @override
  String get promptPullFace => 'Wybierz płaską ścianę bryły';

  @override
  String get promptPullDistance =>
      'Podaj, jak daleko wyciągnąć ścianę; poniżej zera, aby ją wcisnąć';

  @override
  String get notePullFlat => 'Można wyciągać tylko płaskie ściany brył.';

  @override
  String get notePullSheet =>
      'Ścian części blaszanych nie można wyciągać. Zmień zamiast tego długość ich kołnierzy.';

  @override
  String get notePullLinked => 'Ta część należy do innego pliku. Zmień ją tam.';

  @override
  String get notePullNone => 'W tym punkcie nie ma bryły.';

  @override
  String get commandCutView => 'Przekrój widoku';

  @override
  String get helpCutView =>
      'Przetnij widok 3D płaszczyzną, aby zajrzeć do środka';

  @override
  String get promptCutFace =>
      'Kliknij ścianę, aby ciąć wzdłuż niej, lub wnętrze otworu, aby ciąć przez jego środek';

  @override
  String get promptCutAt => 'Kliknij lub wpisz, gdzie ciąć';

  @override
  String get noteCutNothing => 'W 3D nie ma nic do przecięcia.';

  @override
  String get keywordFlip => 'Odwróć';

  @override
  String get commandShell => 'Wydrąż';

  @override
  String get helpShell => 'Wydrąż bryłę, zostawiając niektóre ściany otwarte';

  @override
  String get promptShellFaces =>
      'Kliknij ściany bryły, które mają zostać otwarte';

  @override
  String promptShellWall(String thickness) {
    return 'Kliknij kolejne otwarte ściany lub wpisz grubość ścianek, poniżej zera dla ścianek na zewnątrz <$thickness>';
  }

  @override
  String get noteShellOther =>
      'Wszystkie ściany muszą należeć do jednej bryły.';

  @override
  String get noteShellSheet => 'Części blaszanych nie można wydrążyć.';

  @override
  String get keywordClosed => 'Zamknięta';

  @override
  String get commandMaterial => 'Materiał';

  @override
  String get helpMaterial =>
      'Określ, z czego są części, dla ich wyglądu i masy';

  @override
  String get promptMaterialParts => 'Wybierz części';

  @override
  String promptMaterialNow(String material) {
    return 'Wybierz materiał, teraz $material';
  }

  @override
  String get promptMaterial => 'Wybierz materiał';

  @override
  String get promptMaterialName => 'Wpisz nazwę materiału';

  @override
  String promptMaterialDensity(String density) {
    return 'Wpisz gęstość w g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Wybierz połysk powierzchni';

  @override
  String get noteMaterialNone =>
      'Żaden z tych obiektów nie jest częścią, która może mieć materiał.';

  @override
  String get noteMaterialDensity => 'Gęstość musi być większa od zera.';

  @override
  String noteMaterialMass(String mass) {
    return 'Masa: $mass kg';
  }

  @override
  String get keywordOther => 'Inny';

  @override
  String get keywordNone => 'Brak';

  @override
  String get keywordFinish => 'Wykończenie';

  @override
  String get materialSteel => 'Stal';

  @override
  String get materialStainless => 'Stal nierdzewna';

  @override
  String get materialGalvanized => 'Stal ocynkowana';

  @override
  String get materialPainted => 'Stal malowana';

  @override
  String get materialAluminum => 'Aluminium';

  @override
  String get materialBrass => 'Mosiądz';

  @override
  String get materialCopper => 'Miedź';

  @override
  String get materialPlastic => 'Tworzywo sztuczne';

  @override
  String get materialRubber => 'Guma';

  @override
  String get materialWood => 'Drewno';

  @override
  String get finishPlain => 'Zwykłe';

  @override
  String get finishMatte => 'Matowe';

  @override
  String get finishGlossy => 'Błyszczące';

  @override
  String get finishBrushed => 'Szczotkowane';

  @override
  String get finishPolished => 'Polerowane';

  @override
  String get commandLight => 'Światło';

  @override
  String get helpLight => 'Wybierz, skąd pada światło w widoku 3D';

  @override
  String get promptLight => 'Kliknij, skąd pada światło';

  @override
  String promptLightSide(String angle) {
    return 'Wpisz, jak daleko pada z prawej, w stopniach, poniżej zera dla lewej <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Wpisz kierunek na rzucie, w stopniach od X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Wpisz, jak wysoko pada z góry, w stopniach <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Wpisz jasność w procentach <$percent>';
  }

  @override
  String get noteLightNoView => 'Najpierw obróć rysunek w 3D.';

  @override
  String get noteLightBrightness =>
      'Jasność musi wynosić od 20 do 300 procent.';

  @override
  String get keywordBrightness => 'Jasność';

  @override
  String get keywordViewer => 'Obserwator';

  @override
  String get keywordModel => 'Model';
}
