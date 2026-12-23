// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class DartCadViewerLocalizationsRu extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get cancel => 'Отмена';

  @override
  String get create => 'Создать';

  @override
  String get clear => 'Очистить';

  @override
  String get layersTitle => 'Слои';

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
  String get newLayer => 'Новый слой';

  @override
  String get layersShowAll => 'Все';

  @override
  String get layersShowNone => 'Ни одного';

  @override
  String get layersFilterHint => 'Фильтр слоёв';

  @override
  String get noLayers => 'Нет слоёв';

  @override
  String get noLayersMatch => 'Нет подходящих слоёв';

  @override
  String get layerNameLabel => 'Имя';

  @override
  String get layerNameEmpty => 'Введите имя';

  @override
  String get layerNameTaken => 'Слой с таким именем уже есть';

  @override
  String get currentLayerTooltip => 'Текущий слой: сюда попадают новые объекты';

  @override
  String get lockedLayerTooltip => 'Блокирован: выбор невозможен';

  @override
  String get showOnlyThisLayer => 'Показать только этот слой';

  @override
  String get makeLayerCurrent => 'Сделать текущим';

  @override
  String get lockLayer => 'Блокировать';

  @override
  String get unlockLayer => 'Разблокировать';

  @override
  String get layerColor => 'Цвет';

  @override
  String get layerOptions => 'Параметры слоя';

  @override
  String get undoLayerColor => 'Цвет слоя';

  @override
  String get undoLockLayer => 'Блокировка слоя';

  @override
  String get undoUnlockLayer => 'Разблокировка слоя';

  @override
  String get freezeLayer => 'Заморозить';

  @override
  String get thawLayer => 'Разморозить';

  @override
  String get renameLayer => 'Переименовать';

  @override
  String get deleteLayer => 'Удалить';

  @override
  String get deleteLayerBlocked =>
      'Слой 0, текущий слой и используемые слои нельзя удалить';

  @override
  String get frozenLayerTooltip =>
      'Заморожен: скрыт вместе с размещёнными на нём блоками';

  @override
  String get undoFreezeLayer => 'Замораживание слоя';

  @override
  String get undoThawLayer => 'Размораживание слоя';

  @override
  String get undoRenameLayer => 'Переименование слоя';

  @override
  String get undoDeleteLayer => 'Удаление слоя';

  @override
  String get undoLayerVisibility => 'Видимость слоёв';

  @override
  String get colorByLayer => 'ПОСЛОЮ';

  @override
  String get colorByBlock => 'ПОБЛОКУ';

  @override
  String get colorRed => 'Красный';

  @override
  String get colorYellow => 'Жёлтый';

  @override
  String get colorGreen => 'Зелёный';

  @override
  String get colorCyan => 'Голубой';

  @override
  String get colorBlue => 'Синий';

  @override
  String get colorMagenta => 'Фиолетовый';

  @override
  String get colorWhite => 'Белый';

  @override
  String get colorGray => 'Серый';

  @override
  String get colorLightGray => 'Светло-серый';

  @override
  String get linetypeContinuous => 'Сплошная';

  @override
  String get lineweightDefault => 'По умолчанию';

  @override
  String get modelSpace => 'Модель';

  @override
  String blockSpace(String name) {
    return 'Блок: $name';
  }

  @override
  String get formatUnknown => 'Неизвестно';

  @override
  String get osnapEndpoint => 'Конточка';

  @override
  String get osnapMidpoint => 'Середина';

  @override
  String get osnapCenter => 'Центр';

  @override
  String get osnapQuadrant => 'Квадрант';

  @override
  String get osnapNode => 'Узел';

  @override
  String get osnapInsertion => 'Точка вставки';

  @override
  String get osnapIntersection => 'Пересечение';

  @override
  String get osnapPerpendicular => 'Нормаль';

  @override
  String get osnapNearest => 'Ближайшая';

  @override
  String polarReadout(String angle) {
    return 'Полярный $angle°';
  }

  @override
  String get entityLine => 'Отрезок';

  @override
  String get entityPoint => 'Точка';

  @override
  String get entityCircle => 'Круг';

  @override
  String get entityArc => 'Дуга';

  @override
  String get entityEllipse => 'Эллипс';

  @override
  String get entityPolyline => 'Полилиния';

  @override
  String get entity3dPolyline => '3D полилиния';

  @override
  String get entitySolid => 'Фигура';

  @override
  String get entity3dFace => '3D грань';

  @override
  String get entitySpline => 'Сплайн';

  @override
  String get entityText => 'Текст';

  @override
  String get entityMText => 'МТекст';

  @override
  String get entityDimension => 'Размер';

  @override
  String get entityBlockReference => 'Вхождение блока';

  @override
  String get entityViewport => 'Видовой экран';

  @override
  String get entityHatch => 'Штриховка';

  @override
  String get entityLeader => 'Выноска';

  @override
  String get entityImage => 'Изображение';

  @override
  String get entityWipeout => 'Маскировка';

  @override
  String get entityMultiline => 'Мультилиния';

  @override
  String get entityConstructionLine => 'Вспомогательная прямая';

  @override
  String get entityRay => 'Луч';

  @override
  String get entityTolerance => 'Допуск';

  @override
  String get entityAttributeDefinition => 'Определение атрибута';

  @override
  String get commandLine => 'Отрезок';

  @override
  String get commandPolyline => 'Полилиния';

  @override
  String get commandCircle => 'Круг';

  @override
  String get commandArc => 'Дуга';

  @override
  String get commandRectangle => 'Прямоугольник';

  @override
  String get commandText => 'Текст';

  @override
  String get commandAttribute => 'Атрибут';

  @override
  String get commandBlock => 'Блок';

  @override
  String get commandInsert => 'Вставить блок';

  @override
  String get commandEditBlock => 'Редактировать блок';

  @override
  String get commandUpdateAttributes => 'Обновить атрибуты';

  @override
  String get commandPoint => 'Точка';

  @override
  String get commandPolygon => 'Многоугольник';

  @override
  String get commandDimension => 'Размер';

  @override
  String get commandHatch => 'Штриховка';

  @override
  String get commandMove => 'Перенести';

  @override
  String get commandCut => 'Вырезать';

  @override
  String get commandCopyBase => 'Копировать с базовой точкой';

  @override
  String get commandPaste => 'Вставить';

  @override
  String get commandPasteOriginal => 'Вставить с исходными координатами';

  @override
  String get keywordOriginal => 'Исходное место';

  @override
  String get noteClipboardEmpty => 'Ничего не скопировано';

  @override
  String get helpCopyclip => 'Копирование объектов в буфер обмена';

  @override
  String get helpCutclip => 'Перемещение объектов в буфер обмена';

  @override
  String get helpCopybase =>
      'Копирование объектов в буфер обмена с базовой точкой';

  @override
  String get helpPasteclip => 'Вставка скопированного у указателя';

  @override
  String get helpPasteorig => 'Вставка скопированного на исходное место';

  @override
  String get commandCopy => 'Копировать';

  @override
  String get commandRotate => 'Повернуть';

  @override
  String get commandScale => 'Масштаб';

  @override
  String get commandMirror => 'Зеркало';

  @override
  String get commandOffset => 'Подобие';

  @override
  String get commandStretch => 'Растянуть';

  @override
  String get commandTrim => 'Обрезать';

  @override
  String get commandExtend => 'Удлинить';

  @override
  String get commandFillet => 'Сопряжение';

  @override
  String get commandChamfer => 'Фаска';

  @override
  String get commandBreak => 'Разрыв';

  @override
  String get commandArray => 'Массив';

  @override
  String get commandJoin => 'Соединить';

  @override
  String get commandExplode => 'Расчленить';

  @override
  String get commandMatchProperties => 'Копирование свойств';

  @override
  String get commandErase => 'Стереть';

  @override
  String get helpLine => 'Рисование отрезков';

  @override
  String get helpPline => 'Рисование полилинии';

  @override
  String get helpCircle => 'Круг по центру и радиусу';

  @override
  String get helpArc => 'Дуга по трём точкам';

  @override
  String get helpRectang => 'Прямоугольник по двум углам';

  @override
  String get helpEllipse => 'Эллипс по осям';

  @override
  String get helpPolygon => 'Правильный многоугольник по центру или стороне';

  @override
  String get helpText => 'Однострочный текст';

  @override
  String get helpMtext => 'Многострочный текст с переносом в рамке';

  @override
  String get helpPoint => 'Точка';

  @override
  String get helpAttdef => 'Текст со своим значением в каждом вхождении блока';

  @override
  String get helpBlock =>
      'Создать блок из объектов, чтобы вставлять его многократно';

  @override
  String get helpInsert => 'Вставить блок';

  @override
  String get helpBedit => 'Изменить блок везде, где он вставлен';

  @override
  String get helpBclose => 'Выйти из редактируемого блока';

  @override
  String get helpAttsync => 'Дать вставленным блокам текущие атрибуты их блока';

  @override
  String get helpDimlinear => 'Горизонтальный или вертикальный размер';

  @override
  String get helpDimaligned => 'Размер, параллельный двум точкам';

  @override
  String get helpHatch => 'Заполнить область или замкнутые объекты';

  @override
  String get helpStretch => 'Растянуть точки внутри секущей рамки';

  @override
  String get helpMatchprop => 'Копирование свойств одного объекта на другие';

  @override
  String get helpJoin => 'Соединить смежные отрезки, дуги и полилинии';

  @override
  String get helpMove => 'Перенос объектов';

  @override
  String get helpCopy => 'Копирование объектов';

  @override
  String get helpRotate => 'Поворот объектов';

  @override
  String get helpScale => 'Масштабирование объектов';

  @override
  String get helpMirror => 'Зеркальное отражение объектов';

  @override
  String get helpOffset => 'Подобие отрезков, кругов, дуг и полилиний';

  @override
  String get helpTrim => 'Обрезка объектов по пересечениям';

  @override
  String get helpExtend =>
      'Удлинение отрезков, дуг и полилиний до ближайшей границы';

  @override
  String get helpFillet =>
      'Скруглить или заострить угол между отрезками, дугами, кругами или сегментами полилинии';

  @override
  String get helpChamfer => 'Снять фаску на углу между двумя отрезками';

  @override
  String get helpBreak => 'Удалить часть объекта или разделить его';

  @override
  String get helpExplode => 'Расчленение блоков и полилиний на части';

  @override
  String get helpArray => 'Копирование объектов по строкам и столбцам';

  @override
  String get helpArraypolar => 'Копирование объектов вокруг центра';

  @override
  String get helpErase => 'Удаление объектов';

  @override
  String get helpUndo => 'Отменить последнее изменение';

  @override
  String get helpRedo => 'Повторить';

  @override
  String get helpZoom => 'Показать до границ или рамкой';

  @override
  String get helpDist => 'Измерить расстояние';

  @override
  String get promptFirstPoint => 'Первая точка';

  @override
  String get promptNextPoint => 'Следующая точка';

  @override
  String get promptStartPoint => 'Начальная точка';

  @override
  String get promptCenterPoint => 'Центр круга';

  @override
  String get promptRadius =>
      'Радиус круга (введите значение или укажите точку)';

  @override
  String get promptArcStart => 'Начальная точка дуги';

  @override
  String get promptArcSecond => 'Вторая точка дуги';

  @override
  String get promptArcEnd => 'Конечная точка дуги';

  @override
  String get promptFirstCorner => 'Первый угол';

  @override
  String get promptOtherCorner => 'Второй угол (или @ширина,высота)';

  @override
  String get promptEllipseAxisStart => 'Конечная точка оси';

  @override
  String get promptEllipseAxisEnd => 'Вторая конечная точка оси';

  @override
  String get promptEllipseCenter => 'Центр эллипса';

  @override
  String get promptEllipseOther => 'Расстояние до другой оси';

  @override
  String promptPolygonSides(String count) {
    return 'Число сторон <$count>';
  }

  @override
  String get promptPolygonCenter => 'Центр многоугольника';

  @override
  String get promptPolygonFit =>
      'Вписанный в круг или описанный вокруг него? <Вписанный>';

  @override
  String get promptPolygonEdgeStart => 'Первая конечная точка стороны';

  @override
  String get promptPolygonEdgeEnd => 'Вторая конечная точка стороны';

  @override
  String get promptPoint => 'Укажите точку';

  @override
  String get promptTextStart => 'Начальная точка текста';

  @override
  String promptTextHeight(String height) {
    return 'Высота <$height>';
  }

  @override
  String get promptTextRotation => 'Угол поворота текста <0>';

  @override
  String promptTextStyle(String name) {
    return 'Введите имя текстового стиля <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Нет текстового стиля с именем $name';
  }

  @override
  String get promptEnterText => 'Введите текст';

  @override
  String get promptAttributeTag => 'Введите тег атрибута (имя без пробелов)';

  @override
  String get promptAttributeQuestion =>
      'Введите вопрос, который задаётся при вставке блока, или нажмите Enter, если он не нужен';

  @override
  String get promptAttributeDefault =>
      'Введите значение по умолчанию или нажмите Enter, если его нет';

  @override
  String get promptBlockName => 'Введите имя блока';

  @override
  String promptRedefineBlock(String name) {
    return 'Блок \"$name\" уже существует. Заменить его везде? <Нет>';
  }

  @override
  String get promptInsertName => 'Введите имя вставляемого блока';

  @override
  String get promptEditBlock => 'Введите имя редактируемого блока';

  @override
  String get promptSyncBlock =>
      'Введите имя блока, вхождения которого нужно обновить';

  @override
  String get promptInsertionPoint => 'Укажите точку вставки';

  @override
  String get promptMtextCorner => 'Противоположный угол (или введите ширину)';

  @override
  String get promptMtextNext => 'Введите следующую строку (Enter — завершить)';

  @override
  String get promptSelectObjects => 'Выберите объекты';

  @override
  String get promptBasePoint => 'Базовая точка';

  @override
  String get promptSecondPoint => 'Вторая точка';

  @override
  String get promptSecondPointOrEnter => 'Вторая точка (Enter — завершить)';

  @override
  String get promptRotationAngle => 'Угол поворота';

  @override
  String get promptScaleFactor => 'Масштаб';

  @override
  String get promptMirrorFirst => 'Первая точка оси отражения';

  @override
  String get promptMirrorSecond => 'Вторая точка оси отражения';

  @override
  String get promptEraseSource => 'Удалить исходные объекты? <Нет>';

  @override
  String get promptOffsetDistance => 'Расстояние смещения';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Расстояние смещения <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Выберите объект для смещения (Enter — завершить)';

  @override
  String get promptOffsetSide => 'Укажите точку, определяющую сторону смещения';

  @override
  String get promptTrimSelect =>
      'Выберите обрезаемый объект (Enter — завершить)';

  @override
  String get promptExtendSelect =>
      'Выберите удлиняемый объект (Enter — завершить)';

  @override
  String promptFilletRadius(String radius) {
    return 'Радиус сопряжения <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Выберите первый объект (радиус $radius)';
  }

  @override
  String get promptFilletSecond => 'Выберите второй объект';

  @override
  String get promptChamferSecond => 'Выберите второй отрезок';

  @override
  String promptChamferDistance1(String distance) {
    return 'Первая длина фаски <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Вторая длина фаски <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Выберите первый отрезок (длины $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Выберите объект для разрыва';

  @override
  String get promptBreakFirst => 'Первая точка разрыва';

  @override
  String get promptBreakSecond =>
      'Вторая точка разрыва (@ — разделить без зазора)';

  @override
  String get promptArrayRows => 'Число строк <1>';

  @override
  String get promptArrayColumns => 'Число столбцов <4>';

  @override
  String get promptArrayRowGap => 'Расстояние между строками';

  @override
  String get promptArrayColumnGap => 'Расстояние между столбцами';

  @override
  String get promptPolarCenter => 'Центр массива';

  @override
  String get promptPolarCount => 'Число элементов <6>';

  @override
  String get promptPolarAngle => 'Угол заполнения <360>';

  @override
  String get promptDimFirst => 'Начало первой выносной линии';

  @override
  String get promptDimSecond => 'Начало второй выносной линии';

  @override
  String get promptDimLocation => 'Положение размерной линии';

  @override
  String promptHatchPick(String pattern) {
    return 'Щёлкните внутри области для штриховки ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Выберите замкнутые контуры, Enter — штриховать ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Первый угол секущей рамки';

  @override
  String get promptStretchOpposite => 'Противоположный угол';

  @override
  String get promptMatchSource => 'Выберите исходный объект';

  @override
  String get promptMatchDestination =>
      'Выберите целевые объекты (Enter — завершить)';

  @override
  String get keywordClose => 'Замкнуть';

  @override
  String get keywordUndo => 'Отменить';

  @override
  String get keywordYes => 'Да';

  @override
  String get keywordNo => 'Нет';

  @override
  String get keywordRadius => 'Радиус';

  @override
  String get keywordCenter => 'Центр';

  @override
  String get keywordEdge => 'Сторона';

  @override
  String get keywordInscribed => 'Вписанный';

  @override
  String get keywordCircumscribed => 'Описанный';

  @override
  String get keywordHeight => 'Высота';

  @override
  String get keywordDistance => 'Длина';

  @override
  String get keywordFirst => 'Первая точка';

  @override
  String get keywordSolid => 'Сплошная';

  @override
  String get keywordLines => 'Линии';

  @override
  String get keywordCross => 'Сетка';

  @override
  String get noteOffsetNothing =>
      'На таком расстоянии от объекта ничего не остаётся.';

  @override
  String get noteNoBoundary => 'В этом направлении нет границы.';

  @override
  String get noteNoCuttingEdge => 'Объект не пересекает режущую кромку.';

  @override
  String get noteFilletUnsupported =>
      'FILLET работает с отрезками, дугами, кругами и 2D-полилиниями.';

  @override
  String get noteFilletFailed =>
      'Сопряжение с таким радиусом здесь не помещается.';

  @override
  String get noteChamferFailed =>
      'Отрезки параллельны или слишком коротки для этих длин.';

  @override
  String get noteBreakUnsupported =>
      'BREAK работает с отрезками, дугами, кругами, эллипсами и полилиниями.';

  @override
  String get noteBreakFailed => 'Между этими точками нечего разрывать.';

  @override
  String get noteNothingExplodes =>
      'В наборе нет объектов, которые можно расчленить.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не удалось расчленить $countString объекта.',
      many: 'Не удалось расчленить $countString объектов.',
      few: 'Не удалось расчленить $countString объекта.',
      one: 'Не удалось расчленить $countString объект.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Выбранные объекты не ограничивают замкнутую область.';

  @override
  String get noteHatchNoArea => 'Вокруг этой точки нет замкнутой области.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Разрывов в контуре: $countString. Самый широкий: $size в точке $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'В наборе нет объектов, соединённых концами.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString объекта соединены в полилинию.',
      many: '$countString объектов соединены в полилинию.',
      few: '$countString объекта соединены в полилинию.',
      one: '$countString объект соединён в полилинию.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Это имя нельзя дать блоку.';

  @override
  String noteBlockInItself(String name) {
    return 'Блок \"$name\" не может содержать сам себя.';
  }

  @override
  String get noteNoBlocks =>
      'В этом чертеже нет блоков. Создайте блок командой BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Блока \"$name\" нет.';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Обновлено $countString вхождения блока.',
      many: 'Обновлено $countString вхождений блока.',
      few: 'Обновлено $countString вхождения блока.',
      one: 'Обновлено $countString вхождение блока.',
      zero: 'Обновлять нечего.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Команда: $name';
  }

  @override
  String get historyCancel => '*Прервано*';

  @override
  String historyUndid(String label) {
    return 'Отменено: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Неизвестная команда «$name».';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Недопустимый ввод «$input».';
  }

  @override
  String get undoEdit => 'Редактирование';

  @override
  String get undoAdd => 'Добавление';

  @override
  String get undoProperties => 'Свойства';

  @override
  String get undoGripEdit => 'Редактирование ручками';

  @override
  String get promptAreaObject => 'Выберите замкнутый объект';

  @override
  String get keywordObject => 'Объект';

  @override
  String noteArea(String area, String perimeter) {
    return 'Площадь $area, периметр $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Общая площадь $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Этот объект не замкнут, поэтому у него нет площади.';

  @override
  String get helpArea => 'Измерить площадь и периметр';

  @override
  String get helpFind => 'Найти текст в чертеже';

  @override
  String get findHint => 'Найти текст';

  @override
  String get findNoMatches => 'Нет совпадений';

  @override
  String get findPrevious => 'Предыдущее совпадение (Shift+Enter)';

  @override
  String get findNext => 'Следующее совпадение (Enter)';

  @override
  String get findClose => 'Закрыть (Esc)';

  @override
  String get keywordAngle => 'Угол';

  @override
  String get keywordDiameter => 'Диаметр';

  @override
  String get keywordDirection => 'Направление';

  @override
  String get keywordHalfwidth => 'Полуширина';

  @override
  String get keywordLength => 'Длина';

  @override
  String get keywordPoints => 'Точки';

  @override
  String get keywordReference => 'Опорный';

  @override
  String get keywordSecond => 'Вторая точка';

  @override
  String get keywordWidth => 'Ширина';

  @override
  String get promptCircleFirst => 'Первая точка круга';

  @override
  String get promptCircleSecond => 'Вторая точка круга';

  @override
  String get promptCircleThird => 'Третья точка круга';

  @override
  String get promptDiameter =>
      'Диаметр круга (введите значение или укажите точку)';

  @override
  String get promptDiameterFirst => 'Первая конечная точка диаметра';

  @override
  String get promptDiameterSecond => 'Вторая конечная точка диаметра';

  @override
  String promptWidthStart(String width) {
    return 'Начальная ширина <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Конечная ширина <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Начальная полуширина <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Конечная полуширина <$width>';
  }

  @override
  String get promptSegmentLength => 'Длина сегмента';

  @override
  String get promptArcAngle => 'Центральный угол';

  @override
  String get promptArcRadius => 'Радиус дуги';

  @override
  String get promptArcDirection => 'Начальное направление дуги';

  @override
  String get promptChordLength => 'Длина хорды';

  @override
  String get promptChordDirection => 'Направление хорды';

  @override
  String get promptReferenceAngle => 'Опорный угол <0>';

  @override
  String get promptReferenceLength => 'Опорная длина <1>';

  @override
  String get promptNewAngle => 'Новый угол';

  @override
  String get promptNewLength => 'Новая длина';

  @override
  String notePolylineWidth(String width) {
    return 'Текущая ширина линии: $width';
  }

  @override
  String get keywordAll => 'Все';

  @override
  String get keywordLast => 'Последний';

  @override
  String get keywordPrevious => 'Предыдущий';

  @override
  String get keywordExtents => 'Границы';

  @override
  String get promptZoom => 'Обведите рамку или введите масштаб, например 2x';

  @override
  String get keywordFence => 'Линия';

  @override
  String get keywordBase => 'Базовая точка';

  @override
  String get keywordExit => 'Выход';

  @override
  String get promptStretchPoint => 'Точка растягивания';

  @override
  String get promptRemoveObjects => 'Выберите объекты для исключения из набора';

  @override
  String get commandLengthen => 'Увеличить';

  @override
  String get commandDivide => 'Поделить';

  @override
  String get commandMeasure => 'Разметить';

  @override
  String get commandAlign => 'Выровнять';

  @override
  String get helpLengthen => 'Изменить длину отрезков, дуг и полилиний';

  @override
  String get helpDivide => 'Расставить точки между равными частями объекта';

  @override
  String get helpMeasure =>
      'Расставить точки через равные расстояния вдоль объекта';

  @override
  String get helpAlign =>
      'Переместить и повернуть объекты, совместив их с точками';

  @override
  String get keywordDelta => 'Дельта';

  @override
  String get keywordDynamic => 'Динамика';

  @override
  String get keywordPercent => 'Процент';

  @override
  String get keywordTotal => 'Всего';

  @override
  String get promptLengthenFirst =>
      'Выберите способ изменения длины или объект, чтобы узнать её';

  @override
  String get promptLengthenSelect =>
      'Выберите изменяемый объект (Enter для завершения)';

  @override
  String get promptLengthenEnd => 'Новая конечная точка';

  @override
  String get promptLengthenDelta => 'Приращение длины';

  @override
  String get promptLengthenDeltaAngle => 'Приращение угла';

  @override
  String get promptLengthenPercent => 'Процент от текущей длины';

  @override
  String get promptLengthenTotal => 'Полная длина';

  @override
  String get promptLengthenTotalAngle => 'Полный угол';

  @override
  String noteLength(String length) {
    return 'Длина $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Длина $length, центральный угол $angle';
  }

  @override
  String get noteLengthenFailed => 'Объект не может иметь такую длину';

  @override
  String get noteLengthenUnsupported =>
      'Удлинять можно только отрезки, дуги и разомкнутые полилинии';

  @override
  String get noteLengthenArcsOnly => 'По углу можно удлинять только дуги';

  @override
  String get promptDivideSelect => 'Выберите объект для деления';

  @override
  String get promptDivideCount => 'Число сегментов';

  @override
  String get promptMeasureSelect => 'Выберите объект для разметки';

  @override
  String get promptMeasureStep => 'Длина сегмента';

  @override
  String get noteDivideUnsupported =>
      'Вдоль этого объекта нельзя расставить точки';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Добавлено точек: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Первая исходная точка';

  @override
  String get promptAlignTo1 => 'Первая целевая точка';

  @override
  String get promptAlignFrom2 =>
      'Вторая исходная точка (Enter, чтобы только переместить)';

  @override
  String get promptAlignTo2 => 'Вторая целевая точка';

  @override
  String get promptAlignFrom3 =>
      'Третья исходная точка (Enter для продолжения)';

  @override
  String get promptAlignTo3 => 'Третья целевая точка';

  @override
  String get promptAlignScale =>
      'Масштабировать объекты по точкам выравнивания? <Нет>';

  @override
  String get helpMview => 'Показать модель на листе в видовом экране';

  @override
  String get keywordFit => 'Вписать';

  @override
  String get noteViewportOnLayout =>
      'Видовые экраны создаются на листе. Сначала откройте лист.';

  @override
  String get commandSelectSimilar => 'Выбрать подобные';

  @override
  String get commandIsolateObjects => 'Изолировать объекты';

  @override
  String get commandHideObjects => 'Скрыть объекты';

  @override
  String get commandShowHidden => 'Показать скрытые объекты';

  @override
  String get helpSelectSimilar => 'Выбрать объекты, подобные указанным';

  @override
  String get helpIsolateObjects => 'Скрыть всё, кроме указанных объектов';

  @override
  String get helpLayiso => 'Показать только слои указанных объектов';

  @override
  String get helpLayuniso => 'Вернуть слои, скрытые или заблокированные LAYISO';

  @override
  String get helpLayoff => 'Отключить слои указанных объектов';

  @override
  String get keywordSettings => 'Настройки';

  @override
  String get keywordOff => 'Отключить';

  @override
  String promptSimilarBy(String properties) {
    return 'Тот же тип и: $properties';
  }

  @override
  String get promptLayisoOthers => 'Другие слои';

  @override
  String get noteNothingHidden => 'Скрытых объектов нет';

  @override
  String get noteNoIsolatedLayers => 'Нет слоёв для возврата';

  @override
  String get keywordLayer => 'Слой';

  @override
  String get keywordColor => 'Цвет';

  @override
  String get keywordLinetype => 'Тип линий';

  @override
  String get keywordLineweight => 'Вес линий';

  @override
  String get keywordName => 'Имя';

  @override
  String get keywordLock => 'Блокировать';

  @override
  String get commandDonut => 'Кольцо';

  @override
  String get helpSpline => 'Гладкая кривая через точки';

  @override
  String get helpXline => 'Вспомогательная прямая без концов';

  @override
  String get helpRay => 'Линия от точки без конца';

  @override
  String get helpDonut => 'Закрашенное кольцо или круг';

  @override
  String get helpList => 'Показать слой, положение и размер объектов';

  @override
  String get helpId => 'Показать координаты точки';

  @override
  String get helpCal => 'Вычислить выражение';

  @override
  String get promptExpression => 'Введите выражение';

  @override
  String get keywordHorizontal => 'Горизонтальная';

  @override
  String get keywordVertical => 'Вертикальная';

  @override
  String get keywordBisect => 'Биссектриса';

  @override
  String get keywordThrough => 'Через точку';

  @override
  String get keywordMethod => 'Метод';

  @override
  String get keywordFitPoints => 'Определяющие';

  @override
  String get keywordControl => 'Управляющие';

  @override
  String get promptThroughPoint => 'Точка, через которую проходит линия';

  @override
  String get promptXlineAngle => 'Угол прямой <0>';

  @override
  String get promptSelectLine => 'Выберите прямую линию';

  @override
  String get promptAngleVertex => 'Вершина угла';

  @override
  String get promptAngleStart => 'Начальная точка угла';

  @override
  String get promptAngleEnd => 'Конечная точка угла';

  @override
  String get promptOffsetOrThrough => 'Расстояние смещения <Через точку>';

  @override
  String get noteNotALine => 'Этот объект не прямая линия';

  @override
  String get promptSplineMethod =>
      'Строить через определяющие точки или по управляющим вершинам?';

  @override
  String get promptFirstControlPoint => 'Первая управляющая вершина';

  @override
  String get promptNextControlPoint => 'Следующая управляющая вершина';

  @override
  String get promptStartTangent =>
      'Касательная в начале (Enter: естественный конец)';

  @override
  String get promptEndTangent =>
      'Касательная в конце (Enter: естественный конец)';

  @override
  String promptDonutInner(String diameter) {
    return 'Внутренний диаметр <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Внешний диаметр <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Центр кольца (Enter для завершения)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Объектов: $countString, общая длина $length';
  }

  @override
  String get helpDimradius => 'Радиус круга или дуги';

  @override
  String get helpDimdiameter => 'Диаметр круга или дуги';

  @override
  String get helpDimangular => 'Угол между отрезками, дуги или при вершине';

  @override
  String get helpDimordinate => 'Координата X или Y точки';

  @override
  String get helpDimcontinue => 'Размерная цепь от последнего размера';

  @override
  String get helpDimbaseline => 'Размеры от того же начала, что и последний';

  @override
  String get keywordAligned => 'Параллельный';

  @override
  String get keywordAngular => 'Угловой';

  @override
  String get keywordOrdinate => 'Ординатный';

  @override
  String get keywordContinue => 'Продолжить';

  @override
  String get keywordBaseline => 'Базовый';

  @override
  String get keywordSelect => 'Выбрать';

  @override
  String get keywordXdatum => 'Координата X';

  @override
  String get keywordYdatum => 'Координата Y';

  @override
  String get promptDimArc => 'Выберите дугу или круг';

  @override
  String get promptDimAngle =>
      'Выберите дугу, круг или отрезок (Enter, чтобы указать вершину)';

  @override
  String get promptDimSecondLine => 'Выберите второй отрезок';

  @override
  String get promptDimVertex => 'Вершина угла';

  @override
  String get promptDimAngleFirst => 'Первая конечная точка угла';

  @override
  String get promptDimAngleSecond => 'Вторая конечная точка угла';

  @override
  String get promptDimArcLocation => 'Положение размерной дуги';

  @override
  String get promptDimFeature => 'Укажите измеряемую точку';

  @override
  String get promptDimLeaderEnd => 'Конечная точка выноски';

  @override
  String get promptDimSelect =>
      'Выберите продолжаемый размер рядом с нужным концом';

  @override
  String get noteDimArc => 'Выберите дугу или круг.';

  @override
  String get noteDimAngle => 'Выберите дугу, круг или отрезок.';

  @override
  String get noteDimLine => 'Выберите отрезок.';

  @override
  String get noteDimParallel => 'Эти отрезки параллельны, угла между ними нет.';

  @override
  String get noteDimNone => 'Пока нет размера, который можно продолжить.';

  @override
  String get noteDimContinue => 'Размеры радиуса и диаметра продолжить нельзя.';

  @override
  String get commandPedit => 'Редактировать полилинию';

  @override
  String get helpPedit =>
      'Изменить полилинию: соединение, ширина, вершины, кривые';

  @override
  String get keywordOpen => 'Разомкнуть';

  @override
  String get keywordDecurve => 'Выпрямить';

  @override
  String get keywordReverse => 'Обратить';

  @override
  String get keywordAddVertex => 'Добавить вершину';

  @override
  String get keywordRemoveVertex => 'Удалить вершину';

  @override
  String get keywordMultiple => 'Несколько';

  @override
  String get promptPedit => 'Выберите полилинию, отрезок или дугу';

  @override
  String get promptPeditOption =>
      'Выберите, что изменить (Enter для завершения)';

  @override
  String get promptPeditWidth => 'Новая ширина всех сегментов';

  @override
  String get promptAddVertex =>
      'Щёлкните полилинию там, где нужна вершина (Enter, когда закончите)';

  @override
  String get promptPlaceVertex => 'Положение новой вершины';

  @override
  String get promptRemoveVertex =>
      'Щёлкните вершину, чтобы удалить её (Enter, когда закончите)';

  @override
  String get notePeditUnsupported =>
      'Так можно изменять только полилинии, отрезки и дуги';

  @override
  String get notePeditNoCurve => 'Для кривой нужно не меньше трёх точек';

  @override
  String get noteVertexNeeded => 'Полилинии нужны оставшиеся вершины';

  @override
  String get osnapTangent => 'Касательная';

  @override
  String get osnapNone => 'Нет';

  @override
  String noteNoSnap(String snap) {
    return 'Здесь не найдено: $snap';
  }

  @override
  String get noteHeightIgnored => 'Значение Z не учтено';

  @override
  String get helpMspace => 'Работать с моделью в видовом экране листа';

  @override
  String get helpPspace => 'Вернуться из видового экрана на лист';

  @override
  String get noteNoViewport =>
      'На этом листе нет видового экрана для работы. Создайте его командой MVIEW.';

  @override
  String get freezeInViewport => 'Заморозить в этом видовом экране';

  @override
  String get thawInViewport => 'Разморозить в этом видовом экране';

  @override
  String get keywordStyle => 'Стиль';

  @override
  String get newLayout => 'Новый лист';

  @override
  String get copyLayout => 'Копировать лист';

  @override
  String get renameLayout => 'Переименовать лист';

  @override
  String get deleteLayout => 'Удалить лист';

  @override
  String get pageSetup => 'Параметры страницы';

  @override
  String get layoutMenu => 'Параметры листа';

  @override
  String get layoutNameTaken => 'Лист с таким именем уже есть';

  @override
  String get layoutNameInvalid =>
      'Имя не может быть длиннее 255 символов и содержать < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Облако пометки';

  @override
  String get commandOverkill => 'Удалить дубликаты';

  @override
  String get commandPurge => 'Очистить';

  @override
  String get helpCloud => 'Облако пометки вокруг изменения';

  @override
  String get helpOverkill => 'Удалить повторяющиеся и перекрывающиеся объекты';

  @override
  String get helpPurge => 'Удалить неиспользуемые блоки, слои и стили';

  @override
  String get keywordArcLength => 'Длина дуги';

  @override
  String get keywordRectangular => 'Прямоугольное';

  @override
  String get keywordPolygonal => 'Многоугольное';

  @override
  String get keywordBlocks => 'Блоки';

  @override
  String get keywordLayers => 'Слои';

  @override
  String get keywordLinetypes => 'Типы линий';

  @override
  String get keywordTextStyles => 'Текстовые стили';

  @override
  String get keywordDimStyles => 'Размерные стили';

  @override
  String promptCloudArc(String length) {
    return 'Длина дуги <$length>';
  }

  @override
  String get promptCloudObject => 'Выберите объект, который станет облаком';

  @override
  String get promptPurge => 'Выберите, что удалить (Enter для завершения)';

  @override
  String get noteCloudUnsupported => 'Этот объект нельзя превратить в облако';

  @override
  String get noteNoDuplicates =>
      'Повторяющихся или перекрывающихся объектов нет';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Удалено дубликатов: $duplicatesString, объединено с другими: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Нет ничего неиспользуемого';

  @override
  String noteUnused(String list) {
    return 'Не используется: $list';
  }

  @override
  String notePurged(String list) {
    return 'Удалено: $list';
  }

  @override
  String get promptBlocksAlong => 'Повернуть блоки вдоль объекта? <Да>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Добавлено блоков: $countString';
  }

  @override
  String get commandClipViewport => 'Подрезать видовой экран';

  @override
  String get helpVpclip => 'Подрезать видовой экран по другой форме';

  @override
  String get promptViewport => 'Выберите видовой экран';

  @override
  String get promptViewportShape =>
      'Выберите замкнутый объект для границы видового экрана';

  @override
  String get noteViewportShape =>
      'Видовой экран можно подрезать по замкнутой полилинии, окружности, эллипсу или замкнутому сплайну, лежащим в плоскости листа.';

  @override
  String get keywordDelete => 'Удалить';

  @override
  String get promptLeaderStart => 'Точка, на которую указывает стрелка';

  @override
  String get promptLeaderNext => 'Следующая точка (Enter — ввести примечание)';

  @override
  String get promptLeaderText => 'Введите примечание (Enter — без него)';

  @override
  String get helpLeader => 'Стрелка с примечанием';

  @override
  String get promptPolyline2d => 'Выберите 2D-полилинию';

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

    return 'Изменено углов: $doneString, оставлено без изменений: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER работает с отрезками и с двумя сегментами одной 2D-полилинии.';

  @override
  String get keywordArea => 'Площадь';

  @override
  String get keywordDimensions => 'Размеры';

  @override
  String promptLineWidth(String width) {
    return 'Ширина линии <$width>';
  }

  @override
  String get promptRectArea => 'Введите площадь прямоугольника';

  @override
  String get promptRectWidth => 'Ширина прямоугольника';

  @override
  String get promptRectHeight => 'Высота прямоугольника';

  @override
  String get promptRectSide =>
      'Щёлкните с той стороны от угла, где будет прямоугольник';

  @override
  String get keywordTwoTangents => '2 касания, радиус';

  @override
  String get keywordThreeTangents => '3 касания';

  @override
  String get promptTangentFirst =>
      'Выберите первый объект, которого касается круг';

  @override
  String get promptTangentSecond =>
      'Выберите второй объект, которого касается круг';

  @override
  String get promptTangentThird =>
      'Выберите третий объект, которого касается круг';

  @override
  String promptTangentRadius(String radius) {
    return 'Радиус круга <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Круг может касаться отрезков, дуг, кругов и 2D-полилиний.';

  @override
  String get noteNoTangentCircle =>
      'Нет такого круга, который касается этих объектов.';

  @override
  String get commandExtrude => 'Выдавить';

  @override
  String get commandRevolve => 'Вращать';

  @override
  String get commandSweep => 'Сдвиг';

  @override
  String get commandLoft => 'По сечениям';

  @override
  String get helpExtrude => 'Создать тело, выдавив контур вверх';

  @override
  String get helpRevolve => 'Создать тело, повернув контур вокруг оси';

  @override
  String get helpSweep => 'Создать тело, проведя контур вдоль траектории';

  @override
  String get helpLoft =>
      'Создать тело между контурами, лежащими друг над другом';

  @override
  String get keywordTaper => 'Сужение';

  @override
  String promptExtrudeHeight(String height) {
    return 'Высота выдавливания <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Угол сужения <$angle>';
  }

  @override
  String get promptAxisStart => 'Начало оси';

  @override
  String get promptAxisEnd => 'Конец оси';

  @override
  String get promptAxisObject => 'Выберите отрезок как ось';

  @override
  String promptRevolveAngle(String angle) {
    return 'Угол вращения <$angle>';
  }

  @override
  String get promptSweepPath => 'Выберите траекторию сдвига';

  @override
  String get notePathUnsupported =>
      'Траекторией может быть отрезок, кривая, спираль или 2D-полилиния. 3D-полилинии и наклонные отрезки пока не поддерживаются.';

  @override
  String get promptLoftSection =>
      'Выберите замкнутые контуры снизу вверх (Enter для завершения)';

  @override
  String get promptLoftTip => 'Точка, в которой заканчивается тело';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Высота контура $number над предыдущим <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Нужен замкнутый контур: круг, замкнутая полилиния либо соединяющиеся отрезки и дуги.';

  @override
  String noteSolidFailed(String reason) {
    return 'Не удаётся создать тело: $reason';
  }

  @override
  String get commandUnion => 'Объединение';

  @override
  String get commandSubtract => 'Вычитание';

  @override
  String get commandIntersect => 'Пересечение';

  @override
  String get helpUnion => 'Соединить тела в одно';

  @override
  String get helpSubtract => 'Вычесть тела из других';

  @override
  String get helpIntersect => 'Оставить только общую часть тел';

  @override
  String get promptSolidsToCombine =>
      'Выберите тела для объединения или пересечения (Enter для завершения)';

  @override
  String get promptSolidsToCutAway =>
      'Выберите вычитаемые тела (Enter для завершения)';

  @override
  String get noteNeedsSolids => 'Выбрано слишком мало тел.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Пропущено: $countString. Детали из листового металла, отражённые или растянутые детали и другие объекты нельзя комбинировать.';
  }

  @override
  String get noteSeenFromEdge =>
      'Немного поверните вид: плоскость чертежа видна с ребра';

  @override
  String get showAllLayers => 'Показать все слои';

  @override
  String get hideAllLayers => 'Скрыть все слои';

  @override
  String get promptPartsToCutFrom =>
      'Выберите тела или деталь из листового металла, из которых вычитать (Enter, когда готово)';

  @override
  String get noteSheetAlone =>
      'Листовой металл вырезается по одной детали. Остальные детали пропущены.';

  @override
  String get commandScanAlign => 'Выровнять скан';

  @override
  String get helpScanAlign => 'Выставить 3D-скан по уровню, по осям и в ноль';

  @override
  String get promptScanLevel =>
      'Щёлкните пол или другую поверхность, чтобы выставить её по уровню, или нажмите Enter, чтобы пропустить';

  @override
  String get promptScanSquare =>
      'Щёлкните стену или бок, чтобы выставить по X и Y, или нажмите Enter, чтобы пропустить';

  @override
  String get promptScanZero =>
      'Щёлкните точку для X 0, Y 0 или нажмите Enter, чтобы закончить';

  @override
  String get promptScanLooking => 'Поиск пола и стен…';

  @override
  String get keywordAutomatic => 'Автоматически';

  @override
  String get noteNeedsScan => 'Щёлкните 3D-скан в 3D-виде';

  @override
  String get noteScanNotFlat => 'Плоская поверхность там не найдена';

  @override
  String get noteScanNotUpright =>
      'Это горизонтальная поверхность. Щёлкните что-нибудь вертикальное.';

  @override
  String measureGap(String length) {
    return 'Между поверхностями $length';
  }

  @override
  String get helpMove3d =>
      'Перемещение объектов в любом направлении, в том числе вверх и вниз';

  @override
  String get helpRotate3d =>
      'Поворот объектов вокруг оси, проходящей через точку';

  @override
  String get helpRotateAxis =>
      'Поворот объектов вокруг любой прямой в пространстве';

  @override
  String get helpScale3d =>
      'Масштабирование объектов относительно точки в пространстве';

  @override
  String get helpMirror3d => 'Зеркальное отражение объектов в любой плоскости';

  @override
  String get helpArray3d =>
      'Копирование объектов по строкам, столбцам и уровням или вокруг оси';

  @override
  String get promptAxisThrough => 'Точка на оси';

  @override
  String get promptAxisCurve => 'Выберите отрезок, круг или дугу';

  @override
  String get promptAxisDirection => 'Направление оси';

  @override
  String get promptAngleOrStart => 'Угол поворота или начальная точка';

  @override
  String get promptPlaneFirst => 'Первая точка плоскости отражения';

  @override
  String get promptPlaneSecond => 'Вторая точка плоскости отражения';

  @override
  String get promptPlaneThird => 'Третья точка плоскости отражения';

  @override
  String get promptPlaneThrough => 'Точка на плоскости';

  @override
  String get promptPlaneFacing => 'Точка, к которой обращена плоскость';

  @override
  String get promptPlaneObject =>
      'Выберите круг, дугу, плоскую полилинию или грань';

  @override
  String get promptArrayType => 'Тип массива';

  @override
  String get promptArrayLevels => 'Число уровней <1>';

  @override
  String get promptArrayLevelGap => 'Расстояние между уровнями';

  @override
  String get promptArrayTurn => 'Поворачивать копии?';

  @override
  String get noteNoAxis => 'У этого объекта нет оси';

  @override
  String get noteNoPlane => 'Этот объект не плоский';

  @override
  String get keywordXaxis => 'Ось X';

  @override
  String get keywordYaxis => 'Ось Y';

  @override
  String get keywordZaxis => 'Ось Z';

  @override
  String get keywordFree => 'Свободно';

  @override
  String get keywordView => 'Вид';

  @override
  String get keywordPolar => 'Круговой';

  @override
  String get commandScanSlice => 'Разрезать скан';

  @override
  String get helpScanSlice => 'Разрезать 3D-скан на линии, дуги и окружности';

  @override
  String get promptScanSlice =>
      'Щёлкните скан на высоте разреза или введите высоту';

  @override
  String get promptScanSliceFrom =>
      'Щёлкните точку, через которую пройдёт вертикальный разрез';

  @override
  String get promptScanSliceTo => 'Щёлкните вторую точку вертикального разреза';

  @override
  String get promptScanThickness =>
      'Введите толщину слоя точек или нажмите Enter, чтобы выбрать автоматически';

  @override
  String get promptScanCutting => 'Поиск линий и дуг…';

  @override
  String get keywordUpright => 'Вертикально';

  @override
  String get keywordLevel => 'Горизонтально';

  @override
  String get keywordThickness => 'Толщина';

  @override
  String get noteScanNothingCut =>
      'Линии там не найдены. Попробуйте другую высоту или место.';

  @override
  String noteScanCut(int count) {
    return 'Контуров на слое Scan slice: $count';
  }

  @override
  String get noteSheetMetalSize =>
      'Детали из листового металла не масштабируются: измените их размеры';

  @override
  String get noteDimUnsure =>
      'По этому виду нельзя определить настоящий размер между этими точками, поэтому размер показывает красный вопросительный знак. Выберите точки на рёбрах детали или вид, на котором она показана прямо.';

  @override
  String get noteDimAtAngle =>
      'Этот вид наклонный, поэтому указан размер на листе. Чтобы получить истинный размер, укажите обе точки на рёбрах модели.';

  @override
  String get commandHelix => 'Спираль';

  @override
  String get helpHelix =>
      'Начертить винтовую линию, чтобы сдвинуть вдоль неё пружину или резьбу';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Укажите верхний радиус <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Укажите верхний диаметр <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Укажите высоту спирали <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Укажите число витков <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Укажите высоту каждого витка <$pitch>';
  }

  @override
  String get noteHelixTurns => 'У спирали может быть до 500 витков.';

  @override
  String get keywordTurns => 'Витки';

  @override
  String get keywordPitch => 'Шаг';

  @override
  String get keywordLeftHand => 'Левая';

  @override
  String get keywordRightHand => 'Правая';

  @override
  String get noteFitsRefuse =>
      'Стыковки этого не допускают, ничего не перемещено';

  @override
  String get noteFitsShort => 'Стыковки не дали дойти до этого места';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Состыкованных деталей перемещено вместе: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Деталей, потерявших стыковки: $countString';
  }

  @override
  String get commandViewportSettings => 'Параметры видового экрана';

  @override
  String get helpVpset => 'Имя, масштаб, вид и блокировка видового экрана';

  @override
  String get promptViewportSetting => 'Что изменить';

  @override
  String get promptViewportName => 'Имя видового экрана';

  @override
  String get promptViewportScale => 'Масштаб, например 1:50';

  @override
  String get promptViewportView => 'Откуда смотреть';

  @override
  String get noteViewportLocked =>
      'Видовой экран заблокирован. Разблокируйте его, чтобы изменить масштаб или вид.';

  @override
  String get keywordOn => 'Вкл';

  @override
  String get keywordUnlock => 'Разблокировать';

  @override
  String get viewCurrent => 'Текущий 3D-вид';

  @override
  String get viewTop => 'Сверху';

  @override
  String get viewBottom => 'Снизу';

  @override
  String get viewFront => 'Спереди';

  @override
  String get viewBack => 'Сзади';

  @override
  String get viewLeft => 'Слева';

  @override
  String get viewRight => 'Справа';

  @override
  String get viewSouthwest => 'ЮЗ изометрия';

  @override
  String get viewSoutheast => 'ЮВ изометрия';

  @override
  String get viewNortheast => 'СВ изометрия';

  @override
  String get viewNorthwest => 'СЗ изометрия';

  @override
  String get commandViewBase => '2D-вид';

  @override
  String get commandViewProj => 'Проекционный вид';

  @override
  String get commandFlatshot => 'Плоские линии';

  @override
  String get helpViewBase =>
      'Начертить 3D-детали с одной стороны, затем соседние стороны';

  @override
  String get helpViewProj => 'Начертить соседние стороны 2D-вида';

  @override
  String get helpFlatshot =>
      'Начертить 3D-детали так, как они видны сейчас, простыми линиями';

  @override
  String get promptSelectParts =>
      'Выберите 3D-детали или нажмите Enter для всей модели';

  @override
  String get promptViewSide => 'Выберите сторону взгляда';

  @override
  String promptViewScale(String scale) {
    return 'Укажите масштаб вида, например 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Выберите 2D-вид';

  @override
  String get promptViewPosition => 'Укажите положение вида';

  @override
  String get promptProjectedView =>
      'Укажите положение проекционного вида или нажмите Enter для завершения';

  @override
  String get noteNoParts => 'Нет 3D-деталей для черчения';

  @override
  String get noteHiddenLinesOn => 'Невидимые линии будут показаны';

  @override
  String get noteHiddenLinesOff => 'Невидимые линии не будут показаны';

  @override
  String get noteTangentLinesOn => 'Касательные линии будут показаны';

  @override
  String get noteTangentLinesOff => 'Касательные линии не будут показаны';

  @override
  String noteNotAScale(String text) {
    return '$text — не масштаб';
  }

  @override
  String get keywordOrientation => 'Ориентация';

  @override
  String get keywordHidden => 'Невидимые линии';

  @override
  String get keywordTangent => 'Касательные линии';

  @override
  String get keywordThirdAngle => 'Метод третьего угла';

  @override
  String get keywordFirstAngle => 'Метод первого угла';

  @override
  String get keywordSwIso => 'ЮЗ изометрия';

  @override
  String get keywordSeIso => 'ЮВ изометрия';

  @override
  String get keywordNeIso => 'СВ изометрия';

  @override
  String get keywordNwIso => 'СЗ изометрия';

  @override
  String get promptExtrudeFrom =>
      'Укажите точку, затем насколько вбок смещается другой конец';

  @override
  String get promptExtrudeTo => 'Укажите, куда от этой точки идёт другой конец';

  @override
  String get promptExtrudePath =>
      'Выберите наклонный отрезок или кривую, вдоль которой выдавить';

  @override
  String get keywordPath => 'Траектория';

  @override
  String get keywordSmooth => 'Плавно';

  @override
  String get keywordStraight => 'Прямо';

  @override
  String get keywordNormal => 'Перпендикулярные концы';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count размера на листах больше не соответствуют модели. Они отмечены красным: перетащите их концы на нужные места.',
      many:
          '$count размеров на листах больше не соответствуют модели. Они отмечены красным: перетащите их концы на нужные места.',
      few:
          '$count размера на листах больше не соответствуют модели. Они отмечены красным: перетащите их концы на нужные места.',
      one:
          '$count размер на листе больше не соответствует модели. Он отмечен красным: перетащите его концы на нужные места.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Разрез';

  @override
  String get helpViewSection => 'Разрезать детали по линии на 2D-виде';

  @override
  String get promptSectionStart => 'Укажите начало линии разреза';

  @override
  String get promptSectionNext => 'Укажите следующую точку линии разреза';

  @override
  String get promptSectionMiddle =>
      'Укажите, где разрез заканчивается в середине деталей';

  @override
  String get promptSectionPosition => 'Укажите положение разреза';

  @override
  String get keywordFullSection => 'Полный разрез';

  @override
  String get keywordHalfSection => 'Половинный разрез';

  @override
  String get keywordSteppedSection => 'Ступенчатый разрез';

  @override
  String get commandScanFit => 'Подогнать деталь к скану';

  @override
  String get helpScanFit =>
      'Подогнать редактируемую листовую деталь к её 3D-скану';

  @override
  String get commandScanCompare => 'Сравнить скан с деталями';

  @override
  String get helpScanCompare =>
      'Показать цветом, насколько 3D-скан отстоит от деталей';

  @override
  String get keywordRound => 'Округлить';

  @override
  String get keywordOtherside => 'Другая сторона';

  @override
  String promptScanFit(String size) {
    return 'Нажмите Enter, чтобы подогнать листовую деталь к скану, размеры округляются до $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Щёлкните скан, к которому подогнать листовую деталь, размеры округляются до $size';
  }

  @override
  String get promptScanFitRound =>
      'Введите, до чего округлять размеры, или 0, чтобы оставить их измеренными';

  @override
  String get promptScanFitThickness =>
      'Введите толщину листа или нажмите Enter, чтобы измерить её';

  @override
  String get promptScanFitting => 'Поиск плоских сторон, сгибов и отверстий…';

  @override
  String get promptScanComparing => 'Измерение расстояния от скана до деталей…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Лист толщиной $thickness (измерено $measured), сгибов: $bends, отверстий: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Лист толщиной $thickness, сгибов: $bends, отверстий: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Половина скана в пределах $half от детали, 95% в пределах $most';
  }

  @override
  String get noteScanUnproven =>
      'Ещё не проверено на настоящих сканах. Проверьте размеры на настоящей детали, прежде чем что-либо изготавливать.';

  @override
  String get noteScanSideUnknown =>
      'Скан не показывает, с какой стороны материал. Если неверно, отмените и используйте «Другая сторона».';

  @override
  String get noteScanOtherSideOn => 'Материал будет с другой стороны скана';

  @override
  String get noteScanOtherSideOff => 'Материал будет с вероятной стороны скана';

  @override
  String noteScanLeftOut(int count) {
    return 'Пропущено плоских кусков, для которых не найден соединяющий сгиб: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Заполнено пробелов в скане: $count. Проверьте, что среди них нет отверстий.';
  }

  @override
  String get noteScanFewEdges =>
      'Краёв листа почти нет в скане, поэтому его контур менее точен';

  @override
  String get noteScanOneSide =>
      'В скане только одна сторона листа, поэтому толщину нельзя измерить';

  @override
  String get noteScanNoSheet => 'Плоский лист в скане не найден';

  @override
  String get noteScanNoFit => 'Ни одна листовая деталь не подходит к скану';

  @override
  String get noteScanNoPart => 'Рядом со сканом нет деталей';

  @override
  String get scanLegendInside => 'Внутри';

  @override
  String get scanLegendOutside => 'Снаружи';

  @override
  String get scanLegendFar => 'Серое не рядом с деталью';

  @override
  String get commandViewEdit => 'Изменить вид';

  @override
  String get helpViewEdit => 'Изменить линии и масштаб 2D-видов';

  @override
  String get promptSelectViews => 'Выберите 2D-виды';

  @override
  String get promptEditView =>
      'Выберите, что изменить, или нажмите Enter для завершения';

  @override
  String get noteNoViews => 'Среди этих объектов нет 2D-вида 3D-деталей';

  @override
  String get noteCenterLinesOn => 'Осевые линии будут показаны';

  @override
  String get noteCenterLinesOff => 'Осевые линии не будут показаны';

  @override
  String get keywordCenterLines => 'Осевые линии';

  @override
  String get commandFourViews => 'Четыре вида';

  @override
  String get helpVports =>
      'Виды модели спереди, сверху, сбоку и с угла на листе';

  @override
  String promptFourViews(String projection) {
    return 'Первый угол для четырёх видов ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'В модели нечего показывать, или для видов нет места.';

  @override
  String get commandAlignViewport => 'Выровнять видовые экраны';

  @override
  String get helpVpalign => 'Выровнять содержимое видового экрана по другому';

  @override
  String get promptAlignViewportTo => 'Видовой экран, по которому выровнять';

  @override
  String get promptAlignViewport => 'Видовой экран, который выровнять';

  @override
  String get noteViewportsNotInLine =>
      'У этих двух видов нет общего направления для выравнивания.';

  @override
  String get selectLayerObjects => 'Выбрать его объекты';

  @override
  String get zoomToLayer => 'Показать слой целиком';

  @override
  String noteNothingOnLayer(String layer) {
    return 'На слое $layer здесь нечего показать или выбрать.';
  }

  @override
  String get commandLayerCurrent => 'Сделать слой текущим';

  @override
  String get commandToCurrentLayer => 'Перенести на текущий слой';

  @override
  String get commandThawLayers => 'Разморозить все слои';

  @override
  String get commandTurnOnLayers => 'Включить все слои';

  @override
  String get promptLayerObject => 'Выберите объект на слое';

  @override
  String noteCurrentLayer(String name) {
    return 'Текущий слой: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Текущий слой нельзя заморозить';

  @override
  String get commandViewportLayers => 'Слои видового экрана';

  @override
  String get helpVplayer =>
      'Скрыть слои или изменить их цвет только в одном видовом экране';

  @override
  String get promptViewportLayers =>
      'Щёлкните объект на слое или введите имена слоёв';

  @override
  String promptViewportLayer(String layers) {
    return '$layers в этом видовом экране';
  }

  @override
  String get promptLayerColor =>
      'Номер цвета (1–255) или красный,зелёный,синий';

  @override
  String noteNoSuchLayer(String name) {
    return 'Слоя с именем $name нет';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name — это не цвет';
  }

  @override
  String get keywordReset => 'Сбросить';

  @override
  String onlyInViewport(String viewport) {
    return 'Только в: $viewport';
  }

  @override
  String get colorInViewport => 'Цвет в этом видовом экране';

  @override
  String get colorAsLayer => 'Как у слоя';

  @override
  String get undoRenameBlock => 'Переименовать блок';

  @override
  String get undoDeleteBlock => 'Удалить блок';

  @override
  String get selectBlockCopies => 'Выбрать его копии';

  @override
  String get zoomToBlockCopies => 'Показать его копии';

  @override
  String noteBlockNotHere(String name) {
    return 'Здесь нет копий блока \"$name\", которые можно показать или выбрать.';
  }

  @override
  String get commandViewDetail => 'Выносной элемент';

  @override
  String get helpViewDetail =>
      'Начертить часть 2D-вида в более крупном масштабе';

  @override
  String get promptDetailCenter => 'Укажите центр выносного элемента';

  @override
  String get promptDetailRadius => 'Укажите радиус выносного элемента';

  @override
  String get promptDetailPosition => 'Укажите положение выносного элемента';

  @override
  String get commandViewBreak => 'Вид с разрывом';

  @override
  String get helpViewBreak => 'Убрать середину длинного 2D-вида';

  @override
  String get promptBreakStart => 'Укажите начало разрыва';

  @override
  String get promptBreakEnd => 'Укажите конец разрыва';

  @override
  String get noteBreakTooShort =>
      'Разрыв слишком короткий, чтобы что-то убрать';

  @override
  String get keywordRestoreView => 'Восстановить';

  @override
  String get commandViewUpdate => 'Обновить виды';

  @override
  String get helpViewUpdate => 'Перечертить 2D-виды после изменения деталей';

  @override
  String get promptUpdateViews =>
      'Выберите 2D-виды или нажмите Enter, чтобы выбрать все';

  @override
  String get noteViewsUpdated => 'Виды обновлены';

  @override
  String get noteViewsKept =>
      'Виды деталей, которых больше нет, оставлены без изменений. Остальные обновлены.';

  @override
  String get commandRuledShell => 'Линейчатая обечайка';

  @override
  String get helpRuledShell =>
      'Согнуть лист между двумя контурами, например для воздуховода';

  @override
  String get keywordInside => 'Внутри';

  @override
  String get keywordOutside => 'Снаружи';

  @override
  String get promptRuledLower =>
      'Выберите нижний контур, замкнутый или разомкнутый';

  @override
  String get promptRuledUpper => 'Выберите верхний контур';

  @override
  String promptRuledHeight(String distance) {
    return 'Высота верхнего контура над нижним <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Толщина листа <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Внутренний радиус сгиба <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Укажите окружность, дугу или полилинию без свободных кривых.';

  @override
  String get noteRuledMixed =>
      'Оба контура должны быть замкнутыми или оба разомкнутыми.';

  @override
  String get commandXattach => 'Вставить чертёж ссылкой';

  @override
  String get commandXref => 'Внешняя ссылка';

  @override
  String get helpXref => 'Обновить, удалить или внедрить внешнюю ссылку';

  @override
  String promptXrefPlace(String name) {
    return 'Укажите место для $name';
  }

  @override
  String get promptXrefName => 'Введите имя ссылки';

  @override
  String promptXrefAction(String name) {
    return 'Что сделать с $name?';
  }

  @override
  String get noteNoXrefs => 'В этом чертеже нет ссылок на другие файлы.';

  @override
  String noteXrefNotRead(String name) {
    return 'Файл $name не прочитан.';
  }

  @override
  String get keywordReload => 'Обновить';

  @override
  String get keywordDetach => 'Удалить ссылку';

  @override
  String get keywordBind => 'Внедрить';

  @override
  String get noteSheetJoinAlone =>
      'Тела соединяются только с одной листовой деталью за раз. Остальные детали пропущены.';

  @override
  String get commandPull => 'Вытягивание и вдавливание';

  @override
  String get helpPull => 'Вытянуть плоскую грань тела наружу или вдавить её';

  @override
  String get promptPullFace => 'Выберите плоскую грань тела';

  @override
  String get promptPullDistance =>
      'Укажите, насколько вытянуть грань; меньше нуля — вдавить';

  @override
  String get notePullFlat => 'Вытягивать можно только плоские грани тел.';

  @override
  String get notePullSheet =>
      'Грани листовых деталей нельзя вытягивать. Измените длину фланцев.';

  @override
  String get notePullLinked =>
      'Эта деталь находится в другом файле. Измените её там.';

  @override
  String get notePullNone => 'В этой точке нет тела.';

  @override
  String get commandCutView => 'Разрез вида';

  @override
  String get helpCutView =>
      'Разрезать 3D-вид плоскостью, чтобы заглянуть внутрь';

  @override
  String get promptCutFace =>
      'Щёлкните грань, чтобы резать вдоль неё, или внутри отверстия, чтобы резать через его середину';

  @override
  String get promptCutAt => 'Щёлкните или введите, где резать';

  @override
  String get noteCutNothing => 'В 3D нечего разрезать.';

  @override
  String get keywordFlip => 'Перевернуть';

  @override
  String get commandShell => 'Оболочка';

  @override
  String get helpShell =>
      'Сделать тело полым, оставив некоторые грани открытыми';

  @override
  String get promptShellFaces =>
      'Щёлкните грани тела, которые останутся открытыми';

  @override
  String promptShellWall(String thickness) {
    return 'Щёлкните другие открытые грани или введите толщину стенок, меньше нуля для стенок снаружи <$thickness>';
  }

  @override
  String get noteShellOther => 'Все грани должны принадлежать одному телу.';

  @override
  String get noteShellSheet =>
      'Детали из листового металла нельзя сделать полыми.';

  @override
  String get keywordClosed => 'Закрытая';

  @override
  String get commandMaterial => 'Материал';

  @override
  String get helpMaterial => 'Указать, из чего сделаны детали: для вида и веса';

  @override
  String get promptMaterialParts => 'Выберите детали';

  @override
  String promptMaterialNow(String material) {
    return 'Выберите материал, сейчас $material';
  }

  @override
  String get promptMaterial => 'Выберите материал';

  @override
  String get promptMaterialName => 'Введите название материала';

  @override
  String promptMaterialDensity(String density) {
    return 'Введите плотность в г/см³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Выберите блеск поверхности';

  @override
  String get noteMaterialNone =>
      'Среди выбранного нет деталей, которым можно задать материал.';

  @override
  String get noteMaterialDensity => 'Плотность должна быть больше нуля.';

  @override
  String noteMaterialMass(String mass) {
    return 'Масса: $mass кг';
  }

  @override
  String get keywordOther => 'Другой';

  @override
  String get keywordNone => 'Нет';

  @override
  String get keywordFinish => 'Поверхность';

  @override
  String get materialSteel => 'Сталь';

  @override
  String get materialStainless => 'Нержавеющая сталь';

  @override
  String get materialGalvanized => 'Оцинкованная сталь';

  @override
  String get materialPainted => 'Окрашенная сталь';

  @override
  String get materialAluminum => 'Алюминий';

  @override
  String get materialBrass => 'Латунь';

  @override
  String get materialCopper => 'Медь';

  @override
  String get materialPlastic => 'Пластик';

  @override
  String get materialRubber => 'Резина';

  @override
  String get materialWood => 'Дерево';

  @override
  String get finishPlain => 'Обычная';

  @override
  String get finishMatte => 'Матовая';

  @override
  String get finishGlossy => 'Глянцевая';

  @override
  String get finishBrushed => 'Шлифованная';

  @override
  String get finishPolished => 'Полированная';

  @override
  String get commandLight => 'Свет';

  @override
  String get helpLight => 'Выбрать, откуда падает свет в 3D-виде';

  @override
  String get promptLight => 'Щёлкните, откуда падает свет';

  @override
  String promptLightSide(String angle) {
    return 'Введите, насколько он падает справа, в градусах, меньше нуля для левой стороны <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Введите направление на плане, в градусах от X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Введите, насколько он падает сверху, в градусах <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Введите яркость в процентах <$percent>';
  }

  @override
  String get noteLightNoView => 'Сначала поверните чертёж в 3D.';

  @override
  String get noteLightBrightness =>
      'Яркость должна быть от 20 до 300 процентов.';

  @override
  String get keywordBrightness => 'Яркость';

  @override
  String get keywordViewer => 'Наблюдатель';

  @override
  String get keywordModel => 'Модель';
}
