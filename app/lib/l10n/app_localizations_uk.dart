// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class AppLocalizationsUk extends AppLocalizations {
  AppLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Перегляд і редагування креслень DWG, DXF і DGN';

  @override
  String get openDrawing => 'Відкрити креслення';

  @override
  String get newDrawing => 'Нове креслення';

  @override
  String get sampleModel => 'Зразок моделі';

  @override
  String dropHint(String shortcut) {
    return 'або перетягніть файл сюди · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 і V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Нещодавні';

  @override
  String get clearRecent => 'Очистити';

  @override
  String get removeFromList => 'Вилучити зі списку';

  @override
  String get cancel => 'Скасувати';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Закрити';

  @override
  String get discardTitle => 'Відкинути зміни?';

  @override
  String discardBody(String name) {
    return 'У файлі $name є незбережені зміни.';
  }

  @override
  String get discard => 'Не зберігати';

  @override
  String overwriteTitle(String name) {
    return 'Перезаписати $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Буде вилучено з файлу: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Буде збережено у спрощеному вигляді: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Частини цього файлу не вдалося прочитати, їх буде втрачено.';

  @override
  String dgnUnsaved(String items) {
    return 'Зміни, які не можна зберегти у DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Збереження у DGN — нова функція. Перевірте збережений файл у MicroStation, перш ніж покладатися на нього.';

  @override
  String get saveCopy => 'Зберегти копію…';

  @override
  String get overwrite => 'Перезаписати';

  @override
  String get untitled => 'Без назви';

  @override
  String get drawing => 'Креслення';

  @override
  String get dxfFileType => 'Креслення DXF';

  @override
  String get dgnFileType => 'Креслення DGN';

  @override
  String get drawingsFileType => 'Креслення';

  @override
  String couldNotSave(String name, String error) {
    return 'Не вдалося зберегти $name: $error';
  }

  @override
  String saved(String name) {
    return 'Збережено: $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Не вдалося відкрити вікно вибору файлу: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Не вдалося прочитати $name. Можливо, файл переміщено або видалено.';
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
          'Частину креслення не вдалося прочитати ($countString помилки). Див. відомості про креслення.',
      many:
          'Частину креслення не вдалося прочитати ($countString помилок). Див. відомості про креслення.',
      few:
          'Частину креслення не вдалося прочитати ($countString помилки). Див. відомості про креслення.',
      one:
          'Частину креслення не вдалося прочитати ($countString помилка). Див. відомості про креслення.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'Це не файл DWG, DXF, DGN, STEP, IGES, SAT або PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Не вдалося прочитати $name: $error';
  }

  @override
  String opening(String name) {
    return 'Відкриття $name…';
  }

  @override
  String get dropToOpen =>
      'Перетягніть файл DWG, DXF, DGN, STEP, IGES, SAT або PDF, щоб відкрити його';

  @override
  String get info => 'Відомості';

  @override
  String get dismiss => 'Закрити';

  @override
  String repeatCommand(String command) {
    return 'Повторити $command';
  }

  @override
  String get undo => 'Скасувати';

  @override
  String undoNamed(String label) {
    return 'Скасувати: $label';
  }

  @override
  String get redo => 'Повторити';

  @override
  String redoNamed(String label) {
    return 'Повторити: $label';
  }

  @override
  String get deselectAll => 'Зняти виділення';

  @override
  String get selectAll => 'Вибрати все';

  @override
  String get undoPaste => 'Вставлення';

  @override
  String get propertiesTab => 'Властивості';

  @override
  String get layersTab => 'Шари';

  @override
  String get zoomOut => 'Зменшити (−)';

  @override
  String get zoomIn => 'Збільшити (+)';

  @override
  String get zoomExtentsHome => 'Показати до меж (Home)';

  @override
  String get zoomExtents => 'Показати до меж';

  @override
  String get zoomSelection => 'Показати вибране';

  @override
  String get propertiesAndLayers => 'Властивості й шари';

  @override
  String get fileMenu => 'Файл';

  @override
  String get openFile => 'Відкрити…';

  @override
  String get save => 'Зберегти';

  @override
  String get saveAsDxf => 'Зберегти як DXF…';

  @override
  String get saveAsDgn => 'Зберегти як DGN…';

  @override
  String get addShxFonts => 'Додати шрифти…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Додано $countString шрифту',
      many: 'Додано $countString шрифтів',
      few: 'Додано $countString шрифти',
      one: 'Додано $countString шрифт',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Серед цих файлів немає шрифтів';

  @override
  String get language => 'Мова';

  @override
  String get languageSystem => 'Як у системі';

  @override
  String get toolSelect => 'Вибір';

  @override
  String get toolPan => 'Панорамування';

  @override
  String get toolZoomWindow => 'Показати рамкою (Z)';

  @override
  String get toolMeasure => 'Виміряти (DI)';

  @override
  String get showLineweights => 'Показати ваги ліній';

  @override
  String get darkBackground => 'Темне тло';

  @override
  String get backgroundColors => 'Кольори тла';

  @override
  String get colorTypedHint =>
      'Виберіть колір або введіть його, наприклад #F5F0E1 чи 245,240,225. Креслення та друк не змінюються.';

  @override
  String get colorBlack => 'Чорний';

  @override
  String get colorCream => 'Кремовий';

  @override
  String get displayMenu => 'Вигляд';

  @override
  String get drawingInfo => 'Відомості про креслення';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Відомості про креслення ($countString повідомлення під час читання)',
      many:
          'Відомості про креслення ($countString повідомлень під час читання)',
      few:
          'Відомості про креслення ($countString повідомлення під час читання)',
      one:
          'Відомості про креслення ($countString повідомлення під час читання)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Креслення й редагування';

  @override
  String get paletteDraw => 'Креслення';

  @override
  String get paletteModify => 'Редагування';

  @override
  String get hintDragZoomBox => 'Обведіть рамку для збільшення';

  @override
  String get hintMeasureFirstClick =>
      'Клацніть першу точку · прив’язка до вершин';

  @override
  String get hintMeasureFirstTap =>
      'Торкніться першої точки · прив’язка до вершин';

  @override
  String get hintMeasureSecondClick => 'Клацніть другу точку';

  @override
  String get hintMeasureSecondTap => 'Торкніться другої точки';

  @override
  String get doneEsc => 'Готово (Esc)';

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
      other: '$visibleString/$totalString шару',
      many: '$visibleString/$totalString шарів',
      few: '$visibleString/$totalString шарів',
      one: '$visibleString/$totalString шару',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Вибрано: $countString';
  }

  @override
  String get statusGrid => 'СІТКА';

  @override
  String get statusSnap => 'КРОК';

  @override
  String get statusPolar => 'ПОЛЯР';

  @override
  String get statusOsnap => 'ПРИВ’ЯЗКА';

  @override
  String get statusOrtho => 'ОРТО';

  @override
  String get statusGridTooltip => 'Відображення сітки (F7)';

  @override
  String get statusSnapTooltip => 'Прив’язка до сітки (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Полярне відстеження, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Об’єктна прив’язка (F3)';

  @override
  String get statusOrthoTooltip => 'Режим «Орто» (F8)';

  @override
  String get typeACommand => 'Введіть команду';

  @override
  String get typeAValue => 'Введіть значення';

  @override
  String get valueHint => 'Значення, x,y або @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Формат';

  @override
  String get infoVersion => 'Версія';

  @override
  String get infoUnits => 'Одиниці';

  @override
  String get infoModelEntities => 'Об’єкти моделі';

  @override
  String get infoLayers => 'Шари';

  @override
  String get infoBlocks => 'Блоки';

  @override
  String get infoLayouts => 'Аркуші';

  @override
  String get infoNone => 'Немає';

  @override
  String get unitsNotSet => 'Не задано';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Дюйми',
      'feet': 'Фути',
      'miles': 'Милі',
      'millimeters': 'Міліметри',
      'centimeters': 'Сантиметри',
      'meters': 'Метри',
      'kilometers': 'Кілометри',
      'other': 'Без одиниць',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Прочитано без помилок.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Повідомлення під час читання ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…і ще $countString';
  }

  @override
  String get noSelection => 'Нічого не вибрано';

  @override
  String get currentLayer => 'Поточний шар';

  @override
  String get selectionHelp =>
      'Виберіть об’єкти, щоб переглянути й змінити їхні властивості. Клацніть, щоб вибрати; протягніть зліва направо для рамки або справа наліво для січної рамки.';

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

    return 'Усі ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Загальні';

  @override
  String get sectionGeometry => 'Геометрія';

  @override
  String get sectionAttributes => 'Атрибути';

  @override
  String get propLayer => 'Шар';

  @override
  String get propColor => 'Колір';

  @override
  String get propLinetype => 'Тип ліній';

  @override
  String get propLineweight => 'Вага ліній';

  @override
  String get varies => '*РІЗНІ*';

  @override
  String lineweightMm(String value) {
    return '$value мм';
  }

  @override
  String get propStartX => 'Початок X';

  @override
  String get propStartY => 'Початок Y';

  @override
  String get propEndX => 'Кінець X';

  @override
  String get propEndY => 'Кінець Y';

  @override
  String get propLength => 'Довжина';

  @override
  String get propAngle => 'Кут';

  @override
  String get propCenterX => 'Центр X';

  @override
  String get propCenterY => 'Центр Y';

  @override
  String get propRadius => 'Радіус';

  @override
  String get propDiameter => 'Діаметр';

  @override
  String get propCircumference => 'Довжина кола';

  @override
  String get propArea => 'Площа';

  @override
  String get propStartAngle => 'Початковий кут';

  @override
  String get propEndAngle => 'Кінцевий кут';

  @override
  String get propArcLength => 'Довжина дуги';

  @override
  String get propVertices => 'Вершини';

  @override
  String get propClosed => 'Замкнена';

  @override
  String get propGlobalWidth => 'Глобальна ширина';

  @override
  String get propContents => 'Вміст';

  @override
  String get propHeight => 'Висота';

  @override
  String get propRotation => 'Поворот';

  @override
  String get propPosition => 'Положення';

  @override
  String get propName => 'Ім’я';

  @override
  String get propScale => 'Масштаб';

  @override
  String get propScaleX => 'Масштаб X';

  @override
  String get propScaleY => 'Масштаб Y';

  @override
  String get propAttribute => 'Атрибут';

  @override
  String get propTag => 'Тег';

  @override
  String get propPrompt => 'Підказка';

  @override
  String get propDefault => 'Типове';

  @override
  String get propInvisible => 'Невидимий';

  @override
  String get propConstant => 'Сталий';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Межі, мін.';

  @override
  String get propExtentsMax => 'Межі, макс.';

  @override
  String get editText => 'Редагувати текст';

  @override
  String get editAttributes => 'Редагувати атрибути';

  @override
  String get editDefinition => 'Редагувати визначення атрибута';

  @override
  String hintEditingBlock(String name) {
    return 'Редагується блок $name. Зміни видно всюди, де його вставлено.';
  }

  @override
  String get closeBlock => 'Закрити блок';

  @override
  String get attributesNeedBlock => 'Спочатку виберіть блок з атрибутами.';

  @override
  String get editNeedsText => 'Спочатку виберіть текст.';

  @override
  String get cut => 'Вирізати';

  @override
  String get sheetMetal => 'Листовий метал';

  @override
  String get sheetNeedsOutline =>
      'Спочатку виберіть замкнений контур. Замкнені фігури всередині нього стануть отворами.';

  @override
  String get sheetPart => 'Деталь';

  @override
  String get sheetThickness => 'Товщина';

  @override
  String get sheetBendRadius => 'Радіус згину';

  @override
  String get sheetKFactor => 'Коефіцієнт K';

  @override
  String get sheetAddFlange => 'Додати фланець';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Фланець $numberString';
  }

  @override
  String get sheetDirection => 'Напрямок';

  @override
  String get sheetUp => 'Вгору';

  @override
  String get sheetDown => 'Вниз';

  @override
  String get sheetBendOutside => 'Згин зовні';

  @override
  String get sheetMaterialOutside => 'Матеріал зовні';

  @override
  String get sheetMaterialInside => 'Матеріал усередині';

  @override
  String get sheetStartInset => 'Відступ на початку';

  @override
  String get sheetEndInset => 'Відступ у кінці';

  @override
  String get sheetRelief => 'Розвантаження згину';

  @override
  String get sheetReliefNone => 'Немає';

  @override
  String get sheetReliefRectangular => 'Прямокутне';

  @override
  String get sheetReliefRound => 'Заокруглене';

  @override
  String get sheetUnbend => 'Розігнути';

  @override
  String get sheetFlat => 'Плоска';

  @override
  String get sheetFolded => 'Зігнута';

  @override
  String get sheetFlatPattern => 'Розгортка';

  @override
  String get sheetFlatSize => 'Розмір';

  @override
  String get sheetBendTable => 'Таблиця згинів';

  @override
  String get sheetAllowance => 'Припуск';

  @override
  String get sheetDeduction => 'Відрахування';

  @override
  String get sheetProblemOverlap => 'Фланці перекриваються на розгортці.';

  @override
  String get sheetProblemHoleOutside => 'Отвір виходить за кромку.';

  @override
  String get sheetProblemHoleNearBend =>
      'Отвір так близько до згину, що деформується.';

  @override
  String get sheetSquared =>
      'Стінки цієї деталі з’єднуються косим зрізом по товщині листа. Тут їх обрізано прямо, за шириною внутрішнього боку.';

  @override
  String sheetCantMake(String reason) {
    return 'Це неможливо виготовити: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Зверху';

  @override
  String get sheetViewFront => 'Спереду';

  @override
  String get sheetViewRight => 'Справа';

  @override
  String get sheetOpenPart => 'Відкрити деталь…';

  @override
  String get sheetPlaceFlat => 'Вставити розгортку в креслення';

  @override
  String get sheetExportStl => 'Експорт зігнутої деталі (STL)…';

  @override
  String get sheetPartFileType => 'Деталі з листового металу';

  @override
  String get exportPdf => 'Експорт у PDF…';

  @override
  String get print => 'Друк…';

  @override
  String get exportPdfTitle => 'Експорт у PDF';

  @override
  String get printTitle => 'Друк';

  @override
  String get exportButton => 'Експорт';

  @override
  String get printPreview => 'Перегляд';

  @override
  String get pdfSheets => 'Аркуші';

  @override
  String get pdfPaper => 'Формат паперу';

  @override
  String get pdfPaperFromDrawing => 'З креслення';

  @override
  String get pdfPaperFit => 'Креслення масштабується за розміром паперу.';

  @override
  String get pdfColors => 'Кольори';

  @override
  String get pdfColorsDrawn => 'Як на кресленні';

  @override
  String get pdfColorsGray => 'Відтінки сірого';

  @override
  String get pdfColorsBlack => 'Усе чорним';

  @override
  String get pdfFileType => 'Документ PDF';

  @override
  String get preparingPdf => 'Підготовка PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Ці символи не вдалося включити, замість них стоїть ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Пропущені зображення: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Не вдалося надрукувати: $error';
  }

  @override
  String get sheetBase => 'Основа';

  @override
  String get sheetAddHem => 'Додати підгин';

  @override
  String get sheetStartMiter => 'Скіс на початку';

  @override
  String get sheetEndMiter => 'Скіс у кінці';

  @override
  String get sheetReliefWidth => 'Ширина розвантаження';

  @override
  String get sheetReliefDepth => 'Глибина розвантаження';

  @override
  String get sheetMeasure => 'Довжина від';

  @override
  String get sheetMeasureOutside => 'Зовнішні грані';

  @override
  String get sheetMeasureTangent => 'Кінець згину';

  @override
  String get sheetMeasureInside => 'Внутрішні грані';

  @override
  String get sheetBendOffset => 'Зміщення';

  @override
  String get sheetEdgeOptions => 'Параметри ребра';

  @override
  String get sheetRadiusType => 'Тип радіуса';

  @override
  String get sheetRadiusInside => 'Внутрішній';

  @override
  String get sheetRadiusOutside => 'Зовнішній';

  @override
  String get sheetAngleType => 'Тип кута';

  @override
  String get sheetAngleBend => 'Кут згину';

  @override
  String get sheetAngleIncluded => 'Кут між гранями';

  @override
  String get sheetBendTangent => 'По дотичній до згину';

  @override
  String get sheetStartExtension => 'Розширення на початку';

  @override
  String get sheetEndExtension => 'Розширення в кінці';

  @override
  String get sheetAsPart => 'Як у деталі';

  @override
  String get sheetAddEdge => 'Зігнути ще одне ребро';

  @override
  String sheetHole(int number) {
    return 'Отвір $number';
  }

  @override
  String get sheetRoundHole => 'Круглий отвір';

  @override
  String get sheetRectangularHole => 'Прямокутний отвір';

  @override
  String get sheetWidth => 'Ширина';

  @override
  String get sheetStartCorner => 'Кут на початку';

  @override
  String get sheetEndCorner => 'Кут у кінці';

  @override
  String get sheetCornerOpen => 'Відкритий';

  @override
  String get sheetCornerMeet => 'Кромки сходяться';

  @override
  String get sheetCornerCovers => 'Перекриває інший';

  @override
  String get sheetCornerCovered => 'Перекритий іншим';

  @override
  String get sheetGap => 'Зазор';

  @override
  String get sheetCloseCorners => 'Замкнути кути';

  @override
  String get propWidth => 'Ширина';

  @override
  String get propViewLocked => 'Вигляд заблоковано';

  @override
  String get propViewOn => 'Увімкнено';

  @override
  String get propFrozenLayers => 'Заморожені шари';

  @override
  String statusHidden(int count) {
    return 'Приховано: $count';
  }

  @override
  String get solids => 'Тверді тіла';

  @override
  String get solidAdd => 'Додати';

  @override
  String get solidBox => 'Паралелепіпед';

  @override
  String get solidWedge => 'Клин';

  @override
  String get solidCylinder => 'Циліндр';

  @override
  String get solidCone => 'Конус';

  @override
  String get solidSphere => 'Куля';

  @override
  String get solidTorus => 'Тор';

  @override
  String get solidExtrusion => 'Видавлювання';

  @override
  String get solidRevolution => 'Тіло обертання';

  @override
  String get solidExtrude => 'Видавити контур';

  @override
  String get solidRevolve => 'Обертати контур';

  @override
  String get solidOutlineHint =>
      'Щоб видавити або обертати, спочатку виберіть замкнені контури в кресленні. Окрема лінія, вибрана разом із ними, є віссю.';

  @override
  String get solidTopRadius => 'Верхній радіус';

  @override
  String get solidTubeRadius => 'Радіус трубки';

  @override
  String get solidVolume => 'Об\'єм';

  @override
  String get solidDelete => 'Видалити тіло';

  @override
  String get solidOpen => 'Відкрити тіла…';

  @override
  String get solidExportStep => 'Експорт у STEP…';

  @override
  String get solidExportStl => 'Експорт у STL…';

  @override
  String get solidNeedsOutline => 'Спочатку виберіть замкнений контур.';

  @override
  String get statusTrack => 'ВІДСТЕЖЕННЯ';

  @override
  String get statusTrackTooltip => 'Відстеження об’єктної прив’язки (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Клацніть правою кнопкою, щоб налаштувати';
  }

  @override
  String get viewportLeave => 'Повернутися на аркуш';

  @override
  String get textStyles => 'Текстові стилі';

  @override
  String get textStyle => 'Текстовий стиль';

  @override
  String get textStyleEdit => 'Змінити текстові стилі';

  @override
  String get propFont => 'Шрифт';

  @override
  String get fontDefault => 'Типовий шрифт';

  @override
  String get fontsOfComputer => 'Використати шрифти цього комп’ютера…';

  @override
  String get fontBold => 'Напівжирний';

  @override
  String get fontItalic => 'Курсив';

  @override
  String get textFixedHeight => 'Фіксована висота (0: питати)';

  @override
  String get textWidthFactor => 'Коефіцієнт ширини';

  @override
  String get textSlant => 'Нахил (°)';

  @override
  String get dimStyles => 'Розмірні стилі';

  @override
  String get dimStyle => 'Розмірний стиль';

  @override
  String get dimStyleAuto => 'Автоматично';

  @override
  String get dimStyleNew => 'Новий стиль';

  @override
  String get dimStyleTaken => 'Стиль із такою назвою вже є.';

  @override
  String get dimStyleEdit => 'Змінити розмірні стилі';

  @override
  String get dimTextHeight => 'Висота тексту';

  @override
  String get dimArrowSize => 'Розмір стрілки';

  @override
  String get dimDecimals => 'Знаків після коми';

  @override
  String get dimTrailingZeros => 'Показувати кінцеві нулі';

  @override
  String get dimScale => 'Загальний масштаб';

  @override
  String get dimFactor => 'Множник вимірювань';

  @override
  String get dimPrefix => 'Префікс';

  @override
  String get dimSuffix => 'Суфікс';

  @override
  String get dimArrowheads => 'Стрілки';

  @override
  String get dimArrow => 'Стрілка';

  @override
  String get dimTick => 'Засічка';

  @override
  String get dimTextPlace => 'Положення тексту';

  @override
  String get dimTextAbove => 'Над лінією';

  @override
  String get dimTextInLine => 'У розриві лінії';

  @override
  String get dimTextBelow => 'Під лінією';

  @override
  String get dimTextTurn => 'Напрямок тексту';

  @override
  String get dimTextAlong => 'Уздовж лінії';

  @override
  String get dimTextLevel => 'Горизонтально';

  @override
  String get dimLineGap => 'Відступ від об’єкта';

  @override
  String get dimLinePast => 'Вихід за розмірну лінію';

  @override
  String get sheetAddJog => 'Додати підсічку';

  @override
  String sheetJog(int number) {
    return 'Підсічка $number';
  }

  @override
  String get sheetJogKeeps => 'Розмір деталі зберігається';

  @override
  String get sheetJogAdds => 'Збільшує деталь';

  @override
  String get sheetRoundStamp => 'Кругле штампування';

  @override
  String get sheetRectangularStamp => 'Прямокутне штампування';

  @override
  String get sheetAddLouvre => 'Жалюзі';

  @override
  String sheetStamp(int number) {
    return 'Штампування $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Жалюзі $number';
  }

  @override
  String get sheetDepth => 'Глибина';

  @override
  String get sheetCornerRadius => 'Радіус кутів';

  @override
  String get sheetOpenBottom => 'Відкрите дно';

  @override
  String get sheetMakeStamp => 'Перетворити на штампування';

  @override
  String get sheetDeleteForm => 'Видалити';

  @override
  String get sheetProblemFormNoRoom =>
      'Штампування, жалюзі або зиг надто близько до краю, згину, отвору чи іншого елемента.';

  @override
  String get paperPortrait => 'Книжкова';

  @override
  String get paperLandscape => 'Альбомна';

  @override
  String get solidUnion => 'Об\'єднання';

  @override
  String get solidSubtraction => 'Віднімання';

  @override
  String get solidIntersection => 'Перетин';

  @override
  String get solidPickOther => 'Клацніть тіло, з яким потрібно поєднати.';

  @override
  String get solidPickTool => 'Клацніть тіло, яке потрібно відняти.';

  @override
  String get solidSeparate => 'Розділити';

  @override
  String get solidPickEdges => 'Спочатку клацніть ребра на вигляді.';

  @override
  String get solidRestoreEdges => 'Відновити ребра';

  @override
  String get view3d => '3D-вигляд';

  @override
  String get backToPlan => 'Повернутися до плану';

  @override
  String get viewFrom => 'Вигляд з';

  @override
  String get viewSouthwest => 'ПдЗх ізометрія';

  @override
  String get viewSoutheast => 'ПдСх ізометрія';

  @override
  String get viewNortheast => 'ПнСх ізометрія';

  @override
  String get viewNorthwest => 'ПнЗх ізометрія';

  @override
  String get viewBottom => 'Знизу';

  @override
  String get viewBack => 'Ззаду';

  @override
  String get viewLeft => 'Зліва';

  @override
  String get styleWireframe => 'Каркас';

  @override
  String get styleHidden => 'Приховані лінії';

  @override
  String get styleShaded => 'Тонований';

  @override
  String get styleShadedWithEdges => 'Тонований із ребрами';

  @override
  String get importPdf => 'Імпорт PDF…';

  @override
  String get importPdfAsDrawing => 'Імпортувати як креслення…';

  @override
  String get importPdfTitle => 'Імпорт PDF';

  @override
  String get importButton => 'Імпортувати';

  @override
  String get importPdfPages => 'Сторінки';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Ця сторінка ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Усі сторінки ($countString)';
  }

  @override
  String get importPdfScale => 'Масштаб';

  @override
  String get importPdfScaleHelp =>
      'Масштаб, зазначений на аркуші, щоб довжини мали справжній розмір.';

  @override
  String get importPdfScaleFound => 'Знайдено в PDF.';

  @override
  String get importPdfInto => 'Імпортувати в';

  @override
  String get importPdfInclude => 'Включити';

  @override
  String get importPdfText => 'Текст';

  @override
  String get importPdfFills => 'Зафарбовані області';

  @override
  String get importPdfPictures => 'Зображення';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Імпортовано $countString об’єкта з $name',
      many: 'Імпортовано $countString об’єктів із $name',
      few: 'Імпортовано $countString об’єкти з $name',
      one: 'Імпортовано $countString об’єкт із $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Це скан або зображення, тому лінії не можна редагувати окремо.';

  @override
  String importPdfLeftOut(String items) {
    return 'Пропущено: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'У $name немає чого імпортувати';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name захищено паролем, тому його не можна відкрити';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Цих зображень із PDF немає у файлі: $files';
  }

  @override
  String get sketch => 'Ескіз';

  @override
  String get sketchEdit => 'Змінити ескіз';

  @override
  String get sketchFinish => 'Готово';

  @override
  String get sketchConflict =>
      'Це несумісно з іншими залежностями та розмірами.';

  @override
  String get sketchNeedless => 'Ескіз уже це забезпечує, тож це не потрібно.';

  @override
  String get sketchHintSelect =>
      'Клацайте лінії й точки, щоб накласти залежності, або перетягуйте їх. Shift додає до вибору.';

  @override
  String get sketchHintLine =>
      'Клацайте початок і кінець кожної лінії. Esc завершує.';

  @override
  String get sketchHintRectangle => 'Клацніть два протилежні кути.';

  @override
  String get sketchHintCircle => 'Клацніть центр, потім точку на колі.';

  @override
  String get sketchHintArc => 'Клацніть обидва кінці дуги, потім точку на ній.';

  @override
  String get sketchHintFillet =>
      'Клацніть кут між двома лініями, щоб скруглити його.';

  @override
  String get sketchHintDimension =>
      'Клацніть лінію, коло або два об\'єкти, потім місце розміру.';

  @override
  String get sketchCoincident => 'Збіг';

  @override
  String get sketchParallel => 'Паралельність';

  @override
  String get sketchCollinear => 'Колінеарність';

  @override
  String get sketchEqual => 'Рівність';

  @override
  String get sketchSymmetric => 'Симетрія';

  @override
  String get sketchConcentric => 'Концентричність';

  @override
  String get sketchFixed => 'Фіксація';

  @override
  String get sketchConstruction => 'Допоміжна';

  @override
  String get sketchConstraints => 'Залежності';

  @override
  String get sketchPickFirst =>
      'Виберіть лінії, кола або точки, щоб накласти залежності.';

  @override
  String get sketchDimensions => 'Розміри';

  @override
  String get sketchDefined => 'Повністю визначений';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Залишилося $count вільного розміру або положення',
      many: 'Залишилося $count вільних розмірів або положень',
      few: 'Залишилося $count вільні розміри або положення',
      one: 'Залишився $count вільний розмір або положення',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Вписати в аркуш';

  @override
  String get pdfScaleHelp => 'Для моделі. Аркуші зберігають власний масштаб.';

  @override
  String get pdfCutOff =>
      'У цьому масштабі креслення більше за аркуш, тому краї обрізано.';

  @override
  String get pdfArea => 'Частина моделі';

  @override
  String get pdfAreaAll => 'Усе';

  @override
  String get pdfAreaView => 'Видиме у вікні';

  @override
  String get workshopDrawing => 'Робоче креслення';

  @override
  String get workshopDrawingMenu => 'Створити робоче креслення…';

  @override
  String get workshopTitle => 'Назва';

  @override
  String get workshopNumber => 'Номер креслення';

  @override
  String get workshopRevision => 'Редакція';

  @override
  String get workshopMaterial => 'Матеріал';

  @override
  String get workshopFinish => 'Покриття';

  @override
  String get workshopDrawnBy => 'Накреслив';

  @override
  String get workshopDate => 'Дата';

  @override
  String get workshopHidden => 'Невидимі лінії';

  @override
  String get workshopTangent => 'Лінії початку згинів';

  @override
  String get workshopSection => 'Вигляд у розрізі';

  @override
  String workshopSectionName(String letters) {
    return 'Розріз $letters';
  }

  @override
  String get workshopIsometric => 'Ізометрія';

  @override
  String get workshopBend => 'Згин';

  @override
  String get workshopSheet => 'Аркуш';

  @override
  String get sketchHintTrim =>
      'Клацніть частину лінії, дуги або кола, яку треба відрізати.';

  @override
  String get viewPerspective => 'Перспектива';

  @override
  String get sketchHintNew =>
      'Накресліть замкнений контур пластини або відкритий вигляд збоку деталі, яку треба зігнути.';

  @override
  String get sheetProfile => 'Профіль';

  @override
  String get sheetEditProfile => 'Змінити профіль';

  @override
  String get sheetProfileFlip => 'Лист з іншого боку лінії';

  @override
  String get sheetProfileDrives => 'Довжину та згин задає профіль.';

  @override
  String get assembly => 'Складання';

  @override
  String assemblyPart(int number) {
    return 'Деталь $number';
  }

  @override
  String get assemblyNoParts => 'У цьому кресленні немає 3D-деталей.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count деталі',
      many: '$count деталей',
      few: '$count деталі',
      one: '$count деталь',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Вибір';

  @override
  String get assemblyDrag => 'Перенесення';

  @override
  String get assemblyFit => 'Стикування';

  @override
  String get assemblySelectHint =>
      'Клацайте деталі, щоб вибрати їх. Утримуйте Shift, щоб додати інші.';

  @override
  String get assemblyDragHint =>
      'Перетягніть деталь, щоб зсунути її вздовж грані, за яку ви її взяли.';

  @override
  String get assemblyFitFirst =>
      'Клацніть грань, отвір або кромку деталі, яку треба перемістити.';

  @override
  String assemblyFitSecond(String part) {
    return 'Клацніть місце на іншій деталі, куди її поставити. Переміститься: $part.';
  }

  @override
  String get assemblyRefused =>
      'Це неможливо разом із попередніми стикуваннями.';

  @override
  String get assemblyDistance => 'Відстань між ними';

  @override
  String get assemblyFlip => 'Перевернути';

  @override
  String get assemblyNoneSelected => 'Деталі не вибрано';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вибрано $count деталі',
      many: 'Вибрано $count деталей',
      few: 'Вибрано $count деталі',
      one: 'Вибрано $count деталь',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Перемістити';

  @override
  String get assemblyAngle => 'Кут';

  @override
  String assemblyTurn(String axis) {
    return 'Повернути навколо $axis';
  }

  @override
  String get assemblyTurned => 'Повернути';

  @override
  String get assemblyCopies => 'Копії в ряд';

  @override
  String get assemblyCount => 'Кількість копій';

  @override
  String get assemblySpacing => 'Крок';

  @override
  String get assemblyCopy => 'Копіювати';

  @override
  String get assemblyCheck => 'Перевірка';

  @override
  String get assemblyClashes => 'Перевірити перетини';

  @override
  String get assemblyNoClash => 'Деталі не перетинаються.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Перетинаються $count пари деталей',
      many: 'Перетинаються $count пар деталей',
      few: 'Перетинаються $count пари деталей',
      one: 'Перетинається $count пара деталей',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'У $count деталі є розриви в поверхні, тому для них перевірка ненадійна.',
      many:
          'У $count деталей є розриви в поверхні, тому для них перевірка ненадійна.',
      few:
          'У $count деталей є розриви в поверхні, тому для них перевірка ненадійна.',
      one:
          'У $count деталі є розриви в поверхні, тому для неї перевірка ненадійна.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Глибина щонайменше $depth';
  }

  @override
  String get assemblyPartsList => 'Список деталей';

  @override
  String get assemblyItem => 'Поз.';

  @override
  String get assemblyName => 'Назва';

  @override
  String get assemblyQuantity => 'Кількість';

  @override
  String get assemblySize => 'Габарити';

  @override
  String get assemblyCopyList => 'Копіювати як текст';

  @override
  String get lasercutMenu => 'Створити файл лазерного різання…';

  @override
  String get lasercutFile => 'Файл лазерного різання';

  @override
  String get lasercutQuantity => 'Кількість';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $countString тіла: вони не зігнуті з одного листа.',
      many: 'Пропущено $countString тіл: вони не зігнуті з одного листа.',
      few: 'Пропущено $countString тіла: вони не зігнуті з одного листа.',
      one: 'Пропущено $countString тіло: воно не зігнуте з одного листа.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Тут немає деталі з листового металу для різання. Виберіть деталь або відкрийте креслення, у якому є 3D-деталь.';

  @override
  String get visualStyle => 'Візуальний стиль';

  @override
  String get styleRealistic => 'Реалістичний';

  @override
  String get styleConceptual => 'Концептуальний';

  @override
  String get styleShadesOfGray => 'Відтінки сірого';

  @override
  String get styleXRay => 'Рентген';

  @override
  String get styleSketchy => 'Ескізний';

  @override
  String get styleNeedsViewport => 'Спершу виберіть видовий екран.';

  @override
  String get editPart => 'Редагувати деталь';

  @override
  String get turnOffLayer => 'Вимкнути';

  @override
  String get sheetNewPart => 'Нова деталь';

  @override
  String get sheetHistory => 'Історія';

  @override
  String get sheetExport => 'Експорт';

  @override
  String get sheetClickEdge => 'Клацніть ребро деталі.';

  @override
  String get sheetRename => 'Перейменувати';

  @override
  String get sheetRollBack => 'Повернутися до цього кроку';

  @override
  String get sheetShowWhole => 'Показати деталь повністю';

  @override
  String get sheetLeaveOut => 'Приглушити';

  @override
  String get sheetPutBack => 'Повернути';

  @override
  String get sheetFeatureMenu => 'Параметри';

  @override
  String get sheetOtherStep => 'Тут змінити не можна';

  @override
  String get snapNextPoint => 'Прив’язка для наступної точки';

  @override
  String get copyHistory => 'Копіювати історію';

  @override
  String get solidFaceAdd => 'Додати на грань';

  @override
  String get solidFaceCut => 'Вирізати з грані';

  @override
  String get solidPickFace =>
      'Клацніть пласку грань, щоб малювати на ній ескіз.';

  @override
  String get solidFaceGone =>
      'Грані, на якій був цей ескіз, більше немає, тому він лишається на своєму місці.';

  @override
  String get solidSketchHint => 'Намалюйте один або кілька замкнених контурів.';

  @override
  String get closeTab => 'Закрити вкладку';

  @override
  String get closeOtherTabs => 'Закрити інші';

  @override
  String get closeTabsToRight => 'Закрити вкладки праворуч';

  @override
  String get closeAllTabs => 'Закрити всі';

  @override
  String get sortTabsByName => 'Сортувати вкладки за назвою';

  @override
  String get viewAllTabs => 'Переглянути всі вкладки';

  @override
  String get openTabs => 'Відкриті вкладки';

  @override
  String get tabs => 'Вкладки';

  @override
  String get selectTabs => 'Вибрати вкладки';

  @override
  String get searchTabs => 'Пошук вкладок';

  @override
  String get clearTabSearch => 'Очистити пошук';

  @override
  String get noMatchingTabs => 'Немає відповідних вкладок';

  @override
  String get closeSelectedTabs => 'Закрити вибрані';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString відкрито';
  }

  @override
  String get saveCopies => 'Зберегти копії';

  @override
  String get saveChangesTitle => 'Зберегти зміни?';

  @override
  String get dontSave => 'Не зберігати';

  @override
  String get saveAll => 'Зберегти все';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'У $countString документах є незбережені зміни.',
      one: 'У $countString документі є незбережені зміни.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Показати в папці';

  @override
  String get couldNotShowInFolder => 'Не вдалося показати файл у папці.';

  @override
  String get sheetAddBend => 'Додати згин';

  @override
  String sheetBend(int number) {
    return 'Згин $number';
  }

  @override
  String get sheetFromEdge => 'Відстань від ребра';

  @override
  String get partFinishTip => 'Помістити деталь у креслення та повернутися';

  @override
  String get partSaveFile => 'Зберегти у файл деталі…';

  @override
  String get dockLeft => 'Закріпити ліворуч';

  @override
  String get dockRight => 'Закріпити праворуч';

  @override
  String get dockTop => 'Закріпити вгорі';

  @override
  String get dockBottom => 'Закріпити внизу';

  @override
  String get dockFloat => 'Зробити плаваючою';

  @override
  String get dockCollapse => 'Згорнути';

  @override
  String get dockExpand => 'Розгорнути';

  @override
  String get dockReset => 'Скинути розташування панелей';

  @override
  String get panels => 'Панелі';

  @override
  String get commandLinePanel => 'Командний рядок';

  @override
  String get solidThroughAll => 'Наскрізь';

  @override
  String get assemblyFits => 'Стикування';

  @override
  String get assemblyRemoveFit => 'Прибрати стикування';

  @override
  String get assemblyFixed => 'Закріплено на місці';

  @override
  String get photoTitle => 'Обвести фото';

  @override
  String get photoSheet => 'Аркуш із мітками';

  @override
  String get photoFile => 'Фото';

  @override
  String get photoStepPrint =>
      'Надрукуйте аркуш із мітками в натуральну величину.';

  @override
  String get photoStepLay =>
      'Покладіть деталь пласко між квадратами за м\'якого світла з усіх боків. Різкі тіні зсувають краї.';

  @override
  String get photoStepTake =>
      'Зніміть зверху так, щоб було видно всі квадрати.';

  @override
  String get photoRulerAcross => 'Лінійка, впоперек';

  @override
  String get photoRulerDown => 'Лінійка, уздовж';

  @override
  String get photoRulerHelp =>
      'Принтери рідко точно дотримуються розміру. Виміряйте дві надруковані лінії та введіть покази лінійки.';

  @override
  String get photoEdge => 'Темність краю';

  @override
  String get photoRound => 'Округлювати розміри до';

  @override
  String get photoLeaveOut => 'Клацніть отвір, щоб вилучити його.';

  @override
  String get photoMakePart => 'Створити деталь із листа';

  @override
  String get photoPlace => 'Додати до креслення';

  @override
  String get photoUnreadable =>
      'Це зображення не можна відкрити тут. Спробуйте JPEG або PNG.';

  @override
  String get photoNoSheet =>
      'Аркуш із мітками не знайдено. Щонайменше чотири квадрати мають бути чіткими й видимими повністю.';

  @override
  String get photoNotFlat =>
      'Квадрати не збігаються. Покладіть аркуш рівно й зніміть ще раз.';

  @override
  String get photoNoPart =>
      'На аркуші не знайдено деталі. Змініть темність краю.';

  @override
  String get photoCutOff =>
      'Деталь заходить на квадрати. Візьміть більший аркуш або посуньте деталь до середини.';

  @override
  String sheetCut(int number) {
    return 'Виріз $number';
  }

  @override
  String get scanOpen => 'Відкрити';

  @override
  String get scanUnits => 'Одиниці у файлі';

  @override
  String get scanUp => 'Верх';

  @override
  String scanSize(String size) {
    return 'Розмір: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString точки',
      many: '$countString точок',
      few: '$countString точки',
      one: '$countString точка',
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
      other: '$countString трикутника',
      many: '$countString трикутників',
      few: '$countString трикутники',
      one: '$countString трикутник',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Точок забагато, тому показано 1 з $countString.';
  }

  @override
  String get scanCompressed =>
      'Стиснені скани LAZ відкрити не можна. Експортуйте скан у LAS.';

  @override
  String get scanEmpty => 'У файлі немає точок.';

  @override
  String get scanUnreadable =>
      'Файл пошкоджено або це невідомий DartCAD вид скану.';

  @override
  String scanKeepBeside(String files) {
    return 'Зберігайте цей скан в одній папці з кресленням: $files';
  }

  @override
  String get ribbonHome => 'Головна';

  @override
  String get ribbonInsert => 'Вставлення';

  @override
  String get ribbonAnnotate => 'Анотації';

  @override
  String get ribbonView => 'Вигляд';

  @override
  String get ribbonOutput => 'Виведення';

  @override
  String get ribbonLayout => 'Аркуш';

  @override
  String get ribbonBlock => 'Редактор блоків';

  @override
  String get ribbonCollapse => 'Згорнути стрічку';

  @override
  String get ribbonExpand => 'Розгорнути стрічку';

  @override
  String get ribbonSelection => 'Вибір';

  @override
  String get ribbonUtilities => 'Утиліти';

  @override
  String get ribbonClipboard => 'Буфер обміну';

  @override
  String get ribbonMarkup => 'Позначки';

  @override
  String get ribbonCombine => 'Об’єднати';

  @override
  String get ribbonEdges => 'Кромки';

  @override
  String get ribbonNavigate => 'Навігація';

  @override
  String get ribbonViews2d => '2D-вигляди';

  @override
  String get ribbonViewports => 'Видові екрани';

  @override
  String get toolPolarArray => 'Круговий масив';

  @override
  String get toolDimLinear => 'Лінійний';

  @override
  String get toolDimAligned => 'Паралельний';

  @override
  String get toolDimOrdinate => 'Ординатний';

  @override
  String get toolDimContinue => 'Ланцюг';

  @override
  String get toolDimBaseline => 'Від бази';

  @override
  String get toolLayerIsolate => 'Ізолювати шари';

  @override
  String get toolLayerRestore => 'Відновити шари';

  @override
  String get toolLayerOff => 'Вимкнути шари';

  @override
  String get toolCopyClip => 'Копіювати в буфер';

  @override
  String get toolList => 'Список';

  @override
  String get toolCoordinates => 'Координати';

  @override
  String get toolCalculator => 'Калькулятор';

  @override
  String get toolFind => 'Знайти';

  @override
  String get toolNewLayout => 'Новий аркуш';

  @override
  String get toolModelSpace => 'Модель у видовому екрані';

  @override
  String get toolFilletEdge => 'Заокруглити кромку';

  @override
  String get toolChamferEdge => 'Фаска на кромці';

  @override
  String get ribbonBends => 'Згини';

  @override
  String get ribbonCutouts => 'Отвори та штампування';

  @override
  String get ribbonCustomize => 'Налаштувати стрічку';

  @override
  String get ribbonCustomizeHint =>
      'Перетягніть інструменти та розділи в потрібне місце або двічі клацніть інструмент, щоб додати його.';

  @override
  String get ribbonFindTool => 'Знайти інструмент';

  @override
  String get ribbonAdd => 'Додати на стрічку';

  @override
  String get ribbonRemove => 'Прибрати зі стрічки';

  @override
  String get ribbonLarge => 'Велика кнопка';

  @override
  String get ribbonMoveUp => 'Угору';

  @override
  String get ribbonMoveDown => 'Униз';

  @override
  String get ribbonNewTab => 'Нова вкладка';

  @override
  String get ribbonNewGroup => 'Новий розділ';

  @override
  String get ribbonShowTab => 'Показати цю вкладку';

  @override
  String get ribbonHideTab => 'Приховати цю вкладку';

  @override
  String get ribbonReset => 'Повернути стандартну';

  @override
  String get theme => 'Тема';

  @override
  String get themeLight => 'Світла';

  @override
  String get themeDark => 'Темна';

  @override
  String get sheetAddBead => 'Зиг';

  @override
  String sheetBead(int number) {
    return 'Зиг $number';
  }

  @override
  String get sheetSection => 'Переріз';

  @override
  String get sheetSectionRound => 'Круглий';

  @override
  String get sheetSectionFlat => 'Плоске дно';

  @override
  String get sheetSectionV => 'V-подібний';

  @override
  String get moveToNewWindow => 'Перемістити до нового вікна';

  @override
  String get newWindow => 'Нове вікно';

  @override
  String get newView => 'Новий вигляд цього креслення';

  @override
  String partEditing(String name) {
    return 'Редагування: $name';
  }

  @override
  String get paperTitle => 'Обвести креслення';

  @override
  String get paperStepTake =>
      'Відкрийте скан або фото, зняте зверху, де видно всі чотири кути аркуша.';

  @override
  String get paperStepSize =>
      'Виберіть розмір паперу або введіть справжню довжину однієї лінії.';

  @override
  String get paperOther => 'Інший';

  @override
  String get paperCorners => 'Зсунути кути';

  @override
  String get paperUseCorners => 'Використати ці кути';

  @override
  String get paperCornersHelp =>
      'Перетягніть кожен маркер до кута аркуша. Потім він стане точно на край.';

  @override
  String get paperSmooth => 'Згладжувати нерівні лінії';

  @override
  String get paperLetters => 'Зберегти літери';

  @override
  String get paperLength => 'Довжина';

  @override
  String get paperDiameter => 'Діаметр';

  @override
  String get paperRadius => 'Радіус';

  @override
  String get paperSizeHelp =>
      'Клацніть лінію та введіть її справжню довжину, щоб задати масштаб.';

  @override
  String get paperNoLines => 'Ліній не знайдено. Змініть темність краю.';

  @override
  String get sheetAddStiffener => 'Ребро жорсткості';

  @override
  String sheetStiffener(int number) {
    return 'Ребро жорсткості $number';
  }

  @override
  String get sheetAlongBend => 'Відстань уздовж згину';

  @override
  String get sheetStiffenerLength => 'Довжина кожної сторони';

  @override
  String get ribbonModify3d => 'Змінити в 3D';

  @override
  String get ribbonRotateAxis => 'Поворот навколо прямої';

  @override
  String get namedSizes => 'Іменовані розміри';

  @override
  String get namedSizesHint =>
      'Розмір може бути числом, ім’ям або формулою, наприклад width / 2 - 1.5. Змініть його тут, і все, що його використовує, зміниться слідом.';

  @override
  String get namedSizesFormula => 'Розмір або формула';

  @override
  String get namedSizesValue => 'Значення';

  @override
  String get sheetBendRule => 'Розгортати за';

  @override
  String get sheetOtherBends => 'Інші згини';

  @override
  String sheetEditBendTable(int count) {
    return 'Редагувати таблицю згинів ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Згинів, яких немає в таблиці: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Виміряні згини для кожної товщини, внутрішнього радіуса й кута. Проміжні радіуси та кути обчислюються.';

  @override
  String get importCsv => 'Імпортувати CSV…';

  @override
  String get exportCsv => 'Експортувати CSV…';

  @override
  String get sheetBendTableColumns =>
      'Перший рядок має називати стовпці: Thickness, Radius, Angle та K-factor, Allowance або Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Рядок $line не є згином.';
  }

  @override
  String get history3d => 'Деталі та історія';

  @override
  String get historyFilterHint => 'Фільтр деталей і кроків';

  @override
  String get historyNone => 'У цьому кресленні немає 3D-деталей.';

  @override
  String get historyNoMatch => 'Немає відповідних деталей чи кроків.';

  @override
  String get historyEditPart => 'Редагувати деталь';

  @override
  String get historyHide => 'Сховати';

  @override
  String get historyShow => 'Показати';

  @override
  String get scanAdd => 'Додати 3D-скан';

  @override
  String get scanFileType => '3D-скани';

  @override
  String get ribbonScans => '3D-скани';

  @override
  String get agents => 'ШІ-агенти (MCP)';

  @override
  String get agentsAllow =>
      'Дозволити агентам на цьому комп’ютері користуватися DartCAD';

  @override
  String get agentsAbout =>
      'Підключитися можуть лише програми на цьому комп’ютері, які мають ключ. DartCAD запитує вас, перш ніж агент замінить файл.';

  @override
  String get agentsConnect =>
      'Щоб підключити Claude Code, виконайте це один раз у терміналі:';

  @override
  String get agentsCopy => 'Копіювати команду';

  @override
  String get agentsNewKey => 'Новий ключ';

  @override
  String agentsFailed(String error) {
    return 'Агенти не можуть підключитися: $error';
  }

  @override
  String get agentsReplaceTitle => 'Дозволити агенту замінити цей файл?';

  @override
  String agentsReplaceBody(String path) {
    return 'Агент хоче перезаписати $path. Поточний вміст файлу буде втрачено.';
  }

  @override
  String get viewportOtherView => 'Інший вигляд';

  @override
  String get viewportCurrentView => 'Поточний 3D-вигляд';

  @override
  String get viewportsFilter => 'Знайти видовий екран';

  @override
  String get viewportsNone => 'На цьому аркуші ще немає видових екранів.';

  @override
  String get viewportsNoMatch => 'Немає відповідних видових екранів.';

  @override
  String get viewportsOnLayout =>
      'Відкрийте аркуш, щоб побачити його видові екрани.';

  @override
  String get viewportShowAll => 'Показати всю модель';

  @override
  String get viewportWorkInside => 'Працювати всередині';

  @override
  String get solidSlant => 'Нахил';

  @override
  String get solidSlantDirection => 'Напрямок нахилу';

  @override
  String get solidSmooth => 'Плавні сторони';

  @override
  String get solidSquareStart => 'Перпендикулярно внизу';

  @override
  String get solidSquareEnd => 'Перпендикулярно вгорі';

  @override
  String get stepAdd => 'Додати файл STEP/IGES/SAT';

  @override
  String get stepFileType => 'Файли STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Блок із такою назвою вже є.';

  @override
  String get blocksFilter => 'Знайти блок';

  @override
  String get blocksNoMatch => 'Немає відповідних блоків.';

  @override
  String get blockOptions => 'Параметри блоку';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вставлено в креслення $count раза',
      many: 'Вставлено в креслення $count разів',
      few: 'Вставлено в креслення $count рази',
      one: 'Вставлено в креслення $count раз',
      zero: 'Не використовується в кресленні',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Кут одного згину на дугах (°)';

  @override
  String get sheetShellSeam => 'Напрямок стику (°)';

  @override
  String get sheetShellOutside => 'Контури — зовнішня сторона';

  @override
  String get linksTitle => 'Зовнішні посилання';

  @override
  String get linksReload => 'Оновити всі';

  @override
  String get linkOpen => 'Відкрити файл';

  @override
  String get linkFind => 'Знайти файл…';

  @override
  String get linkBind => 'Впровадити в це креслення';

  @override
  String get linkChanged => 'Файл змінився';

  @override
  String get linkMissing => 'Файл не знайдено';

  @override
  String get linkOutside =>
      'У папці, яку ще не відкривали: скористайтеся «Знайти файл»';

  @override
  String get linkUnreadable => 'Файл не читається';

  @override
  String linksChanged(String names) {
    return 'Змінилися файли: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Оновлено: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Не завантажено файли посилань: $names';
  }

  @override
  String get linksShow => 'Показати';

  @override
  String get linkSelf => 'Креслення не може посилатися саме на себе.';

  @override
  String get chamferBy => 'Розмір за';

  @override
  String get chamferEqual => 'Рівні відстані';

  @override
  String get chamferTwo => 'Дві відстані';

  @override
  String get chamferAngle => 'Відстань і кут';

  @override
  String get chamferSwap => 'Поміняти сторони';

  @override
  String get chamferSecond => 'Друга відстань';

  @override
  String get toolThread => 'Різьба';

  @override
  String get threadSize => 'Розмір різьби';

  @override
  String get threadPitch => 'Крок';

  @override
  String get threadWhole => 'По всій довжині';

  @override
  String get threadRemove => 'Прибрати різьбу';

  @override
  String get devTools => 'Інструменти розробника';

  @override
  String sheetBody(int number) {
    return 'Приєднане тіло $number';
  }

  @override
  String get threadNone => 'Немає';

  @override
  String get solidPulled => 'Витягнута грань';

  @override
  String get solidPushed => 'Вдавлена грань';

  @override
  String get cutViewOff => 'Прибрати розріз';

  @override
  String get shellRemove => 'Знову заповнити';

  @override
  String get propDensity => 'Густина (г/см³)';

  @override
  String get propWeight => 'Маса (кг)';

  @override
  String get crashTitle => 'Минулого разу в DartCAD стався збій';

  @override
  String get crashQuestion =>
      'Надіслати цей звіт, щоб допомогти усунути проблему? Буде надіслано лише ці дані.';

  @override
  String get crashSend => 'Надіслати';

  @override
  String get crashDecline => 'Не надсилати';

  @override
  String get crashSent => 'Звіт про збій надіслано';

  @override
  String get crashFailure =>
      'Не вдалося надіслати звіт. Перевірте з’єднання та спробуйте ще раз.';

  @override
  String get privacyPolicy => 'Політика конфіденційності';

  @override
  String get crashWebTitle => 'Минулого разу в DartCAD сталася помилка';

  @override
  String get saveAsDwg => 'Зберегти як DWG…';

  @override
  String get dwgCheckFile =>
      'Збереження у форматі DWG є новою функцією. Перед використанням перевірте копію в потрібній програмі САПР.';

  @override
  String get dwgInUse => 'Цей файл відкрито';

  @override
  String get dwgChooseAnother => 'Вибрати інше ім’я';

  @override
  String get dwgTransparency => 'Об’єкти й шари, які втратять прозорість';

  @override
  String get dwgClip => 'Межі обрізання';

  @override
  String get dwgLinks => 'Зв’язки між об’єктами';

  @override
  String get dwgPartEdits => 'Копія міститиме не всі зміни деталі.';

  @override
  String get dwgOtherData => 'Дані інших програм, які DartCAD не показує';

  @override
  String get dwgCopyTitle => 'Зберегти копію DWG?';

  @override
  String get dwgNearestColor =>
      'Кольори, замінені найближчим із 255 стандартних кольорів';

  @override
  String get dwgRenamed => 'Перейменовані елементи';

  @override
  String get dwgViewportLayers => 'Параметри шарів видового екрана';

  @override
  String get dwgSolidEdges => '3D-тіла, від яких залишаться лише ребра';

  @override
  String get dwgSolidFaces => 'Грані 3D-тіл';

  @override
  String dwgCheckLinks(String names) {
    return 'Не вдалося перевірити шляхи до цих посилань у копії\n$names';
  }
}
