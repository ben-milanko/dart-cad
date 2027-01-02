// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Przeglądaj i edytuj rysunki DWG, DXF i DGN';

  @override
  String get openDrawing => 'Otwórz rysunek';

  @override
  String get newDrawing => 'Nowy rysunek';

  @override
  String get sampleModel => 'Model przykładowy';

  @override
  String dropHint(String shortcut) {
    return 'lub upuść tu plik · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 i V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Ostatnie';

  @override
  String get clearRecent => 'Wyczyść';

  @override
  String get removeFromList => 'Usuń z listy';

  @override
  String get cancel => 'Anuluj';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Zamknij';

  @override
  String get discardTitle => 'Odrzucić zmiany?';

  @override
  String discardBody(String name) {
    return '$name ma niezapisane zmiany.';
  }

  @override
  String get discard => 'Odrzuć';

  @override
  String overwriteTitle(String name) {
    return 'Zastąpić $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Zostanie usunięte z pliku: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Zostanie zapisane w uproszczonej postaci: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Części tego pliku nie udało się odczytać i zostaną utracone.';

  @override
  String dgnUnsaved(String items) {
    return 'Zmiany, których nie można zapisać jako DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Zapisywanie jako DGN to nowa funkcja. Sprawdź zapisany plik w programie MicroStation, zanim zaczniesz na nim polegać.';

  @override
  String get saveCopy => 'Zapisz kopię…';

  @override
  String get overwrite => 'Zastąp';

  @override
  String get untitled => 'Bez nazwy';

  @override
  String get drawing => 'Rysunek';

  @override
  String get dxfFileType => 'Rysunek DXF';

  @override
  String get dgnFileType => 'Rysunek DGN';

  @override
  String get drawingsFileType => 'Rysunki';

  @override
  String couldNotSave(String name, String error) {
    return 'Nie można zapisać $name: $error';
  }

  @override
  String saved(String name) {
    return 'Zapisano $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Nie można otworzyć okna wyboru pliku: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Nie można odczytać $name. Plik mógł zostać przeniesiony lub usunięty.';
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
          'Nie udało się odczytać części rysunku ($countString błędu). Zobacz informacje o rysunku.',
      many:
          'Nie udało się odczytać części rysunku ($countString błędów). Zobacz informacje o rysunku.',
      few:
          'Nie udało się odczytać części rysunku ($countString błędy). Zobacz informacje o rysunku.',
      one: 'Nie udało się odczytać części rysunku (1 błąd). Zobacz informacje o rysunku.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'To nie jest plik DWG, DXF, DGN, STEP, IGES, SAT ani PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Nie można odczytać $name: $error';
  }

  @override
  String opening(String name) {
    return 'Otwieranie $name…';
  }

  @override
  String get dropToOpen =>
      'Upuść plik DWG, DXF, DGN, STEP, IGES, SAT lub PDF, aby go otworzyć';

  @override
  String get info => 'Info';

  @override
  String get dismiss => 'Zamknij';

  @override
  String repeatCommand(String command) {
    return 'Powtórz $command';
  }

  @override
  String get undo => 'Cofnij';

  @override
  String undoNamed(String label) {
    return 'Cofnij: $label';
  }

  @override
  String get redo => 'Ponów';

  @override
  String redoNamed(String label) {
    return 'Ponów: $label';
  }

  @override
  String get deselectAll => 'Odznacz wszystko';

  @override
  String get selectAll => 'Zaznacz wszystko';

  @override
  String get undoPaste => 'Wklej';

  @override
  String get propertiesTab => 'Właściwości';

  @override
  String get layersTab => 'Warstwy';

  @override
  String get zoomOut => 'Pomniejsz (−)';

  @override
  String get zoomIn => 'Powiększ (+)';

  @override
  String get zoomExtentsHome => 'Zoom zakres (Home)';

  @override
  String get zoomExtents => 'Zoom zakres';

  @override
  String get zoomSelection => 'Zoom na zaznaczenie';

  @override
  String get propertiesAndLayers => 'Właściwości i warstwy';

  @override
  String get fileMenu => 'Plik';

  @override
  String get openFile => 'Otwórz…';

  @override
  String get save => 'Zapisz';

  @override
  String get saveAsDxf => 'Zapisz jako DXF…';

  @override
  String get saveAsDgn => 'Zapisz jako DGN…';

  @override
  String get addShxFonts => 'Dodaj czcionki…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dodano $countString czcionki',
      many: 'Dodano $countString czcionek',
      few: 'Dodano $countString czcionki',
      one: 'Dodano $countString czcionkę',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Żaden z tych plików nie jest czcionką';

  @override
  String get language => 'Język';

  @override
  String get languageSystem => 'Domyślny systemowy';

  @override
  String get toolSelect => 'Wybierz';

  @override
  String get toolPan => 'Przesuń widok';

  @override
  String get toolZoomWindow => 'Zoom oknem (Z)';

  @override
  String get toolMeasure => 'Pomiar (DI)';

  @override
  String get showLineweights => 'Pokaż szerokości linii';

  @override
  String get darkBackground => 'Ciemne tło';

  @override
  String get backgroundColors => 'Kolory tła';

  @override
  String get colorTypedHint =>
      'Wybierz kolor lub wpisz go, na przykład #F5F0E1 albo 245,240,225. Rysunki i wydruki się nie zmieniają.';

  @override
  String get colorBlack => 'Czarny';

  @override
  String get colorCream => 'Kremowy';

  @override
  String get displayMenu => 'Wyświetlanie';

  @override
  String get drawingInfo => 'Informacje o rysunku';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Informacje o rysunku ($countString komunikatu czytnika)',
      many: 'Informacje o rysunku ($countString komunikatów czytnika)',
      few: 'Informacje o rysunku ($countString komunikaty czytnika)',
      one: 'Informacje o rysunku (1 komunikat czytnika)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Rysuj i zmieniaj';

  @override
  String get paletteDraw => 'Rysuj';

  @override
  String get paletteModify => 'Zmień';

  @override
  String get hintDragZoomBox => 'Przeciągnij ramkę, aby ją powiększyć';

  @override
  String get hintMeasureFirstClick =>
      'Kliknij pierwszy punkt · przyciąga do wierzchołków';

  @override
  String get hintMeasureFirstTap =>
      'Dotknij pierwszego punktu · przyciąga do wierzchołków';

  @override
  String get hintMeasureSecondClick => 'Kliknij drugi punkt';

  @override
  String get hintMeasureSecondTap => 'Dotknij drugiego punktu';

  @override
  String get doneEsc => 'Gotowe (Esc)';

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
      other: '$visibleString/$totalString warstwy',
      many: '$visibleString/$totalString warstw',
      few: '$visibleString/$totalString warstwy',
      one: '$visibleString/1 warstwa',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Zaznaczono: $countString';
  }

  @override
  String get statusGrid => 'SIATKA';

  @override
  String get statusSnap => 'SKOK';

  @override
  String get statusPolar => 'BIEGUN';

  @override
  String get statusOsnap => 'OBIEKT';

  @override
  String get statusOrtho => 'ORTO';

  @override
  String get statusGridTooltip => 'Wyświetlanie siatki (F7)';

  @override
  String get statusSnapTooltip => 'Skok siatki (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Śledzenie biegunowe, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Lokalizacja względem obiektów (F3)';

  @override
  String get statusOrthoTooltip => 'Tryb ortogonalny (F8)';

  @override
  String get typeACommand => 'Wpisz polecenie';

  @override
  String get typeAValue => 'Wpisz wartość';

  @override
  String get valueHint => 'Wartość, x,y lub @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Format';

  @override
  String get infoVersion => 'Wersja';

  @override
  String get infoUnits => 'Jednostki';

  @override
  String get infoModelEntities => 'Obiekty modelu';

  @override
  String get infoLayers => 'Warstwy';

  @override
  String get infoBlocks => 'Bloki';

  @override
  String get infoLayouts => 'Układy';

  @override
  String get infoNone => 'Brak';

  @override
  String get unitsNotSet => 'Nie ustawiono';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Cale',
      'feet': 'Stopy',
      'miles': 'Mile',
      'millimeters': 'Milimetry',
      'centimeters': 'Centymetry',
      'meters': 'Metry',
      'kilometers': 'Kilometry',
      'other': 'Bez jednostek',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Odczytano bez problemów.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Komunikaty czytnika ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…i $countString więcej';
  }

  @override
  String get noSelection => 'Brak zaznaczenia';

  @override
  String get currentLayer => 'Bieżąca warstwa';

  @override
  String get selectionHelp =>
      'Wybierz obiekty, aby zobaczyć i zmienić ich właściwości. Kliknij, aby wskazać; przeciągnij od lewej do prawej, aby wybrać oknem, lub od prawej do lewej, aby wybrać przecięciem.';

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

    return 'Wszystkie ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Ogólne';

  @override
  String get sectionGeometry => 'Geometria';

  @override
  String get sectionAttributes => 'Atrybuty';

  @override
  String get propLayer => 'Warstwa';

  @override
  String get propColor => 'Kolor';

  @override
  String get propLinetype => 'Rodzaj linii';

  @override
  String get propLineweight => 'Szerokość linii';

  @override
  String get varies => '*RÓŻNE*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'Początek X';

  @override
  String get propStartY => 'Początek Y';

  @override
  String get propEndX => 'Koniec X';

  @override
  String get propEndY => 'Koniec Y';

  @override
  String get propLength => 'Długość';

  @override
  String get propAngle => 'Kąt';

  @override
  String get propCenterX => 'Środek X';

  @override
  String get propCenterY => 'Środek Y';

  @override
  String get propRadius => 'Promień';

  @override
  String get propDiameter => 'Średnica';

  @override
  String get propCircumference => 'Obwód';

  @override
  String get propArea => 'Pole';

  @override
  String get propStartAngle => 'Kąt początkowy';

  @override
  String get propEndAngle => 'Kąt końcowy';

  @override
  String get propArcLength => 'Długość łuku';

  @override
  String get propVertices => 'Wierzchołki';

  @override
  String get propClosed => 'Zamknięta';

  @override
  String get propGlobalWidth => 'Szerokość globalna';

  @override
  String get propContents => 'Zawartość';

  @override
  String get propHeight => 'Wysokość';

  @override
  String get propRotation => 'Obrót';

  @override
  String get propPosition => 'Położenie';

  @override
  String get propName => 'Nazwa';

  @override
  String get propScale => 'Skala';

  @override
  String get propScaleX => 'Skala X';

  @override
  String get propScaleY => 'Skala Y';

  @override
  String get propAttribute => 'Atrybut';

  @override
  String get propTag => 'Etykieta';

  @override
  String get propPrompt => 'Pytanie';

  @override
  String get propDefault => 'Domyślnie';

  @override
  String get propInvisible => 'Niewidoczny';

  @override
  String get propConstant => 'Stały';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Zakres min';

  @override
  String get propExtentsMax => 'Zakres max';

  @override
  String get editText => 'Edytuj tekst';

  @override
  String get editAttributes => 'Edytuj atrybuty';

  @override
  String get editDefinition => 'Edytuj definicję atrybutu';

  @override
  String hintEditingBlock(String name) {
    return 'Edytujesz blok $name. Zmiany widać wszędzie, gdzie jest wstawiony.';
  }

  @override
  String get closeBlock => 'Zamknij blok';

  @override
  String get attributesNeedBlock => 'Najpierw zaznacz blok z atrybutami.';

  @override
  String get editNeedsText => 'Najpierw zaznacz tekst.';

  @override
  String get cut => 'Wytnij';

  @override
  String get sheetMetal => 'Arkusz blachy';

  @override
  String get sheetNeedsOutline =>
      'Najpierw wybierz zamknięty kontur. Zamknięte kształty w jego wnętrzu staną się otworami.';

  @override
  String get sheetPart => 'Część';

  @override
  String get sheetThickness => 'Grubość';

  @override
  String get sheetBendRadius => 'Promień gięcia';

  @override
  String get sheetKFactor => 'Współczynnik K';

  @override
  String get sheetAddFlange => 'Dodaj zagięcie';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Zagięcie $numberString';
  }

  @override
  String get sheetDirection => 'Kierunek';

  @override
  String get sheetUp => 'W górę';

  @override
  String get sheetDown => 'W dół';

  @override
  String get sheetBendOutside => 'Gięcie na zewnątrz';

  @override
  String get sheetMaterialOutside => 'Materiał na zewnątrz';

  @override
  String get sheetMaterialInside => 'Materiał wewnątrz';

  @override
  String get sheetStartInset => 'Odsunięcie początku';

  @override
  String get sheetEndInset => 'Odsunięcie końca';

  @override
  String get sheetRelief => 'Podcięcie gięcia';

  @override
  String get sheetReliefNone => 'Brak';

  @override
  String get sheetReliefRectangular => 'Prostokątne';

  @override
  String get sheetReliefRound => 'Zaokrąglone';

  @override
  String get sheetUnbend => 'Rozegnij';

  @override
  String get sheetFlat => 'Płaski';

  @override
  String get sheetFolded => 'Zagięty';

  @override
  String get sheetFlatPattern => 'Rozwinięcie';

  @override
  String get sheetFlatSize => 'Rozmiar';

  @override
  String get sheetBendTable => 'Tabela gięć';

  @override
  String get sheetAllowance => 'Naddatek';

  @override
  String get sheetDeduction => 'Odliczenie';

  @override
  String get sheetProblemOverlap => 'Zagięcia nakładają się w rozwinięciu.';

  @override
  String get sheetProblemHoleOutside => 'Otwór wychodzi poza krawędź.';

  @override
  String get sheetProblemHoleNearBend =>
      'Otwór jest tak blisko gięcia, że się odkształci.';

  @override
  String get sheetSquared =>
      'Ściany tej części stykają się skośnym cięciem przez grubość blachy. Tutaj są cięte prosto, na szerokość ich wewnętrznej strony.';

  @override
  String sheetCantMake(String reason) {
    return 'Nie można tego wykonać: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Góra';

  @override
  String get sheetViewFront => 'Przód';

  @override
  String get sheetViewRight => 'Prawo';

  @override
  String get sheetOpenPart => 'Otwórz część…';

  @override
  String get sheetPlaceFlat => 'Wstaw rozwinięcie do rysunku';

  @override
  String get sheetExportStl => 'Eksportuj zagiętą część (STL)…';

  @override
  String get sheetPartFileType => 'Części z blachy';

  @override
  String get exportPdf => 'Eksportuj jako PDF…';

  @override
  String get print => 'Drukuj…';

  @override
  String get exportPdfTitle => 'Eksportuj jako PDF';

  @override
  String get printTitle => 'Drukuj';

  @override
  String get exportButton => 'Eksportuj';

  @override
  String get printPreview => 'Podgląd';

  @override
  String get pdfSheets => 'Arkusze';

  @override
  String get pdfPaper => 'Rozmiar papieru';

  @override
  String get pdfPaperFromDrawing => 'Z rysunku';

  @override
  String get pdfPaperFit => 'Rysunek jest skalowany do rozmiaru papieru.';

  @override
  String get pdfColors => 'Kolory';

  @override
  String get pdfColorsDrawn => 'Jak na rysunku';

  @override
  String get pdfColorsGray => 'Skala szarości';

  @override
  String get pdfColorsBlack => 'Wszystko na czarno';

  @override
  String get pdfFileType => 'Dokument PDF';

  @override
  String get preparingPdf => 'Przygotowywanie pliku PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Tych znaków nie udało się umieścić i są widoczne jako ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Pominięte obrazy: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Nie można wydrukować: $error';
  }

  @override
  String get sheetBase => 'Podstawa';

  @override
  String get sheetAddHem => 'Dodaj zawinięcie';

  @override
  String get sheetStartMiter => 'Ukos na początku';

  @override
  String get sheetEndMiter => 'Ukos na końcu';

  @override
  String get sheetReliefWidth => 'Szerokość podcięcia';

  @override
  String get sheetReliefDepth => 'Głębokość podcięcia';

  @override
  String get sheetMeasure => 'Długość od';

  @override
  String get sheetMeasureOutside => 'Powierzchnie zewnętrzne';

  @override
  String get sheetMeasureTangent => 'Koniec gięcia';

  @override
  String get sheetMeasureInside => 'Powierzchnie wewnętrzne';

  @override
  String get sheetBendOffset => 'Przesunięcie';

  @override
  String get sheetEdgeOptions => 'Opcje krawędzi';

  @override
  String get sheetRadiusType => 'Rodzaj promienia';

  @override
  String get sheetRadiusInside => 'Wewnętrzny';

  @override
  String get sheetRadiusOutside => 'Zewnętrzny';

  @override
  String get sheetAngleType => 'Rodzaj kąta';

  @override
  String get sheetAngleBend => 'Kąt gięcia';

  @override
  String get sheetAngleIncluded => 'Kąt między ściankami';

  @override
  String get sheetBendTangent => 'Stycznie do gięcia';

  @override
  String get sheetStartExtension => 'Przedłużenie początku';

  @override
  String get sheetEndExtension => 'Przedłużenie końca';

  @override
  String get sheetAsPart => 'Jak część';

  @override
  String get sheetAddEdge => 'Zegnij kolejną krawędź';

  @override
  String sheetHole(int number) {
    return 'Otwór $number';
  }

  @override
  String get sheetRoundHole => 'Otwór okrągły';

  @override
  String get sheetRectangularHole => 'Otwór prostokątny';

  @override
  String get sheetWidth => 'Szerokość';

  @override
  String get sheetStartCorner => 'Narożnik początkowy';

  @override
  String get sheetEndCorner => 'Narożnik końcowy';

  @override
  String get sheetCornerOpen => 'Otwarty';

  @override
  String get sheetCornerMeet => 'Krawędzie stykają się';

  @override
  String get sheetCornerCovers => 'Zakrywa drugie';

  @override
  String get sheetCornerCovered => 'Zakryte przez drugie';

  @override
  String get sheetGap => 'Szczelina';

  @override
  String get sheetCloseCorners => 'Zamknij narożniki';

  @override
  String get propWidth => 'Szerokość';

  @override
  String get propViewLocked => 'Widok zablokowany';

  @override
  String get propViewOn => 'Włączona';

  @override
  String get propFrozenLayers => 'Zamrożone warstwy';

  @override
  String statusHidden(int count) {
    return 'Ukryte: $count';
  }

  @override
  String get solids => 'Bryły';

  @override
  String get solidAdd => 'Dodaj';

  @override
  String get solidBox => 'Prostopadłościan';

  @override
  String get solidWedge => 'Klin';

  @override
  String get solidCylinder => 'Walec';

  @override
  String get solidCone => 'Stożek';

  @override
  String get solidSphere => 'Kula';

  @override
  String get solidTorus => 'Torus';

  @override
  String get solidExtrusion => 'Wyciągnięcie';

  @override
  String get solidRevolution => 'Bryła obrotowa';

  @override
  String get solidExtrude => 'Wyciągnij kontur';

  @override
  String get solidRevolve => 'Obróć kontur';

  @override
  String get solidOutlineHint =>
      'Aby wyciągnąć lub obrócić, najpierw wybierz zamknięte kontury na rysunku. Pojedyncza linia wybrana razem z nimi jest osią obrotu.';

  @override
  String get solidTopRadius => 'Promień górny';

  @override
  String get solidTubeRadius => 'Promień rury';

  @override
  String get solidVolume => 'Objętość';

  @override
  String get solidDelete => 'Usuń bryłę';

  @override
  String get solidOpen => 'Otwórz bryły…';

  @override
  String get solidExportStep => 'Eksportuj STEP…';

  @override
  String get solidExportStl => 'Eksportuj STL…';

  @override
  String get solidNeedsOutline => 'Najpierw wybierz zamknięty kontur.';

  @override
  String get statusTrack => 'ŚLEDZENIE';

  @override
  String get statusTrackTooltip =>
      'Śledzenie lokalizacji względem obiektów (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Kliknij prawym przyciskiem, aby otworzyć ustawienia';
  }

  @override
  String get viewportLeave => 'Wróć do arkusza';

  @override
  String get textStyles => 'Style tekstu';

  @override
  String get textStyle => 'Styl tekstu';

  @override
  String get textStyleEdit => 'Edytuj style tekstu';

  @override
  String get propFont => 'Czcionka';

  @override
  String get fontDefault => 'Czcionka domyślna';

  @override
  String get fontsOfComputer => 'Użyj czcionek tego komputera…';

  @override
  String get fontBold => 'Pogrubienie';

  @override
  String get fontItalic => 'Kursywa';

  @override
  String get textFixedHeight => 'Stała wysokość (0: pytaj)';

  @override
  String get textWidthFactor => 'Współczynnik szerokości';

  @override
  String get textSlant => 'Pochylenie (°)';

  @override
  String get dimStyles => 'Style wymiarów';

  @override
  String get dimStyle => 'Styl wymiaru';

  @override
  String get dimStyleAuto => 'Automatyczny';

  @override
  String get dimStyleNew => 'Nowy styl';

  @override
  String get dimStyleTaken => 'Istnieje już styl o tej nazwie.';

  @override
  String get dimStyleEdit => 'Edytuj style wymiarów';

  @override
  String get dimTextHeight => 'Wysokość tekstu';

  @override
  String get dimArrowSize => 'Rozmiar strzałki';

  @override
  String get dimDecimals => 'Miejsca dziesiętne';

  @override
  String get dimTrailingZeros => 'Pokaż zera końcowe';

  @override
  String get dimScale => 'Skala ogólna';

  @override
  String get dimFactor => 'Współczynnik pomiaru';

  @override
  String get dimPrefix => 'Przedrostek';

  @override
  String get dimSuffix => 'Przyrostek';

  @override
  String get dimArrowheads => 'Groty strzałek';

  @override
  String get dimArrow => 'Strzałka';

  @override
  String get dimTick => 'Ukośna kreska';

  @override
  String get dimTextPlace => 'Położenie tekstu';

  @override
  String get dimTextAbove => 'Nad linią';

  @override
  String get dimTextInLine => 'W linii';

  @override
  String get dimTextBelow => 'Pod linią';

  @override
  String get dimTextTurn => 'Kierunek tekstu';

  @override
  String get dimTextAlong => 'Wzdłuż linii';

  @override
  String get dimTextLevel => 'Poziomo';

  @override
  String get dimLineGap => 'Odstęp od obiektu';

  @override
  String get dimLinePast => 'Przedłużenie poza linię';

  @override
  String get sheetAddJog => 'Dodaj przesadzenie';

  @override
  String sheetJog(int number) {
    return 'Przesadzenie $number';
  }

  @override
  String get sheetJogKeeps => 'Część zachowuje rozmiar';

  @override
  String get sheetJogAdds => 'Powiększa część';

  @override
  String get sheetRoundStamp => 'Okrągłe przetłoczenie';

  @override
  String get sheetRectangularStamp => 'Prostokątne przetłoczenie';

  @override
  String get sheetAddLouvre => 'Żaluzja';

  @override
  String sheetStamp(int number) {
    return 'Przetłoczenie $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Żaluzja $number';
  }

  @override
  String get sheetDepth => 'Głębokość';

  @override
  String get sheetCornerRadius => 'Promień narożników';

  @override
  String get sheetOpenBottom => 'Otwarte dno';

  @override
  String get sheetMakeStamp => 'Zamień na przetłoczenie';

  @override
  String get sheetDeleteForm => 'Usuń';

  @override
  String get sheetProblemFormNoRoom =>
      'Przetłoczenie, żaluzja lub żłobek jest zbyt blisko krawędzi, gięcia, otworu lub innego elementu.';

  @override
  String get paperPortrait => 'Pionowa';

  @override
  String get paperLandscape => 'Pozioma';

  @override
  String get solidUnion => 'Suma';

  @override
  String get solidSubtraction => 'Różnica';

  @override
  String get solidIntersection => 'Część wspólna';

  @override
  String get solidPickOther => 'Kliknij bryłę, z którą połączyć.';

  @override
  String get solidPickTool => 'Kliknij bryłę do odjęcia.';

  @override
  String get solidSeparate => 'Rozdziel';

  @override
  String get solidPickEdges => 'Najpierw kliknij krawędzie w widoku.';

  @override
  String get solidRestoreEdges => 'Przywróć krawędzie';

  @override
  String get view3d => 'Widok 3D';

  @override
  String get backToPlan => 'Wróć do rzutu';

  @override
  String get viewFrom => 'Widok z';

  @override
  String get viewSouthwest => 'Izometria płd.-zach.';

  @override
  String get viewSoutheast => 'Izometria płd.-wsch.';

  @override
  String get viewNortheast => 'Izometria płn.-wsch.';

  @override
  String get viewNorthwest => 'Izometria płn.-zach.';

  @override
  String get viewBottom => 'Dół';

  @override
  String get viewBack => 'Tył';

  @override
  String get viewLeft => 'Lewa';

  @override
  String get styleWireframe => 'Model krawędziowy';

  @override
  String get styleHidden => 'Linie ukryte';

  @override
  String get styleShaded => 'Cieniowany';

  @override
  String get styleShadedWithEdges => 'Cieniowany z krawędziami';

  @override
  String get importPdf => 'Importuj PDF…';

  @override
  String get importPdfAsDrawing => 'Importuj jako rysunek…';

  @override
  String get importPdfTitle => 'Importuj PDF';

  @override
  String get importButton => 'Importuj';

  @override
  String get importPdfPages => 'Strony';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Ta strona ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Wszystkie strony ($countString)';
  }

  @override
  String get importPdfScale => 'Skala';

  @override
  String get importPdfScaleHelp =>
      'Skala podana na arkuszu, aby długości miały rzeczywisty rozmiar.';

  @override
  String get importPdfScaleFound => 'Znaleziona w pliku PDF.';

  @override
  String get importPdfInto => 'Importuj do';

  @override
  String get importPdfInclude => 'Uwzględnij';

  @override
  String get importPdfText => 'Tekst';

  @override
  String get importPdfFills => 'Wypełnione obszary';

  @override
  String get importPdfPictures => 'Obrazy';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaimportowano $countString obiektu z $name',
      many: 'Zaimportowano $countString obiektów z $name',
      few: 'Zaimportowano $countString obiekty z $name',
      one: 'Zaimportowano $countString obiekt z $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'To skan lub obraz, więc jego linii nie można edytować pojedynczo.';

  @override
  String importPdfLeftOut(String items) {
    return 'Pominięto: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'W $name nie znaleziono nic do zaimportowania';
  }

  @override
  String pdfNeedsPassword(String name) {
    return 'Plik $name jest chroniony hasłem i nie można go otworzyć';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Tych obrazów z PDF nie ma w pliku: $files';
  }

  @override
  String get sketch => 'Szkic';

  @override
  String get sketchEdit => 'Edytuj szkic';

  @override
  String get sketchFinish => 'Zakończ';

  @override
  String get sketchConflict =>
      'Tego nie da się pogodzić z pozostałymi wiązaniami i wymiarami.';

  @override
  String get sketchNeedless =>
      'Szkic już to zapewnia, więc nie jest to potrzebne.';

  @override
  String get sketchHintSelect =>
      'Kliknij linie i punkty, aby nadać im wiązania, lub je przeciągnij. Shift dodaje do wyboru.';

  @override
  String get sketchHintLine =>
      'Klikaj początek i koniec każdej linii. Esc kończy.';

  @override
  String get sketchHintRectangle => 'Kliknij dwa przeciwległe narożniki.';

  @override
  String get sketchHintCircle => 'Kliknij środek, a potem punkt na okręgu.';

  @override
  String get sketchHintArc => 'Kliknij oba końce łuku, a potem punkt na nim.';

  @override
  String get sketchHintFillet =>
      'Kliknij narożnik między dwiema liniami, aby go zaokrąglić.';

  @override
  String get sketchHintDimension =>
      'Kliknij linię, okrąg lub dwa obiekty, a potem miejsce wymiaru.';

  @override
  String get sketchCoincident => 'Zgodność';

  @override
  String get sketchParallel => 'Równoległość';

  @override
  String get sketchCollinear => 'Współliniowość';

  @override
  String get sketchEqual => 'Równość';

  @override
  String get sketchSymmetric => 'Symetria';

  @override
  String get sketchConcentric => 'Koncentryczność';

  @override
  String get sketchFixed => 'Utwierdzenie';

  @override
  String get sketchConstruction => 'Konstrukcyjna';

  @override
  String get sketchConstraints => 'Wiązania';

  @override
  String get sketchPickFirst =>
      'Wybierz linie, okręgi lub punkty, aby nadać im wiązania.';

  @override
  String get sketchDimensions => 'Wymiary';

  @override
  String get sketchDefined => 'W pełni określony';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pozostało $count swobodnego wymiaru lub położenia',
      many: 'Pozostało $count swobodnych wymiarów lub położeń',
      few: 'Pozostały $count swobodne wymiary lub położenia',
      one: 'Pozostał 1 swobodny wymiar lub położenie',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Dopasuj do papieru';

  @override
  String get pdfScaleHelp => 'Dotyczy modelu. Arkusze zachowują własną skalę.';

  @override
  String get pdfCutOff =>
      'W tej skali rysunek jest większy niż papier, więc jego brzegi są obcięte.';

  @override
  String get pdfArea => 'Część modelu';

  @override
  String get pdfAreaAll => 'Wszystko';

  @override
  String get pdfAreaView => 'To, co widać w oknie';

  @override
  String get workshopDrawing => 'Rysunek warsztatowy';

  @override
  String get workshopDrawingMenu => 'Utwórz rysunek warsztatowy…';

  @override
  String get workshopTitle => 'Tytuł';

  @override
  String get workshopNumber => 'Numer rysunku';

  @override
  String get workshopRevision => 'Rewizja';

  @override
  String get workshopMaterial => 'Materiał';

  @override
  String get workshopFinish => 'Wykończenie';

  @override
  String get workshopDrawnBy => 'Rysował';

  @override
  String get workshopDate => 'Data';

  @override
  String get workshopHidden => 'Linie niewidoczne';

  @override
  String get workshopTangent => 'Linie początku gięcia';

  @override
  String get workshopSection => 'Widok przekroju';

  @override
  String workshopSectionName(String letters) {
    return 'Przekrój $letters';
  }

  @override
  String get workshopIsometric => 'Izometria';

  @override
  String get workshopBend => 'Gięcie';

  @override
  String get workshopSheet => 'Arkusz';

  @override
  String get sketchHintTrim =>
      'Kliknij fragment linii, łuku lub okręgu do odcięcia.';

  @override
  String get viewPerspective => 'Perspektywa';

  @override
  String get sketchHintNew =>
      'Narysuj zamknięty obrys płyty albo otwarty widok z boku części do zagięcia.';

  @override
  String get sheetProfile => 'Profil';

  @override
  String get sheetEditProfile => 'Edytuj profil';

  @override
  String get sheetProfileFlip => 'Blacha po drugiej stronie linii';

  @override
  String get sheetProfileDrives => 'Długość i gięcie określa profil.';

  @override
  String get assembly => 'Złożenie';

  @override
  String assemblyPart(int number) {
    return 'Część $number';
  }

  @override
  String get assemblyNoParts => 'Ten rysunek nie zawiera części 3D.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count części',
      many: '$count części',
      few: '$count części',
      one: '1 część',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Zaznacz';

  @override
  String get assemblyDrag => 'Przeciągnij';

  @override
  String get assemblyFit => 'Dopasuj';

  @override
  String get assemblySelectHint =>
      'Kliknij części, aby je zaznaczyć. Przytrzymaj Shift, aby dodać kolejne.';

  @override
  String get assemblyDragHint =>
      'Przeciągnij część, aby przesunąć ją wzdłuż ściany, za którą ją chwytasz.';

  @override
  String get assemblyFitFirst =>
      'Kliknij ścianę, otwór lub krawędź części, która ma się przesunąć.';

  @override
  String assemblyFitSecond(String part) {
    return 'Kliknij miejsce na innej części, do którego ma trafić. Przesunie się $part.';
  }

  @override
  String get assemblyRefused =>
      'Nie da się tego pogodzić z wcześniejszymi dopasowaniami.';

  @override
  String get assemblyDistance => 'Odległość między nimi';

  @override
  String get assemblyFlip => 'Odwróć';

  @override
  String get assemblyNoneSelected => 'Nie zaznaczono części';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Zaznaczono $count części',
      many: 'Zaznaczono $count części',
      few: 'Zaznaczono $count części',
      one: 'Zaznaczono 1 część',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Przesuń';

  @override
  String get assemblyAngle => 'Kąt';

  @override
  String assemblyTurn(String axis) {
    return 'Obróć wokół $axis';
  }

  @override
  String get assemblyTurned => 'Obróć';

  @override
  String get assemblyCopies => 'Kopie w rzędzie';

  @override
  String get assemblyCount => 'Liczba kopii';

  @override
  String get assemblySpacing => 'Odstęp';

  @override
  String get assemblyCopy => 'Kopiuj';

  @override
  String get assemblyCheck => 'Sprawdzanie';

  @override
  String get assemblyClashes => 'Sprawdź kolizje';

  @override
  String get assemblyNoClash => 'Żadne części nie nachodzą na siebie.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pary części nachodzi na siebie',
      many: '$count par części nachodzi na siebie',
      few: '$count pary części nachodzą na siebie',
      one: '1 para części nachodzi na siebie',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count części ma luki w powierzchni, więc wynik dla nich nie jest pewny.',
      many:
          '$count części ma luki w powierzchni, więc wynik dla nich nie jest pewny.',
      few:
          '$count części mają luki w powierzchni, więc wynik dla nich nie jest pewny.',
      one: '1 część ma luki w powierzchni, więc wynik dla niej nie jest pewny.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Głębokość co najmniej $depth';
  }

  @override
  String get assemblyPartsList => 'Lista części';

  @override
  String get assemblyItem => 'Poz.';

  @override
  String get assemblyName => 'Nazwa';

  @override
  String get assemblyQuantity => 'Ilość';

  @override
  String get assemblySize => 'Wymiary gabarytowe';

  @override
  String get assemblyCopyList => 'Kopiuj jako tekst';

  @override
  String get lasercutMenu => 'Utwórz plik do cięcia laserem…';

  @override
  String get lasercutFile => 'Plik do cięcia laserem';

  @override
  String get lasercutQuantity => 'Ilość';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pominięto $countString bryły: nie są wygięte z jednego arkusza.',
      many: 'Pominięto $countString brył: nie są wygięte z jednego arkusza.',
      few: 'Pominięto $countString bryły: nie są wygięte z jednego arkusza.',
      one: 'Pominięto 1 bryłę: nie jest wygięta z jednego arkusza.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Nie ma tu części z blachy do wycięcia. Zaznacz część lub otwórz rysunek, który zawiera część 3D.';

  @override
  String get visualStyle => 'Styl wizualny';

  @override
  String get styleRealistic => 'Realistyczny';

  @override
  String get styleConceptual => 'Koncepcyjny';

  @override
  String get styleShadesOfGray => 'Odcienie szarości';

  @override
  String get styleXRay => 'Rentgen';

  @override
  String get styleSketchy => 'Szkicowy';

  @override
  String get styleNeedsViewport => 'Najpierw wybierz rzutnię.';

  @override
  String get editPart => 'Edytuj część';

  @override
  String get turnOffLayer => 'Wyłącz';

  @override
  String get sheetNewPart => 'Nowa część';

  @override
  String get sheetHistory => 'Historia';

  @override
  String get sheetExport => 'Eksportuj';

  @override
  String get sheetClickEdge => 'Kliknij krawędź części.';

  @override
  String get sheetRename => 'Zmień nazwę';

  @override
  String get sheetRollBack => 'Cofnij do tego miejsca';

  @override
  String get sheetShowWhole => 'Pokaż całą część';

  @override
  String get sheetLeaveOut => 'Wygaś';

  @override
  String get sheetPutBack => 'Przywróć';

  @override
  String get sheetFeatureMenu => 'Opcje';

  @override
  String get sheetOtherStep => 'Nie można tu zmienić';

  @override
  String get snapNextPoint => 'Lokalizacja następnego punktu';

  @override
  String get copyHistory => 'Kopiuj historię';

  @override
  String get solidFaceAdd => 'Dodaj na ścianie';

  @override
  String get solidFaceCut => 'Wytnij ze ściany';

  @override
  String get solidPickFace => 'Kliknij płaską ścianę, aby na niej szkicować.';

  @override
  String get solidFaceGone =>
      'Ściana, na której to naszkicowano, już nie istnieje, więc element zostaje na swoim miejscu.';

  @override
  String get solidSketchHint =>
      'Narysuj jeden lub więcej zamkniętych konturów.';

  @override
  String get closeTab => 'Zamknij kartę';

  @override
  String get closeOtherTabs => 'Zamknij pozostałe';

  @override
  String get closeTabsToRight => 'Zamknij karty po prawej';

  @override
  String get closeAllTabs => 'Zamknij wszystkie';

  @override
  String get sortTabsByName => 'Sortuj karty według nazwy';

  @override
  String get viewAllTabs => 'Wyświetl wszystkie karty';

  @override
  String get openTabs => 'Otwarte karty';

  @override
  String get tabs => 'Karty';

  @override
  String get selectTabs => 'Zaznacz karty';

  @override
  String get searchTabs => 'Szukaj kart';

  @override
  String get clearTabSearch => 'Wyczyść wyszukiwanie';

  @override
  String get noMatchingTabs => 'Brak pasujących kart';

  @override
  String get closeSelectedTabs => 'Zamknij zaznaczone';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Otwarte: $countString';
  }

  @override
  String get saveCopies => 'Zapisz kopie';

  @override
  String get saveChangesTitle => 'Zapisać zmiany?';

  @override
  String get dontSave => 'Nie zapisuj';

  @override
  String get saveAll => 'Zapisz wszystko';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString dokumentów ma niezapisane zmiany.',
      many: '$countString dokumentów ma niezapisane zmiany.',
      few: '$countString dokumenty mają niezapisane zmiany.',
      one: 'Dokument ma niezapisane zmiany.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Pokaż w folderze';

  @override
  String get couldNotShowInFolder => 'Nie można pokazać pliku w folderze.';

  @override
  String get sheetAddBend => 'Dodaj gięcie';

  @override
  String sheetBend(int number) {
    return 'Gięcie $number';
  }

  @override
  String get sheetFromEdge => 'Odległość od krawędzi';

  @override
  String get partFinishTip => 'Umieść część na rysunku i wróć';

  @override
  String get partSaveFile => 'Zapisz do pliku części…';

  @override
  String get dockLeft => 'Zadokuj po lewej';

  @override
  String get dockRight => 'Zadokuj po prawej';

  @override
  String get dockTop => 'Zadokuj u góry';

  @override
  String get dockBottom => 'Zadokuj u dołu';

  @override
  String get dockFloat => 'Odłącz';

  @override
  String get dockCollapse => 'Zwiń';

  @override
  String get dockExpand => 'Rozwiń';

  @override
  String get dockReset => 'Przywróć układ paneli';

  @override
  String get panels => 'Panele';

  @override
  String get commandLinePanel => 'Wiersz poleceń';

  @override
  String get solidThroughAll => 'Przez wszystko';

  @override
  String get assemblyFits => 'Dopasowania';

  @override
  String get assemblyRemoveFit => 'Usuń dopasowanie';

  @override
  String get assemblyFixed => 'Unieruchomione';

  @override
  String get photoTitle => 'Odrysuj zdjęcie';

  @override
  String get photoSheet => 'Arkusz znaczników';

  @override
  String get photoFile => 'Zdjęcie';

  @override
  String get photoStepPrint => 'Wydrukuj arkusz znaczników w pełnym rozmiarze.';

  @override
  String get photoStepLay =>
      'Połóż część płasko między kwadratami, w miękkim świetle ze wszystkich stron. Ostre cienie przesuwają krawędzie.';

  @override
  String get photoStepTake =>
      'Zrób zdjęcie z góry, tak aby było widać wszystkie kwadraty.';

  @override
  String get photoRulerAcross => 'Linijka, wszerz';

  @override
  String get photoRulerDown => 'Linijka, wzdłuż';

  @override
  String get photoRulerHelp =>
      'Drukarki rzadko zachowują rozmiar. Zmierz dwie wydrukowane linie i wpisz wskazania linijki.';

  @override
  String get photoEdge => 'Ciemność krawędzi';

  @override
  String get photoRound => 'Zaokrąglaj wymiary do';

  @override
  String get photoLeaveOut => 'Kliknij otwór, aby go pominąć.';

  @override
  String get photoMakePart => 'Utwórz część z blachy';

  @override
  String get photoPlace => 'Dodaj do rysunku';

  @override
  String get photoUnreadable =>
      'Nie można tu otworzyć tego obrazu. Spróbuj pliku JPEG lub PNG.';

  @override
  String get photoNoSheet =>
      'Nie znaleziono arkusza znaczników. Co najmniej cztery kwadraty muszą być ostre i całe widoczne.';

  @override
  String get photoNotFlat =>
      'Kwadraty nie pasują do siebie. Połóż arkusz płasko i zrób zdjęcie ponownie.';

  @override
  String get photoNoPart =>
      'Nie znaleziono części na arkuszu. Zmień ciemność krawędzi.';

  @override
  String get photoCutOff =>
      'Część zachodzi na kwadraty. Użyj większego arkusza albo przesuń część na środek.';

  @override
  String sheetCut(int number) {
    return 'Wycięcie $number';
  }

  @override
  String get scanOpen => 'Otwórz';

  @override
  String get scanUnits => 'Jednostki w pliku';

  @override
  String get scanUp => 'Góra';

  @override
  String scanSize(String size) {
    return 'Rozmiar: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString punktu',
      many: '$countString punktów',
      few: '$countString punkty',
      one: '1 punkt',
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
      other: '$countString trójkąta',
      many: '$countString trójkątów',
      few: '$countString trójkąty',
      one: '1 trójkąt',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Punktów jest za dużo, więc pokazywany jest 1 na $countString.';
  }

  @override
  String get scanCompressed =>
      'Nie można otworzyć skompresowanych skanów LAZ. Wyeksportuj skan jako LAS.';

  @override
  String get scanEmpty => 'Nie ma w nim żadnych punktów.';

  @override
  String get scanUnreadable =>
      'Plik jest uszkodzony lub nie jest skanem znanym DartCAD.';

  @override
  String scanKeepBeside(String files) {
    return 'Trzymaj ten skan w tym samym folderze co rysunek: $files';
  }

  @override
  String get ribbonHome => 'Główne';

  @override
  String get ribbonInsert => 'Wstaw';

  @override
  String get ribbonAnnotate => 'Opisy';

  @override
  String get ribbonView => 'Widok';

  @override
  String get ribbonOutput => 'Wyjście';

  @override
  String get ribbonLayout => 'Układ';

  @override
  String get ribbonBlock => 'Edytor bloków';

  @override
  String get ribbonCollapse => 'Zwiń wstążkę';

  @override
  String get ribbonExpand => 'Rozwiń wstążkę';

  @override
  String get ribbonSelection => 'Wybór';

  @override
  String get ribbonUtilities => 'Narzędzia';

  @override
  String get ribbonClipboard => 'Schowek';

  @override
  String get ribbonMarkup => 'Oznaczenia';

  @override
  String get ribbonCombine => 'Połącz';

  @override
  String get ribbonEdges => 'Krawędzie';

  @override
  String get ribbonNavigate => 'Nawigacja';

  @override
  String get ribbonViews2d => 'Widoki 2D';

  @override
  String get ribbonViewports => 'Rzutnie';

  @override
  String get toolPolarArray => 'Szyk kołowy';

  @override
  String get toolDimLinear => 'Liniowy';

  @override
  String get toolDimAligned => 'Wyrównany';

  @override
  String get toolDimOrdinate => 'Współrzędna';

  @override
  String get toolDimContinue => 'Szeregowy';

  @override
  String get toolDimBaseline => 'Od bazy';

  @override
  String get toolLayerIsolate => 'Izoluj warstwy';

  @override
  String get toolLayerRestore => 'Przywróć warstwy';

  @override
  String get toolLayerOff => 'Wyłącz warstwy';

  @override
  String get toolCopyClip => 'Kopiuj do schowka';

  @override
  String get toolList => 'Lista';

  @override
  String get toolCoordinates => 'Współrzędne';

  @override
  String get toolCalculator => 'Kalkulator';

  @override
  String get toolFind => 'Znajdź';

  @override
  String get toolNewLayout => 'Nowy układ';

  @override
  String get toolModelSpace => 'Model w rzutni';

  @override
  String get toolFilletEdge => 'Zaokrąglij krawędź';

  @override
  String get toolChamferEdge => 'Fazuj krawędź';

  @override
  String get ribbonBends => 'Gięcia';

  @override
  String get ribbonCutouts => 'Otwory i przetłoczenia';

  @override
  String get ribbonCustomize => 'Dostosuj wstążkę';

  @override
  String get ribbonCustomizeHint =>
      'Przeciągnij narzędzia i sekcje w wybrane miejsce lub kliknij narzędzie dwukrotnie, aby je dodać.';

  @override
  String get ribbonFindTool => 'Znajdź narzędzie';

  @override
  String get ribbonAdd => 'Dodaj do wstążki';

  @override
  String get ribbonRemove => 'Usuń ze wstążki';

  @override
  String get ribbonLarge => 'Duży przycisk';

  @override
  String get ribbonMoveUp => 'W górę';

  @override
  String get ribbonMoveDown => 'W dół';

  @override
  String get ribbonNewTab => 'Nowa karta';

  @override
  String get ribbonNewGroup => 'Nowa sekcja';

  @override
  String get ribbonShowTab => 'Pokaż tę kartę';

  @override
  String get ribbonHideTab => 'Ukryj tę kartę';

  @override
  String get ribbonReset => 'Przywróć standardową';

  @override
  String get theme => 'Motyw';

  @override
  String get themeLight => 'Jasny';

  @override
  String get themeDark => 'Ciemny';

  @override
  String get sheetAddBead => 'Żłobek';

  @override
  String sheetBead(int number) {
    return 'Żłobek $number';
  }

  @override
  String get sheetSection => 'Przekrój poprzeczny';

  @override
  String get sheetSectionRound => 'Okrągły';

  @override
  String get sheetSectionFlat => 'Płaskie dno';

  @override
  String get sheetSectionV => 'W kształcie V';

  @override
  String get moveToNewWindow => 'Przenieś do nowego okna';

  @override
  String get newWindow => 'Nowe okno';

  @override
  String get newView => 'Nowy widok tego rysunku';

  @override
  String partEditing(String name) {
    return 'Edycja: $name';
  }

  @override
  String get paperTitle => 'Odrysuj rysunek';

  @override
  String get paperStepTake =>
      'Otwórz skan albo zdjęcie zrobione z góry, na którym widać wszystkie cztery rogi papieru.';

  @override
  String get paperStepSize =>
      'Wybierz rozmiar papieru albo wpisz prawdziwą długość jednej linii.';

  @override
  String get paperOther => 'Inny';

  @override
  String get paperCorners => 'Przesuń rogi';

  @override
  String get paperUseCorners => 'Użyj tych rogów';

  @override
  String get paperCornersHelp =>
      'Przeciągnij każdy uchwyt w pobliże rogu papieru. Potem dopasuje się do krawędzi.';

  @override
  String get paperSmooth => 'Wygładź drżące linie';

  @override
  String get paperLetters => 'Zachowaj litery';

  @override
  String get paperLength => 'Długość';

  @override
  String get paperDiameter => 'Średnica';

  @override
  String get paperRadius => 'Promień';

  @override
  String get paperSizeHelp =>
      'Kliknij linię i wpisz jej prawdziwą długość, aby ustalić skalę.';

  @override
  String get paperNoLines => 'Nie znaleziono linii. Zmień ciemność krawędzi.';

  @override
  String get sheetAddStiffener => 'Usztywnienie';

  @override
  String sheetStiffener(int number) {
    return 'Usztywnienie $number';
  }

  @override
  String get sheetAlongBend => 'Odległość wzdłuż gięcia';

  @override
  String get sheetStiffenerLength => 'Długość każdego boku';

  @override
  String get ribbonModify3d => 'Modyfikuj w 3D';

  @override
  String get ribbonRotateAxis => 'Obróć wokół prostej';

  @override
  String get namedSizes => 'Nazwane wymiary';

  @override
  String get namedSizesHint =>
      'Wymiar może być liczbą, nazwą lub wzorem, na przykład width / 2 - 1.5. Zmień go tutaj, a zmieni się wszystko, co go używa.';

  @override
  String get namedSizesFormula => 'Wymiar lub wzór';

  @override
  String get namedSizesValue => 'Wartość';

  @override
  String get sheetBendRule => 'Rozwijaj według';

  @override
  String get sheetOtherBends => 'Inne gięcia';

  @override
  String sheetEditBendTable(int count) {
    return 'Edytuj tabelę gięć ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Gięcia spoza tabeli: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Zmierzone gięcia dla każdej grubości, promienia wewnętrznego i kąta. Pośrednie promienie i kąty są obliczane.';

  @override
  String get importCsv => 'Importuj CSV…';

  @override
  String get exportCsv => 'Eksportuj CSV…';

  @override
  String get sheetBendTableColumns =>
      'Pierwszy wiersz musi nazywać kolumny: Thickness, Radius, Angle oraz K-factor, Allowance lub Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Wiersz $line nie opisuje gięcia.';
  }

  @override
  String get history3d => 'Części i historia';

  @override
  String get historyFilterHint => 'Filtruj części i kroki';

  @override
  String get historyNone => 'Ten rysunek nie zawiera części 3D.';

  @override
  String get historyNoMatch => 'Żadna część ani krok nie pasuje.';

  @override
  String get historyEditPart => 'Edytuj część';

  @override
  String get historyHide => 'Ukryj';

  @override
  String get historyShow => 'Pokaż';

  @override
  String get scanAdd => 'Dodaj skan 3D';

  @override
  String get scanFileType => 'Skany 3D';

  @override
  String get ribbonScans => 'Skany 3D';

  @override
  String get agents => 'Agenci AI (MCP)';

  @override
  String get agentsAllow => 'Pozwól agentom na tym komputerze używać DartCAD';

  @override
  String get agentsAbout =>
      'Połączyć mogą się tylko programy na tym komputerze, które mają klucz. DartCAD pyta, zanim agent zastąpi plik.';

  @override
  String get agentsConnect =>
      'Aby połączyć Claude Code, uruchom to raz w terminalu:';

  @override
  String get agentsCopy => 'Kopiuj polecenie';

  @override
  String get agentsNewKey => 'Nowy klucz';

  @override
  String agentsFailed(String error) {
    return 'Agenci nie mogą się połączyć: $error';
  }

  @override
  String get agentsReplaceTitle => 'Pozwolić agentowi zastąpić ten plik?';

  @override
  String agentsReplaceBody(String path) {
    return 'Agent chce zapisać plik $path, zastępując istniejący. Jego obecna zawartość zostanie utracona.';
  }

  @override
  String get viewportOtherView => 'Inny widok';

  @override
  String get viewportCurrentView => 'Bieżący widok 3D';

  @override
  String get viewportsFilter => 'Znajdź rzutnię';

  @override
  String get viewportsNone => 'Ten arkusz nie ma jeszcze rzutni.';

  @override
  String get viewportsNoMatch => 'Brak pasującej rzutni.';

  @override
  String get viewportsOnLayout => 'Otwórz arkusz, aby zobaczyć jego rzutnie.';

  @override
  String get viewportShowAll => 'Pokaż cały model';

  @override
  String get viewportWorkInside => 'Pracuj wewnątrz';

  @override
  String get solidSlant => 'Nachylenie';

  @override
  String get solidSlantDirection => 'Kierunek nachylenia';

  @override
  String get solidSmooth => 'Gładkie boki';

  @override
  String get solidSquareStart => 'Prostopadle na dole';

  @override
  String get solidSquareEnd => 'Prostopadle na górze';

  @override
  String get stepAdd => 'Dodaj plik STEP/IGES/SAT';

  @override
  String get stepFileType => 'Pliki STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Istnieje już blok o tej nazwie.';

  @override
  String get blocksFilter => 'Znajdź blok';

  @override
  String get blocksNoMatch => 'Żaden blok nie pasuje.';

  @override
  String get blockOptions => 'Opcje bloku';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wstawiony $count razy na rysunku',
      many: 'Wstawiony $count razy na rysunku',
      few: 'Wstawiony $count razy na rysunku',
      one: 'Wstawiony raz na rysunku',
      zero: 'Nieużywany na rysunku',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Kąt jednego gięcia w łukach (°)';

  @override
  String get sheetShellSeam => 'Kierunek szwu (°)';

  @override
  String get sheetShellOutside => 'Kontury są stroną zewnętrzną';

  @override
  String get linksTitle => 'Odnośniki zewnętrzne';

  @override
  String get linksReload => 'Wczytaj wszystkie ponownie';

  @override
  String get linkOpen => 'Otwórz plik';

  @override
  String get linkFind => 'Znajdź plik…';

  @override
  String get linkBind => 'Włącz do tego rysunku';

  @override
  String get linkChanged => 'Plik się zmienił';

  @override
  String get linkMissing => 'Nie znaleziono pliku';

  @override
  String get linkOutside =>
      'W folderze jeszcze nieotwieranym: użyj Znajdź plik';

  @override
  String get linkUnreadable => 'Nie można odczytać pliku';

  @override
  String linksChanged(String names) {
    return 'Zmienione pliki: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Wczytano ponownie: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Niewczytane pliki odnośników: $names';
  }

  @override
  String get linksShow => 'Pokaż';

  @override
  String get linkSelf => 'Rysunek nie może pokazywać sam siebie.';

  @override
  String get chamferBy => 'Rozmiar przez';

  @override
  String get chamferEqual => 'Równe odległości';

  @override
  String get chamferTwo => 'Dwie odległości';

  @override
  String get chamferAngle => 'Odległość i kąt';

  @override
  String get chamferSwap => 'Zamień strony';

  @override
  String get chamferSecond => 'Druga odległość';

  @override
  String get toolThread => 'Gwint';

  @override
  String get threadSize => 'Rozmiar gwintu';

  @override
  String get threadPitch => 'Skok';

  @override
  String get threadWhole => 'Cała długość';

  @override
  String get threadRemove => 'Usuń gwint';

  @override
  String get devTools => 'Narzędzia deweloperskie';

  @override
  String sheetBody(int number) {
    return 'Dołączona bryła $number';
  }

  @override
  String get threadNone => 'Brak';

  @override
  String get solidPulled => 'Wyciągnięta ściana';

  @override
  String get solidPushed => 'Wciśnięta ściana';

  @override
  String get cutViewOff => 'Wyłącz przekrój';

  @override
  String get shellRemove => 'Wypełnij ponownie';

  @override
  String get propDensity => 'Gęstość (g/cm³)';

  @override
  String get propWeight => 'Masa (kg)';

  @override
  String get crashTitle => 'Podczas ostatniego użycia wystąpiła awaria DartCAD';

  @override
  String get crashQuestion =>
      'Wysłać ten raport, aby pomóc rozwiązać problem? Zostaną wysłane tylko poniższe dane.';

  @override
  String get crashSend => 'Wyślij';

  @override
  String get crashDecline => 'Nie wysyłaj';

  @override
  String get crashSent => 'Wysłano raport o awarii';

  @override
  String get crashFailure =>
      'Nie udało się wysłać raportu. Sprawdź połączenie i spróbuj ponownie.';

  @override
  String get privacyPolicy => 'Polityka prywatności';

  @override
  String get crashWebTitle => 'Podczas ostatniego użycia DartCAD wystąpił błąd';

  @override
  String get saveAsDwg => 'Zapisz jako DWG…';

  @override
  String get dwgCheckFile =>
      'Zapisywanie w formacie DWG to nowa funkcja. Przed użyciem sprawdź kopię w docelowym programie CAD.';

  @override
  String get dwgInUse => 'Ten plik jest otwarty';

  @override
  String get dwgChooseAnother => 'Wybierz inną nazwę';

  @override
  String get dwgTransparency =>
      'Obiekty i warstwy, które tracą przezroczystość';

  @override
  String get dwgClip => 'Granice przycięcia';

  @override
  String get dwgLinks => 'Powiązania między obiektami';

  @override
  String get dwgPartEdits =>
      'Kopia nie będzie zawierać wszystkich zmian części.';

  @override
  String get dwgOtherData =>
      'Dane zapisane przez inne programy, których DartCAD nie wyświetla';

  @override
  String get dwgCopyTitle => 'Zapisać kopię DWG?';

  @override
  String get dwgNearestColor =>
      'Kolory zastąpione najbliższym z 255 kolorów standardowych';

  @override
  String get dwgRenamed => 'Elementy ze zmienioną nazwą';

  @override
  String get dwgViewportLayers => 'Ustawienia warstw rzutni';

  @override
  String get dwgSolidEdges => 'Bryły 3D zapisane tylko jako krawędzie';

  @override
  String get dwgSolidFaces => 'Ściany brył 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Nie udało się sprawdzić tych ścieżek odniesień w kopii\n$names';
  }
}
