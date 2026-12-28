// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class DartCadViewerLocalizationsAr extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get cancel => 'إلغاء';

  @override
  String get create => 'إنشاء';

  @override
  String get clear => 'مسح';

  @override
  String get layersTitle => 'الطبقات';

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
  String get newLayer => 'طبقة جديدة';

  @override
  String get layersShowAll => 'الكل';

  @override
  String get layersShowNone => 'لا شيء';

  @override
  String get layersFilterHint => 'تصفية الطبقات';

  @override
  String get noLayers => 'لا توجد طبقات';

  @override
  String get noLayersMatch => 'لا توجد طبقات مطابقة';

  @override
  String get layerNameLabel => 'الاسم';

  @override
  String get layerNameEmpty => 'أدخل اسمًا';

  @override
  String get layerNameTaken => 'توجد طبقة بهذا الاسم';

  @override
  String get currentLayerTooltip =>
      'الطبقة الحالية: تُضاف الكائنات الجديدة إليها';

  @override
  String get lockedLayerTooltip => 'مقفلة: لا يمكن تحديدها';

  @override
  String get showOnlyThisLayer => 'إظهار هذه الطبقة فقط';

  @override
  String get makeLayerCurrent => 'جعلها حالية';

  @override
  String get lockLayer => 'قفل';

  @override
  String get unlockLayer => 'إلغاء القفل';

  @override
  String get layerColor => 'اللون';

  @override
  String get layerOptions => 'خيارات الطبقة';

  @override
  String get undoLayerColor => 'لون الطبقة';

  @override
  String get undoLockLayer => 'قفل الطبقة';

  @override
  String get undoUnlockLayer => 'إلغاء قفل الطبقة';

  @override
  String get freezeLayer => 'تجميد';

  @override
  String get thawLayer => 'إلغاء التجميد';

  @override
  String get renameLayer => 'إعادة تسمية';

  @override
  String get deleteLayer => 'حذف';

  @override
  String get deleteLayerBlocked =>
      'لا يمكن حذف الطبقة 0 أو الطبقة الحالية أو الطبقات المستخدمة';

  @override
  String get frozenLayerTooltip => 'مجمدة: مخفية مع الكتل الموضوعة عليها';

  @override
  String get undoFreezeLayer => 'تجميد الطبقة';

  @override
  String get undoThawLayer => 'إلغاء تجميد الطبقة';

  @override
  String get undoRenameLayer => 'إعادة تسمية الطبقة';

  @override
  String get undoDeleteLayer => 'حذف الطبقة';

  @override
  String get undoLayerVisibility => 'رؤية الطبقات';

  @override
  String get colorByLayer => 'حسب الطبقة';

  @override
  String get colorByBlock => 'حسب الكتلة';

  @override
  String get colorRed => 'أحمر';

  @override
  String get colorYellow => 'أصفر';

  @override
  String get colorGreen => 'أخضر';

  @override
  String get colorCyan => 'سماوي';

  @override
  String get colorBlue => 'أزرق';

  @override
  String get colorMagenta => 'أرجواني';

  @override
  String get colorWhite => 'أبيض';

  @override
  String get colorGray => 'رمادي';

  @override
  String get colorLightGray => 'رمادي فاتح';

  @override
  String get linetypeContinuous => 'متصل';

  @override
  String get lineweightDefault => 'افتراضي';

  @override
  String get modelSpace => 'النموذج';

  @override
  String blockSpace(String name) {
    return 'الكتلة: $name';
  }

  @override
  String get formatUnknown => 'غير معروف';

  @override
  String get osnapEndpoint => 'نقطة النهاية';

  @override
  String get osnapMidpoint => 'نقطة المنتصف';

  @override
  String get osnapCenter => 'المركز';

  @override
  String get osnapQuadrant => 'الربع';

  @override
  String get osnapNode => 'العقدة';

  @override
  String get osnapInsertion => 'نقطة الإدراج';

  @override
  String get osnapIntersection => 'التقاطع';

  @override
  String get osnapPerpendicular => 'عمودي';

  @override
  String get osnapNearest => 'الأقرب';

  @override
  String polarReadout(String angle) {
    return 'قطبي $angle°';
  }

  @override
  String get entityLine => 'خط';

  @override
  String get entityPoint => 'نقطة';

  @override
  String get entityCircle => 'دائرة';

  @override
  String get entityArc => 'قوس';

  @override
  String get entityEllipse => 'قطع ناقص';

  @override
  String get entityPolyline => 'خط متعدد';

  @override
  String get entity3dPolyline => 'خط متعدد ثلاثي الأبعاد';

  @override
  String get entitySolid => 'مصمت';

  @override
  String get entity3dFace => 'وجه ثلاثي الأبعاد';

  @override
  String get entitySpline => 'منحنى Spline';

  @override
  String get entityText => 'نص';

  @override
  String get entityMText => 'نص متعدد الأسطر';

  @override
  String get entityDimension => 'بُعد';

  @override
  String get entityBlockReference => 'مرجع كتلة';

  @override
  String get entityViewport => 'إطار عرض';

  @override
  String get entityHatch => 'تهشير';

  @override
  String get entityLeader => 'خط إشارة';

  @override
  String get entityImage => 'صورة';

  @override
  String get entityWipeout => 'قناع';

  @override
  String get entityMultiline => 'خط متعدد';

  @override
  String get entityConstructionLine => 'خط إنشاء';

  @override
  String get entityRay => 'شعاع';

  @override
  String get entityTolerance => 'تفاوت';

  @override
  String get entityAttributeDefinition => 'تعريف سمة';

  @override
  String get commandLine => 'خط';

  @override
  String get commandPolyline => 'خط متعدد';

  @override
  String get commandCircle => 'دائرة';

  @override
  String get commandArc => 'قوس';

  @override
  String get commandRectangle => 'مستطيل';

  @override
  String get commandText => 'نص';

  @override
  String get commandAttribute => 'سمة';

  @override
  String get commandBlock => 'كتلة';

  @override
  String get commandInsert => 'إدراج كتلة';

  @override
  String get commandEditBlock => 'تحرير الكتلة';

  @override
  String get commandUpdateAttributes => 'تحديث السمات';

  @override
  String get commandPoint => 'نقطة';

  @override
  String get commandPolygon => 'مضلع';

  @override
  String get commandDimension => 'بُعد';

  @override
  String get commandHatch => 'تهشير';

  @override
  String get commandMove => 'نقل';

  @override
  String get commandCut => 'قص';

  @override
  String get commandCopyBase => 'نسخ بنقطة أساس';

  @override
  String get commandPaste => 'لصق';

  @override
  String get commandPasteOriginal => 'لصق في الإحداثيات الأصلية';

  @override
  String get keywordOriginal => 'الأصل';

  @override
  String get noteClipboardEmpty => 'لم يتم نسخ أي شيء';

  @override
  String get helpCopyclip => 'نسخ الكائنات إلى الحافظة';

  @override
  String get helpCutclip => 'نقل الكائنات إلى الحافظة';

  @override
  String get helpCopybase => 'نسخ الكائنات إلى الحافظة بنقطة أساس';

  @override
  String get helpPasteclip => 'لصق ما تم نسخه عند المؤشر';

  @override
  String get helpPasteorig => 'لصق ما تم نسخه في مكانه الأصلي';

  @override
  String get commandCopy => 'نسخ';

  @override
  String get commandRotate => 'تدوير';

  @override
  String get commandScale => 'تحجيم';

  @override
  String get commandMirror => 'انعكاس';

  @override
  String get commandOffset => 'إزاحة';

  @override
  String get commandStretch => 'مط';

  @override
  String get commandTrim => 'قص';

  @override
  String get commandExtend => 'تمديد';

  @override
  String get commandFillet => 'تدوير الزاوية';

  @override
  String get commandChamfer => 'شطف الزاوية';

  @override
  String get commandBreak => 'قطع';

  @override
  String get commandArray => 'مصفوفة';

  @override
  String get commandJoin => 'ضم';

  @override
  String get commandExplode => 'تفجير';

  @override
  String get commandMatchProperties => 'مطابقة الخصائص';

  @override
  String get commandErase => 'مسح';

  @override
  String get helpLine => 'رسم قطع مستقيمة';

  @override
  String get helpPline => 'رسم خط متعدد';

  @override
  String get helpCircle => 'دائرة بالمركز ونصف القطر';

  @override
  String get helpArc => 'قوس يمر بثلاث نقاط';

  @override
  String get helpRectang => 'مستطيل بركنين';

  @override
  String get helpEllipse => 'قطع ناقص بمحوريه';

  @override
  String get helpPolygon => 'مضلع منتظم بالمركز أو الضلع';

  @override
  String get helpText => 'نص بسطر واحد';

  @override
  String get helpMtext => 'نص بعدة أسطر يلتف داخل مربع';

  @override
  String get helpPoint => 'نقطة';

  @override
  String get helpAttdef => 'نص تحمل كل نسخة من الكتلة قيمة خاصة بها له';

  @override
  String get helpBlock => 'إنشاء كتلة من الكائنات لإدراجها مرارًا';

  @override
  String get helpInsert => 'إدراج كتلة';

  @override
  String get helpBedit => 'تغيير كتلة في كل مكان توجد فيه';

  @override
  String get helpBclose => 'الخروج من الكتلة التي يجري تحريرها';

  @override
  String get helpAttsync => 'منح الكتل الموضوعة السمات التي تملكها كتلتها الآن';

  @override
  String get helpDimlinear => 'بُعد أفقي أو رأسي';

  @override
  String get helpDimaligned => 'بُعد موازٍ لنقطتين';

  @override
  String get helpHatch => 'تعبئة مساحة أو كائنات مغلقة';

  @override
  String get helpStretch => 'مط النقاط داخل نافذة التقاطع';

  @override
  String get helpMatchprop => 'نسخ الخصائص من كائن إلى كائنات أخرى';

  @override
  String get helpJoin => 'ضم الخطوط والأقواس والخطوط المتعددة المتصلة';

  @override
  String get helpMove => 'نقل الكائنات';

  @override
  String get helpCopy => 'نسخ الكائنات';

  @override
  String get helpRotate => 'تدوير الكائنات';

  @override
  String get helpScale => 'تحجيم الكائنات';

  @override
  String get helpMirror => 'عكس الكائنات';

  @override
  String get helpOffset => 'إزاحة الخطوط والدوائر والأقواس والخطوط المتعددة';

  @override
  String get helpTrim => 'قص الكائنات عند تقاطعاتها';

  @override
  String get helpExtend => 'تمديد الخطوط والأقواس والخطوط المتعددة إلى أقرب حد';

  @override
  String get helpFillet =>
      'تدوير الزاوية بين الخطوط أو الأقواس أو الدوائر أو مقاطع الخطوط المتعددة أو جعلها حادة';

  @override
  String get helpChamfer => 'شطف الزاوية بين خطين';

  @override
  String get helpBreak => 'إزالة جزء من كائن أو تقسيمه';

  @override
  String get helpExplode => 'تفكيك الكتل والخطوط المتعددة إلى أجزائها';

  @override
  String get helpArray => 'نسخ الكائنات في صفوف وأعمدة';

  @override
  String get helpArraypolar => 'نسخ الكائنات حول مركز';

  @override
  String get helpErase => 'مسح الكائنات';

  @override
  String get helpUndo => 'التراجع عن آخر تغيير';

  @override
  String get helpRedo => 'إعادة';

  @override
  String get helpZoom => 'تكبير إلى الحدود أو إلى نافذة';

  @override
  String get helpDist => 'قياس مسافة';

  @override
  String get promptFirstPoint => 'حدد النقطة الأولى';

  @override
  String get promptNextPoint => 'حدد النقطة التالية';

  @override
  String get promptStartPoint => 'حدد نقطة البداية';

  @override
  String get promptCenterPoint => 'حدد نقطة المركز';

  @override
  String get promptRadius => 'حدد نصف القطر (اكتب قيمة أو اختر نقطة)';

  @override
  String get promptArcStart => 'حدد نقطة بداية القوس';

  @override
  String get promptArcSecond => 'حدد النقطة الثانية للقوس';

  @override
  String get promptArcEnd => 'حدد نقطة نهاية القوس';

  @override
  String get promptFirstCorner => 'حدد الركن الأول';

  @override
  String get promptOtherCorner => 'حدد الركن الآخر (أو @العرض,الارتفاع)';

  @override
  String get promptEllipseAxisStart => 'حدد نقطة نهاية المحور';

  @override
  String get promptEllipseAxisEnd => 'حدد نقطة النهاية الأخرى للمحور';

  @override
  String get promptEllipseCenter => 'حدد مركز القطع الناقص';

  @override
  String get promptEllipseOther => 'حدد المسافة إلى المحور الآخر';

  @override
  String promptPolygonSides(String count) {
    return 'أدخل عدد الأضلاع <$count>';
  }

  @override
  String get promptPolygonCenter => 'حدد مركز المضلع';

  @override
  String get promptPolygonFit => 'داخل الدائرة أم حولها؟ <داخل الدائرة>';

  @override
  String get promptPolygonEdgeStart => 'حدد نقطة النهاية الأولى للضلع';

  @override
  String get promptPolygonEdgeEnd => 'حدد نقطة النهاية الثانية للضلع';

  @override
  String get promptPoint => 'حدد نقطة';

  @override
  String get promptTextStart => 'حدد نقطة بداية النص';

  @override
  String promptTextHeight(String height) {
    return 'حدد الارتفاع <$height>';
  }

  @override
  String get promptTextRotation => 'حدد زاوية دوران النص <0>';

  @override
  String promptTextStyle(String name) {
    return 'أدخل اسم نمط النص <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'لا يوجد نمط نص باسم $name';
  }

  @override
  String get promptEnterText => 'أدخل النص';

  @override
  String get promptAttributeTag => 'أدخل علامة السمة (اسمها بدون مسافات)';

  @override
  String get promptAttributeQuestion =>
      'أدخل السؤال الذي يُطرح عند إدراج الكتلة، أو اضغط Enter لتركه فارغًا';

  @override
  String get promptAttributeDefault =>
      'أدخل القيمة الافتراضية، أو اضغط Enter لتركها فارغة';

  @override
  String get promptBlockName => 'أدخل اسمًا للكتلة';

  @override
  String promptRedefineBlock(String name) {
    return 'الكتلة \"$name\" موجودة بالفعل. هل تريد استبدالها في كل مكان؟ <لا>';
  }

  @override
  String get promptInsertName => 'أدخل اسم الكتلة المراد إدراجها';

  @override
  String get promptEditBlock => 'أدخل اسم الكتلة المراد تحريرها';

  @override
  String get promptSyncBlock =>
      'أدخل اسم الكتلة التي تريد تحديث نسخها الموضوعة';

  @override
  String get promptInsertionPoint => 'حدد نقطة الإدراج';

  @override
  String get promptMtextCorner => 'حدد الركن المقابل (أو اكتب عرضًا)';

  @override
  String get promptMtextNext => 'أدخل السطر التالي (Enter للإنهاء)';

  @override
  String get promptSelectObjects => 'حدد الكائنات';

  @override
  String get promptBasePoint => 'حدد نقطة الأساس';

  @override
  String get promptSecondPoint => 'حدد النقطة الثانية';

  @override
  String get promptSecondPointOrEnter => 'حدد النقطة الثانية (Enter للإنهاء)';

  @override
  String get promptRotationAngle => 'حدد زاوية الدوران';

  @override
  String get promptScaleFactor => 'حدد معامل التحجيم';

  @override
  String get promptMirrorFirst => 'حدد النقطة الأولى لخط الانعكاس';

  @override
  String get promptMirrorSecond => 'حدد النقطة الثانية لخط الانعكاس';

  @override
  String get promptEraseSource => 'مسح الكائنات المصدر؟ <لا>';

  @override
  String get promptOffsetDistance => 'حدد مسافة الإزاحة';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'حدد مسافة الإزاحة <$distance>';
  }

  @override
  String get promptOffsetSelect => 'حدد الكائن المراد إزاحته (Enter للإنهاء)';

  @override
  String get promptOffsetSide => 'حدد نقطة في جهة الإزاحة';

  @override
  String get promptTrimSelect => 'حدد الكائن المراد قصه (Enter للإنهاء)';

  @override
  String get promptExtendSelect => 'حدد الكائن المراد تمديده (Enter للإنهاء)';

  @override
  String promptFilletRadius(String radius) {
    return 'حدد نصف قطر التدوير <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'حدد الكائن الأول (نصف القطر $radius)';
  }

  @override
  String get promptFilletSecond => 'حدد الكائن الثاني';

  @override
  String get promptChamferSecond => 'حدد الخط الثاني';

  @override
  String promptChamferDistance1(String distance) {
    return 'حدد مسافة الشطف الأولى <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'حدد مسافة الشطف الثانية <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'حدد الخط الأول (المسافتان $first، $second)';
  }

  @override
  String get promptBreakSelect => 'حدد الكائن المراد قطعه';

  @override
  String get promptBreakFirst => 'حدد نقطة القطع الأولى';

  @override
  String get promptBreakSecond => 'حدد نقطة القطع الثانية (@ للتقسيم دون فجوة)';

  @override
  String get promptArrayRows => 'أدخل عدد الصفوف <1>';

  @override
  String get promptArrayColumns => 'أدخل عدد الأعمدة <4>';

  @override
  String get promptArrayRowGap => 'حدد المسافة بين الصفوف';

  @override
  String get promptArrayColumnGap => 'حدد المسافة بين الأعمدة';

  @override
  String get promptPolarCenter => 'حدد نقطة مركز المصفوفة';

  @override
  String get promptPolarCount => 'أدخل عدد العناصر <6>';

  @override
  String get promptPolarAngle => 'حدد زاوية التوزيع <360>';

  @override
  String get promptDimFirst => 'حدد أصل خط الامتداد الأول';

  @override
  String get promptDimSecond => 'حدد أصل خط الامتداد الثاني';

  @override
  String get promptDimLocation => 'حدد موضع خط البُعد';

  @override
  String promptHatchPick(String pattern) {
    return 'انقر داخل مساحة لتهشيرها ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'حدد حدودًا مغلقة، ثم Enter للتهشير ($pattern)';
  }

  @override
  String get promptStretchFirst => 'حدد الركن الأول لنافذة التقاطع';

  @override
  String get promptStretchOpposite => 'حدد الركن المقابل';

  @override
  String get promptMatchSource => 'حدد الكائن المصدر';

  @override
  String get promptMatchDestination =>
      'حدد الكائن أو الكائنات الهدف (Enter للإنهاء)';

  @override
  String get keywordClose => 'إغلاق';

  @override
  String get keywordUndo => 'تراجع';

  @override
  String get keywordYes => 'نعم';

  @override
  String get keywordNo => 'لا';

  @override
  String get keywordRadius => 'نصف القطر';

  @override
  String get keywordCenter => 'المركز';

  @override
  String get keywordEdge => 'الضلع';

  @override
  String get keywordInscribed => 'داخل الدائرة';

  @override
  String get keywordCircumscribed => 'حول الدائرة';

  @override
  String get keywordHeight => 'الارتفاع';

  @override
  String get keywordDistance => 'المسافة';

  @override
  String get keywordFirst => 'النقطة الأولى';

  @override
  String get keywordSolid => 'مصمت';

  @override
  String get keywordLines => 'خطوط';

  @override
  String get keywordCross => 'متقاطع';

  @override
  String get noteOffsetNothing => 'لا يتبقى شيء من الكائن عند هذه المسافة.';

  @override
  String get noteNoBoundary => 'لا يوجد حد في ذلك الاتجاه.';

  @override
  String get noteNoCuttingEdge => 'الكائن لا يتقاطع مع حافة قطع.';

  @override
  String get noteFilletUnsupported =>
      'يعمل FILLET على الخطوط والأقواس والدوائر والخطوط المتعددة ثنائية الأبعاد.';

  @override
  String get noteFilletFailed => 'لا يمكن وضع تدوير بنصف القطر هذا هناك.';

  @override
  String get noteChamferFailed =>
      'الخطوط متوازية أو أقصر من أن تتسع لهاتين المسافتين.';

  @override
  String get noteBreakUnsupported =>
      'يعمل BREAK على الخطوط والأقواس والدوائر والقطوع الناقصة والخطوط المتعددة.';

  @override
  String get noteBreakFailed => 'لا يوجد ما يمكن قطعه بين هاتين النقطتين.';

  @override
  String get noteNothingExplodes => 'لا شيء في التحديد قابل للتفجير.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّر تفجير $countString كائن.',
      many: 'تعذّر تفجير $countString كائنًا.',
      few: 'تعذّر تفجير $countString كائنات.',
      two: 'تعذّر تفجير كائنين.',
      one: 'تعذّر تفجير كائن واحد.',
      zero: 'لا توجد كائنات تعذّر تفجيرها.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => 'الكائنات المحددة لا تحيط بمساحة مغلقة.';

  @override
  String get noteHatchNoArea => 'لا توجد مساحة مغلقة حول هذه النقطة.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الفجوات في الحدود: $countString. أوسعها $size عند $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'لا شيء في التحديد متصل طرفًا بطرف.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ضُمّ $countString كائن في خط متعدد.',
      many: 'ضُمّ $countString كائنًا في خط متعدد.',
      few: 'ضُمّت $countString كائنات في خط متعدد.',
      two: 'ضُمّ كائنان في خط متعدد.',
      one: 'ضُمّ كائن واحد في خط متعدد.',
      zero: 'لم يُضمّ أي كائن.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'لا يمكن استخدام هذا كاسم كتلة.';

  @override
  String noteBlockInItself(String name) {
    return 'لا يمكن أن تحتوي الكتلة \"$name\" على نفسها.';
  }

  @override
  String get noteNoBlocks =>
      'لا توجد كتل في هذا الرسم. أنشئ واحدة باستخدام BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'لا توجد كتلة باسم \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث $countString كتلة موضوعة.',
      many: 'تم تحديث $countString كتلة موضوعة.',
      few: 'تم تحديث $countString كتل موضوعة.',
      two: 'تم تحديث كتلتين موضوعتين.',
      one: 'تم تحديث كتلة موضوعة واحدة.',
      zero: 'لا يوجد ما يمكن تحديثه.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'الأمر: $name';
  }

  @override
  String get historyCancel => '*إلغاء*';

  @override
  String historyUndid(String label) {
    return 'تم التراجع عن $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'أمر غير معروف \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'إدخال غير صالح \"$input\".';
  }

  @override
  String get undoEdit => 'تحرير';

  @override
  String get undoAdd => 'إضافة';

  @override
  String get undoProperties => 'الخصائص';

  @override
  String get undoGripEdit => 'تحرير بالمقابض';

  @override
  String get promptAreaObject => 'حدد كائنًا مغلقًا';

  @override
  String get keywordObject => 'كائن';

  @override
  String noteArea(String area, String perimeter) {
    return 'المساحة $area، المحيط $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'المساحة الإجمالية $area';
  }

  @override
  String get noteAreaNotClosed => 'هذا الكائن غير مغلق، لذا ليست له مساحة.';

  @override
  String get helpArea => 'قياس مساحة ومحيطها';

  @override
  String get helpFind => 'البحث عن نص في الرسم';

  @override
  String get findHint => 'البحث عن نص';

  @override
  String get findNoMatches => 'لا توجد نتائج';

  @override
  String get findPrevious => 'النتيجة السابقة (Shift+Enter)';

  @override
  String get findNext => 'النتيجة التالية (Enter)';

  @override
  String get findClose => 'إغلاق (Esc)';

  @override
  String get keywordAngle => 'الزاوية';

  @override
  String get keywordDiameter => 'القطر';

  @override
  String get keywordDirection => 'الاتجاه';

  @override
  String get keywordHalfwidth => 'نصف العرض';

  @override
  String get keywordLength => 'الطول';

  @override
  String get keywordPoints => 'النقاط';

  @override
  String get keywordReference => 'المرجع';

  @override
  String get keywordSecond => 'النقطة الثانية';

  @override
  String get keywordWidth => 'العرض';

  @override
  String get promptCircleFirst => 'حدد النقطة الأولى على الدائرة';

  @override
  String get promptCircleSecond => 'حدد النقطة الثانية على الدائرة';

  @override
  String get promptCircleThird => 'حدد النقطة الثالثة على الدائرة';

  @override
  String get promptDiameter => 'حدد القطر (اكتب قيمة أو اختر نقطة)';

  @override
  String get promptDiameterFirst => 'حدد نقطة النهاية الأولى للقطر';

  @override
  String get promptDiameterSecond => 'حدد نقطة النهاية الثانية للقطر';

  @override
  String promptWidthStart(String width) {
    return 'حدد عرض البداية <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'حدد عرض النهاية <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'حدد نصف عرض البداية <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'حدد نصف عرض النهاية <$width>';
  }

  @override
  String get promptSegmentLength => 'حدد طول القطعة';

  @override
  String get promptArcAngle => 'حدد الزاوية المحصورة';

  @override
  String get promptArcRadius => 'حدد نصف قطر القوس';

  @override
  String get promptArcDirection => 'حدد اتجاه بداية القوس';

  @override
  String get promptChordLength => 'حدد طول الوتر';

  @override
  String get promptChordDirection => 'حدد اتجاه الوتر';

  @override
  String get promptReferenceAngle => 'حدد الزاوية المرجعية <0>';

  @override
  String get promptReferenceLength => 'حدد الطول المرجعي <1>';

  @override
  String get promptNewAngle => 'حدد الزاوية الجديدة';

  @override
  String get promptNewLength => 'حدد الطول الجديد';

  @override
  String notePolylineWidth(String width) {
    return 'عرض الخط الحالي هو $width';
  }

  @override
  String get keywordAll => 'الكل';

  @override
  String get keywordLast => 'الأخير';

  @override
  String get keywordPrevious => 'السابق';

  @override
  String get keywordExtents => 'الحدود';

  @override
  String get promptZoom => 'اسحب مربعًا، أو اكتب مقياسًا مثل 2x';

  @override
  String get keywordFence => 'سياج';

  @override
  String get keywordBase => 'أساس';

  @override
  String get keywordExit => 'خروج';

  @override
  String get promptStretchPoint => 'حدد نقطة المط';

  @override
  String get promptRemoveObjects => 'حدد الكائنات المراد إزالتها من التحديد';

  @override
  String get commandLengthen => 'تغيير الطول';

  @override
  String get commandDivide => 'تقسيم';

  @override
  String get commandMeasure => 'قياس';

  @override
  String get commandAlign => 'محاذاة';

  @override
  String get helpLengthen => 'تغيير طول الخطوط والأقواس والخطوط المتعددة';

  @override
  String get helpDivide => 'وضع نقاط بين أجزاء متساوية من كائن';

  @override
  String get helpMeasure => 'وضع نقاط على مسافات متساوية على طول كائن';

  @override
  String get helpAlign => 'نقل الكائنات وتدويرها لمحاذاتها مع نقاط';

  @override
  String get keywordDelta => 'الفرق';

  @override
  String get keywordDynamic => 'ديناميكي';

  @override
  String get keywordPercent => 'نسبة مئوية';

  @override
  String get keywordTotal => 'الإجمالي';

  @override
  String get promptLengthenFirst =>
      'اختر طريقة تغيير الطول، أو حدد كائنًا لمعرفة طوله';

  @override
  String get promptLengthenSelect => 'حدد الكائن المراد تغييره (Enter للإنهاء)';

  @override
  String get promptLengthenEnd => 'حدد نقطة النهاية الجديدة';

  @override
  String get promptLengthenDelta => 'أدخل التغير في الطول';

  @override
  String get promptLengthenDeltaAngle => 'أدخل التغير في الزاوية';

  @override
  String get promptLengthenPercent => 'أدخل النسبة المئوية من الطول الحالي';

  @override
  String get promptLengthenTotal => 'أدخل الطول الإجمالي';

  @override
  String get promptLengthenTotalAngle => 'أدخل الزاوية الإجمالية';

  @override
  String noteLength(String length) {
    return 'الطول $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'الطول $length، الزاوية المحصورة $angle';
  }

  @override
  String get noteLengthenFailed => 'لا يمكن أن يكون الكائن بهذا الطول';

  @override
  String get noteLengthenUnsupported =>
      'يمكن إطالة الخطوط والأقواس والخطوط المتعددة المفتوحة فقط';

  @override
  String get noteLengthenArcsOnly => 'يمكن إطالة الأقواس فقط بالزاوية';

  @override
  String get promptDivideSelect => 'حدد الكائن المراد تقسيمه';

  @override
  String get promptDivideCount => 'أدخل عدد القطع';

  @override
  String get promptMeasureSelect => 'حدد الكائن المراد قياسه';

  @override
  String get promptMeasureStep => 'أدخل طول القطعة';

  @override
  String get noteDivideUnsupported => 'لا يمكن وضع نقاط على طول هذا الكائن';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'النقاط المضافة: $countString';
  }

  @override
  String get promptAlignFrom1 => 'حدد نقطة المصدر الأولى';

  @override
  String get promptAlignTo1 => 'حدد نقطة الوجهة الأولى';

  @override
  String get promptAlignFrom2 => 'حدد نقطة المصدر الثانية (Enter للنقل فقط)';

  @override
  String get promptAlignTo2 => 'حدد نقطة الوجهة الثانية';

  @override
  String get promptAlignFrom3 => 'حدد نقطة المصدر الثالثة (Enter للمتابعة)';

  @override
  String get promptAlignTo3 => 'حدد نقطة الوجهة الثالثة';

  @override
  String get promptAlignScale => 'تغيير حجم الكائنات وفق نقاط المحاذاة؟ <لا>';

  @override
  String get helpMview => 'عرض النموذج في تخطيط داخل إطار عرض';

  @override
  String get keywordFit => 'ملاءمة';

  @override
  String get noteViewportOnLayout =>
      'توضع إطارات العرض على تخطيط. افتح تخطيطًا أولاً.';

  @override
  String get commandSelectSimilar => 'تحديد المتشابه';

  @override
  String get commandIsolateObjects => 'عزل الكائنات';

  @override
  String get commandHideObjects => 'إخفاء الكائنات';

  @override
  String get commandShowHidden => 'إظهار الكائنات المخفية';

  @override
  String get helpSelectSimilar => 'تحديد كائنات مشابهة للمحددة';

  @override
  String get helpIsolateObjects => 'إخفاء كل شيء عدا الكائنات المحددة';

  @override
  String get helpLayiso => 'إظهار طبقات الكائنات المحددة فقط';

  @override
  String get helpLayuniso => 'استعادة الطبقات التي أخفاها LAYISO أو قفلها';

  @override
  String get helpLayoff => 'إيقاف طبقات الكائنات المحددة';

  @override
  String get keywordSettings => 'الإعدادات';

  @override
  String get keywordOff => 'إيقاف';

  @override
  String promptSimilarBy(String properties) {
    return 'النوع نفسه و: $properties';
  }

  @override
  String get promptLayisoOthers => 'الطبقات الأخرى';

  @override
  String get noteNothingHidden => 'لا توجد كائنات مخفية';

  @override
  String get noteNoIsolatedLayers => 'لا توجد طبقات لاستعادتها';

  @override
  String get keywordLayer => 'الطبقة';

  @override
  String get keywordColor => 'اللون';

  @override
  String get keywordLinetype => 'نوع الخط';

  @override
  String get keywordLineweight => 'سماكة الخط';

  @override
  String get keywordName => 'الاسم';

  @override
  String get keywordLock => 'قفل';

  @override
  String get commandDonut => 'حلقة';

  @override
  String get helpSpline => 'منحنى ناعم عبر نقاط';

  @override
  String get helpXline => 'خط إنشاء بلا نهايات';

  @override
  String get helpRay => 'خط يبدأ من نقطة ولا ينتهي';

  @override
  String get helpDonut => 'حلقة أو قرص معبأ';

  @override
  String get helpList => 'عرض طبقة الكائنات وموضعها وحجمها';

  @override
  String get helpId => 'عرض إحداثيات نقطة';

  @override
  String get helpCal => 'حساب عملية';

  @override
  String get promptExpression => 'اكتب عملية حسابية';

  @override
  String get keywordHorizontal => 'أفقي';

  @override
  String get keywordVertical => 'رأسي';

  @override
  String get keywordBisect => 'منصف';

  @override
  String get keywordThrough => 'عبر نقطة';

  @override
  String get keywordMethod => 'الطريقة';

  @override
  String get keywordFitPoints => 'ملاءمة';

  @override
  String get keywordControl => 'تحكم';

  @override
  String get promptThroughPoint => 'حدد نقطة المرور';

  @override
  String get promptXlineAngle => 'أدخل زاوية الخط <0>';

  @override
  String get promptSelectLine => 'حدد خطًا مستقيمًا';

  @override
  String get promptAngleVertex => 'حدد رأس الزاوية';

  @override
  String get promptAngleStart => 'حدد نقطة بداية الزاوية';

  @override
  String get promptAngleEnd => 'حدد نقطة نهاية الزاوية';

  @override
  String get promptOffsetOrThrough => 'حدد مسافة الإزاحة <عبر نقطة>';

  @override
  String get noteNotALine => 'هذا الكائن ليس خطًا مستقيمًا';

  @override
  String get promptSplineMethod => 'الرسم عبر نقاط الملاءمة أم بنقاط التحكم؟';

  @override
  String get promptFirstControlPoint => 'حدد نقطة التحكم الأولى';

  @override
  String get promptNextControlPoint => 'حدد نقطة التحكم التالية';

  @override
  String get promptStartTangent => 'حدد مماس البداية (Enter لنهاية طبيعية)';

  @override
  String get promptEndTangent => 'حدد مماس النهاية (Enter لنهاية طبيعية)';

  @override
  String promptDonutInner(String diameter) {
    return 'حدد القطر الداخلي <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'حدد القطر الخارجي <$diameter>';
  }

  @override
  String get promptDonutCenter => 'حدد مركز الحلقة (Enter للإنهاء)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'الكائنات: $countString، الطول الإجمالي $length';
  }

  @override
  String get helpDimradius => 'نصف قطر دائرة أو قوس';

  @override
  String get helpDimdiameter => 'قطر دائرة أو قوس';

  @override
  String get helpDimangular => 'الزاوية بين خطين أو لقوس أو عند رأس';

  @override
  String get helpDimordinate => 'الإحداثي X أو Y لنقطة';

  @override
  String get helpDimcontinue => 'أبعاد متتالية من آخر بُعد';

  @override
  String get helpDimbaseline => 'أبعاد من بداية آخر بُعد نفسها';

  @override
  String get keywordAligned => 'موازٍ';

  @override
  String get keywordAngular => 'زاوي';

  @override
  String get keywordOrdinate => 'إحداثي';

  @override
  String get keywordContinue => 'متابعة';

  @override
  String get keywordBaseline => 'خط الأساس';

  @override
  String get keywordSelect => 'تحديد';

  @override
  String get keywordXdatum => 'الإحداثي X';

  @override
  String get keywordYdatum => 'الإحداثي Y';

  @override
  String get promptDimArc => 'حدد قوسًا أو دائرة';

  @override
  String get promptDimAngle => 'حدد قوسًا أو دائرة أو خطًا (Enter لتحديد رأس)';

  @override
  String get promptDimSecondLine => 'حدد الخط الثاني';

  @override
  String get promptDimVertex => 'حدد رأس الزاوية';

  @override
  String get promptDimAngleFirst => 'حدد نقطة نهاية الزاوية الأولى';

  @override
  String get promptDimAngleSecond => 'حدد نقطة نهاية الزاوية الثانية';

  @override
  String get promptDimArcLocation => 'حدد موضع قوس البُعد';

  @override
  String get promptDimFeature => 'حدد النقطة المراد قياسها';

  @override
  String get promptDimLeaderEnd => 'حدد نقطة نهاية خط الإشارة';

  @override
  String get promptDimSelect =>
      'حدد البُعد المراد المتابعة منه قرب الطرف المطلوب';

  @override
  String get noteDimArc => 'اختر قوسًا أو دائرة.';

  @override
  String get noteDimAngle => 'اختر قوسًا أو دائرة أو خطًا.';

  @override
  String get noteDimLine => 'اختر خطًا.';

  @override
  String get noteDimParallel => 'هذان الخطان متوازيان، فلا توجد زاوية بينهما.';

  @override
  String get noteDimNone => 'لا يوجد بُعد للمتابعة منه بعد.';

  @override
  String get noteDimContinue => 'لا يمكن المتابعة من أبعاد نصف القطر والقطر.';

  @override
  String get commandPedit => 'تحرير الخط المتعدد';

  @override
  String get helpPedit => 'تحرير خط متعدد: الوصل والعرض والرؤوس والمنحنيات';

  @override
  String get keywordOpen => 'فتح';

  @override
  String get keywordDecurve => 'تقويم';

  @override
  String get keywordReverse => 'عكس';

  @override
  String get keywordAddVertex => 'إضافة رأس';

  @override
  String get keywordRemoveVertex => 'إزالة رأس';

  @override
  String get keywordMultiple => 'متعدد';

  @override
  String get promptPedit => 'حدد خطًا متعددًا أو خطًا أو قوسًا';

  @override
  String get promptPeditOption => 'اختر ما تريد تغييره (Enter للإنهاء)';

  @override
  String get promptPeditWidth => 'حدد العرض الجديد لكل المقاطع';

  @override
  String get promptAddVertex =>
      'انقر على الخط المتعدد حيث تريد إضافة رأس (Enter عند الانتهاء)';

  @override
  String get promptPlaceVertex => 'حدد موقع الرأس الجديد';

  @override
  String get promptRemoveVertex =>
      'انقر على الرأس المراد إزالته (Enter عند الانتهاء)';

  @override
  String get notePeditUnsupported =>
      'يمكن تحرير الخطوط المتعددة والخطوط والأقواس فقط بهذه الطريقة';

  @override
  String get notePeditNoCurve => 'يحتاج المنحنى إلى ثلاث نقاط على الأقل';

  @override
  String get noteVertexNeeded => 'يحتاج الخط المتعدد إلى رؤوسه المتبقية';

  @override
  String get osnapTangent => 'مماس';

  @override
  String get osnapNone => 'بلا';

  @override
  String noteNoSnap(String snap) {
    return 'غير موجود هنا: $snap';
  }

  @override
  String get noteHeightIgnored => 'تم تجاهل قيمة Z';

  @override
  String get helpMspace => 'العمل على النموذج داخل إطار عرض في التخطيط';

  @override
  String get helpPspace => 'العودة من إطار العرض إلى التخطيط';

  @override
  String get noteNoViewport =>
      'لا يوجد في هذا التخطيط إطار عرض للعمل فيه. ارسم واحدًا باستخدام MVIEW.';

  @override
  String get freezeInViewport => 'تجميد في إطار العرض هذا';

  @override
  String get thawInViewport => 'إلغاء التجميد في إطار العرض هذا';

  @override
  String get keywordStyle => 'النمط';

  @override
  String get newLayout => 'تخطيط جديد';

  @override
  String get copyLayout => 'نسخ التخطيط';

  @override
  String get renameLayout => 'إعادة تسمية التخطيط';

  @override
  String get deleteLayout => 'حذف التخطيط';

  @override
  String get pageSetup => 'إعداد الصفحة';

  @override
  String get layoutMenu => 'خيارات التخطيط';

  @override
  String get layoutNameTaken => 'يوجد تخطيط بهذا الاسم';

  @override
  String get layoutNameInvalid =>
      'لا يمكن أن يزيد الاسم على 255 حرفًا أو أن يحتوي على أي من < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'سحابة مراجعة';

  @override
  String get commandOverkill => 'إزالة المكرر';

  @override
  String get commandPurge => 'تنظيف';

  @override
  String get helpCloud => 'سحابة مراجعة حول تغيير';

  @override
  String get helpOverkill => 'إزالة الكائنات المكررة والمتراكبة';

  @override
  String get helpPurge => 'إزالة الكتل والطبقات والأنماط غير المستخدمة';

  @override
  String get keywordArcLength => 'طول القوس';

  @override
  String get keywordRectangular => 'مستطيل';

  @override
  String get keywordPolygonal => 'مضلع';

  @override
  String get keywordBlocks => 'الكتل';

  @override
  String get keywordLayers => 'الطبقات';

  @override
  String get keywordLinetypes => 'أنواع الخطوط';

  @override
  String get keywordTextStyles => 'أنماط النص';

  @override
  String get keywordDimStyles => 'أنماط الأبعاد';

  @override
  String promptCloudArc(String length) {
    return 'حدد طول القوس <$length>';
  }

  @override
  String get promptCloudObject => 'حدد الكائن المراد تحويله إلى سحابة';

  @override
  String get promptPurge => 'اختر ما تريد إزالته (Enter للإنهاء)';

  @override
  String get noteCloudUnsupported => 'لا يمكن تحويل هذا الكائن إلى سحابة';

  @override
  String get noteNoDuplicates => 'لا توجد كائنات مكررة أو متراكبة';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'المكررات المزالة: $duplicatesString، المدمجة في غيرها: $joinedString';
  }

  @override
  String get noteNothingUnused => 'لا يوجد شيء غير مستخدم لإزالته';

  @override
  String noteUnused(String list) {
    return 'غير مستخدم: $list';
  }

  @override
  String notePurged(String list) {
    return 'أزيل: $list';
  }

  @override
  String get promptBlocksAlong => 'هل تُدار الكتل لتتبع الكائن؟ <نعم>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'الكتل المضافة: $countString';
  }

  @override
  String get commandClipViewport => 'قص إطار العرض';

  @override
  String get helpVpclip => 'قص إطار العرض إلى شكل آخر';

  @override
  String get promptViewport => 'حدد إطار عرض';

  @override
  String get promptViewportShape => 'حدد كائنًا مغلقًا ليكون حافة إطار العرض';

  @override
  String get noteViewportShape =>
      'يمكن قص إطار العرض إلى خط متعدد مغلق أو دائرة أو قطع ناقص أو منحنى مغلق يقع مسطحًا على الورقة.';

  @override
  String get keywordDelete => 'حذف';

  @override
  String get promptLeaderStart => 'حدد ما يشير إليه السهم';

  @override
  String get promptLeaderNext => 'حدد النقطة التالية (Enter لكتابة الملاحظة)';

  @override
  String get promptLeaderText => 'أدخل الملاحظة (Enter لعدم الإضافة)';

  @override
  String get helpLeader => 'سهم مع ملاحظة';

  @override
  String get promptPolyline2d => 'حدد خطًا متعددًا ثنائي الأبعاد';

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

    return 'الزوايا المعدّلة: $doneString، المتروكة كما هي: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'يعمل CHAMFER على الخطوط وعلى مقطعين من خط متعدد واحد ثنائي الأبعاد.';

  @override
  String get keywordArea => 'المساحة';

  @override
  String get keywordDimensions => 'الأبعاد';

  @override
  String promptLineWidth(String width) {
    return 'حدد عرض الخط <$width>';
  }

  @override
  String get promptRectArea => 'أدخل مساحة المستطيل';

  @override
  String get promptRectWidth => 'حدد عرض المستطيل';

  @override
  String get promptRectHeight => 'حدد ارتفاع المستطيل';

  @override
  String get promptRectSide => 'انقر على جهة الركن التي يقع فيها المستطيل';

  @override
  String get keywordTwoTangents => 'مماسان ونصف قطر';

  @override
  String get keywordThreeTangents => '3 مماسات';

  @override
  String get promptTangentFirst => 'حدد الكائن الأول الذي تلامسه الدائرة';

  @override
  String get promptTangentSecond => 'حدد الكائن الثاني الذي تلامسه الدائرة';

  @override
  String get promptTangentThird => 'حدد الكائن الثالث الذي تلامسه الدائرة';

  @override
  String promptTangentRadius(String radius) {
    return 'حدد نصف قطر الدائرة <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'يمكن أن تلامس الدائرة الخطوط والأقواس والدوائر والخطوط المتعددة ثنائية الأبعاد.';

  @override
  String get noteNoTangentCircle => 'لا توجد دائرة كهذه تلامس هذه الكائنات.';

  @override
  String get commandExtrude => 'بثق';

  @override
  String get commandRevolve => 'تدوير حول محور';

  @override
  String get commandSweep => 'سحب على مسار';

  @override
  String get commandLoft => 'وصل المقاطع';

  @override
  String get helpExtrude => 'إنشاء مجسم برفع محيط';

  @override
  String get helpRevolve => 'إنشاء مجسم بتدوير محيط حول محور';

  @override
  String get helpSweep => 'إنشاء مجسم بسحب محيط على مسار';

  @override
  String get helpLoft => 'إنشاء مجسم بين محيطات بعضها فوق بعض';

  @override
  String get keywordTaper => 'استدقاق';

  @override
  String promptExtrudeHeight(String height) {
    return 'حدد ارتفاع البثق <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'حدد زاوية الاستدقاق <$angle>';
  }

  @override
  String get promptAxisStart => 'حدد بداية المحور';

  @override
  String get promptAxisEnd => 'حدد نهاية المحور';

  @override
  String get promptAxisObject => 'حدد خطًا ليكون المحور';

  @override
  String promptRevolveAngle(String angle) {
    return 'حدد زاوية التدوير حول المحور <$angle>';
  }

  @override
  String get promptSweepPath => 'حدد مسار السحب';

  @override
  String get notePathUnsupported =>
      'يمكن أن يكون المسار خطًا أو منحنى أو لولبًا أو خطًا متعددًا ثنائي الأبعاد. الخطوط المتعددة ثلاثية الأبعاد والخطوط المائلة غير مدعومة بعد.';

  @override
  String get promptLoftSection =>
      'حدد محيطات مغلقة من الأسفل إلى الأعلى (Enter عند الانتهاء)';

  @override
  String get promptLoftTip => 'حدد النقطة التي ينتهي عندها المجسم';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'حدد ارتفاع المحيط $number فوق السابق <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'يلزم محيط مغلق: دائرة أو خط متعدد مغلق أو خطوط وأقواس متصلة.';

  @override
  String noteSolidFailed(String reason) {
    return 'لا يمكن إنشاء المجسم: $reason';
  }

  @override
  String get commandUnion => 'اتحاد';

  @override
  String get commandSubtract => 'طرح';

  @override
  String get commandIntersect => 'تقاطع';

  @override
  String get helpUnion => 'دمج المجسمات في مجسم واحد';

  @override
  String get helpSubtract => 'طرح مجسمات من أخرى';

  @override
  String get helpIntersect => 'الإبقاء على الجزء المشترك بين المجسمات فقط';

  @override
  String get promptSolidsToCombine =>
      'حدد المجسمات المراد دمجها (Enter عند الانتهاء)';

  @override
  String get promptSolidsToCutAway =>
      'حدد المجسمات المراد طرحها (Enter عند الانتهاء)';

  @override
  String get noteNeedsSolids => 'لم يتم تحديد عدد كافٍ من المجسمات.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'تم استبعاد: $countString. لا يمكن دمج قطع الصفائح المعدنية أو القطع المعكوسة أو الممدودة أو الكائنات الأخرى.';
  }

  @override
  String get noteSeenFromEdge => 'أدر العرض قليلاً: مستوى الرسم يظهر من حافته';

  @override
  String get showAllLayers => 'إظهار كل الطبقات';

  @override
  String get hideAllLayers => 'إخفاء كل الطبقات';

  @override
  String get promptPartsToCutFrom =>
      'حدد المجسمات أو قطعة صفائح معدنية واحدة للطرح منها (Enter عند الانتهاء)';

  @override
  String get noteSheetAlone =>
      'تُقطع الصفائح المعدنية قطعة واحدة في كل مرة. تم استبعاد القطع الأخرى.';

  @override
  String get commandScanAlign => 'محاذاة المسح';

  @override
  String get helpScanAlign =>
      'جعل المسح ثلاثي الأبعاد مستويًا ومتعامدًا وعند الصفر';

  @override
  String get promptScanLevel =>
      'انقر الأرضية أو سطحًا آخر لجعله مستويًا، أو اضغط Enter للتخطي';

  @override
  String get promptScanSquare =>
      'انقر جدارًا أو جانبًا لجعله متعامدًا مع X وY، أو اضغط Enter للتخطي';

  @override
  String get promptScanZero =>
      'انقر نقطة لوضعها عند X 0 وY 0، أو اضغط Enter للإنهاء';

  @override
  String get promptScanLooking => 'جارٍ البحث عن الأرضية والجدران…';

  @override
  String get keywordAutomatic => 'تلقائي';

  @override
  String get noteNeedsScan => 'انقر مسحًا ثلاثي الأبعاد في العرض ثلاثي الأبعاد';

  @override
  String get noteScanNotFlat => 'لم يُعثر على سطح مستوٍ هناك';

  @override
  String get noteScanNotUpright => 'هذا سطح أفقي. انقر شيئًا قائمًا.';

  @override
  String measureGap(String length) {
    return 'بين السطحين $length';
  }

  @override
  String get helpMove3d =>
      'نقل الكائنات في أي اتجاه، بما في ذلك إلى أعلى وأسفل';

  @override
  String get helpRotate3d => 'تدوير الكائنات حول محور يمر بنقطة';

  @override
  String get helpRotateAxis => 'تدوير الكائنات حول أي خط في الفراغ';

  @override
  String get helpScale3d => 'تغيير مقياس الكائنات حول نقطة في الفراغ';

  @override
  String get helpMirror3d => 'عكس الكائنات في أي مستوى';

  @override
  String get helpArray3d => 'نسخ الكائنات في صفوف وأعمدة وطبقات، أو حول محور';

  @override
  String get promptAxisThrough => 'حدد نقطة على المحور';

  @override
  String get promptAxisCurve => 'حدد خطًا أو دائرة أو قوسًا';

  @override
  String get promptAxisDirection => 'حدد اتجاه المحور';

  @override
  String get promptAngleOrStart => 'حدد زاوية الدوران أو نقطة البداية';

  @override
  String get promptPlaneFirst => 'حدد النقطة الأولى على مستوى الانعكاس';

  @override
  String get promptPlaneSecond => 'حدد النقطة الثانية على مستوى الانعكاس';

  @override
  String get promptPlaneThird => 'حدد النقطة الثالثة على مستوى الانعكاس';

  @override
  String get promptPlaneThrough => 'حدد نقطة على المستوى';

  @override
  String get promptPlaneFacing => 'حدد نقطة يواجهها المستوى';

  @override
  String get promptPlaneObject =>
      'حدد دائرة أو قوسًا أو خطًا متعددًا مستويًا أو وجهًا';

  @override
  String get promptArrayType => 'حدد نوع المصفوفة';

  @override
  String get promptArrayLevels => 'أدخل عدد الطبقات <1>';

  @override
  String get promptArrayLevelGap => 'حدد المسافة بين الطبقات';

  @override
  String get promptArrayTurn => 'تدوير النسخ؟';

  @override
  String get noteNoAxis => 'ليس لهذا الكائن محور';

  @override
  String get noteNoPlane => 'هذا الكائن ليس مستويًا';

  @override
  String get keywordXaxis => 'المحور X';

  @override
  String get keywordYaxis => 'المحور Y';

  @override
  String get keywordZaxis => 'المحور Z';

  @override
  String get keywordFree => 'حر';

  @override
  String get keywordView => 'العرض';

  @override
  String get keywordPolar => 'قطبي';

  @override
  String get commandScanSlice => 'قص المسح';

  @override
  String get helpScanSlice => 'قص مسح ثلاثي الأبعاد إلى خطوط وأقواس ودوائر';

  @override
  String get promptScanSlice =>
      'انقر المسح عند الارتفاع المطلوب قصه، أو اكتب الارتفاع';

  @override
  String get promptScanSliceFrom => 'انقر نقطة يمر بها القص القائم';

  @override
  String get promptScanSliceTo => 'انقر نقطة ثانية للقص القائم';

  @override
  String get promptScanThickness =>
      'اكتب سُمك شريحة النقاط، أو اضغط Enter للسُمك التلقائي';

  @override
  String get promptScanCutting => 'جارٍ البحث عن الخطوط والأقواس…';

  @override
  String get keywordUpright => 'قائم';

  @override
  String get keywordLevel => 'أفقي';

  @override
  String get keywordThickness => 'السُمك';

  @override
  String get noteScanNothingCut =>
      'لم يُعثر على خطوط هناك. جرّب ارتفاعًا أو مكانًا آخر.';

  @override
  String noteScanCut(int count) {
    return 'عدد الحدود المرسومة على الطبقة Scan slice: $count';
  }

  @override
  String get noteSheetMetalSize =>
      'لا يتم تغيير مقياس قطع الصفائح المعدنية: غيّر أبعادها بدلاً من ذلك';

  @override
  String get noteDimUnsure =>
      'لا يمكن معرفة المقاس الحقيقي بين هاتين النقطتين من هذا المسقط، لذلك يعرض البُعد علامة استفهام حمراء. اختر نقاطًا على حواف القطعة، أو مسقطًا يُظهرها من الأمام مباشرة.';

  @override
  String get noteDimAtAngle =>
      'هذا المنظر مائل، لذا فالقياس هو قياس الورقة. اختر النقطتين على حواف النموذج للحصول على القياس الحقيقي.';

  @override
  String get commandHelix => 'لولب';

  @override
  String get helpHelix => 'رسم لولب لسحب نابض أو سن لولبي على طوله';

  @override
  String promptHelixTopRadius(String radius) {
    return 'حدد نصف القطر العلوي <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'حدد القطر العلوي <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'حدد ارتفاع اللولب <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'حدد عدد اللفات <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'حدد ارتفاع كل لفة <$pitch>';
  }

  @override
  String get noteHelixTurns => 'يمكن أن يحتوي اللولب على 500 لفة كحد أقصى.';

  @override
  String get keywordTurns => 'اللفات';

  @override
  String get keywordPitch => 'الخطوة';

  @override
  String get keywordLeftHand => 'يساري';

  @override
  String get keywordRightHand => 'يميني';

  @override
  String get noteFitsRefuse => 'التركيبات لا تسمح بذلك، لم يتم نقل أي شيء';

  @override
  String get noteFitsShort => 'منعته التركيبات من الوصول إلى هناك';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'القطع المركبة التي انتقلت معه: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'القطع التي فقدت تركيباتها: $countString';
  }

  @override
  String get commandViewportSettings => 'إعدادات إطار العرض';

  @override
  String get helpVpset => 'اسم إطار العرض ومقياسه ومنظره وقفله';

  @override
  String get promptViewportSetting => 'ما المراد تغييره';

  @override
  String get promptViewportName => 'اسم إطار العرض';

  @override
  String get promptViewportScale => 'المقياس، مثل 1:50';

  @override
  String get promptViewportView => 'جهة النظر';

  @override
  String get noteViewportLocked =>
      'إطار العرض مقفل. ألغِ قفله لتغيير مقياسه أو منظره.';

  @override
  String get keywordOn => 'تشغيل';

  @override
  String get keywordUnlock => 'إلغاء القفل';

  @override
  String get viewCurrent => 'المنظر ثلاثي الأبعاد الحالي';

  @override
  String get viewTop => 'علوي';

  @override
  String get viewBottom => 'أسفل';

  @override
  String get viewFront => 'أمامي';

  @override
  String get viewBack => 'خلف';

  @override
  String get viewLeft => 'يسار';

  @override
  String get viewRight => 'أيمن';

  @override
  String get viewSouthwest => 'أيزومتري جنوبي غربي';

  @override
  String get viewSoutheast => 'أيزومتري جنوبي شرقي';

  @override
  String get viewNortheast => 'أيزومتري شمالي شرقي';

  @override
  String get viewNorthwest => 'أيزومتري شمالي غربي';

  @override
  String get commandViewBase => 'مسقط ثنائي الأبعاد';

  @override
  String get commandViewProj => 'مسقط جانبي';

  @override
  String get commandFlatshot => 'خطوط مسطحة';

  @override
  String get helpViewBase =>
      'رسم القطع ثلاثية الأبعاد من جهة واحدة ثم الجهات المجاورة لها';

  @override
  String get helpViewProj => 'رسم الجهات المجاورة لمسقط ثنائي الأبعاد';

  @override
  String get helpFlatshot =>
      'رسم القطع ثلاثية الأبعاد كما تظهر الآن كخطوط عادية';

  @override
  String get promptSelectParts =>
      'حدد القطع ثلاثية الأبعاد، أو اضغط Enter للنموذج كله';

  @override
  String get promptViewSide => 'اختر الجهة التي تنظر إليها';

  @override
  String promptViewScale(String scale) {
    return 'حدد مقياس المسقط، مثل 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'حدد مسقطًا ثنائي الأبعاد';

  @override
  String get promptViewPosition => 'حدد موضع المسقط';

  @override
  String get promptProjectedView =>
      'حدد موضع مسقط جانبي، أو اضغط Enter للإنهاء';

  @override
  String get noteNoParts => 'لا توجد قطع ثلاثية الأبعاد لرسمها';

  @override
  String get noteHiddenLinesOn => 'ستظهر الخطوط المخفية';

  @override
  String get noteHiddenLinesOff => 'لن تظهر الخطوط المخفية';

  @override
  String get noteTangentLinesOn => 'ستظهر خطوط التماس';

  @override
  String get noteTangentLinesOff => 'لن تظهر خطوط التماس';

  @override
  String noteNotAScale(String text) {
    return '$text ليس مقياسًا';
  }

  @override
  String get keywordOrientation => 'الاتجاه';

  @override
  String get keywordHidden => 'الخطوط المخفية';

  @override
  String get keywordTangent => 'خطوط التماس';

  @override
  String get keywordThirdAngle => 'الزاوية الثالثة';

  @override
  String get keywordFirstAngle => 'الزاوية الأولى';

  @override
  String get keywordSwIso => 'أيزومتري جنوبي غربي';

  @override
  String get keywordSeIso => 'أيزومتري جنوبي شرقي';

  @override
  String get keywordNeIso => 'أيزومتري شمالي شرقي';

  @override
  String get keywordNwIso => 'أيزومتري شمالي غربي';

  @override
  String get promptExtrudeFrom =>
      'حدد نقطة، ثم مقدار انزياح الطرف الآخر جانبيًا';

  @override
  String get promptExtrudeTo => 'حدد إلى أين يذهب الطرف الآخر من تلك النقطة';

  @override
  String get promptExtrudePath => 'حدد خطًا مائلاً أو منحنى لاتباعه';

  @override
  String get keywordPath => 'المسار';

  @override
  String get keywordSmooth => 'أملس';

  @override
  String get keywordStraight => 'مستقيم';

  @override
  String get keywordNormal => 'أطراف متعامدة';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count بُعد في التخطيطات لم تعد تطابق النموذج. هي معلّمة بالأحمر: اسحب أطرافها إلى موضعها الصحيح.',
      many:
          '$count بُعدًا في التخطيطات لم تعد تطابق النموذج. هي معلّمة بالأحمر: اسحب أطرافها إلى موضعها الصحيح.',
      few:
          '$count أبعاد في التخطيطات لم تعد تطابق النموذج. هي معلّمة بالأحمر: اسحب أطرافها إلى موضعها الصحيح.',
      two: 'بُعدان في التخطيطات لم يعودا يطابقان النموذج. هما معلّمان بالأحمر: اسحب أطرافهما إلى موضعها الصحيح.',
      one: 'بُعد واحد في تخطيط لم يعد يطابق النموذج. هو معلّم بالأحمر: اسحب طرفيه إلى موضعهما الصحيح.',
      zero: 'لا توجد أبعاد غير مطابقة.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'مسقط مقطعي';

  @override
  String get helpViewSection => 'قطع القطع على طول خط في مسقط ثنائي الأبعاد';

  @override
  String get promptSectionStart => 'حدد بداية خط القطع';

  @override
  String get promptSectionNext => 'حدد النقطة التالية لخط القطع';

  @override
  String get promptSectionMiddle => 'حدد مكان انتهاء القطع في وسط القطع';

  @override
  String get promptSectionPosition => 'حدد موضع المسقط المقطعي';

  @override
  String get keywordFullSection => 'مقطع كامل';

  @override
  String get keywordHalfSection => 'نصف مقطع';

  @override
  String get keywordSteppedSection => 'مقطع متدرج';

  @override
  String get commandScanFit => 'ملاءمة قطعة مع المسح';

  @override
  String get helpScanFit =>
      'ملاءمة قطعة صفائح معدنية قابلة للتحرير مع مسحها ثلاثي الأبعاد';

  @override
  String get commandScanCompare => 'مقارنة المسح بالقطع';

  @override
  String get helpScanCompare =>
      'إظهار بعد المسح ثلاثي الأبعاد عن القطع بالألوان';

  @override
  String get keywordRound => 'تقريب';

  @override
  String get keywordOtherside => 'الجانب الآخر';

  @override
  String promptScanFit(String size) {
    return 'اضغط Enter لملاءمة قطعة صفائح معدنية مع المسح، مع تقريب المقاسات إلى $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'انقر المسح المراد ملاءمة قطعة صفائح معدنية معه، مع تقريب المقاسات إلى $size';
  }

  @override
  String get promptScanFitRound =>
      'اكتب ما تُقرَّب إليه المقاسات، أو 0 لإبقائها كما قيست';

  @override
  String get promptScanFitThickness =>
      'اكتب سماكة الصفيحة، أو اضغط Enter لقياسها';

  @override
  String get promptScanFitting =>
      'جارٍ البحث عن الأوجه المستوية والثنيات والثقوب…';

  @override
  String get promptScanComparing => 'جارٍ قياس المسافة من المسح إلى القطع…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'صفيحة بسماكة $thickness (المقيسة $measured)، الثنيات: $bends، الثقوب: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'صفيحة بسماكة $thickness، الثنيات: $bends، الثقوب: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'نصف المسح ضمن $half من القطعة، و95% ضمن $most';
  }

  @override
  String get noteScanUnproven =>
      'لم يُثبت بعد على عمليات مسح حقيقية. تحقق من المقاسات على القطعة الحقيقية قبل تصنيع أي شيء.';

  @override
  String get noteScanSideUnknown =>
      'لا يُظهر المسح في أي جانب توجد المادة. إن كان خطأ فتراجع واستخدم «الجانب الآخر».';

  @override
  String get noteScanOtherSideOn => 'توضع المادة على الجانب الآخر من المسح';

  @override
  String get noteScanOtherSideOff => 'توضع المادة على الجانب المرجح من المسح';

  @override
  String noteScanLeftOut(int count) {
    return 'قطع مستوية متروكة لعدم العثور على ثنية تصلها: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'فجوات في المسح تم ملؤها: $count. تحقق من أن أيًا منها ليس ثقبًا.';
  }

  @override
  String get noteScanFewEdges =>
      'حواف الصفيحة بالكاد موجودة في المسح، لذا فإن محيطها أقل يقينًا';

  @override
  String get noteScanOneSide =>
      'جانب واحد فقط من الصفيحة موجود في المسح، لذا لا يمكن قياس سماكتها';

  @override
  String get noteScanNoSheet => 'لم يُعثر على صفيحة مستوية في المسح';

  @override
  String get noteScanNoFit => 'لا توجد قطعة صفائح معدنية تلائم المسح';

  @override
  String get noteScanNoPart => 'لا توجد قطعة قرب المسح';

  @override
  String get scanLegendInside => 'داخل';

  @override
  String get scanLegendOutside => 'خارج';

  @override
  String get scanLegendFar => 'الرمادي ليس قرب أي قطعة';

  @override
  String get commandViewEdit => 'تعديل المسقط';

  @override
  String get helpViewEdit => 'تغيير خطوط المساقط ثنائية الأبعاد ومقياسها';

  @override
  String get promptSelectViews => 'حدد المساقط ثنائية الأبعاد';

  @override
  String get promptEditView => 'اختر ما تريد تغييره، أو اضغط Enter للإنهاء';

  @override
  String get noteNoViews =>
      'لا يوجد بين هذه العناصر مسقط ثنائي الأبعاد لأجزاء ثلاثية الأبعاد';

  @override
  String get noteCenterLinesOn => 'ستظهر خطوط المركز';

  @override
  String get noteCenterLinesOff => 'لن تظهر خطوط المركز';

  @override
  String get keywordCenterLines => 'خطوط المركز';

  @override
  String get commandFourViews => 'أربعة مناظر';

  @override
  String get helpVports =>
      'مناظر أمامية وعلوية وجانبية ومن الزاوية للنموذج في تخطيط';

  @override
  String promptFourViews(String projection) {
    return 'الركن الأول للمناظر الأربعة ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'لا يوجد في النموذج ما يُعرض، أو لا توجد مساحة للمناظر.';

  @override
  String get commandAlignViewport => 'محاذاة إطارات العرض';

  @override
  String get helpVpalign => 'محاذاة ما يعرضه إطار عرض مع إطار آخر';

  @override
  String get promptAlignViewportTo => 'إطار العرض المراد المحاذاة معه';

  @override
  String get promptAlignViewport => 'إطار العرض المراد محاذاته';

  @override
  String get noteViewportsNotInLine =>
      'لا يوجد اتجاه مشترك بين هذين المنظرين للمحاذاة.';

  @override
  String get selectLayerObjects => 'تحديد كائناتها';

  @override
  String get zoomToLayer => 'تكبير إلى الطبقة';

  @override
  String noteNothingOnLayer(String layer) {
    return 'لا يوجد على الطبقة $layer ما يمكن عرضه أو تحديده هنا.';
  }

  @override
  String get commandLayerCurrent => 'جعل الطبقة حالية';

  @override
  String get commandToCurrentLayer => 'نقل إلى الطبقة الحالية';

  @override
  String get commandThawLayers => 'إلغاء تجميد كل الطبقات';

  @override
  String get commandTurnOnLayers => 'تشغيل كل الطبقات';

  @override
  String get promptLayerObject => 'حدد كائنًا على الطبقة';

  @override
  String noteCurrentLayer(String name) {
    return 'الطبقة الحالية: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'لا يمكن تجميد الطبقة الحالية';

  @override
  String get commandViewportLayers => 'طبقات إطار العرض';

  @override
  String get helpVplayer =>
      'إخفاء الطبقات أو تغيير ألوانها في إطار عرض واحد فقط';

  @override
  String get promptViewportLayers =>
      'انقر على كائن في الطبقة، أو اكتب أسماء الطبقات';

  @override
  String promptViewportLayer(String layers) {
    return '$layers في إطار العرض هذا';
  }

  @override
  String get promptLayerColor => 'رقم اللون (1 إلى 255) أو أحمر,أخضر,أزرق';

  @override
  String noteNoSuchLayer(String name) {
    return 'لا توجد طبقة باسم $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name ليس لونًا';
  }

  @override
  String get keywordReset => 'إعادة تعيين';

  @override
  String onlyInViewport(String viewport) {
    return 'فقط في $viewport';
  }

  @override
  String get colorInViewport => 'اللون في إطار العرض هذا';

  @override
  String get colorAsLayer => 'مثل الطبقة';

  @override
  String get undoRenameBlock => 'إعادة تسمية الكتلة';

  @override
  String get undoDeleteBlock => 'حذف الكتلة';

  @override
  String get selectBlockCopies => 'تحديد نسخها';

  @override
  String get zoomToBlockCopies => 'التكبير إلى نسخها';

  @override
  String noteBlockNotHere(String name) {
    return 'لا توجد هنا نسخة من الكتلة \"$name\" لعرضها أو تحديدها.';
  }

  @override
  String get commandViewDetail => 'مسقط تفصيلي';

  @override
  String get helpViewDetail => 'رسم جزء من مسقط ثنائي الأبعاد بمقياس أكبر';

  @override
  String get promptDetailCenter => 'حدد مركز التفصيل';

  @override
  String get promptDetailRadius => 'حدد نصف قطر التفصيل';

  @override
  String get promptDetailPosition => 'حدد موضع المسقط التفصيلي';

  @override
  String get commandViewBreak => 'قطع المسقط';

  @override
  String get helpViewBreak => 'حذف وسط مسقط ثنائي الأبعاد طويل';

  @override
  String get promptBreakStart => 'حدد بداية القطع';

  @override
  String get promptBreakEnd => 'حدد نهاية القطع';

  @override
  String get noteBreakTooShort => 'القطع أقصر من أن يحذف شيئًا';

  @override
  String get keywordRestoreView => 'استعادة';

  @override
  String get commandViewUpdate => 'تحديث المساقط';

  @override
  String get helpViewUpdate =>
      'إعادة رسم المساقط ثنائية الأبعاد بعد تغيير الأجزاء';

  @override
  String get promptUpdateViews =>
      'حدد المساقط ثنائية الأبعاد، أو اضغط Enter لتحديدها كلها';

  @override
  String get noteViewsUpdated => 'المساقط محدّثة';

  @override
  String get noteViewsKept =>
      'تُركت مساقط الأجزاء المحذوفة كما كانت. والمساقط الأخرى محدّثة.';

  @override
  String get commandRuledShell => 'غلاف مسطّر';

  @override
  String get helpRuledShell => 'ثني صفيحة بين محيطين، كما في مجاري الهواء';

  @override
  String get keywordInside => 'الداخل';

  @override
  String get keywordOutside => 'الخارج';

  @override
  String get promptRuledLower => 'حدد المحيط السفلي، مغلقًا أو مفتوحًا';

  @override
  String get promptRuledUpper => 'حدد المحيط العلوي';

  @override
  String promptRuledHeight(String distance) {
    return 'حدد ارتفاع المحيط العلوي فوق السفلي <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'حدد سماكة الصفيحة <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'حدد نصف قطر الثني الداخلي <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'اختر دائرة أو قوسًا أو خطًا متعددًا بلا منحنيات حرة.';

  @override
  String get noteRuledMixed =>
      'يجب أن يكون المحيطان مغلقين معًا أو مفتوحين معًا.';

  @override
  String get commandXattach => 'إرفاق رسم';

  @override
  String get commandXref => 'مرجع خارجي';

  @override
  String get helpXref => 'إعادة تحميل مرجع خارجي أو فصله أو دمجه';

  @override
  String promptXrefPlace(String name) {
    return 'حدد موضع $name';
  }

  @override
  String get promptXrefName => 'أدخل اسم المرجع';

  @override
  String promptXrefAction(String name) {
    return 'ماذا تريد أن تفعل بـ $name؟';
  }

  @override
  String get noteNoXrefs => 'لا يعرض هذا الرسم ملفات أخرى.';

  @override
  String noteXrefNotRead(String name) {
    return 'لم يُقرأ ملف $name.';
  }

  @override
  String get keywordReload => 'إعادة التحميل';

  @override
  String get keywordDetach => 'فصل';

  @override
  String get keywordBind => 'دمج';

  @override
  String get noteSheetJoinAlone =>
      'تُدمج المجسمات مع قطعة صفائح معدنية واحدة في كل مرة. تم استبعاد القطع الأخرى.';

  @override
  String get commandPull => 'الدفع والسحب';

  @override
  String get helpPull => 'سحب وجه مستوٍ من مجسم إلى الخارج أو دفعه إلى الداخل';

  @override
  String get promptPullFace => 'حدد وجهًا مستويًا من مجسم';

  @override
  String get promptPullDistance =>
      'حدد مسافة سحب الوجه إلى الخارج، وأقل من صفر لدفعه إلى الداخل';

  @override
  String get notePullFlat => 'يمكن سحب الأوجه المستوية للمجسمات فقط.';

  @override
  String get notePullSheet =>
      'لا يمكن سحب أوجه قطع الصفائح المعدنية. غيّر أطوال شفاهها بدلاً من ذلك.';

  @override
  String get notePullLinked => 'هذه القطعة تابعة لملف آخر. غيّرها هناك.';

  @override
  String get notePullNone => 'لا يوجد مجسم عند هذه النقطة.';

  @override
  String get commandCutView => 'قص العرض';

  @override
  String get helpCutView => 'قص العرض ثلاثي الأبعاد بمستوى للنظر إلى الداخل';

  @override
  String get promptCutFace =>
      'انقر على وجه للقص بمحاذاته، أو داخل ثقب للقص عبر منتصفه';

  @override
  String get promptCutAt => 'انقر أو اكتب موضع القص';

  @override
  String get noteCutNothing => 'لا يوجد شيء ثلاثي الأبعاد لقصه.';

  @override
  String get keywordFlip => 'عكس';

  @override
  String get commandShell => 'تفريغ';

  @override
  String get helpShell => 'تفريغ مجسم مع ترك بعض وجوهه مفتوحة';

  @override
  String get promptShellFaces => 'انقر على وجوه المجسم التي تبقى مفتوحة';

  @override
  String promptShellWall(String thickness) {
    return 'انقر على وجوه أخرى تبقى مفتوحة، أو اكتب سماكة الجدران، أقل من صفر لجدران من الخارج <$thickness>';
  }

  @override
  String get noteShellOther => 'يجب أن تكون كل الوجوه على مجسم واحد.';

  @override
  String get noteShellSheet => 'لا يمكن تفريغ قطع الصفائح المعدنية.';

  @override
  String get keywordClosed => 'مغلق';

  @override
  String get commandMaterial => 'المادة';

  @override
  String get helpMaterial => 'تحديد مادة الأجزاء لمظهرها ووزنها';

  @override
  String get promptMaterialParts => 'حدد الأجزاء';

  @override
  String promptMaterialNow(String material) {
    return 'اختر مادة، الحالية $material';
  }

  @override
  String get promptMaterial => 'اختر مادة';

  @override
  String get promptMaterialName => 'اكتب اسم المادة';

  @override
  String promptMaterialDensity(String density) {
    return 'اكتب الكثافة بوحدة g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'اختر لمعان السطح';

  @override
  String get noteMaterialNone => 'لا يوجد بينها جزء يمكن أن تكون له مادة.';

  @override
  String get noteMaterialDensity => 'يجب أن تكون الكثافة أكبر من صفر.';

  @override
  String noteMaterialMass(String mass) {
    return 'الوزن: $mass kg';
  }

  @override
  String get keywordOther => 'أخرى';

  @override
  String get keywordNone => 'بدون';

  @override
  String get keywordFinish => 'السطح';

  @override
  String get materialSteel => 'فولاذ';

  @override
  String get materialStainless => 'فولاذ مقاوم للصدأ';

  @override
  String get materialGalvanized => 'فولاذ مجلفن';

  @override
  String get materialPainted => 'فولاذ مطلي';

  @override
  String get materialAluminum => 'ألومنيوم';

  @override
  String get materialBrass => 'نحاس أصفر';

  @override
  String get materialCopper => 'نحاس';

  @override
  String get materialPlastic => 'بلاستيك';

  @override
  String get materialRubber => 'مطاط';

  @override
  String get materialWood => 'خشب';

  @override
  String get finishPlain => 'عادي';

  @override
  String get finishMatte => 'مطفأ';

  @override
  String get finishGlossy => 'لامع';

  @override
  String get finishBrushed => 'مصقول بالفرشاة';

  @override
  String get finishPolished => 'مصقول كالمرآة';

  @override
  String get commandLight => 'الإضاءة';

  @override
  String get helpLight => 'اختيار مصدر الضوء في العرض ثلاثي الأبعاد';

  @override
  String get promptLight => 'انقر حيث يأتي الضوء';

  @override
  String promptLightSide(String angle) {
    return 'اكتب مقدار مجيئه من اليمين بالدرجات، وأقل من صفر لليسار <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'اكتب اتجاهه في المسقط بالدرجات من X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'اكتب مقدار مجيئه من الأعلى بالدرجات <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'اكتب السطوع بالنسبة المئوية <$percent>';
  }

  @override
  String get noteLightNoView => 'أدر الرسم في العرض ثلاثي الأبعاد أولاً.';

  @override
  String get noteLightBrightness => 'يجب أن يكون السطوع بين 20 و300 بالمئة.';

  @override
  String get keywordBrightness => 'السطوع';

  @override
  String get keywordViewer => 'المشاهد';

  @override
  String get keywordModel => 'النموذج';
}
