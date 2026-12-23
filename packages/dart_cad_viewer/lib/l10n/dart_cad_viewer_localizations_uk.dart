// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class DartCadViewerLocalizationsUk extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get cancel => 'Скасувати';

  @override
  String get create => 'Створити';

  @override
  String get clear => 'Очистити';

  @override
  String get layersTitle => 'Шари';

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
  String get newLayer => 'Новий шар';

  @override
  String get layersShowAll => 'Усі';

  @override
  String get layersShowNone => 'Жодного';

  @override
  String get layersFilterHint => 'Фільтр шарів';

  @override
  String get noLayers => 'Немає шарів';

  @override
  String get noLayersMatch => 'Немає відповідних шарів';

  @override
  String get layerNameLabel => 'Ім’я';

  @override
  String get layerNameEmpty => 'Введіть ім’я';

  @override
  String get layerNameTaken => 'Шар із таким ім’ям уже існує';

  @override
  String get currentLayerTooltip =>
      'Поточний шар: сюди потрапляють нові об’єкти';

  @override
  String get lockedLayerTooltip => 'Заблоковано: вибір неможливий';

  @override
  String get showOnlyThisLayer => 'Показати лише цей шар';

  @override
  String get makeLayerCurrent => 'Зробити поточним';

  @override
  String get lockLayer => 'Заблокувати';

  @override
  String get unlockLayer => 'Розблокувати';

  @override
  String get layerColor => 'Колір';

  @override
  String get layerOptions => 'Параметри шару';

  @override
  String get undoLayerColor => 'Колір шару';

  @override
  String get undoLockLayer => 'Блокування шару';

  @override
  String get undoUnlockLayer => 'Розблокування шару';

  @override
  String get freezeLayer => 'Заморозити';

  @override
  String get thawLayer => 'Розморозити';

  @override
  String get renameLayer => 'Перейменувати';

  @override
  String get deleteLayer => 'Видалити';

  @override
  String get deleteLayerBlocked =>
      'Шар 0, поточний шар і використовувані шари не можна видалити';

  @override
  String get frozenLayerTooltip =>
      'Заморожено: приховано разом із розміщеними на ньому блоками';

  @override
  String get undoFreezeLayer => 'Заморожування шару';

  @override
  String get undoThawLayer => 'Розморожування шару';

  @override
  String get undoRenameLayer => 'Перейменування шару';

  @override
  String get undoDeleteLayer => 'Видалення шару';

  @override
  String get undoLayerVisibility => 'Видимість шарів';

  @override
  String get colorByLayer => 'ПОШАРУ';

  @override
  String get colorByBlock => 'ПОБЛОКУ';

  @override
  String get colorRed => 'Червоний';

  @override
  String get colorYellow => 'Жовтий';

  @override
  String get colorGreen => 'Зелений';

  @override
  String get colorCyan => 'Блакитний';

  @override
  String get colorBlue => 'Синій';

  @override
  String get colorMagenta => 'Пурпуровий';

  @override
  String get colorWhite => 'Білий';

  @override
  String get colorGray => 'Сірий';

  @override
  String get colorLightGray => 'Світло-сірий';

  @override
  String get linetypeContinuous => 'Суцільна';

  @override
  String get lineweightDefault => 'За замовчуванням';

  @override
  String get modelSpace => 'Модель';

  @override
  String blockSpace(String name) {
    return 'Блок: $name';
  }

  @override
  String get formatUnknown => 'Невідомо';

  @override
  String get osnapEndpoint => 'Кінцева точка';

  @override
  String get osnapMidpoint => 'Середина';

  @override
  String get osnapCenter => 'Центр';

  @override
  String get osnapQuadrant => 'Квадрант';

  @override
  String get osnapNode => 'Вузол';

  @override
  String get osnapInsertion => 'Точка вставки';

  @override
  String get osnapIntersection => 'Перетин';

  @override
  String get osnapPerpendicular => 'Нормаль';

  @override
  String get osnapNearest => 'Найближча';

  @override
  String polarReadout(String angle) {
    return 'Полярне $angle°';
  }

  @override
  String get entityLine => 'Відрізок';

  @override
  String get entityPoint => 'Точка';

  @override
  String get entityCircle => 'Коло';

  @override
  String get entityArc => 'Дуга';

  @override
  String get entityEllipse => 'Еліпс';

  @override
  String get entityPolyline => 'Полілінія';

  @override
  String get entity3dPolyline => '3D полілінія';

  @override
  String get entitySolid => 'Фігура';

  @override
  String get entity3dFace => '3D грань';

  @override
  String get entitySpline => 'Сплайн';

  @override
  String get entityText => 'Текст';

  @override
  String get entityMText => 'БТекст';

  @override
  String get entityDimension => 'Розмір';

  @override
  String get entityBlockReference => 'Входження блоку';

  @override
  String get entityViewport => 'Видовий екран';

  @override
  String get entityHatch => 'Штрихування';

  @override
  String get entityLeader => 'Виноска';

  @override
  String get entityImage => 'Зображення';

  @override
  String get entityWipeout => 'Маскування';

  @override
  String get entityMultiline => 'Мультилінія';

  @override
  String get entityConstructionLine => 'Допоміжна пряма';

  @override
  String get entityRay => 'Промінь';

  @override
  String get entityTolerance => 'Допуск';

  @override
  String get entityAttributeDefinition => 'Визначення атрибута';

  @override
  String get commandLine => 'Відрізок';

  @override
  String get commandPolyline => 'Полілінія';

  @override
  String get commandCircle => 'Коло';

  @override
  String get commandArc => 'Дуга';

  @override
  String get commandRectangle => 'Прямокутник';

  @override
  String get commandText => 'Текст';

  @override
  String get commandAttribute => 'Атрибут';

  @override
  String get commandBlock => 'Блок';

  @override
  String get commandInsert => 'Вставити блок';

  @override
  String get commandEditBlock => 'Редагувати блок';

  @override
  String get commandUpdateAttributes => 'Оновити атрибути';

  @override
  String get commandPoint => 'Точка';

  @override
  String get commandPolygon => 'Багатокутник';

  @override
  String get commandDimension => 'Розмір';

  @override
  String get commandHatch => 'Штрихування';

  @override
  String get commandMove => 'Перемістити';

  @override
  String get commandCut => 'Вирізати';

  @override
  String get commandCopyBase => 'Копіювати з базовою точкою';

  @override
  String get commandPaste => 'Вставити';

  @override
  String get commandPasteOriginal => 'Вставити за вихідними координатами';

  @override
  String get keywordOriginal => 'Вихідне місце';

  @override
  String get noteClipboardEmpty => 'Нічого не скопійовано';

  @override
  String get helpCopyclip => 'Копіювання об’єктів у буфер обміну';

  @override
  String get helpCutclip => 'Переміщення об’єктів у буфер обміну';

  @override
  String get helpCopybase =>
      'Копіювання об’єктів у буфер обміну з базовою точкою';

  @override
  String get helpPasteclip => 'Вставлення скопійованого біля вказівника';

  @override
  String get helpPasteorig => 'Вставлення скопійованого на вихідне місце';

  @override
  String get commandCopy => 'Копіювати';

  @override
  String get commandRotate => 'Повернути';

  @override
  String get commandScale => 'Масштаб';

  @override
  String get commandMirror => 'Дзеркало';

  @override
  String get commandOffset => 'Подібність';

  @override
  String get commandStretch => 'Розтягнути';

  @override
  String get commandTrim => 'Обрізати';

  @override
  String get commandExtend => 'Подовжити';

  @override
  String get commandFillet => 'Спряження';

  @override
  String get commandChamfer => 'Фаска';

  @override
  String get commandBreak => 'Розрив';

  @override
  String get commandArray => 'Масив';

  @override
  String get commandJoin => 'З’єднати';

  @override
  String get commandExplode => 'Розчленувати';

  @override
  String get commandMatchProperties => 'Копіювання властивостей';

  @override
  String get commandErase => 'Стерти';

  @override
  String get helpLine => 'Креслення відрізків';

  @override
  String get helpPline => 'Креслення полілінії';

  @override
  String get helpCircle => 'Коло за центром і радіусом';

  @override
  String get helpArc => 'Дуга за трьома точками';

  @override
  String get helpRectang => 'Прямокутник за двома кутами';

  @override
  String get helpEllipse => 'Еліпс за осями';

  @override
  String get helpPolygon => 'Правильний багатокутник за центром або стороною';

  @override
  String get helpText => 'Однорядковий текст';

  @override
  String get helpMtext => 'Багаторядковий текст із перенесенням у рамці';

  @override
  String get helpPoint => 'Точка';

  @override
  String get helpAttdef =>
      'Текст, який має власне значення в кожному входженні блоку';

  @override
  String get helpBlock =>
      'Створити блок з об\'єктів, щоб вставляти його багаторазово';

  @override
  String get helpInsert => 'Вставити блок';

  @override
  String get helpBedit => 'Змінити блок усюди, де його вставлено';

  @override
  String get helpBclose => 'Вийти з редагованого блоку';

  @override
  String get helpAttsync =>
      'Надати вставленим блокам поточні атрибути їхнього блоку';

  @override
  String get helpDimlinear => 'Горизонтальний або вертикальний розмір';

  @override
  String get helpDimaligned => 'Розмір, паралельний двом точкам';

  @override
  String get helpHatch => 'Заповнити область або замкнені об’єкти';

  @override
  String get helpStretch => 'Розтягнути точки всередині січної рамки';

  @override
  String get helpMatchprop => 'Копіювання властивостей одного об’єкта на інші';

  @override
  String get helpJoin => 'З’єднати суміжні відрізки, дуги й полілінії';

  @override
  String get helpMove => 'Переміщення об’єктів';

  @override
  String get helpCopy => 'Копіювання об’єктів';

  @override
  String get helpRotate => 'Поворот об’єктів';

  @override
  String get helpScale => 'Масштабування об’єктів';

  @override
  String get helpMirror => 'Дзеркальне відображення об’єктів';

  @override
  String get helpOffset => 'Подібність відрізків, кіл, дуг і поліліній';

  @override
  String get helpTrim => 'Обрізання об’єктів за перетинами';

  @override
  String get helpExtend =>
      'Подовження відрізків, дуг і поліліній до найближчої межі';

  @override
  String get helpFillet =>
      'Заокруглити або загострити кут між відрізками, дугами, колами чи сегментами полілінії';

  @override
  String get helpChamfer => 'Зняти фаску на куті між двома відрізками';

  @override
  String get helpBreak => 'Видалити частину об’єкта або розділити його';

  @override
  String get helpExplode => 'Розчленування блоків і поліліній на частини';

  @override
  String get helpArray => 'Копіювання об’єктів рядками й стовпцями';

  @override
  String get helpArraypolar => 'Копіювання об’єктів навколо центру';

  @override
  String get helpErase => 'Видалення об’єктів';

  @override
  String get helpUndo => 'Скасувати останню зміну';

  @override
  String get helpRedo => 'Повторити';

  @override
  String get helpZoom => 'Показати до меж або рамкою';

  @override
  String get helpDist => 'Виміряти відстань';

  @override
  String get promptFirstPoint => 'Перша точка';

  @override
  String get promptNextPoint => 'Наступна точка';

  @override
  String get promptStartPoint => 'Початкова точка';

  @override
  String get promptCenterPoint => 'Центр кола';

  @override
  String get promptRadius => 'Радіус кола (введіть значення або вкажіть точку)';

  @override
  String get promptArcStart => 'Початкова точка дуги';

  @override
  String get promptArcSecond => 'Друга точка дуги';

  @override
  String get promptArcEnd => 'Кінцева точка дуги';

  @override
  String get promptFirstCorner => 'Перший кут';

  @override
  String get promptOtherCorner => 'Другий кут (або @ширина,висота)';

  @override
  String get promptEllipseAxisStart => 'Кінцева точка осі';

  @override
  String get promptEllipseAxisEnd => 'Друга кінцева точка осі';

  @override
  String get promptEllipseCenter => 'Центр еліпса';

  @override
  String get promptEllipseOther => 'Відстань до іншої осі';

  @override
  String promptPolygonSides(String count) {
    return 'Кількість сторін <$count>';
  }

  @override
  String get promptPolygonCenter => 'Центр багатокутника';

  @override
  String get promptPolygonFit =>
      'Вписаний у коло чи описаний навколо нього? <Вписаний>';

  @override
  String get promptPolygonEdgeStart => 'Перша кінцева точка сторони';

  @override
  String get promptPolygonEdgeEnd => 'Друга кінцева точка сторони';

  @override
  String get promptPoint => 'Вкажіть точку';

  @override
  String get promptTextStart => 'Початкова точка тексту';

  @override
  String promptTextHeight(String height) {
    return 'Висота <$height>';
  }

  @override
  String get promptTextRotation => 'Кут повороту тексту <0>';

  @override
  String promptTextStyle(String name) {
    return 'Введіть назву текстового стилю <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Немає текстового стилю з назвою $name';
  }

  @override
  String get promptEnterText => 'Введіть текст';

  @override
  String get promptAttributeTag => 'Введіть тег атрибута (ім\'я без пробілів)';

  @override
  String get promptAttributeQuestion =>
      'Введіть запитання, яке ставиться під час вставлення блоку, або натисніть Enter, якщо воно не потрібне';

  @override
  String get promptAttributeDefault =>
      'Введіть типове значення або натисніть Enter, якщо його немає';

  @override
  String get promptBlockName => 'Введіть ім\'я блоку';

  @override
  String promptRedefineBlock(String name) {
    return 'Блок \"$name\" уже існує. Замінити його всюди? <Ні>';
  }

  @override
  String get promptInsertName => 'Введіть ім\'я блоку, який потрібно вставити';

  @override
  String get promptEditBlock => 'Введіть ім\'я блоку, який потрібно редагувати';

  @override
  String get promptSyncBlock =>
      'Введіть ім\'я блоку, входження якого потрібно оновити';

  @override
  String get promptInsertionPoint => 'Укажіть точку вставлення';

  @override
  String get promptMtextCorner => 'Протилежний кут (або введіть ширину)';

  @override
  String get promptMtextNext => 'Введіть наступний рядок (Enter — завершити)';

  @override
  String get promptSelectObjects => 'Виберіть об’єкти';

  @override
  String get promptBasePoint => 'Базова точка';

  @override
  String get promptSecondPoint => 'Друга точка';

  @override
  String get promptSecondPointOrEnter => 'Друга точка (Enter — завершити)';

  @override
  String get promptRotationAngle => 'Кут повороту';

  @override
  String get promptScaleFactor => 'Масштаб';

  @override
  String get promptMirrorFirst => 'Перша точка осі відображення';

  @override
  String get promptMirrorSecond => 'Друга точка осі відображення';

  @override
  String get promptEraseSource => 'Видалити вихідні об’єкти? <Ні>';

  @override
  String get promptOffsetDistance => 'Відстань зміщення';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Відстань зміщення <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Виберіть об’єкт для зміщення (Enter — завершити)';

  @override
  String get promptOffsetSide => 'Вкажіть точку з боку зміщення';

  @override
  String get promptTrimSelect =>
      'Виберіть об’єкт для обрізання (Enter — завершити)';

  @override
  String get promptExtendSelect =>
      'Виберіть об’єкт для подовження (Enter — завершити)';

  @override
  String promptFilletRadius(String radius) {
    return 'Радіус спряження <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Виберіть перший об\'єкт (радіус $radius)';
  }

  @override
  String get promptFilletSecond => 'Виберіть другий об\'єкт';

  @override
  String get promptChamferSecond => 'Виберіть другий відрізок';

  @override
  String promptChamferDistance1(String distance) {
    return 'Перша довжина фаски <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Друга довжина фаски <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Виберіть перший відрізок (довжини $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Виберіть об’єкт для розриву';

  @override
  String get promptBreakFirst => 'Перша точка розриву';

  @override
  String get promptBreakSecond =>
      'Друга точка розриву (@ — розділити без проміжку)';

  @override
  String get promptArrayRows => 'Кількість рядків <1>';

  @override
  String get promptArrayColumns => 'Кількість стовпців <4>';

  @override
  String get promptArrayRowGap => 'Відстань між рядками';

  @override
  String get promptArrayColumnGap => 'Відстань між стовпцями';

  @override
  String get promptPolarCenter => 'Центр масиву';

  @override
  String get promptPolarCount => 'Кількість елементів <6>';

  @override
  String get promptPolarAngle => 'Кут заповнення <360>';

  @override
  String get promptDimFirst => 'Початок першої виносної лінії';

  @override
  String get promptDimSecond => 'Початок другої виносної лінії';

  @override
  String get promptDimLocation => 'Положення розмірної лінії';

  @override
  String promptHatchPick(String pattern) {
    return 'Клацніть усередині області для штрихування ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Виберіть замкнені контури, Enter — штрихувати ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Перший кут січної рамки';

  @override
  String get promptStretchOpposite => 'Протилежний кут';

  @override
  String get promptMatchSource => 'Виберіть вихідний об’єкт';

  @override
  String get promptMatchDestination =>
      'Виберіть цільові об’єкти (Enter — завершити)';

  @override
  String get keywordClose => 'Замкнути';

  @override
  String get keywordUndo => 'Скасувати';

  @override
  String get keywordYes => 'Так';

  @override
  String get keywordNo => 'Ні';

  @override
  String get keywordRadius => 'Радіус';

  @override
  String get keywordCenter => 'Центр';

  @override
  String get keywordEdge => 'Сторона';

  @override
  String get keywordInscribed => 'Вписаний';

  @override
  String get keywordCircumscribed => 'Описаний';

  @override
  String get keywordHeight => 'Висота';

  @override
  String get keywordDistance => 'Довжина';

  @override
  String get keywordFirst => 'Перша точка';

  @override
  String get keywordSolid => 'Суцільна';

  @override
  String get keywordLines => 'Лінії';

  @override
  String get keywordCross => 'Сітка';

  @override
  String get noteOffsetNothing =>
      'На такій відстані від об\'єкта нічого не залишається.';

  @override
  String get noteNoBoundary => 'У цьому напрямку немає межі.';

  @override
  String get noteNoCuttingEdge => 'Об’єкт не перетинає ріжучу кромку.';

  @override
  String get noteFilletUnsupported =>
      'FILLET працює з відрізками, дугами, колами та 2D-полілініями.';

  @override
  String get noteFilletFailed =>
      'Спряження з таким радіусом тут не вміщується.';

  @override
  String get noteChamferFailed =>
      'Відрізки паралельні або закороткі для цих довжин.';

  @override
  String get noteBreakUnsupported =>
      'BREAK працює з відрізками, дугами, колами, еліпсами та полілініями.';

  @override
  String get noteBreakFailed => 'Між цими точками немає чого розривати.';

  @override
  String get noteNothingExplodes =>
      'У наборі немає об’єктів, які можна розчленувати.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не вдалося розчленувати $countString об’єкта.',
      many: 'Не вдалося розчленувати $countString об’єктів.',
      few: 'Не вдалося розчленувати $countString об’єкти.',
      one: 'Не вдалося розчленувати $countString об’єкт.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Вибрані об’єкти не обмежують замкнену область.';

  @override
  String get noteHatchNoArea => 'Навколо цієї точки немає замкненої області.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Розривів у контурі: $countString. Найширший: $size у точці $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'У наборі немає об’єктів, з’єднаних кінцями.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString об’єкта з’єднано в полілінію.',
      many: '$countString об’єктів з’єднано в полілінію.',
      few: '$countString об’єкти з’єднано в полілінію.',
      one: '$countString об’єкт з’єднано в полілінію.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Це ім\'я не можна дати блоку.';

  @override
  String noteBlockInItself(String name) {
    return 'Блок \"$name\" не може містити сам себе.';
  }

  @override
  String get noteNoBlocks =>
      'У цьому кресленні немає блоків. Створіть блок командою BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Блоку \"$name\" немає.';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Оновлено $countString входження блоку.',
      many: 'Оновлено $countString входжень блоку.',
      few: 'Оновлено $countString входження блоку.',
      one: 'Оновлено $countString входження блоку.',
      zero: 'Немає чого оновлювати.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Команда: $name';
  }

  @override
  String get historyCancel => '*Перервано*';

  @override
  String historyUndid(String label) {
    return 'Скасовано: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Невідома команда «$name».';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Неприпустиме введення «$input».';
  }

  @override
  String get undoEdit => 'Редагування';

  @override
  String get undoAdd => 'Додавання';

  @override
  String get undoProperties => 'Властивості';

  @override
  String get undoGripEdit => 'Редагування ручками';

  @override
  String get promptAreaObject => 'Виберіть замкнений об’єкт';

  @override
  String get keywordObject => 'Об’єкт';

  @override
  String noteArea(String area, String perimeter) {
    return 'Площа $area, периметр $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Загальна площа $area';
  }

  @override
  String get noteAreaNotClosed => 'Цей об’єкт не замкнений, тому не має площі.';

  @override
  String get helpArea => 'Виміряти площу й периметр';

  @override
  String get helpFind => 'Знайти текст у кресленні';

  @override
  String get findHint => 'Знайти текст';

  @override
  String get findNoMatches => 'Немає збігів';

  @override
  String get findPrevious => 'Попередній збіг (Shift+Enter)';

  @override
  String get findNext => 'Наступний збіг (Enter)';

  @override
  String get findClose => 'Закрити (Esc)';

  @override
  String get keywordAngle => 'Кут';

  @override
  String get keywordDiameter => 'Діаметр';

  @override
  String get keywordDirection => 'Напрямок';

  @override
  String get keywordHalfwidth => 'Півширина';

  @override
  String get keywordLength => 'Довжина';

  @override
  String get keywordPoints => 'Точки';

  @override
  String get keywordReference => 'Опорний';

  @override
  String get keywordSecond => 'Друга точка';

  @override
  String get keywordWidth => 'Ширина';

  @override
  String get promptCircleFirst => 'Перша точка кола';

  @override
  String get promptCircleSecond => 'Друга точка кола';

  @override
  String get promptCircleThird => 'Третя точка кола';

  @override
  String get promptDiameter =>
      'Діаметр кола (введіть значення або вкажіть точку)';

  @override
  String get promptDiameterFirst => 'Перша кінцева точка діаметра';

  @override
  String get promptDiameterSecond => 'Друга кінцева точка діаметра';

  @override
  String promptWidthStart(String width) {
    return 'Початкова ширина <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Кінцева ширина <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Початкова півширина <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Кінцева півширина <$width>';
  }

  @override
  String get promptSegmentLength => 'Довжина сегмента';

  @override
  String get promptArcAngle => 'Центральний кут';

  @override
  String get promptArcRadius => 'Радіус дуги';

  @override
  String get promptArcDirection => 'Початковий напрямок дуги';

  @override
  String get promptChordLength => 'Довжина хорди';

  @override
  String get promptChordDirection => 'Напрямок хорди';

  @override
  String get promptReferenceAngle => 'Опорний кут <0>';

  @override
  String get promptReferenceLength => 'Опорна довжина <1>';

  @override
  String get promptNewAngle => 'Новий кут';

  @override
  String get promptNewLength => 'Нова довжина';

  @override
  String notePolylineWidth(String width) {
    return 'Поточна ширина лінії: $width';
  }

  @override
  String get keywordAll => 'Усі';

  @override
  String get keywordLast => 'Останній';

  @override
  String get keywordPrevious => 'Попередній';

  @override
  String get keywordExtents => 'Межі';

  @override
  String get promptZoom => 'Обведіть рамку або введіть масштаб, наприклад 2x';

  @override
  String get keywordFence => 'Лінія';

  @override
  String get keywordBase => 'Базова точка';

  @override
  String get keywordExit => 'Вихід';

  @override
  String get promptStretchPoint => 'Точка розтягування';

  @override
  String get promptRemoveObjects => 'Виберіть об’єкти для вилучення з набору';

  @override
  String get commandLengthen => 'Подовжити';

  @override
  String get commandDivide => 'Поділити';

  @override
  String get commandMeasure => 'Розмітити';

  @override
  String get commandAlign => 'Вирівняти';

  @override
  String get helpLengthen => 'Змінити довжину відрізків, дуг і поліліній';

  @override
  String get helpDivide => 'Розставити точки між рівними частинами об\'єкта';

  @override
  String get helpMeasure =>
      'Розставити точки через рівні відстані вздовж об\'єкта';

  @override
  String get helpAlign =>
      'Перемістити й повернути об\'єкти, сумістивши їх із точками';

  @override
  String get keywordDelta => 'Дельта';

  @override
  String get keywordDynamic => 'Динамічно';

  @override
  String get keywordPercent => 'Відсоток';

  @override
  String get keywordTotal => 'Усього';

  @override
  String get promptLengthenFirst =>
      'Виберіть спосіб зміни довжини або об\'єкт, щоб дізнатися її';

  @override
  String get promptLengthenSelect =>
      'Виберіть об\'єкт для зміни (Enter для завершення)';

  @override
  String get promptLengthenEnd => 'Нова кінцева точка';

  @override
  String get promptLengthenDelta => 'Приріст довжини';

  @override
  String get promptLengthenDeltaAngle => 'Приріст кута';

  @override
  String get promptLengthenPercent => 'Відсоток поточної довжини';

  @override
  String get promptLengthenTotal => 'Повна довжина';

  @override
  String get promptLengthenTotalAngle => 'Повний кут';

  @override
  String noteLength(String length) {
    return 'Довжина $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Довжина $length, центральний кут $angle';
  }

  @override
  String get noteLengthenFailed => 'Об\'єкт не може мати таку довжину';

  @override
  String get noteLengthenUnsupported =>
      'Подовжувати можна лише відрізки, дуги й розімкнені полілінії';

  @override
  String get noteLengthenArcsOnly => 'За кутом можна подовжувати лише дуги';

  @override
  String get promptDivideSelect => 'Виберіть об\'єкт для поділу';

  @override
  String get promptDivideCount => 'Кількість сегментів';

  @override
  String get promptMeasureSelect => 'Виберіть об\'єкт для розмітки';

  @override
  String get promptMeasureStep => 'Довжина сегмента';

  @override
  String get noteDivideUnsupported =>
      'Уздовж цього об\'єкта не можна розставити точки';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Додано точок: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Перша вихідна точка';

  @override
  String get promptAlignTo1 => 'Перша цільова точка';

  @override
  String get promptAlignFrom2 =>
      'Друга вихідна точка (Enter, щоб лише перемістити)';

  @override
  String get promptAlignTo2 => 'Друга цільова точка';

  @override
  String get promptAlignFrom3 => 'Третя вихідна точка (Enter для продовження)';

  @override
  String get promptAlignTo3 => 'Третя цільова точка';

  @override
  String get promptAlignScale =>
      'Масштабувати об\'єкти за точками вирівнювання? <Ні>';

  @override
  String get helpMview => 'Показати модель на аркуші у видовому екрані';

  @override
  String get keywordFit => 'Вписати';

  @override
  String get noteViewportOnLayout =>
      'Видові екрани створюються на аркуші. Спочатку відкрийте аркуш.';

  @override
  String get commandSelectSimilar => 'Вибрати подібні';

  @override
  String get commandIsolateObjects => 'Ізолювати об’єкти';

  @override
  String get commandHideObjects => 'Приховати об’єкти';

  @override
  String get commandShowHidden => 'Показати приховані об’єкти';

  @override
  String get helpSelectSimilar => 'Вибрати об’єкти, подібні до вказаних';

  @override
  String get helpIsolateObjects => 'Приховати все, крім указаних об’єктів';

  @override
  String get helpLayiso => 'Показати лише шари вказаних об’єктів';

  @override
  String get helpLayuniso => 'Повернути шари, приховані або заблоковані LAYISO';

  @override
  String get helpLayoff => 'Вимкнути шари вказаних об’єктів';

  @override
  String get keywordSettings => 'Налаштування';

  @override
  String get keywordOff => 'Вимкнути';

  @override
  String promptSimilarBy(String properties) {
    return 'Той самий тип і: $properties';
  }

  @override
  String get promptLayisoOthers => 'Інші шари';

  @override
  String get noteNothingHidden => 'Прихованих об’єктів немає';

  @override
  String get noteNoIsolatedLayers => 'Немає шарів для повернення';

  @override
  String get keywordLayer => 'Шар';

  @override
  String get keywordColor => 'Колір';

  @override
  String get keywordLinetype => 'Тип ліній';

  @override
  String get keywordLineweight => 'Вага ліній';

  @override
  String get keywordName => 'Ім’я';

  @override
  String get keywordLock => 'Заблокувати';

  @override
  String get commandDonut => 'Кільце';

  @override
  String get helpSpline => 'Гладка крива через точки';

  @override
  String get helpXline => 'Допоміжна пряма без кінців';

  @override
  String get helpRay => 'Лінія від точки без кінця';

  @override
  String get helpDonut => 'Зафарбоване кільце або круг';

  @override
  String get helpList => 'Показати шар, розташування й розмір об\'єктів';

  @override
  String get helpId => 'Показати координати точки';

  @override
  String get helpCal => 'Обчислити вираз';

  @override
  String get promptExpression => 'Введіть вираз';

  @override
  String get keywordHorizontal => 'Горизонтальна';

  @override
  String get keywordVertical => 'Вертикальна';

  @override
  String get keywordBisect => 'Бісектриса';

  @override
  String get keywordThrough => 'Через точку';

  @override
  String get keywordMethod => 'Метод';

  @override
  String get keywordFitPoints => 'Визначальні';

  @override
  String get keywordControl => 'Керувальні';

  @override
  String get promptThroughPoint => 'Точка, через яку проходить лінія';

  @override
  String get promptXlineAngle => 'Кут прямої <0>';

  @override
  String get promptSelectLine => 'Виберіть пряму лінію';

  @override
  String get promptAngleVertex => 'Вершина кута';

  @override
  String get promptAngleStart => 'Початкова точка кута';

  @override
  String get promptAngleEnd => 'Кінцева точка кута';

  @override
  String get promptOffsetOrThrough => 'Відстань зміщення <Через точку>';

  @override
  String get noteNotALine => 'Цей об\'єкт не пряма лінія';

  @override
  String get promptSplineMethod =>
      'Будувати через визначальні точки чи за керувальними вершинами?';

  @override
  String get promptFirstControlPoint => 'Перша керувальна вершина';

  @override
  String get promptNextControlPoint => 'Наступна керувальна вершина';

  @override
  String get promptStartTangent =>
      'Дотична на початку (Enter: природний кінець)';

  @override
  String get promptEndTangent => 'Дотична в кінці (Enter: природний кінець)';

  @override
  String promptDonutInner(String diameter) {
    return 'Внутрішній діаметр <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Зовнішній діаметр <$diameter>';
  }

  @override
  String get promptDonutCenter => 'Центр кільця (Enter для завершення)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Об\'єктів: $countString, загальна довжина $length';
  }

  @override
  String get helpDimradius => 'Радіус кола або дуги';

  @override
  String get helpDimdiameter => 'Діаметр кола або дуги';

  @override
  String get helpDimangular => 'Кут між відрізками, дуги або при вершині';

  @override
  String get helpDimordinate => 'Координата X або Y точки';

  @override
  String get helpDimcontinue => 'Розмірний ланцюг від останнього розміру';

  @override
  String get helpDimbaseline =>
      'Розміри від того самого початку, що й останній';

  @override
  String get keywordAligned => 'Паралельний';

  @override
  String get keywordAngular => 'Кутовий';

  @override
  String get keywordOrdinate => 'Ординатний';

  @override
  String get keywordContinue => 'Продовжити';

  @override
  String get keywordBaseline => 'Базовий';

  @override
  String get keywordSelect => 'Вибрати';

  @override
  String get keywordXdatum => 'Координата X';

  @override
  String get keywordYdatum => 'Координата Y';

  @override
  String get promptDimArc => 'Виберіть дугу або коло';

  @override
  String get promptDimAngle =>
      'Виберіть дугу, коло або відрізок (Enter, щоб указати вершину)';

  @override
  String get promptDimSecondLine => 'Виберіть другий відрізок';

  @override
  String get promptDimVertex => 'Вершина кута';

  @override
  String get promptDimAngleFirst => 'Перша кінцева точка кута';

  @override
  String get promptDimAngleSecond => 'Друга кінцева точка кута';

  @override
  String get promptDimArcLocation => 'Положення розмірної дуги';

  @override
  String get promptDimFeature => 'Укажіть вимірювану точку';

  @override
  String get promptDimLeaderEnd => 'Кінцева точка виноски';

  @override
  String get promptDimSelect =>
      'Виберіть розмір для продовження біля потрібного кінця';

  @override
  String get noteDimArc => 'Виберіть дугу або коло.';

  @override
  String get noteDimAngle => 'Виберіть дугу, коло або відрізок.';

  @override
  String get noteDimLine => 'Виберіть відрізок.';

  @override
  String get noteDimParallel => 'Ці відрізки паралельні, кута між ними немає.';

  @override
  String get noteDimNone => 'Поки що немає розміру, який можна продовжити.';

  @override
  String get noteDimContinue =>
      'Розміри радіуса й діаметра продовжити не можна.';

  @override
  String get commandPedit => 'Редагувати полілінію';

  @override
  String get helpPedit =>
      'Змінити полілінію: з\'єднання, ширина, вершини, криві';

  @override
  String get keywordOpen => 'Розімкнути';

  @override
  String get keywordDecurve => 'Випрямити';

  @override
  String get keywordReverse => 'Обернути';

  @override
  String get keywordAddVertex => 'Додати вершину';

  @override
  String get keywordRemoveVertex => 'Видалити вершину';

  @override
  String get keywordMultiple => 'Кілька';

  @override
  String get promptPedit => 'Виберіть полілінію, відрізок або дугу';

  @override
  String get promptPeditOption => 'Виберіть, що змінити (Enter для завершення)';

  @override
  String get promptPeditWidth => 'Нова ширина всіх сегментів';

  @override
  String get promptAddVertex =>
      'Клацніть полілінію там, де потрібна вершина (Enter, коли закінчите)';

  @override
  String get promptPlaceVertex => 'Розташування нової вершини';

  @override
  String get promptRemoveVertex =>
      'Клацніть вершину, щоб видалити її (Enter, коли закінчите)';

  @override
  String get notePeditUnsupported =>
      'Так можна змінювати лише полілінії, відрізки й дуги';

  @override
  String get notePeditNoCurve => 'Для кривої потрібно щонайменше три точки';

  @override
  String get noteVertexNeeded => 'Полілінії потрібні решта вершин';

  @override
  String get osnapTangent => 'Дотична';

  @override
  String get osnapNone => 'Немає';

  @override
  String noteNoSnap(String snap) {
    return 'Тут не знайдено: $snap';
  }

  @override
  String get noteHeightIgnored => 'Значення Z не враховано';

  @override
  String get helpMspace => 'Працювати з моделлю у видовому екрані аркуша';

  @override
  String get helpPspace => 'Повернутися з видового екрана на аркуш';

  @override
  String get noteNoViewport =>
      'На цьому аркуші немає видового екрана для роботи. Створіть його командою MVIEW.';

  @override
  String get freezeInViewport => 'Заморозити в цьому видовому екрані';

  @override
  String get thawInViewport => 'Розморозити в цьому видовому екрані';

  @override
  String get keywordStyle => 'Стиль';

  @override
  String get newLayout => 'Новий аркуш';

  @override
  String get copyLayout => 'Копіювати аркуш';

  @override
  String get renameLayout => 'Перейменувати аркуш';

  @override
  String get deleteLayout => 'Видалити аркуш';

  @override
  String get pageSetup => 'Параметри сторінки';

  @override
  String get layoutMenu => 'Параметри аркуша';

  @override
  String get layoutNameTaken => 'Аркуш із такою назвою вже є';

  @override
  String get layoutNameInvalid =>
      'Назва не може бути довшою за 255 символів і містити < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Хмара позначки';

  @override
  String get commandOverkill => 'Видалити дублікати';

  @override
  String get commandPurge => 'Очистити';

  @override
  String get helpCloud => 'Хмара позначки навколо зміни';

  @override
  String get helpOverkill => 'Видалити повторювані й накладені об\'єкти';

  @override
  String get helpPurge => 'Видалити невикористані блоки, шари та стилі';

  @override
  String get keywordArcLength => 'Довжина дуги';

  @override
  String get keywordRectangular => 'Прямокутна';

  @override
  String get keywordPolygonal => 'Багатокутна';

  @override
  String get keywordBlocks => 'Блоки';

  @override
  String get keywordLayers => 'Шари';

  @override
  String get keywordLinetypes => 'Типи ліній';

  @override
  String get keywordTextStyles => 'Текстові стилі';

  @override
  String get keywordDimStyles => 'Розмірні стилі';

  @override
  String promptCloudArc(String length) {
    return 'Довжина дуги <$length>';
  }

  @override
  String get promptCloudObject => 'Виберіть об\'єкт, який стане хмарою';

  @override
  String get promptPurge => 'Виберіть, що видалити (Enter для завершення)';

  @override
  String get noteCloudUnsupported =>
      'Цей об\'єкт не можна перетворити на хмару';

  @override
  String get noteNoDuplicates => 'Повторюваних або накладених об\'єктів немає';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Видалено дублікатів: $duplicatesString, об\'єднано з іншими: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Немає нічого невикористаного';

  @override
  String noteUnused(String list) {
    return 'Не використовується: $list';
  }

  @override
  String notePurged(String list) {
    return 'Видалено: $list';
  }

  @override
  String get promptBlocksAlong => 'Повернути блоки вздовж об\'єкта? <Так>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Додано блоків: $countString';
  }

  @override
  String get commandClipViewport => 'Підрізати видовий екран';

  @override
  String get helpVpclip => 'Підрізати видовий екран за іншою формою';

  @override
  String get promptViewport => 'Виберіть видовий екран';

  @override
  String get promptViewportShape =>
      'Виберіть замкнений об\'єкт для межі видового екрана';

  @override
  String get noteViewportShape =>
      'Видовий екран можна підрізати за замкненою полілінією, колом, еліпсом або замкненим сплайном, що лежать у площині аркуша.';

  @override
  String get keywordDelete => 'Видалити';

  @override
  String get promptLeaderStart => 'Точка, на яку вказує стрілка';

  @override
  String get promptLeaderNext => 'Наступна точка (Enter — ввести примітку)';

  @override
  String get promptLeaderText => 'Введіть примітку (Enter — без неї)';

  @override
  String get helpLeader => 'Стрілка з приміткою';

  @override
  String get promptPolyline2d => 'Виберіть 2D-полілінію';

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

    return 'Змінено кутів: $doneString, залишено без змін: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER працює з відрізками та з двома сегментами однієї 2D-полілінії.';

  @override
  String get keywordArea => 'Площа';

  @override
  String get keywordDimensions => 'Розміри';

  @override
  String promptLineWidth(String width) {
    return 'Ширина лінії <$width>';
  }

  @override
  String get promptRectArea => 'Введіть площу прямокутника';

  @override
  String get promptRectWidth => 'Ширина прямокутника';

  @override
  String get promptRectHeight => 'Висота прямокутника';

  @override
  String get promptRectSide =>
      'Клацніть з того боку від кута, де буде прямокутник';

  @override
  String get keywordTwoTangents => '2 дотики, радіус';

  @override
  String get keywordThreeTangents => '3 дотики';

  @override
  String get promptTangentFirst =>
      'Виберіть перший об’єкт, якого торкається коло';

  @override
  String get promptTangentSecond =>
      'Виберіть другий об’єкт, якого торкається коло';

  @override
  String get promptTangentThird =>
      'Виберіть третій об’єкт, якого торкається коло';

  @override
  String promptTangentRadius(String radius) {
    return 'Радіус кола <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Коло може торкатися відрізків, дуг, кіл і 2D-поліліній.';

  @override
  String get noteNoTangentCircle =>
      'Немає такого кола, яке торкається цих об’єктів.';

  @override
  String get commandExtrude => 'Видавити';

  @override
  String get commandRevolve => 'Обертати';

  @override
  String get commandSweep => 'Зсув';

  @override
  String get commandLoft => 'За перерізами';

  @override
  String get helpExtrude => 'Створити тіло, видавивши контур угору';

  @override
  String get helpRevolve => 'Створити тіло, повернувши контур навколо осі';

  @override
  String get helpSweep => 'Створити тіло, провівши контур уздовж траєкторії';

  @override
  String get helpLoft =>
      'Створити тіло між контурами, що лежать один над одним';

  @override
  String get keywordTaper => 'Звуження';

  @override
  String promptExtrudeHeight(String height) {
    return 'Висота видавлювання <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Кут звуження <$angle>';
  }

  @override
  String get promptAxisStart => 'Початок осі';

  @override
  String get promptAxisEnd => 'Кінець осі';

  @override
  String get promptAxisObject => 'Виберіть відрізок як вісь';

  @override
  String promptRevolveAngle(String angle) {
    return 'Кут обертання <$angle>';
  }

  @override
  String get promptSweepPath => 'Виберіть траєкторію зсуву';

  @override
  String get notePathUnsupported =>
      'Траєкторією може бути відрізок, крива, спіраль або 2D-полілінія. 3D-полілінії та похилі відрізки поки не підтримуються.';

  @override
  String get promptLoftSection =>
      'Виберіть замкнені контури знизу вгору (Enter для завершення)';

  @override
  String get promptLoftTip => 'Точка, у якій закінчується тіло';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Висота контуру $number над попереднім <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Потрібен замкнений контур: коло, замкнена полілінія або відрізки й дуги, що з’єднуються.';

  @override
  String noteSolidFailed(String reason) {
    return 'Не вдається створити тіло: $reason';
  }

  @override
  String get commandUnion => 'Об’єднання';

  @override
  String get commandSubtract => 'Віднімання';

  @override
  String get commandIntersect => 'Перетин';

  @override
  String get helpUnion => 'З’єднати тіла в одне';

  @override
  String get helpSubtract => 'Відняти тіла від інших';

  @override
  String get helpIntersect => 'Залишити лише спільну частину тіл';

  @override
  String get promptSolidsToCombine =>
      'Виберіть тіла для поєднання (Enter для завершення)';

  @override
  String get promptSolidsToCutAway =>
      'Виберіть тіла, які відняти (Enter для завершення)';

  @override
  String get noteNeedsSolids => 'Вибрано замало тіл.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Пропущено: $countString. Деталі з листового металу, віддзеркалені чи розтягнуті деталі та інші об’єкти не можна поєднувати.';
  }

  @override
  String get noteSeenFromEdge =>
      'Трохи поверніть вид: площину креслення видно з ребра';

  @override
  String get showAllLayers => 'Показати всі шари';

  @override
  String get hideAllLayers => 'Приховати всі шари';

  @override
  String get promptPartsToCutFrom =>
      'Виберіть тіла або деталь із листового металу, від яких відняти (Enter, коли готово)';

  @override
  String get noteSheetAlone =>
      'Листовий метал вирізається по одній деталі. Інші деталі пропущено.';

  @override
  String get commandScanAlign => 'Вирівняти скан';

  @override
  String get helpScanAlign => 'Виставити 3D-скан за рівнем, за осями та в нуль';

  @override
  String get promptScanLevel =>
      'Клацніть підлогу чи іншу поверхню, щоб виставити її за рівнем, або натисніть Enter, щоб пропустити';

  @override
  String get promptScanSquare =>
      'Клацніть стіну чи бік, щоб виставити за X і Y, або натисніть Enter, щоб пропустити';

  @override
  String get promptScanZero =>
      'Клацніть точку для X 0, Y 0 або натисніть Enter, щоб завершити';

  @override
  String get promptScanLooking => 'Пошук підлоги та стін…';

  @override
  String get keywordAutomatic => 'Автоматично';

  @override
  String get noteNeedsScan => 'Клацніть 3D-скан у 3D-вигляді';

  @override
  String get noteScanNotFlat => 'Пласкої поверхні там не знайдено';

  @override
  String get noteScanNotUpright =>
      'Це горизонтальна поверхня. Клацніть щось вертикальне.';

  @override
  String measureGap(String length) {
    return 'Між поверхнями $length';
  }

  @override
  String get helpMove3d =>
      'Переміщення об’єктів у будь-якому напрямку, зокрема вгору та вниз';

  @override
  String get helpRotate3d =>
      'Поворот об’єктів навколо осі, що проходить через точку';

  @override
  String get helpRotateAxis =>
      'Поворот об’єктів навколо будь-якої прямої в просторі';

  @override
  String get helpScale3d => 'Масштабування об’єктів відносно точки в просторі';

  @override
  String get helpMirror3d =>
      'Дзеркальне відображення об’єктів у будь-якій площині';

  @override
  String get helpArray3d =>
      'Копіювання об’єктів рядками, стовпцями та рівнями або навколо осі';

  @override
  String get promptAxisThrough => 'Точка на осі';

  @override
  String get promptAxisCurve => 'Виберіть відрізок, коло або дугу';

  @override
  String get promptAxisDirection => 'Напрямок осі';

  @override
  String get promptAngleOrStart => 'Кут повороту або початкова точка';

  @override
  String get promptPlaneFirst => 'Перша точка площини відображення';

  @override
  String get promptPlaneSecond => 'Друга точка площини відображення';

  @override
  String get promptPlaneThird => 'Третя точка площини відображення';

  @override
  String get promptPlaneThrough => 'Точка на площині';

  @override
  String get promptPlaneFacing => 'Точка, до якої звернена площина';

  @override
  String get promptPlaneObject =>
      'Виберіть коло, дугу, плоску полілінію або грань';

  @override
  String get promptArrayType => 'Тип масиву';

  @override
  String get promptArrayLevels => 'Кількість рівнів <1>';

  @override
  String get promptArrayLevelGap => 'Відстань між рівнями';

  @override
  String get promptArrayTurn => 'Повертати копії?';

  @override
  String get noteNoAxis => 'Цей об’єкт не має осі';

  @override
  String get noteNoPlane => 'Цей об’єкт не плоский';

  @override
  String get keywordXaxis => 'Вісь X';

  @override
  String get keywordYaxis => 'Вісь Y';

  @override
  String get keywordZaxis => 'Вісь Z';

  @override
  String get keywordFree => 'Вільно';

  @override
  String get keywordView => 'Вигляд';

  @override
  String get keywordPolar => 'Круговий';

  @override
  String get commandScanSlice => 'Розрізати скан';

  @override
  String get helpScanSlice => 'Розрізати 3D-скан на лінії, дуги та кола';

  @override
  String get promptScanSlice =>
      'Клацніть скан на висоті розрізу або введіть висоту';

  @override
  String get promptScanSliceFrom =>
      'Клацніть точку, через яку пройде вертикальний розріз';

  @override
  String get promptScanSliceTo => 'Клацніть другу точку вертикального розрізу';

  @override
  String get promptScanThickness =>
      'Введіть товщину шару точок або натисніть Enter, щоб вибрати автоматично';

  @override
  String get promptScanCutting => 'Пошук ліній і дуг…';

  @override
  String get keywordUpright => 'Вертикально';

  @override
  String get keywordLevel => 'Горизонтально';

  @override
  String get keywordThickness => 'Товщина';

  @override
  String get noteScanNothingCut =>
      'Ліній там не знайдено. Спробуйте іншу висоту чи місце.';

  @override
  String noteScanCut(int count) {
    return 'Контурів на шарі Scan slice: $count';
  }

  @override
  String get noteSheetMetalSize =>
      'Деталі з листового металу не масштабуються: змініть їхні розміри';

  @override
  String get noteDimUnsure =>
      'З цього вигляду не можна визначити справжній розмір між цими точками, тому розмір показує червоний знак питання. Виберіть точки на ребрах деталі або вигляд, на якому її показано прямо.';

  @override
  String get noteDimAtAngle =>
      'Цей вигляд похилий, тому вказано розмір на аркуші. Щоб отримати справжній розмір, вкажіть обидві точки на ребрах моделі.';

  @override
  String get commandHelix => 'Спіраль';

  @override
  String get helpHelix =>
      'Накреслити гвинтову лінію, щоб зсунути вздовж неї пружину або різьбу';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Вкажіть верхній радіус <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Вкажіть верхній діаметр <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Вкажіть висоту спіралі <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Вкажіть кількість витків <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Вкажіть висоту кожного витка <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Спіраль може мати до 500 витків.';

  @override
  String get keywordTurns => 'Витки';

  @override
  String get keywordPitch => 'Крок';

  @override
  String get keywordLeftHand => 'Ліва';

  @override
  String get keywordRightHand => 'Права';

  @override
  String get noteFitsRefuse =>
      'Стикування цього не дозволяють, нічого не переміщено';

  @override
  String get noteFitsShort => 'Стикування не дали дійти до цього місця';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Зістикованих деталей переміщено разом: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Деталей, що втратили стикування: $countString';
  }

  @override
  String get commandViewportSettings => 'Параметри видового екрана';

  @override
  String get helpVpset => 'Назва, масштаб, вигляд і блокування видового екрана';

  @override
  String get promptViewportSetting => 'Що змінити';

  @override
  String get promptViewportName => 'Назва видового екрана';

  @override
  String get promptViewportScale => 'Масштаб, наприклад 1:50';

  @override
  String get promptViewportView => 'Звідки дивитися';

  @override
  String get noteViewportLocked =>
      'Видовий екран заблоковано. Розблокуйте його, щоб змінити масштаб або вигляд.';

  @override
  String get keywordOn => 'Увімк';

  @override
  String get keywordUnlock => 'Розблокувати';

  @override
  String get viewCurrent => 'Поточний 3D-вигляд';

  @override
  String get viewTop => 'Зверху';

  @override
  String get viewBottom => 'Знизу';

  @override
  String get viewFront => 'Спереду';

  @override
  String get viewBack => 'Ззаду';

  @override
  String get viewLeft => 'Зліва';

  @override
  String get viewRight => 'Справа';

  @override
  String get viewSouthwest => 'ПдЗх ізометрія';

  @override
  String get viewSoutheast => 'ПдСх ізометрія';

  @override
  String get viewNortheast => 'ПнСх ізометрія';

  @override
  String get viewNorthwest => 'ПнЗх ізометрія';

  @override
  String get commandViewBase => '2D-вигляд';

  @override
  String get commandViewProj => 'Проєкційний вигляд';

  @override
  String get commandFlatshot => 'Плоскі лінії';

  @override
  String get helpViewBase =>
      'Накреслити 3D-деталі з одного боку, потім сусідні боки';

  @override
  String get helpViewProj => 'Накреслити сусідні боки 2D-вигляду';

  @override
  String get helpFlatshot =>
      'Накреслити 3D-деталі так, як їх видно зараз, простими лініями';

  @override
  String get promptSelectParts =>
      'Виберіть 3D-деталі або натисніть Enter для всієї моделі';

  @override
  String get promptViewSide => 'Виберіть бік, на який дивитися';

  @override
  String promptViewScale(String scale) {
    return 'Укажіть масштаб вигляду, наприклад 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Виберіть 2D-вигляд';

  @override
  String get promptViewPosition => 'Укажіть розташування вигляду';

  @override
  String get promptProjectedView =>
      'Укажіть розташування проєкційного вигляду або натисніть Enter, щоб завершити';

  @override
  String get noteNoParts => 'Немає 3D-деталей для креслення';

  @override
  String get noteHiddenLinesOn => 'Невидимі лінії буде показано';

  @override
  String get noteHiddenLinesOff => 'Невидимі лінії не буде показано';

  @override
  String get noteTangentLinesOn => 'Дотичні лінії буде показано';

  @override
  String get noteTangentLinesOff => 'Дотичні лінії не буде показано';

  @override
  String noteNotAScale(String text) {
    return '$text — не масштаб';
  }

  @override
  String get keywordOrientation => 'Орієнтація';

  @override
  String get keywordHidden => 'Невидимі лінії';

  @override
  String get keywordTangent => 'Дотичні лінії';

  @override
  String get keywordThirdAngle => 'Метод третього кута';

  @override
  String get keywordFirstAngle => 'Метод першого кута';

  @override
  String get keywordSwIso => 'ПдЗх ізометрія';

  @override
  String get keywordSeIso => 'ПдСх ізометрія';

  @override
  String get keywordNeIso => 'ПнСх ізометрія';

  @override
  String get keywordNwIso => 'ПнЗх ізометрія';

  @override
  String get promptExtrudeFrom =>
      'Вкажіть точку, потім наскільки вбік зміщується інший кінець';

  @override
  String get promptExtrudeTo => 'Вкажіть, куди від цієї точки йде інший кінець';

  @override
  String get promptExtrudePath =>
      'Виберіть похилий відрізок або криву, вздовж якої витягувати';

  @override
  String get keywordPath => 'Траєкторія';

  @override
  String get keywordSmooth => 'Плавно';

  @override
  String get keywordStraight => 'Прямо';

  @override
  String get keywordNormal => 'Перпендикулярні кінці';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count розміру на аркушах більше не відповідають моделі. Їх позначено червоним: перетягніть їхні кінці на потрібні місця.',
      many:
          '$count розмірів на аркушах більше не відповідають моделі. Їх позначено червоним: перетягніть їхні кінці на потрібні місця.',
      few:
          '$count розміри на аркушах більше не відповідають моделі. Їх позначено червоним: перетягніть їхні кінці на потрібні місця.',
      one:
          '$count розмір на аркуші більше не відповідає моделі. Його позначено червоним: перетягніть його кінці на потрібні місця.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Розріз';

  @override
  String get helpViewSection => 'Розрізати деталі по лінії на 2D-вигляді';

  @override
  String get promptSectionStart => 'Укажіть початок лінії розрізу';

  @override
  String get promptSectionNext => 'Укажіть наступну точку лінії розрізу';

  @override
  String get promptSectionMiddle =>
      'Укажіть, де розріз закінчується посередині деталей';

  @override
  String get promptSectionPosition => 'Укажіть розташування розрізу';

  @override
  String get keywordFullSection => 'Повний розріз';

  @override
  String get keywordHalfSection => 'Половинний розріз';

  @override
  String get keywordSteppedSection => 'Ступінчастий розріз';

  @override
  String get commandScanFit => 'Підігнати деталь до скану';

  @override
  String get helpScanFit =>
      'Підігнати редаговану листову деталь до її 3D-скану';

  @override
  String get commandScanCompare => 'Порівняти скан з деталями';

  @override
  String get helpScanCompare =>
      'Показати кольором, наскільки 3D-скан віддалений від деталей';

  @override
  String get keywordRound => 'Округлити';

  @override
  String get keywordOtherside => 'Інший бік';

  @override
  String promptScanFit(String size) {
    return 'Натисніть Enter, щоб підігнати листову деталь до скану, розміри округлюються до $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Клацніть скан, до якого підігнати листову деталь, розміри округлюються до $size';
  }

  @override
  String get promptScanFitRound =>
      'Введіть, до чого округлювати розміри, або 0, щоб залишити їх виміряними';

  @override
  String get promptScanFitThickness =>
      'Введіть товщину листа або натисніть Enter, щоб виміряти її';

  @override
  String get promptScanFitting => 'Пошук плоских сторін, згинів і отворів…';

  @override
  String get promptScanComparing =>
      'Вимірювання відстані від скану до деталей…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Лист завтовшки $thickness (виміряно $measured), згинів: $bends, отворів: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Лист завтовшки $thickness, згинів: $bends, отворів: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Половина скану в межах $half від деталі, 95% у межах $most';
  }

  @override
  String get noteScanUnproven =>
      'Ще не перевірено на справжніх сканах. Перевірте розміри на справжній деталі, перш ніж щось виготовляти.';

  @override
  String get noteScanSideUnknown =>
      'Скан не показує, з якого боку матеріал. Якщо неправильно, скасуйте й використайте «Інший бік».';

  @override
  String get noteScanOtherSideOn => 'Матеріал буде з іншого боку скану';

  @override
  String get noteScanOtherSideOff => 'Матеріал буде з імовірного боку скану';

  @override
  String noteScanLeftOut(int count) {
    return 'Пропущено плоских шматків, для яких не знайдено з\'єднувального згину: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Заповнено прогалин у скані: $count. Перевірте, що серед них немає отворів.';
  }

  @override
  String get noteScanFewEdges =>
      'Країв листа майже немає в скані, тому його контур менш певний';

  @override
  String get noteScanOneSide =>
      'У скані лише один бік листа, тому товщину неможливо виміряти';

  @override
  String get noteScanNoSheet => 'Плоского листа в скані не знайдено';

  @override
  String get noteScanNoFit => 'Жодна листова деталь не підходить до скану';

  @override
  String get noteScanNoPart => 'Поруч зі сканом немає деталей';

  @override
  String get scanLegendInside => 'Усередині';

  @override
  String get scanLegendOutside => 'Зовні';

  @override
  String get scanLegendFar => 'Сіре не поруч із деталлю';

  @override
  String get commandViewEdit => 'Змінити вигляд';

  @override
  String get helpViewEdit => 'Змінити лінії та масштаб 2D-виглядів';

  @override
  String get promptSelectViews => 'Виберіть 2D-вигляди';

  @override
  String get promptEditView =>
      'Виберіть, що змінити, або натисніть Enter, щоб завершити';

  @override
  String get noteNoViews => 'Серед цих об’єктів немає 2D-вигляду 3D-деталей';

  @override
  String get noteCenterLinesOn => 'Осьові лінії буде показано';

  @override
  String get noteCenterLinesOff => 'Осьові лінії не буде показано';

  @override
  String get keywordCenterLines => 'Осьові лінії';

  @override
  String get commandFourViews => 'Чотири вигляди';

  @override
  String get helpVports =>
      'Вигляди моделі спереду, зверху, збоку та з кута на аркуші';

  @override
  String promptFourViews(String projection) {
    return 'Перший кут для чотирьох виглядів ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'У моделі немає чого показувати, або для виглядів немає місця.';

  @override
  String get commandAlignViewport => 'Вирівняти видові екрани';

  @override
  String get helpVpalign => 'Вирівняти вміст видового екрана за іншим';

  @override
  String get promptAlignViewportTo => 'Видовий екран, за яким вирівняти';

  @override
  String get promptAlignViewport => 'Видовий екран, який вирівняти';

  @override
  String get noteViewportsNotInLine =>
      'Ці два вигляди не мають спільного напрямку для вирівнювання.';

  @override
  String get selectLayerObjects => 'Вибрати його об’єкти';

  @override
  String get zoomToLayer => 'Показати шар повністю';

  @override
  String noteNothingOnLayer(String layer) {
    return 'На шарі $layer тут немає чого показати чи вибрати.';
  }

  @override
  String get commandLayerCurrent => 'Зробити шар поточним';

  @override
  String get commandToCurrentLayer => 'Перенести на поточний шар';

  @override
  String get commandThawLayers => 'Розморозити всі шари';

  @override
  String get commandTurnOnLayers => 'Увімкнути всі шари';

  @override
  String get promptLayerObject => 'Виберіть об’єкт на шарі';

  @override
  String noteCurrentLayer(String name) {
    return 'Поточний шар: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Поточний шар не можна заморозити';

  @override
  String get commandViewportLayers => 'Шари видового екрана';

  @override
  String get helpVplayer =>
      'Приховати шари або змінити їхній колір лише в одному видовому екрані';

  @override
  String get promptViewportLayers =>
      'Клацніть об’єкт на шарі або введіть назви шарів';

  @override
  String promptViewportLayer(String layers) {
    return '$layers у цьому видовому екрані';
  }

  @override
  String get promptLayerColor =>
      'Номер кольору (1–255) або червоний,зелений,синій';

  @override
  String noteNoSuchLayer(String name) {
    return 'Немає шару з назвою $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name — це не колір';
  }

  @override
  String get keywordReset => 'Скинути';

  @override
  String onlyInViewport(String viewport) {
    return 'Лише в: $viewport';
  }

  @override
  String get colorInViewport => 'Колір у цьому видовому екрані';

  @override
  String get colorAsLayer => 'Як у шару';

  @override
  String get undoRenameBlock => 'Перейменувати блок';

  @override
  String get undoDeleteBlock => 'Видалити блок';

  @override
  String get selectBlockCopies => 'Вибрати його копії';

  @override
  String get zoomToBlockCopies => 'Показати його копії';

  @override
  String noteBlockNotHere(String name) {
    return 'Тут немає копій блоку \"$name\", які можна показати або вибрати.';
  }

  @override
  String get commandViewDetail => 'Виносний елемент';

  @override
  String get helpViewDetail =>
      'Накреслити частину 2D-вигляду в більшому масштабі';

  @override
  String get promptDetailCenter => 'Укажіть центр виносного елемента';

  @override
  String get promptDetailRadius => 'Укажіть радіус виносного елемента';

  @override
  String get promptDetailPosition => 'Укажіть розташування виносного елемента';

  @override
  String get commandViewBreak => 'Вигляд із розривом';

  @override
  String get helpViewBreak => 'Прибрати середину довгого 2D-вигляду';

  @override
  String get promptBreakStart => 'Укажіть початок розриву';

  @override
  String get promptBreakEnd => 'Укажіть кінець розриву';

  @override
  String get noteBreakTooShort => 'Розрив закороткий, щоб щось прибрати';

  @override
  String get keywordRestoreView => 'Відновити';

  @override
  String get commandViewUpdate => 'Оновити вигляди';

  @override
  String get helpViewUpdate =>
      'Накреслити 2D-вигляди знову після зміни деталей';

  @override
  String get promptUpdateViews =>
      'Виберіть 2D-вигляди або натисніть Enter, щоб вибрати всі';

  @override
  String get noteViewsUpdated => 'Вигляди оновлено';

  @override
  String get noteViewsKept =>
      'Вигляди деталей, яких більше немає, залишено без змін. Решту оновлено.';

  @override
  String get commandRuledShell => 'Лінійчата обичайка';

  @override
  String get helpRuledShell =>
      'Зігнути лист між двома контурами, наприклад для повітроводу';

  @override
  String get keywordInside => 'Усередині';

  @override
  String get keywordOutside => 'Зовні';

  @override
  String get promptRuledLower =>
      'Виберіть нижній контур, замкнений або розімкнений';

  @override
  String get promptRuledUpper => 'Виберіть верхній контур';

  @override
  String promptRuledHeight(String distance) {
    return 'Висота верхнього контуру над нижнім <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Товщина листа <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Внутрішній радіус згину <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Укажіть коло, дугу або полілінію без вільних кривих.';

  @override
  String get noteRuledMixed =>
      'Обидва контури мають бути замкненими або обидва розімкненими.';

  @override
  String get commandXattach => 'Вставити креслення посиланням';

  @override
  String get commandXref => 'Зовнішнє посилання';

  @override
  String get helpXref => 'Оновити, видалити або впровадити зовнішнє посилання';

  @override
  String promptXrefPlace(String name) {
    return 'Укажіть місце для $name';
  }

  @override
  String get promptXrefName => 'Введіть назву посилання';

  @override
  String promptXrefAction(String name) {
    return 'Що зробити з $name?';
  }

  @override
  String get noteNoXrefs => 'У цьому кресленні немає посилань на інші файли.';

  @override
  String noteXrefNotRead(String name) {
    return 'Файл $name не прочитано.';
  }

  @override
  String get keywordReload => 'Оновити';

  @override
  String get keywordDetach => 'Видалити посилання';

  @override
  String get keywordBind => 'Впровадити';

  @override
  String get noteSheetJoinAlone =>
      'Тіла з’єднуються лише з однією листовою деталлю за раз. Інші деталі пропущено.';

  @override
  String get commandPull => 'Витягування та вдавлювання';

  @override
  String get helpPull => 'Витягнути плоску грань тіла назовні або вдавити її';

  @override
  String get promptPullFace => 'Виберіть плоску грань тіла';

  @override
  String get promptPullDistance =>
      'Вкажіть, наскільки витягнути грань; менше нуля — вдавити';

  @override
  String get notePullFlat => 'Витягувати можна лише плоскі грані тіл.';

  @override
  String get notePullSheet =>
      'Грані листових деталей не можна витягувати. Змініть довжину фланців.';

  @override
  String get notePullLinked =>
      'Ця деталь належить до іншого файлу. Змініть її там.';

  @override
  String get notePullNone => 'У цій точці немає тіла.';

  @override
  String get commandCutView => 'Розріз вигляду';

  @override
  String get helpCutView =>
      'Розрізати 3D-вигляд площиною, щоб зазирнути всередину';

  @override
  String get promptCutFace =>
      'Клацніть грань, щоб різати вздовж неї, або всередині отвору, щоб різати через його середину';

  @override
  String get promptCutAt => 'Клацніть або введіть, де різати';

  @override
  String get noteCutNothing => 'У 3D немає чого розрізати.';

  @override
  String get keywordFlip => 'Перевернути';

  @override
  String get commandShell => 'Оболонка';

  @override
  String get helpShell =>
      'Зробити тіло порожнистим, залишивши деякі грані відкритими';

  @override
  String get promptShellFaces =>
      'Клацніть грані тіла, які залишаться відкритими';

  @override
  String promptShellWall(String thickness) {
    return 'Клацніть інші відкриті грані або введіть товщину стінок, менше нуля для стінок зовні <$thickness>';
  }

  @override
  String get noteShellOther => 'Усі грані мають належати одному тілу.';

  @override
  String get noteShellSheet =>
      'Деталі з листового металу не можна зробити порожнистими.';

  @override
  String get keywordClosed => 'Закрита';

  @override
  String get commandMaterial => 'Матеріал';

  @override
  String get helpMaterial =>
      'Вказати, з чого зроблено деталі: для вигляду й ваги';

  @override
  String get promptMaterialParts => 'Виберіть деталі';

  @override
  String promptMaterialNow(String material) {
    return 'Виберіть матеріал, зараз $material';
  }

  @override
  String get promptMaterial => 'Виберіть матеріал';

  @override
  String get promptMaterialName => 'Введіть назву матеріалу';

  @override
  String promptMaterialDensity(String density) {
    return 'Введіть густину в г/см³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Виберіть блиск поверхні';

  @override
  String get noteMaterialNone =>
      'Серед вибраного немає деталей, яким можна задати матеріал.';

  @override
  String get noteMaterialDensity => 'Густина має бути більшою за нуль.';

  @override
  String noteMaterialMass(String mass) {
    return 'Маса: $mass кг';
  }

  @override
  String get keywordOther => 'Інший';

  @override
  String get keywordNone => 'Немає';

  @override
  String get keywordFinish => 'Поверхня';

  @override
  String get materialSteel => 'Сталь';

  @override
  String get materialStainless => 'Нержавна сталь';

  @override
  String get materialGalvanized => 'Оцинкована сталь';

  @override
  String get materialPainted => 'Фарбована сталь';

  @override
  String get materialAluminum => 'Алюміній';

  @override
  String get materialBrass => 'Латунь';

  @override
  String get materialCopper => 'Мідь';

  @override
  String get materialPlastic => 'Пластик';

  @override
  String get materialRubber => 'Гума';

  @override
  String get materialWood => 'Дерево';

  @override
  String get finishPlain => 'Звичайна';

  @override
  String get finishMatte => 'Матова';

  @override
  String get finishGlossy => 'Глянцева';

  @override
  String get finishBrushed => 'Шліфована';

  @override
  String get finishPolished => 'Полірована';

  @override
  String get commandLight => 'Світло';

  @override
  String get helpLight => 'Вибрати, звідки падає світло у 3D-вигляді';

  @override
  String get promptLight => 'Клацніть, звідки падає світло';

  @override
  String promptLightSide(String angle) {
    return 'Введіть, наскільки воно падає справа, у градусах, менше нуля для лівого боку <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Введіть напрямок на плані, у градусах від X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Введіть, наскільки воно падає згори, у градусах <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Введіть яскравість у відсотках <$percent>';
  }

  @override
  String get noteLightNoView => 'Спочатку поверніть креслення у 3D.';

  @override
  String get noteLightBrightness =>
      'Яскравість має бути від 20 до 300 відсотків.';

  @override
  String get keywordBrightness => 'Яскравість';

  @override
  String get keywordViewer => 'Спостерігач';

  @override
  String get keywordModel => 'Модель';
}
