// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Просмотр и редактирование чертежей DWG, DXF и DGN';

  @override
  String get openDrawing => 'Открыть чертёж';

  @override
  String get newDrawing => 'Новый чертёж';

  @override
  String get sampleModel => 'Пример модели';

  @override
  String dropHint(String shortcut) {
    return 'или перетащите файл сюда · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 и V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Недавние';

  @override
  String get clearRecent => 'Очистить';

  @override
  String get removeFromList => 'Удалить из списка';

  @override
  String get cancel => 'Отмена';

  @override
  String get ok => 'ОК';

  @override
  String get close => 'Закрыть';

  @override
  String get discardTitle => 'Отменить изменения?';

  @override
  String discardBody(String name) {
    return 'В файле $name есть несохранённые изменения.';
  }

  @override
  String get discard => 'Не сохранять';

  @override
  String overwriteTitle(String name) {
    return 'Перезаписать $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Будет удалено из файла: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Будет сохранено в упрощённом виде: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Части этого файла не удалось прочитать, они будут потеряны.';

  @override
  String dgnUnsaved(String items) {
    return 'Изменения, которые нельзя сохранить в DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Сохранение в DGN — новая функция. Проверьте сохранённый файл в MicroStation, прежде чем полагаться на него.';

  @override
  String get saveCopy => 'Сохранить копию…';

  @override
  String get overwrite => 'Перезаписать';

  @override
  String get untitled => 'Без имени';

  @override
  String get drawing => 'Чертёж';

  @override
  String get dxfFileType => 'Чертёж DXF';

  @override
  String get dgnFileType => 'Чертёж DGN';

  @override
  String get drawingsFileType => 'Чертежи';

  @override
  String couldNotSave(String name, String error) {
    return 'Не удалось сохранить $name: $error';
  }

  @override
  String saved(String name) {
    return 'Сохранено: $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Не удалось открыть окно выбора файла: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Не удалось прочитать $name. Возможно, файл перемещён или удалён.';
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
          'Часть чертежа не удалось прочитать ($countString ошибки). См. сведения о чертеже.',
      many:
          'Часть чертежа не удалось прочитать ($countString ошибок). См. сведения о чертеже.',
      few:
          'Часть чертежа не удалось прочитать ($countString ошибки). См. сведения о чертеже.',
      one:
          'Часть чертежа не удалось прочитать ($countString ошибка). См. сведения о чертеже.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Это не файл DWG, DXF, DGN, STEP, IGES, SAT или PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Не удалось прочитать $name: $error';
  }

  @override
  String opening(String name) {
    return 'Открытие $name…';
  }

  @override
  String get dropToOpen =>
      'Перетащите файл DWG, DXF, DGN, STEP, IGES, SAT или PDF, чтобы открыть его';

  @override
  String get info => 'Сведения';

  @override
  String get dismiss => 'Закрыть';

  @override
  String repeatCommand(String command) {
    return 'Повторить $command';
  }

  @override
  String get undo => 'Отменить';

  @override
  String undoNamed(String label) {
    return 'Отменить: $label';
  }

  @override
  String get redo => 'Повторить';

  @override
  String redoNamed(String label) {
    return 'Повторить: $label';
  }

  @override
  String get deselectAll => 'Снять выделение';

  @override
  String get selectAll => 'Выбрать все';

  @override
  String get undoPaste => 'Вставка';

  @override
  String get propertiesTab => 'Свойства';

  @override
  String get layersTab => 'Слои';

  @override
  String get zoomOut => 'Уменьшить (−)';

  @override
  String get zoomIn => 'Увеличить (+)';

  @override
  String get zoomExtentsHome => 'Показать до границ (Home)';

  @override
  String get zoomExtents => 'Показать до границ';

  @override
  String get zoomSelection => 'Показать выбранное';

  @override
  String get propertiesAndLayers => 'Свойства и слои';

  @override
  String get fileMenu => 'Файл';

  @override
  String get openFile => 'Открыть…';

  @override
  String get save => 'Сохранить';

  @override
  String get saveAsDxf => 'Сохранить как DXF…';

  @override
  String get saveAsDgn => 'Сохранить как DGN…';

  @override
  String get addShxFonts => 'Добавить шрифты…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Добавлено $countString шрифта',
      many: 'Добавлено $countString шрифтов',
      few: 'Добавлено $countString шрифта',
      one: 'Добавлен $countString шрифт',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Среди этих файлов нет шрифтов';

  @override
  String get language => 'Язык';

  @override
  String get languageSystem => 'Как в системе';

  @override
  String get toolSelect => 'Выбор';

  @override
  String get toolPan => 'Панорамирование';

  @override
  String get toolZoomWindow => 'Показать рамкой (Z)';

  @override
  String get toolMeasure => 'Измерить (DI)';

  @override
  String get showLineweights => 'Показать веса линий';

  @override
  String get darkBackground => 'Тёмный фон';

  @override
  String get backgroundColors => 'Цвета фона';

  @override
  String get colorTypedHint =>
      'Выберите цвет или введите его, например #F5F0E1 или 245,240,225. Чертежи и печать не меняются.';

  @override
  String get colorBlack => 'Чёрный';

  @override
  String get colorCream => 'Кремовый';

  @override
  String get displayMenu => 'Вид';

  @override
  String get drawingInfo => 'Сведения о чертеже';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Сведения о чертеже ($countString сообщения при чтении)',
      many: 'Сведения о чертеже ($countString сообщений при чтении)',
      few: 'Сведения о чертеже ($countString сообщения при чтении)',
      one: 'Сведения о чертеже ($countString сообщение при чтении)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Рисование и редактирование';

  @override
  String get paletteDraw => 'Рисование';

  @override
  String get paletteModify => 'Редактирование';

  @override
  String get hintDragZoomBox => 'Обведите рамку для увеличения';

  @override
  String get hintMeasureFirstClick =>
      'Щёлкните первую точку · привязка к вершинам';

  @override
  String get hintMeasureFirstTap =>
      'Коснитесь первой точки · привязка к вершинам';

  @override
  String get hintMeasureSecondClick => 'Щёлкните вторую точку';

  @override
  String get hintMeasureSecondTap => 'Коснитесь второй точки';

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
      other: '$visibleString/$totalString слоя',
      many: '$visibleString/$totalString слоёв',
      few: '$visibleString/$totalString слоёв',
      one: '$visibleString/$totalString слоя',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Выбрано: $countString';
  }

  @override
  String get statusGrid => 'СЕТКА';

  @override
  String get statusSnap => 'ШАГ';

  @override
  String get statusPolar => 'ОТС-ПОЛЯР';

  @override
  String get statusOsnap => 'ПРИВЯЗКА';

  @override
  String get statusOrtho => 'ОРТО';

  @override
  String get statusGridTooltip => 'Отображение сетки (F7)';

  @override
  String get statusSnapTooltip => 'Привязка к сетке (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Полярное отслеживание, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Объектная привязка (F3)';

  @override
  String get statusOrthoTooltip => 'Режим «Орто» (F8)';

  @override
  String get typeACommand => 'Введите команду';

  @override
  String get typeAValue => 'Введите значение';

  @override
  String get valueHint => 'Значение, x,y или @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Формат';

  @override
  String get infoVersion => 'Версия';

  @override
  String get infoUnits => 'Единицы';

  @override
  String get infoModelEntities => 'Объекты модели';

  @override
  String get infoLayers => 'Слои';

  @override
  String get infoBlocks => 'Блоки';

  @override
  String get infoLayouts => 'Листы';

  @override
  String get infoNone => 'Нет';

  @override
  String get unitsNotSet => 'Не заданы';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Дюймы',
      'feet': 'Футы',
      'miles': 'Мили',
      'millimeters': 'Миллиметры',
      'centimeters': 'Сантиметры',
      'meters': 'Метры',
      'kilometers': 'Километры',
      'other': 'Без единиц',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Прочитан без ошибок.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Сообщения при чтении ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…и ещё $countString';
  }

  @override
  String get noSelection => 'Ничего не выбрано';

  @override
  String get currentLayer => 'Текущий слой';

  @override
  String get selectionHelp =>
      'Выберите объекты, чтобы просмотреть и изменить их свойства. Щёлкните, чтобы выбрать; протяните слева направо для рамки или справа налево для секущей рамки.';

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

    return 'Все ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Общие';

  @override
  String get sectionGeometry => 'Геометрия';

  @override
  String get sectionAttributes => 'Атрибуты';

  @override
  String get propLayer => 'Слой';

  @override
  String get propColor => 'Цвет';

  @override
  String get propLinetype => 'Тип линий';

  @override
  String get propLineweight => 'Вес линий';

  @override
  String get varies => '*РАЗЛИЧНЫЕ*';

  @override
  String lineweightMm(String value) {
    return '$value мм';
  }

  @override
  String get propStartX => 'Начало X';

  @override
  String get propStartY => 'Начало Y';

  @override
  String get propEndX => 'Конец X';

  @override
  String get propEndY => 'Конец Y';

  @override
  String get propLength => 'Длина';

  @override
  String get propAngle => 'Угол';

  @override
  String get propCenterX => 'Центр X';

  @override
  String get propCenterY => 'Центр Y';

  @override
  String get propRadius => 'Радиус';

  @override
  String get propDiameter => 'Диаметр';

  @override
  String get propCircumference => 'Длина окружности';

  @override
  String get propArea => 'Площадь';

  @override
  String get propStartAngle => 'Начальный угол';

  @override
  String get propEndAngle => 'Конечный угол';

  @override
  String get propArcLength => 'Длина дуги';

  @override
  String get propVertices => 'Вершины';

  @override
  String get propClosed => 'Замкнута';

  @override
  String get propGlobalWidth => 'Глобальная ширина';

  @override
  String get propContents => 'Содержимое';

  @override
  String get propHeight => 'Высота';

  @override
  String get propRotation => 'Поворот';

  @override
  String get propPosition => 'Положение';

  @override
  String get propName => 'Имя';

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
  String get propPrompt => 'Подсказка';

  @override
  String get propDefault => 'По умолчанию';

  @override
  String get propInvisible => 'Скрытый';

  @override
  String get propConstant => 'Постоянный';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Границы, мин.';

  @override
  String get propExtentsMax => 'Границы, макс.';

  @override
  String get editText => 'Редактировать текст';

  @override
  String get editAttributes => 'Редактировать атрибуты';

  @override
  String get editDefinition => 'Редактировать определение атрибута';

  @override
  String hintEditingBlock(String name) {
    return 'Редактируется блок $name. Изменения видны везде, где он вставлен.';
  }

  @override
  String get closeBlock => 'Закрыть блок';

  @override
  String get attributesNeedBlock => 'Сначала выберите блок с атрибутами.';

  @override
  String get editNeedsText => 'Сначала выберите текст.';

  @override
  String get cut => 'Вырезать';

  @override
  String get sheetMetal => 'Листовой металл';

  @override
  String get sheetNeedsOutline =>
      'Сначала выберите замкнутый контур. Замкнутые фигуры внутри него станут отверстиями.';

  @override
  String get sheetPart => 'Деталь';

  @override
  String get sheetThickness => 'Толщина';

  @override
  String get sheetBendRadius => 'Радиус сгиба';

  @override
  String get sheetKFactor => 'Коэффициент K';

  @override
  String get sheetAddFlange => 'Добавить фланец';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Фланец $numberString';
  }

  @override
  String get sheetDirection => 'Направление';

  @override
  String get sheetUp => 'Вверх';

  @override
  String get sheetDown => 'Вниз';

  @override
  String get sheetBendOutside => 'Сгиб снаружи';

  @override
  String get sheetMaterialOutside => 'Материал снаружи';

  @override
  String get sheetMaterialInside => 'Материал внутри';

  @override
  String get sheetStartInset => 'Отступ в начале';

  @override
  String get sheetEndInset => 'Отступ в конце';

  @override
  String get sheetRelief => 'Освобождение сгиба';

  @override
  String get sheetReliefNone => 'Нет';

  @override
  String get sheetReliefRectangular => 'Прямоугольное';

  @override
  String get sheetReliefRound => 'Скруглённое';

  @override
  String get sheetUnbend => 'Разогнуть';

  @override
  String get sheetFlat => 'Плоская';

  @override
  String get sheetFolded => 'Согнутая';

  @override
  String get sheetFlatPattern => 'Развёртка';

  @override
  String get sheetFlatSize => 'Размер';

  @override
  String get sheetBendTable => 'Таблица сгибов';

  @override
  String get sheetAllowance => 'Припуск';

  @override
  String get sheetDeduction => 'Вычет';

  @override
  String get sheetProblemOverlap => 'Фланцы перекрываются на развёртке.';

  @override
  String get sheetProblemHoleOutside => 'Отверстие выходит за кромку.';

  @override
  String get sheetProblemHoleNearBend =>
      'Отверстие так близко к сгибу, что исказится.';

  @override
  String get sheetSquared =>
      'Стенки этой детали соединяются косым срезом по толщине листа. Здесь они обрезаны прямо, по ширине внутренней стороны.';

  @override
  String sheetCantMake(String reason) {
    return 'Это невозможно изготовить: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Сверху';

  @override
  String get sheetViewFront => 'Спереди';

  @override
  String get sheetViewRight => 'Справа';

  @override
  String get sheetOpenPart => 'Открыть деталь…';

  @override
  String get sheetPlaceFlat => 'Вставить развёртку в чертёж';

  @override
  String get sheetExportStl => 'Экспорт согнутой детали (STL)…';

  @override
  String get sheetPartFileType => 'Детали из листового металла';

  @override
  String get exportPdf => 'Экспорт в PDF…';

  @override
  String get print => 'Печать…';

  @override
  String get exportPdfTitle => 'Экспорт в PDF';

  @override
  String get printTitle => 'Печать';

  @override
  String get exportButton => 'Экспорт';

  @override
  String get printPreview => 'Просмотр';

  @override
  String get pdfSheets => 'Листы';

  @override
  String get pdfPaper => 'Формат бумаги';

  @override
  String get pdfPaperFromDrawing => 'Из чертежа';

  @override
  String get pdfPaperFit => 'Чертёж масштабируется по размеру бумаги.';

  @override
  String get pdfColors => 'Цвета';

  @override
  String get pdfColorsDrawn => 'Как на чертеже';

  @override
  String get pdfColorsGray => 'Оттенки серого';

  @override
  String get pdfColorsBlack => 'Всё чёрным';

  @override
  String get pdfFileType => 'Документ PDF';

  @override
  String get preparingPdf => 'Подготовка PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Эти символы не удалось включить, вместо них стоит ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Пропущенные изображения: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Не удалось напечатать: $error';
  }

  @override
  String get sheetBase => 'Основание';

  @override
  String get sheetAddHem => 'Добавить подгибку';

  @override
  String get sheetStartMiter => 'Скос в начале';

  @override
  String get sheetEndMiter => 'Скос в конце';

  @override
  String get sheetReliefWidth => 'Ширина освобождения';

  @override
  String get sheetReliefDepth => 'Глубина освобождения';

  @override
  String get sheetMeasure => 'Длина от';

  @override
  String get sheetMeasureOutside => 'Наружные грани';

  @override
  String get sheetMeasureTangent => 'Конец сгиба';

  @override
  String get sheetMeasureInside => 'Внутренние грани';

  @override
  String get sheetBendOffset => 'Смещение';

  @override
  String get sheetEdgeOptions => 'Параметры ребра';

  @override
  String get sheetRadiusType => 'Тип радиуса';

  @override
  String get sheetRadiusInside => 'Внутренний';

  @override
  String get sheetRadiusOutside => 'Внешний';

  @override
  String get sheetAngleType => 'Тип угла';

  @override
  String get sheetAngleBend => 'Угол сгиба';

  @override
  String get sheetAngleIncluded => 'Угол между гранями';

  @override
  String get sheetBendTangent => 'По касательной к сгибу';

  @override
  String get sheetStartExtension => 'Расширение в начале';

  @override
  String get sheetEndExtension => 'Расширение в конце';

  @override
  String get sheetAsPart => 'Как у детали';

  @override
  String get sheetAddEdge => 'Согнуть ещё одно ребро';

  @override
  String sheetHole(int number) {
    return 'Отверстие $number';
  }

  @override
  String get sheetRoundHole => 'Круглое отверстие';

  @override
  String get sheetRectangularHole => 'Прямоугольное отверстие';

  @override
  String get sheetWidth => 'Ширина';

  @override
  String get sheetStartCorner => 'Угол в начале';

  @override
  String get sheetEndCorner => 'Угол в конце';

  @override
  String get sheetCornerOpen => 'Открытый';

  @override
  String get sheetCornerMeet => 'Кромки сходятся';

  @override
  String get sheetCornerCovers => 'Перекрывает другой';

  @override
  String get sheetCornerCovered => 'Перекрыт другим';

  @override
  String get sheetGap => 'Зазор';

  @override
  String get sheetCloseCorners => 'Замкнуть углы';

  @override
  String get propWidth => 'Ширина';

  @override
  String get propViewLocked => 'Вид заблокирован';

  @override
  String get propViewOn => 'Включён';

  @override
  String get propFrozenLayers => 'Замороженные слои';

  @override
  String statusHidden(int count) {
    return 'Скрыто: $count';
  }

  @override
  String get solids => 'Твердотельные объекты';

  @override
  String get solidAdd => 'Добавить';

  @override
  String get solidBox => 'Параллелепипед';

  @override
  String get solidWedge => 'Клин';

  @override
  String get solidCylinder => 'Цилиндр';

  @override
  String get solidCone => 'Конус';

  @override
  String get solidSphere => 'Шар';

  @override
  String get solidTorus => 'Тор';

  @override
  String get solidExtrusion => 'Выдавливание';

  @override
  String get solidRevolution => 'Тело вращения';

  @override
  String get solidExtrude => 'Выдавить контур';

  @override
  String get solidRevolve => 'Вращать контур';

  @override
  String get solidOutlineHint =>
      'Чтобы выдавить или вращать, сначала выберите замкнутые контуры в чертеже. Отдельная линия, выбранная вместе с ними, служит осью.';

  @override
  String get solidTopRadius => 'Верхний радиус';

  @override
  String get solidTubeRadius => 'Радиус трубки';

  @override
  String get solidVolume => 'Объём';

  @override
  String get solidDelete => 'Удалить тело';

  @override
  String get solidOpen => 'Открыть тела…';

  @override
  String get solidExportStep => 'Экспорт в STEP…';

  @override
  String get solidExportStl => 'Экспорт в STL…';

  @override
  String get solidNeedsOutline => 'Сначала выберите замкнутый контур.';

  @override
  String get statusTrack => 'ОТС-ОБЪЕКТ';

  @override
  String get statusTrackTooltip => 'Объектное отслеживание (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Щёлкните правой кнопкой для настройки';
  }

  @override
  String get viewportLeave => 'Вернуться на лист';

  @override
  String get textStyles => 'Текстовые стили';

  @override
  String get textStyle => 'Текстовый стиль';

  @override
  String get textStyleEdit => 'Изменить текстовые стили';

  @override
  String get propFont => 'Шрифт';

  @override
  String get fontDefault => 'Шрифт по умолчанию';

  @override
  String get fontsOfComputer => 'Использовать шрифты этого компьютера…';

  @override
  String get fontBold => 'Полужирный';

  @override
  String get fontItalic => 'Курсив';

  @override
  String get textFixedHeight => 'Фиксированная высота (0: спрашивать)';

  @override
  String get textWidthFactor => 'Коэффициент сжатия';

  @override
  String get textSlant => 'Наклон (°)';

  @override
  String get dimStyles => 'Размерные стили';

  @override
  String get dimStyle => 'Размерный стиль';

  @override
  String get dimStyleAuto => 'Автоматически';

  @override
  String get dimStyleNew => 'Новый стиль';

  @override
  String get dimStyleTaken => 'Стиль с таким именем уже есть.';

  @override
  String get dimStyleEdit => 'Изменить размерные стили';

  @override
  String get dimTextHeight => 'Высота текста';

  @override
  String get dimArrowSize => 'Размер стрелки';

  @override
  String get dimDecimals => 'Знаков после запятой';

  @override
  String get dimTrailingZeros => 'Показывать конечные нули';

  @override
  String get dimScale => 'Общий масштаб';

  @override
  String get dimFactor => 'Множитель измерений';

  @override
  String get dimPrefix => 'Префикс';

  @override
  String get dimSuffix => 'Суффикс';

  @override
  String get dimArrowheads => 'Стрелки';

  @override
  String get dimArrow => 'Стрелка';

  @override
  String get dimTick => 'Засечка';

  @override
  String get dimTextPlace => 'Положение текста';

  @override
  String get dimTextAbove => 'Над линией';

  @override
  String get dimTextInLine => 'В разрыве линии';

  @override
  String get dimTextBelow => 'Под линией';

  @override
  String get dimTextTurn => 'Направление текста';

  @override
  String get dimTextAlong => 'Вдоль линии';

  @override
  String get dimTextLevel => 'Горизонтально';

  @override
  String get dimLineGap => 'Отступ от объекта';

  @override
  String get dimLinePast => 'Выход за размерную линию';

  @override
  String get sheetAddJog => 'Добавить подсечку';

  @override
  String sheetJog(int number) {
    return 'Подсечка $number';
  }

  @override
  String get sheetJogKeeps => 'Размер детали сохраняется';

  @override
  String get sheetJogAdds => 'Увеличивает деталь';

  @override
  String get sheetRoundStamp => 'Круглая штамповка';

  @override
  String get sheetRectangularStamp => 'Прямоугольная штамповка';

  @override
  String get sheetAddLouvre => 'Жалюзи';

  @override
  String sheetStamp(int number) {
    return 'Штамповка $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Жалюзи $number';
  }

  @override
  String get sheetDepth => 'Глубина';

  @override
  String get sheetCornerRadius => 'Радиус углов';

  @override
  String get sheetOpenBottom => 'Открытое дно';

  @override
  String get sheetMakeStamp => 'Превратить в штамповку';

  @override
  String get sheetDeleteForm => 'Удалить';

  @override
  String get sheetProblemFormNoRoom =>
      'Штамповка, жалюзи или зиг слишком близко к краю, сгибу, отверстию или другому элементу.';

  @override
  String get paperPortrait => 'Книжная';

  @override
  String get paperLandscape => 'Альбомная';

  @override
  String get solidUnion => 'Объединение';

  @override
  String get solidSubtraction => 'Вычитание';

  @override
  String get solidIntersection => 'Пересечение';

  @override
  String get solidPickOther => 'Щёлкните тело, с которым нужно объединить.';

  @override
  String get solidPickTool => 'Щёлкните тело, которое нужно вычесть.';

  @override
  String get solidSeparate => 'Разделить';

  @override
  String get solidPickEdges => 'Сначала щёлкните рёбра на виде.';

  @override
  String get solidRestoreEdges => 'Восстановить рёбра';

  @override
  String get view3d => '3D-вид';

  @override
  String get backToPlan => 'Вернуться к плану';

  @override
  String get viewFrom => 'Вид с';

  @override
  String get viewSouthwest => 'ЮЗ изометрия';

  @override
  String get viewSoutheast => 'ЮВ изометрия';

  @override
  String get viewNortheast => 'СВ изометрия';

  @override
  String get viewNorthwest => 'СЗ изометрия';

  @override
  String get viewBottom => 'Снизу';

  @override
  String get viewBack => 'Сзади';

  @override
  String get viewLeft => 'Слева';

  @override
  String get styleWireframe => 'Каркас';

  @override
  String get styleHidden => 'Скрытые линии';

  @override
  String get styleShaded => 'Тонированный';

  @override
  String get styleShadedWithEdges => 'Тонированный с кромками';

  @override
  String get importPdf => 'Импорт PDF…';

  @override
  String get importPdfAsDrawing => 'Импортировать как чертёж…';

  @override
  String get importPdfTitle => 'Импорт PDF';

  @override
  String get importButton => 'Импортировать';

  @override
  String get importPdfPages => 'Страницы';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Эта страница ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Все страницы ($countString)';
  }

  @override
  String get importPdfScale => 'Масштаб';

  @override
  String get importPdfScaleHelp =>
      'Масштаб, указанный на листе, чтобы длины получились в натуральную величину.';

  @override
  String get importPdfScaleFound => 'Найден в PDF.';

  @override
  String get importPdfInto => 'Импортировать в';

  @override
  String get importPdfInclude => 'Включить';

  @override
  String get importPdfText => 'Текст';

  @override
  String get importPdfFills => 'Закрашенные области';

  @override
  String get importPdfPictures => 'Изображения';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Импортировано $countString объекта из $name',
      many: 'Импортировано $countString объектов из $name',
      few: 'Импортировано $countString объекта из $name',
      one: 'Импортирован $countString объект из $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Это скан или изображение, поэтому линии нельзя редактировать по отдельности.';

  @override
  String importPdfLeftOut(String items) {
    return 'Пропущено: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'В $name нечего импортировать';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name защищён паролем, поэтому его нельзя открыть';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Этих изображений из PDF нет в файле: $files';
  }

  @override
  String get sketch => 'Эскиз';

  @override
  String get sketchEdit => 'Изменить эскиз';

  @override
  String get sketchFinish => 'Готово';

  @override
  String get sketchConflict =>
      'Это несовместимо с остальными зависимостями и размерами.';

  @override
  String get sketchNeedless =>
      'Эскиз уже это обеспечивает, поэтому это не нужно.';

  @override
  String get sketchHintSelect =>
      'Щёлкайте линии и точки, чтобы наложить зависимости, или перетаскивайте их. Shift добавляет к выбору.';

  @override
  String get sketchHintLine =>
      'Щёлкайте начало и конец каждой линии. Esc завершает.';

  @override
  String get sketchHintRectangle => 'Щёлкните два противоположных угла.';

  @override
  String get sketchHintCircle => 'Щёлкните центр, затем точку на окружности.';

  @override
  String get sketchHintArc => 'Щёлкните оба конца дуги, затем точку на ней.';

  @override
  String get sketchHintFillet =>
      'Щёлкните угол между двумя линиями, чтобы скруглить его.';

  @override
  String get sketchHintDimension =>
      'Щёлкните линию, окружность или два объекта, затем место размера.';

  @override
  String get sketchCoincident => 'Совпадение';

  @override
  String get sketchParallel => 'Параллельность';

  @override
  String get sketchCollinear => 'Коллинеарность';

  @override
  String get sketchEqual => 'Равенство';

  @override
  String get sketchSymmetric => 'Симметрия';

  @override
  String get sketchConcentric => 'Концентричность';

  @override
  String get sketchFixed => 'Фиксация';

  @override
  String get sketchConstruction => 'Вспомогательная';

  @override
  String get sketchConstraints => 'Зависимости';

  @override
  String get sketchPickFirst =>
      'Выберите линии, окружности или точки, чтобы наложить зависимости.';

  @override
  String get sketchDimensions => 'Размеры';

  @override
  String get sketchDefined => 'Полностью определён';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осталось $count свободного размера или положения',
      many: 'Осталось $count свободных размеров или положений',
      few: 'Осталось $count свободных размера или положения',
      one: 'Остался $count свободный размер или положение',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Вписать в лист';

  @override
  String get pdfScaleHelp => 'Для модели. Листы сохраняют собственный масштаб.';

  @override
  String get pdfCutOff =>
      'В этом масштабе чертёж больше листа, поэтому края обрезаны.';

  @override
  String get pdfArea => 'Часть модели';

  @override
  String get pdfAreaAll => 'Всё';

  @override
  String get pdfAreaView => 'Видимое в окне';

  @override
  String get workshopDrawing => 'Рабочий чертёж';

  @override
  String get workshopDrawingMenu => 'Создать рабочий чертёж…';

  @override
  String get workshopTitle => 'Наименование';

  @override
  String get workshopNumber => 'Номер чертежа';

  @override
  String get workshopRevision => 'Редакция';

  @override
  String get workshopMaterial => 'Материал';

  @override
  String get workshopFinish => 'Покрытие';

  @override
  String get workshopDrawnBy => 'Чертил';

  @override
  String get workshopDate => 'Дата';

  @override
  String get workshopHidden => 'Невидимые линии';

  @override
  String get workshopTangent => 'Линии начала сгибов';

  @override
  String get workshopSection => 'Вид в разрезе';

  @override
  String workshopSectionName(String letters) {
    return 'Разрез $letters';
  }

  @override
  String get workshopIsometric => 'Изометрия';

  @override
  String get workshopBend => 'Сгиб';

  @override
  String get workshopSheet => 'Лист';

  @override
  String get sketchHintTrim =>
      'Щёлкните часть линии, дуги или окружности, которую нужно отрезать.';

  @override
  String get viewPerspective => 'Перспектива';

  @override
  String get sketchHintNew =>
      'Начертите замкнутый контур пластины или открытый вид сбоку детали, которую нужно согнуть.';

  @override
  String get sheetProfile => 'Профиль';

  @override
  String get sheetEditProfile => 'Изменить профиль';

  @override
  String get sheetProfileFlip => 'Лист с другой стороны линии';

  @override
  String get sheetProfileDrives => 'Длину и сгиб задаёт профиль.';

  @override
  String get assembly => 'Сборка';

  @override
  String assemblyPart(int number) {
    return 'Деталь $number';
  }

  @override
  String get assemblyNoParts => 'В этом чертеже нет 3D-деталей.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count детали',
      many: '$count деталей',
      few: '$count детали',
      one: '$count деталь',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Выбор';

  @override
  String get assemblyDrag => 'Перенос';

  @override
  String get assemblyFit => 'Стыковка';

  @override
  String get assemblySelectHint =>
      'Щёлкайте детали, чтобы выбрать их. Удерживайте Shift, чтобы добавить другие.';

  @override
  String get assemblyDragHint =>
      'Перетащите деталь, чтобы сдвинуть её вдоль грани, за которую вы её взяли.';

  @override
  String get assemblyFitFirst =>
      'Щёлкните грань, отверстие или кромку детали, которую нужно переместить.';

  @override
  String assemblyFitSecond(String part) {
    return 'Щёлкните место на другой детали, куда её поставить. Переместится: $part.';
  }

  @override
  String get assemblyRefused =>
      'Это невозможно вместе с предыдущими стыковками.';

  @override
  String get assemblyDistance => 'Расстояние между ними';

  @override
  String get assemblyFlip => 'Перевернуть';

  @override
  String get assemblyNoneSelected => 'Детали не выбраны';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count детали',
      many: 'Выбрано $count деталей',
      few: 'Выбраны $count детали',
      one: 'Выбрана $count деталь',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Переместить';

  @override
  String get assemblyAngle => 'Угол';

  @override
  String assemblyTurn(String axis) {
    return 'Повернуть вокруг $axis';
  }

  @override
  String get assemblyTurned => 'Повернуть';

  @override
  String get assemblyCopies => 'Копии в ряд';

  @override
  String get assemblyCount => 'Число копий';

  @override
  String get assemblySpacing => 'Шаг';

  @override
  String get assemblyCopy => 'Копировать';

  @override
  String get assemblyCheck => 'Проверка';

  @override
  String get assemblyClashes => 'Проверить пересечения';

  @override
  String get assemblyNoClash => 'Детали не пересекаются.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пересекаются $count пары деталей',
      many: 'Пересекаются $count пар деталей',
      few: 'Пересекаются $count пары деталей',
      one: 'Пересекается $count пара деталей',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'У $count детали есть разрывы в поверхности, поэтому для них проверка ненадёжна.',
      many:
          'У $count деталей есть разрывы в поверхности, поэтому для них проверка ненадёжна.',
      few:
          'У $count деталей есть разрывы в поверхности, поэтому для них проверка ненадёжна.',
      one:
          'У $count детали есть разрывы в поверхности, поэтому для неё проверка ненадёжна.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Глубина не менее $depth';
  }

  @override
  String get assemblyPartsList => 'Список деталей';

  @override
  String get assemblyItem => 'Поз.';

  @override
  String get assemblyName => 'Название';

  @override
  String get assemblyQuantity => 'Количество';

  @override
  String get assemblySize => 'Габариты';

  @override
  String get assemblyCopyList => 'Копировать как текст';

  @override
  String get lasercutMenu => 'Создать файл лазерной резки…';

  @override
  String get lasercutFile => 'Файл лазерной резки';

  @override
  String get lasercutQuantity => 'Количество';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $countString тела: они не согнуты из одного листа.',
      many: 'Пропущено $countString тел: они не согнуты из одного листа.',
      few: 'Пропущено $countString тела: они не согнуты из одного листа.',
      one: 'Пропущено $countString тело: оно не согнуто из одного листа.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Здесь нет детали из листового металла для резки. Выберите деталь или откройте чертёж, в котором есть 3D-деталь.';

  @override
  String get visualStyle => 'Визуальный стиль';

  @override
  String get styleRealistic => 'Реалистичный';

  @override
  String get styleConceptual => 'Концептуальный';

  @override
  String get styleShadesOfGray => 'Оттенки серого';

  @override
  String get styleXRay => 'Рентген';

  @override
  String get styleSketchy => 'Эскизный';

  @override
  String get styleNeedsViewport => 'Сначала выберите видовой экран.';

  @override
  String get editPart => 'Редактировать деталь';

  @override
  String get turnOffLayer => 'Отключить';

  @override
  String get sheetNewPart => 'Новая деталь';

  @override
  String get sheetHistory => 'История';

  @override
  String get sheetExport => 'Экспорт';

  @override
  String get sheetClickEdge => 'Щёлкните ребро детали.';

  @override
  String get sheetRename => 'Переименовать';

  @override
  String get sheetRollBack => 'Вернуться к этому шагу';

  @override
  String get sheetShowWhole => 'Показать деталь целиком';

  @override
  String get sheetLeaveOut => 'Подавить';

  @override
  String get sheetPutBack => 'Вернуть';

  @override
  String get sheetFeatureMenu => 'Параметры';

  @override
  String get sheetOtherStep => 'Здесь изменить нельзя';

  @override
  String get snapNextPoint => 'Привязка для следующей точки';

  @override
  String get copyHistory => 'Копировать историю';

  @override
  String get solidFaceAdd => 'Добавить на грань';

  @override
  String get solidFaceCut => 'Вырезать из грани';

  @override
  String get solidPickFace =>
      'Щёлкните плоскую грань, чтобы рисовать на ней эскиз.';

  @override
  String get solidFaceGone =>
      'Грани, на которой был этот эскиз, больше нет, поэтому он остаётся на прежнем месте.';

  @override
  String get solidSketchHint =>
      'Нарисуйте один или несколько замкнутых контуров.';

  @override
  String get closeTab => 'Закрыть вкладку';

  @override
  String get closeOtherTabs => 'Закрыть другие';

  @override
  String get closeTabsToRight => 'Закрыть вкладки справа';

  @override
  String get closeAllTabs => 'Закрыть все';

  @override
  String get sortTabsByName => 'Сортировать вкладки по имени';

  @override
  String get viewAllTabs => 'Показать все вкладки';

  @override
  String get openTabs => 'Открытые вкладки';

  @override
  String get tabs => 'Вкладки';

  @override
  String get selectTabs => 'Выбрать вкладки';

  @override
  String get searchTabs => 'Поиск по вкладкам';

  @override
  String get clearTabSearch => 'Очистить поиск';

  @override
  String get noMatchingTabs => 'Нет подходящих вкладок';

  @override
  String get closeSelectedTabs => 'Закрыть выбранные';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Открыто: $countString';
  }

  @override
  String get saveCopies => 'Сохранить копии';

  @override
  String get saveChangesTitle => 'Сохранить изменения?';

  @override
  String get dontSave => 'Не сохранять';

  @override
  String get saveAll => 'Сохранить все';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'В $countString документах есть несохранённые изменения.',
      one: 'В $countString документе есть несохранённые изменения.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Показать в папке';

  @override
  String get couldNotShowInFolder => 'Не удалось показать файл в папке.';

  @override
  String get sheetAddBend => 'Добавить сгиб';

  @override
  String sheetBend(int number) {
    return 'Сгиб $number';
  }

  @override
  String get sheetFromEdge => 'Расстояние от ребра';

  @override
  String get partFinishTip => 'Поместить деталь в чертёж и вернуться';

  @override
  String get partSaveFile => 'Сохранить в файл детали…';

  @override
  String get dockLeft => 'Закрепить слева';

  @override
  String get dockRight => 'Закрепить справа';

  @override
  String get dockTop => 'Закрепить сверху';

  @override
  String get dockBottom => 'Закрепить снизу';

  @override
  String get dockFloat => 'Сделать плавающей';

  @override
  String get dockCollapse => 'Свернуть';

  @override
  String get dockExpand => 'Развернуть';

  @override
  String get dockReset => 'Сбросить расположение панелей';

  @override
  String get panels => 'Панели';

  @override
  String get commandLinePanel => 'Командная строка';

  @override
  String get solidThroughAll => 'Насквозь';

  @override
  String get assemblyFits => 'Стыковки';

  @override
  String get assemblyRemoveFit => 'Убрать стыковку';

  @override
  String get assemblyFixed => 'Закреплено на месте';

  @override
  String get photoTitle => 'Обвести фото';

  @override
  String get photoSheet => 'Лист с метками';

  @override
  String get photoFile => 'Фото';

  @override
  String get photoStepPrint =>
      'Напечатайте лист с метками в натуральную величину.';

  @override
  String get photoStepLay =>
      'Положите деталь плашмя между квадратами при мягком свете со всех сторон. Резкие тени сдвигают края.';

  @override
  String get photoStepTake =>
      'Снимите сверху так, чтобы были видны все квадраты.';

  @override
  String get photoRulerAcross => 'Линейка, поперёк';

  @override
  String get photoRulerDown => 'Линейка, вдоль';

  @override
  String get photoRulerHelp =>
      'Принтеры редко точно соблюдают размер. Измерьте две напечатанные линии и введите показания линейки.';

  @override
  String get photoEdge => 'Темнота края';

  @override
  String get photoRound => 'Округлять размеры до';

  @override
  String get photoLeaveOut => 'Щёлкните отверстие, чтобы исключить его.';

  @override
  String get photoMakePart => 'Создать деталь из листа';

  @override
  String get photoPlace => 'Добавить в чертёж';

  @override
  String get photoUnreadable =>
      'Это изображение нельзя открыть здесь. Попробуйте JPEG или PNG.';

  @override
  String get photoNoSheet =>
      'Лист с метками не найден. Не менее четырёх квадратов должны быть резкими и видны целиком.';

  @override
  String get photoNotFlat =>
      'Квадраты не совпадают. Положите лист ровно и снимите ещё раз.';

  @override
  String get photoNoPart =>
      'На листе не найдено детали. Измените темноту края.';

  @override
  String get photoCutOff =>
      'Деталь заходит на квадраты. Возьмите лист побольше или сдвиньте деталь к середине.';

  @override
  String sheetCut(int number) {
    return 'Вырез $number';
  }

  @override
  String get scanOpen => 'Открыть';

  @override
  String get scanUnits => 'Единицы в файле';

  @override
  String get scanUp => 'Верх';

  @override
  String scanSize(String size) {
    return 'Размер: $size';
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
      many: '$countString точек',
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
      other: '$countString треугольника',
      many: '$countString треугольников',
      few: '$countString треугольника',
      one: '$countString треугольник',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Точек слишком много, поэтому показана 1 из $countString.';
  }

  @override
  String get scanCompressed =>
      'Сжатые сканы LAZ открыть нельзя. Экспортируйте скан в LAS.';

  @override
  String get scanEmpty => 'В файле нет точек.';

  @override
  String get scanUnreadable =>
      'Файл повреждён или это неизвестный DartCAD вид скана.';

  @override
  String scanKeepBeside(String files) {
    return 'Храните этот скан в одной папке с чертежом: $files';
  }

  @override
  String get ribbonHome => 'Главная';

  @override
  String get ribbonInsert => 'Вставка';

  @override
  String get ribbonAnnotate => 'Аннотации';

  @override
  String get ribbonView => 'Вид';

  @override
  String get ribbonOutput => 'Вывод';

  @override
  String get ribbonLayout => 'Лист';

  @override
  String get ribbonBlock => 'Редактор блоков';

  @override
  String get ribbonCollapse => 'Свернуть ленту';

  @override
  String get ribbonExpand => 'Развернуть ленту';

  @override
  String get ribbonSelection => 'Выбор';

  @override
  String get ribbonUtilities => 'Утилиты';

  @override
  String get ribbonClipboard => 'Буфер обмена';

  @override
  String get ribbonMarkup => 'Пометки';

  @override
  String get ribbonCombine => 'Объединить';

  @override
  String get ribbonEdges => 'Кромки';

  @override
  String get ribbonNavigate => 'Навигация';

  @override
  String get ribbonViews2d => '2D-виды';

  @override
  String get ribbonViewports => 'Видовые экраны';

  @override
  String get toolPolarArray => 'Круговой массив';

  @override
  String get toolDimLinear => 'Линейный';

  @override
  String get toolDimAligned => 'Параллельный';

  @override
  String get toolDimOrdinate => 'Ординатный';

  @override
  String get toolDimContinue => 'Цепочка';

  @override
  String get toolDimBaseline => 'От базы';

  @override
  String get toolLayerIsolate => 'Изолировать слои';

  @override
  String get toolLayerRestore => 'Восстановить слои';

  @override
  String get toolLayerOff => 'Отключить слои';

  @override
  String get toolCopyClip => 'Копировать в буфер';

  @override
  String get toolList => 'Список';

  @override
  String get toolCoordinates => 'Координаты';

  @override
  String get toolCalculator => 'Калькулятор';

  @override
  String get toolFind => 'Найти';

  @override
  String get toolNewLayout => 'Новый лист';

  @override
  String get toolModelSpace => 'Модель в видовом экране';

  @override
  String get toolFilletEdge => 'Скруглить кромку';

  @override
  String get toolChamferEdge => 'Фаска на кромке';

  @override
  String get ribbonBends => 'Сгибы';

  @override
  String get ribbonCutouts => 'Отверстия и штамповка';

  @override
  String get ribbonCustomize => 'Настроить ленту';

  @override
  String get ribbonCustomizeHint =>
      'Перетащите инструменты и разделы в нужное место или дважды щёлкните инструмент, чтобы добавить его.';

  @override
  String get ribbonFindTool => 'Найти инструмент';

  @override
  String get ribbonAdd => 'Добавить на ленту';

  @override
  String get ribbonRemove => 'Убрать с ленты';

  @override
  String get ribbonLarge => 'Большая кнопка';

  @override
  String get ribbonMoveUp => 'Вверх';

  @override
  String get ribbonMoveDown => 'Вниз';

  @override
  String get ribbonNewTab => 'Новая вкладка';

  @override
  String get ribbonNewGroup => 'Новый раздел';

  @override
  String get ribbonShowTab => 'Показать эту вкладку';

  @override
  String get ribbonHideTab => 'Скрыть эту вкладку';

  @override
  String get ribbonReset => 'Вернуть стандартную';

  @override
  String get theme => 'Тема';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get sheetAddBead => 'Зиг';

  @override
  String sheetBead(int number) {
    return 'Зиг $number';
  }

  @override
  String get sheetSection => 'Поперечное сечение';

  @override
  String get sheetSectionRound => 'Круглое';

  @override
  String get sheetSectionFlat => 'Плоское дно';

  @override
  String get sheetSectionV => 'V-образное';

  @override
  String get moveToNewWindow => 'Переместить в новое окно';

  @override
  String get newWindow => 'Новое окно';

  @override
  String get newView => 'Новый вид этого чертежа';

  @override
  String partEditing(String name) {
    return 'Редактирование: $name';
  }

  @override
  String get paperTitle => 'Обвести чертёж';

  @override
  String get paperStepTake =>
      'Откройте скан или фото, снятое сверху, где видны все четыре угла листа.';

  @override
  String get paperStepSize =>
      'Выберите размер бумаги или введите истинную длину одной линии.';

  @override
  String get paperOther => 'Другой';

  @override
  String get paperCorners => 'Сдвинуть углы';

  @override
  String get paperUseCorners => 'Использовать эти углы';

  @override
  String get paperCornersHelp =>
      'Перетащите каждый маркер к углу листа. Затем он встанет точно на край.';

  @override
  String get paperSmooth => 'Сглаживать неровные линии';

  @override
  String get paperLetters => 'Сохранить буквы';

  @override
  String get paperLength => 'Длина';

  @override
  String get paperDiameter => 'Диаметр';

  @override
  String get paperRadius => 'Радиус';

  @override
  String get paperSizeHelp =>
      'Щёлкните линию и введите её истинную длину, чтобы задать масштаб.';

  @override
  String get paperNoLines => 'Линии не найдены. Измените темноту края.';

  @override
  String get sheetAddStiffener => 'Ребро жёсткости';

  @override
  String sheetStiffener(int number) {
    return 'Ребро жёсткости $number';
  }

  @override
  String get sheetAlongBend => 'Расстояние вдоль сгиба';

  @override
  String get sheetStiffenerLength => 'Длина каждой стороны';

  @override
  String get ribbonModify3d => 'Изменить в 3D';

  @override
  String get ribbonRotateAxis => 'Поворот вокруг прямой';

  @override
  String get namedSizes => 'Именованные размеры';

  @override
  String get namedSizesHint =>
      'Размер может быть числом, именем или формулой, например width / 2 - 1.5. Измените его здесь, и всё, что его использует, изменится следом.';

  @override
  String get namedSizesFormula => 'Размер или формула';

  @override
  String get namedSizesValue => 'Значение';

  @override
  String get sheetBendRule => 'Развёртка по';

  @override
  String get sheetOtherBends => 'Другие сгибы';

  @override
  String sheetEditBendTable(int count) {
    return 'Изменить таблицу сгибов ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Сгибов, которых нет в таблице: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Измеренные сгибы для каждой толщины, внутреннего радиуса и угла. Промежуточные радиусы и углы вычисляются.';

  @override
  String get importCsv => 'Импорт CSV…';

  @override
  String get exportCsv => 'Экспорт CSV…';

  @override
  String get sheetBendTableColumns =>
      'Первая строка должна называть столбцы: Thickness, Radius, Angle и K-factor, Allowance или Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Строка $line не описывает сгиб.';
  }

  @override
  String get history3d => 'Детали и история';

  @override
  String get historyFilterHint => 'Фильтр деталей и шагов';

  @override
  String get historyNone => 'В этом чертеже нет 3D-деталей.';

  @override
  String get historyNoMatch => 'Нет подходящих деталей или шагов.';

  @override
  String get historyEditPart => 'Изменить деталь';

  @override
  String get historyHide => 'Скрыть';

  @override
  String get historyShow => 'Показать';

  @override
  String get scanAdd => 'Добавить 3D-скан';

  @override
  String get scanFileType => '3D-сканы';

  @override
  String get ribbonScans => '3D-сканы';

  @override
  String get agents => 'ИИ-агенты (MCP)';

  @override
  String get agentsAllow =>
      'Разрешить агентам на этом компьютере использовать DartCAD';

  @override
  String get agentsAbout =>
      'Подключиться могут только программы на этом компьютере, у которых есть ключ. DartCAD спрашивает вас, прежде чем агент заменит файл.';

  @override
  String get agentsConnect =>
      'Чтобы подключить Claude Code, выполните это один раз в терминале:';

  @override
  String get agentsCopy => 'Копировать команду';

  @override
  String get agentsNewKey => 'Новый ключ';

  @override
  String agentsFailed(String error) {
    return 'Агенты не могут подключиться: $error';
  }

  @override
  String get agentsReplaceTitle => 'Разрешить агенту заменить этот файл?';

  @override
  String agentsReplaceBody(String path) {
    return 'Агент хочет перезаписать $path. Текущее содержимое файла будет потеряно.';
  }

  @override
  String get viewportOtherView => 'Другой вид';

  @override
  String get viewportCurrentView => 'Текущий 3D-вид';

  @override
  String get viewportsFilter => 'Найти видовой экран';

  @override
  String get viewportsNone => 'На этом листе пока нет видовых экранов.';

  @override
  String get viewportsNoMatch => 'Нет подходящих видовых экранов.';

  @override
  String get viewportsOnLayout =>
      'Откройте лист, чтобы увидеть его видовые экраны.';

  @override
  String get viewportShowAll => 'Показать всю модель';

  @override
  String get viewportWorkInside => 'Работать внутри';

  @override
  String get solidSlant => 'Наклон';

  @override
  String get solidSlantDirection => 'Направление наклона';

  @override
  String get solidSmooth => 'Плавные стороны';

  @override
  String get solidSquareStart => 'Перпендикулярно внизу';

  @override
  String get solidSquareEnd => 'Перпендикулярно вверху';

  @override
  String get stepAdd => 'Добавить файл STEP/IGES/SAT';

  @override
  String get stepFileType => 'Файлы STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Блок с таким именем уже есть.';

  @override
  String get blocksFilter => 'Найти блок';

  @override
  String get blocksNoMatch => 'Нет подходящих блоков.';

  @override
  String get blockOptions => 'Параметры блока';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Вставлен в чертёж $count раза',
      many: 'Вставлен в чертёж $count раз',
      few: 'Вставлен в чертёж $count раза',
      one: 'Вставлен в чертёж $count раз',
      zero: 'Не используется в чертеже',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Угол одного сгиба на дугах (°)';

  @override
  String get sheetShellSeam => 'Направление стыка (°)';

  @override
  String get sheetShellOutside => 'Контуры — наружная сторона';

  @override
  String get linksTitle => 'Внешние ссылки';

  @override
  String get linksReload => 'Обновить все';

  @override
  String get linkOpen => 'Открыть файл';

  @override
  String get linkFind => 'Найти файл…';

  @override
  String get linkBind => 'Внедрить в этот чертёж';

  @override
  String get linkChanged => 'Файл изменился';

  @override
  String get linkMissing => 'Файл не найден';

  @override
  String get linkOutside =>
      'В папке, которую ещё не открывали: используйте «Найти файл»';

  @override
  String get linkUnreadable => 'Файл не читается';

  @override
  String linksChanged(String names) {
    return 'Изменились файлы: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Обновлено: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Не загружены файлы ссылок: $names';
  }

  @override
  String get linksShow => 'Показать';

  @override
  String get linkSelf => 'Чертёж не может ссылаться сам на себя.';

  @override
  String get chamferBy => 'Размер по';

  @override
  String get chamferEqual => 'Равные расстояния';

  @override
  String get chamferTwo => 'Два расстояния';

  @override
  String get chamferAngle => 'Расстояние и угол';

  @override
  String get chamferSwap => 'Поменять стороны';

  @override
  String get chamferSecond => 'Второе расстояние';

  @override
  String get toolThread => 'Резьба';

  @override
  String get threadSize => 'Размер резьбы';

  @override
  String get threadPitch => 'Шаг';

  @override
  String get threadWhole => 'По всей длине';

  @override
  String get threadRemove => 'Убрать резьбу';

  @override
  String get devTools => 'Инструменты разработчика';

  @override
  String sheetBody(int number) {
    return 'Присоединённое тело $number';
  }

  @override
  String get threadNone => 'Нет';

  @override
  String get solidPulled => 'Вытянутая грань';

  @override
  String get solidPushed => 'Вдавленная грань';

  @override
  String get cutViewOff => 'Убрать разрез';

  @override
  String get shellRemove => 'Снова заполнить';

  @override
  String get propDensity => 'Плотность (г/см³)';

  @override
  String get propWeight => 'Масса (кг)';

  @override
  String get crashTitle => 'В прошлый раз в DartCAD произошёл сбой';

  @override
  String get crashQuestion =>
      'Отправить отчёт, чтобы помочь устранить проблему? Будут отправлены только эти данные.';

  @override
  String get crashSend => 'Отправить';

  @override
  String get crashDecline => 'Не отправлять';

  @override
  String get crashSent => 'Отчёт о сбое отправлен';

  @override
  String get crashFailure =>
      'Не удалось отправить отчёт. Проверьте подключение и повторите попытку.';

  @override
  String get privacyPolicy => 'Политика конфиденциальности';

  @override
  String get crashWebTitle => 'В прошлый раз в DartCAD произошла ошибка';

  @override
  String get saveAsDwg => 'Сохранить как DWG…';

  @override
  String get dwgCheckFile =>
      'Теперь можно сохранять в DWG. Перед использованием проверьте копию в нужной программе САПР.';

  @override
  String get dwgInUse => 'Этот файл открыт';

  @override
  String get dwgChooseAnother => 'Выбрать другое имя';

  @override
  String get dwgTransparency => 'Объекты и слои, которые потеряют прозрачность';

  @override
  String get dwgClip => 'Границы обрезки';

  @override
  String get dwgLinks => 'Связи между объектами';

  @override
  String get dwgPartEdits => 'В копию войдут не все изменения детали.';

  @override
  String get dwgOtherData =>
      'Данные других программ, которые DartCAD не показывает';

  @override
  String get dwgCopyTitle => 'Сохранить копию в DWG?';

  @override
  String get dwgNearestColor =>
      'Цвета, заменённые ближайшим из 255 стандартных цветов';

  @override
  String get dwgRenamed => 'Переименованные элементы';

  @override
  String get dwgViewportLayers => 'Настройки слоёв видового экрана';

  @override
  String get dwgSolidEdges => '3D-тела, от которых останутся только рёбра';

  @override
  String get dwgSolidFaces => 'Грани 3D-тел';

  @override
  String dwgCheckLinks(String names) {
    return 'Не удалось проверить пути к этим ссылкам в копии\n$names';
  }
}
