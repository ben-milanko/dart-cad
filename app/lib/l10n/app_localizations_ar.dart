// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'عرض رسومات DWG وDXF وDGN وتحريرها';

  @override
  String get openDrawing => 'فتح رسم';

  @override
  String get newDrawing => 'رسم جديد';

  @override
  String get sampleModel => 'نموذج تجريبي';

  @override
  String dropHint(String shortcut) {
    return 'أو أفلت ملفًا هنا · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018 وDXF وDGN V7 وV8 وSTEP وIGES وSAT وPDF';

  @override
  String get recentFiles => 'الأخيرة';

  @override
  String get clearRecent => 'مسح';

  @override
  String get removeFromList => 'إزالة من القائمة';

  @override
  String get cancel => 'إلغاء';

  @override
  String get ok => 'موافق';

  @override
  String get close => 'إغلاق';

  @override
  String get discardTitle => 'تجاهل التغييرات؟';

  @override
  String discardBody(String name) {
    return 'يحتوي $name على تغييرات لم تُحفظ.';
  }

  @override
  String get discard => 'تجاهل';

  @override
  String overwriteTitle(String name) {
    return 'استبدال $name؟';
  }

  @override
  String overwriteOmitted(String items) {
    return 'سيُحذف من الملف: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'سيُحفظ بشكل مبسّط: $items';
  }

  @override
  String get overwriteUnreadable => 'تعذّرت قراءة أجزاء من هذا الملف وستُفقد.';

  @override
  String dgnUnsaved(String items) {
    return 'تغييرات لا يمكن حفظها بتنسيق DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'الحفظ بتنسيق DGN ميزة جديدة. تحقق من الملف المحفوظ في MicroStation قبل الاعتماد عليه.';

  @override
  String get saveCopy => 'حفظ نسخة…';

  @override
  String get overwrite => 'استبدال';

  @override
  String get untitled => 'بلا عنوان';

  @override
  String get drawing => 'رسم';

  @override
  String get dxfFileType => 'رسم DXF';

  @override
  String get dgnFileType => 'رسم DGN';

  @override
  String get drawingsFileType => 'الرسومات';

  @override
  String couldNotSave(String name, String error) {
    return 'تعذّر حفظ $name: $error';
  }

  @override
  String saved(String name) {
    return 'تم حفظ $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'تعذّر فتح منتقي الملفات: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'تعذّرت قراءة $name. ربما نُقل أو حُذف.';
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
          'تعذّرت قراءة أجزاء من هذا الرسم ($countString خطأ). راجع معلومات الرسم.',
      many:
          'تعذّرت قراءة أجزاء من هذا الرسم ($countString خطأً). راجع معلومات الرسم.',
      few:
          'تعذّرت قراءة أجزاء من هذا الرسم ($countString أخطاء). راجع معلومات الرسم.',
      two: 'تعذّرت قراءة أجزاء من هذا الرسم (خطآن). راجع معلومات الرسم.',
      one: 'تعذّرت قراءة أجزاء من هذا الرسم (خطأ واحد). راجع معلومات الرسم.',
      zero: 'تعذّرت قراءة أجزاء من هذا الرسم. راجع معلومات الرسم.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'ليس ملف DWG أو DXF أو DGN أو STEP أو IGES أو SAT أو PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'تعذّرت قراءة $name: $error';
  }

  @override
  String opening(String name) {
    return 'جارٍ فتح $name…';
  }

  @override
  String get dropToOpen =>
      'أفلت ملف DWG أو DXF أو DGN أو STEP أو IGES أو SAT أو PDF لفتحه';

  @override
  String get info => 'معلومات';

  @override
  String get dismiss => 'إغلاق';

  @override
  String repeatCommand(String command) {
    return 'تكرار $command';
  }

  @override
  String get undo => 'تراجع';

  @override
  String undoNamed(String label) {
    return 'تراجع عن $label';
  }

  @override
  String get redo => 'إعادة';

  @override
  String redoNamed(String label) {
    return 'إعادة $label';
  }

  @override
  String get deselectAll => 'إلغاء تحديد الكل';

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String get undoPaste => 'لصق';

  @override
  String get propertiesTab => 'الخصائص';

  @override
  String get layersTab => 'الطبقات';

  @override
  String get zoomOut => 'تصغير (−)';

  @override
  String get zoomIn => 'تكبير (+)';

  @override
  String get zoomExtentsHome => 'تكبير إلى الحدود (Home)';

  @override
  String get zoomExtents => 'تكبير إلى الحدود';

  @override
  String get zoomSelection => 'تكبير إلى التحديد';

  @override
  String get propertiesAndLayers => 'الخصائص والطبقات';

  @override
  String get fileMenu => 'ملف';

  @override
  String get openFile => 'فتح…';

  @override
  String get save => 'حفظ';

  @override
  String get saveAsDxf => 'حفظ بتنسيق DXF…';

  @override
  String get saveAsDgn => 'حفظ بتنسيق DGN…';

  @override
  String get addShxFonts => 'إضافة خطوط…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت إضافة $countString خط',
      many: 'تمت إضافة $countString خط',
      few: 'تمت إضافة $countString خطوط',
      two: 'تمت إضافة خطين',
      one: 'تمت إضافة خط واحد',
      zero: 'لم تتم إضافة أي خط',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'لا يوجد خط بين هذه الملفات';

  @override
  String get language => 'اللغة';

  @override
  String get languageSystem => 'لغة النظام';

  @override
  String get toolSelect => 'تحديد';

  @override
  String get toolPan => 'تحريك العرض';

  @override
  String get toolZoomWindow => 'تكبير إلى مربع (Z)';

  @override
  String get toolMeasure => 'قياس (DI)';

  @override
  String get showLineweights => 'إظهار سماكات الخطوط';

  @override
  String get darkBackground => 'خلفية داكنة';

  @override
  String get backgroundColors => 'ألوان الخلفية';

  @override
  String get colorTypedHint =>
      'اختر لونًا أو اكتب لونًا مثل ‎#F5F0E1 أو 245,240,225. لا تتغير الرسومات ولا المطبوعات.';

  @override
  String get colorBlack => 'أسود';

  @override
  String get colorCream => 'كريمي';

  @override
  String get displayMenu => 'العرض';

  @override
  String get drawingInfo => 'معلومات الرسم';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'معلومات الرسم ($countString رسالة من القارئ)',
      many: 'معلومات الرسم ($countString رسالة من القارئ)',
      few: 'معلومات الرسم ($countString رسائل من القارئ)',
      two: 'معلومات الرسم (رسالتان من القارئ)',
      one: 'معلومات الرسم (رسالة واحدة من القارئ)',
      zero: 'معلومات الرسم',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'رسم وتعديل';

  @override
  String get paletteDraw => 'رسم';

  @override
  String get paletteModify => 'تعديل';

  @override
  String get hintDragZoomBox => 'اسحب مربعًا للتكبير إليه';

  @override
  String get hintMeasureFirstClick => 'انقر النقطة الأولى · يلتقط الرؤوس';

  @override
  String get hintMeasureFirstTap => 'المس النقطة الأولى · يلتقط الرؤوس';

  @override
  String get hintMeasureSecondClick => 'انقر النقطة الثانية';

  @override
  String get hintMeasureSecondTap => 'المس النقطة الثانية';

  @override
  String get doneEsc => 'تم (Esc)';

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
      other: '$visibleString/$totalString طبقة',
      many: '$visibleString/$totalString طبقة',
      few: '$visibleString/$totalString طبقات',
      two: '$visibleString/$totalString طبقة',
      one: '$visibleString/1 طبقة',
      zero: '$visibleString/$totalString طبقة',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString محدد';
  }

  @override
  String get statusGrid => 'شبكة';

  @override
  String get statusSnap => 'التقاط';

  @override
  String get statusPolar => 'قطبي';

  @override
  String get statusOsnap => 'التقاط كائن';

  @override
  String get statusOrtho => 'تعامد';

  @override
  String get statusGridTooltip => 'عرض الشبكة (F7)';

  @override
  String get statusSnapTooltip => 'الالتقاط بالشبكة (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'التتبع القطبي، $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'الالتقاط بالكائن (F3)';

  @override
  String get statusOrthoTooltip => 'وضع التعامد (F8)';

  @override
  String get typeACommand => 'اكتب أمرًا';

  @override
  String get typeAValue => 'اكتب قيمة';

  @override
  String get valueHint => 'قيمة، أو x,y أو @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'التنسيق';

  @override
  String get infoVersion => 'الإصدار';

  @override
  String get infoUnits => 'الوحدات';

  @override
  String get infoModelEntities => 'كائنات النموذج';

  @override
  String get infoLayers => 'الطبقات';

  @override
  String get infoBlocks => 'الكتل';

  @override
  String get infoLayouts => 'التخطيطات';

  @override
  String get infoNone => 'لا يوجد';

  @override
  String get unitsNotSet => 'غير محددة';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'بوصة',
      'feet': 'قدم',
      'miles': 'ميل',
      'millimeters': 'مليمتر',
      'centimeters': 'سنتيمتر',
      'meters': 'متر',
      'kilometers': 'كيلومتر',
      'other': 'بلا وحدات',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'قُرئ دون مشكلات.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'رسائل القارئ ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…و$countString أخرى';
  }

  @override
  String get noSelection => 'لا يوجد تحديد';

  @override
  String get currentLayer => 'الطبقة الحالية';

  @override
  String get selectionHelp =>
      'حدد كائنات لعرض خصائصها وتغييرها. انقر للاختيار، واسحب من اليسار إلى اليمين للتحديد بالنافذة أو من اليمين إلى اليسار للتحديد بالتقاطع.';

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

    return 'الكل ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'عام';

  @override
  String get sectionGeometry => 'الهندسة';

  @override
  String get sectionAttributes => 'السمات';

  @override
  String get propLayer => 'الطبقة';

  @override
  String get propColor => 'اللون';

  @override
  String get propLinetype => 'نوع الخط';

  @override
  String get propLineweight => 'سماكة الخط';

  @override
  String get varies => '*متنوع*';

  @override
  String lineweightMm(String value) {
    return '$value مم';
  }

  @override
  String get propStartX => 'X البداية';

  @override
  String get propStartY => 'Y البداية';

  @override
  String get propEndX => 'X النهاية';

  @override
  String get propEndY => 'Y النهاية';

  @override
  String get propLength => 'الطول';

  @override
  String get propAngle => 'الزاوية';

  @override
  String get propCenterX => 'X المركز';

  @override
  String get propCenterY => 'Y المركز';

  @override
  String get propRadius => 'نصف القطر';

  @override
  String get propDiameter => 'القطر';

  @override
  String get propCircumference => 'المحيط';

  @override
  String get propArea => 'المساحة';

  @override
  String get propStartAngle => 'زاوية البداية';

  @override
  String get propEndAngle => 'زاوية النهاية';

  @override
  String get propArcLength => 'طول القوس';

  @override
  String get propVertices => 'الرؤوس';

  @override
  String get propClosed => 'مغلق';

  @override
  String get propGlobalWidth => 'العرض الكلي';

  @override
  String get propContents => 'المحتوى';

  @override
  String get propHeight => 'الارتفاع';

  @override
  String get propRotation => 'الدوران';

  @override
  String get propPosition => 'الموضع';

  @override
  String get propName => 'الاسم';

  @override
  String get propScale => 'المقياس';

  @override
  String get propScaleX => 'المقياس X';

  @override
  String get propScaleY => 'المقياس Y';

  @override
  String get propAttribute => 'السمة';

  @override
  String get propTag => 'العلامة';

  @override
  String get propPrompt => 'السؤال';

  @override
  String get propDefault => 'القيمة الافتراضية';

  @override
  String get propInvisible => 'غير مرئية';

  @override
  String get propConstant => 'ثابتة';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'الحد الأدنى للامتداد';

  @override
  String get propExtentsMax => 'الحد الأقصى للامتداد';

  @override
  String get editText => 'تحرير النص';

  @override
  String get editAttributes => 'تحرير السمات';

  @override
  String get editDefinition => 'تحرير تعريف السمة';

  @override
  String hintEditingBlock(String name) {
    return 'يجري تحرير الكتلة $name. تظهر التغييرات في كل مكان توجد فيه.';
  }

  @override
  String get closeBlock => 'إغلاق الكتلة';

  @override
  String get attributesNeedBlock => 'حدد أولاً كتلة تحتوي على سمات.';

  @override
  String get editNeedsText => 'حدد أولاً نصًا.';

  @override
  String get cut => 'قص';

  @override
  String get sheetMetal => 'الصفائح المعدنية';

  @override
  String get sheetNeedsOutline =>
      'حدد أولاً محيطًا مغلقًا. تصبح الأشكال المغلقة داخله ثقوبًا.';

  @override
  String get sheetPart => 'القطعة';

  @override
  String get sheetThickness => 'السماكة';

  @override
  String get sheetBendRadius => 'نصف قطر الثني';

  @override
  String get sheetKFactor => 'معامل K';

  @override
  String get sheetAddFlange => 'إضافة حافة مثنية';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'حافة مثنية $numberString';
  }

  @override
  String get sheetDirection => 'الاتجاه';

  @override
  String get sheetUp => 'أعلى';

  @override
  String get sheetDown => 'أسفل';

  @override
  String get sheetBendOutside => 'الثني للخارج';

  @override
  String get sheetMaterialOutside => 'المادة للخارج';

  @override
  String get sheetMaterialInside => 'المادة للداخل';

  @override
  String get sheetStartInset => 'إزاحة البداية';

  @override
  String get sheetEndInset => 'إزاحة النهاية';

  @override
  String get sheetRelief => 'تحرير الثني';

  @override
  String get sheetReliefNone => 'بدون';

  @override
  String get sheetReliefRectangular => 'مستطيل';

  @override
  String get sheetReliefRound => 'مستدير';

  @override
  String get sheetUnbend => 'فرد الثني';

  @override
  String get sheetFlat => 'مسطح';

  @override
  String get sheetFolded => 'مثني';

  @override
  String get sheetFlatPattern => 'المخطط المفرود';

  @override
  String get sheetFlatSize => 'المقاس';

  @override
  String get sheetBendTable => 'جدول الثني';

  @override
  String get sheetAllowance => 'سماح الثني';

  @override
  String get sheetDeduction => 'خصم الثني';

  @override
  String get sheetProblemOverlap => 'تتداخل الحواف المثنية في المخطط المفرود.';

  @override
  String get sheetProblemHoleOutside => 'يتجاوز أحد الثقوب الحافة.';

  @override
  String get sheetProblemHoleNearBend =>
      'أحد الثقوب قريب جدًا من الثني وسيتشوه.';

  @override
  String get sheetSquared =>
      'تلتقي جدران هذه القطعة بقطع مائل عبر سماكة الصفيحة. هنا قُطعت بشكل قائم بعرض جانبها الداخلي.';

  @override
  String sheetCantMake(String reason) {
    return 'لا يمكن تصنيع ذلك: $reason';
  }

  @override
  String get sheetView3d => 'ثلاثي الأبعاد';

  @override
  String get sheetViewTop => 'علوي';

  @override
  String get sheetViewFront => 'أمامي';

  @override
  String get sheetViewRight => 'أيمن';

  @override
  String get sheetOpenPart => 'فتح قطعة…';

  @override
  String get sheetPlaceFlat => 'وضع المخطط المفرود في الرسم';

  @override
  String get sheetExportStl => 'تصدير القطعة المثنية (STL)…';

  @override
  String get sheetPartFileType => 'قطع الصفائح المعدنية';

  @override
  String get exportPdf => 'تصدير بصيغة PDF…';

  @override
  String get print => 'طباعة…';

  @override
  String get exportPdfTitle => 'تصدير بصيغة PDF';

  @override
  String get printTitle => 'طباعة';

  @override
  String get exportButton => 'تصدير';

  @override
  String get printPreview => 'معاينة';

  @override
  String get pdfSheets => 'اللوحات';

  @override
  String get pdfPaper => 'حجم الورق';

  @override
  String get pdfPaperFromDrawing => 'من الرسم';

  @override
  String get pdfPaperFit => 'يُغيَّر مقياس الرسم ليلائم الورق.';

  @override
  String get pdfColors => 'الألوان';

  @override
  String get pdfColorsDrawn => 'كما في الرسم';

  @override
  String get pdfColorsGray => 'تدرج الرمادي';

  @override
  String get pdfColorsBlack => 'أسود بالكامل';

  @override
  String get pdfFileType => 'مستند PDF';

  @override
  String get preparingPdf => 'جارٍ إعداد ملف PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'تعذّر تضمين هذه الأحرف وتظهر على شكل ?‎: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'صور لم تُضمَّن: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'تعذّرت الطباعة: $error';
  }

  @override
  String get sheetBase => 'القاعدة';

  @override
  String get sheetAddHem => 'إضافة طية حافة';

  @override
  String get sheetStartMiter => 'شطف البداية';

  @override
  String get sheetEndMiter => 'شطف النهاية';

  @override
  String get sheetReliefWidth => 'عرض التحرير';

  @override
  String get sheetReliefDepth => 'عمق التحرير';

  @override
  String get sheetMeasure => 'الطول من';

  @override
  String get sheetMeasureOutside => 'الأوجه الخارجية';

  @override
  String get sheetMeasureTangent => 'نهاية الثني';

  @override
  String get sheetMeasureInside => 'الأوجه الداخلية';

  @override
  String get sheetBendOffset => 'الإزاحة';

  @override
  String get sheetEdgeOptions => 'خيارات الحافة';

  @override
  String get sheetRadiusType => 'نوع نصف القطر';

  @override
  String get sheetRadiusInside => 'داخلي';

  @override
  String get sheetRadiusOutside => 'خارجي';

  @override
  String get sheetAngleType => 'نوع الزاوية';

  @override
  String get sheetAngleBend => 'زاوية الثني';

  @override
  String get sheetAngleIncluded => 'الزاوية المحصورة';

  @override
  String get sheetBendTangent => 'مماس للثني';

  @override
  String get sheetStartExtension => 'امتداد البداية';

  @override
  String get sheetEndExtension => 'امتداد النهاية';

  @override
  String get sheetAsPart => 'مثل القطعة';

  @override
  String get sheetAddEdge => 'ثني حافة أخرى';

  @override
  String sheetHole(int number) {
    return 'ثقب $number';
  }

  @override
  String get sheetRoundHole => 'ثقب دائري';

  @override
  String get sheetRectangularHole => 'ثقب مستطيل';

  @override
  String get sheetWidth => 'العرض';

  @override
  String get sheetStartCorner => 'زاوية البداية';

  @override
  String get sheetEndCorner => 'زاوية النهاية';

  @override
  String get sheetCornerOpen => 'مفتوحة';

  @override
  String get sheetCornerMeet => 'تلتقي الحواف';

  @override
  String get sheetCornerCovers => 'تغطي الأخرى';

  @override
  String get sheetCornerCovered => 'تغطيها الأخرى';

  @override
  String get sheetGap => 'الفجوة';

  @override
  String get sheetCloseCorners => 'إغلاق الزوايا';

  @override
  String get propWidth => 'العرض';

  @override
  String get propViewLocked => 'العرض مقفل';

  @override
  String get propViewOn => 'تشغيل';

  @override
  String get propFrozenLayers => 'الطبقات المجمدة';

  @override
  String statusHidden(int count) {
    return '$count مخفي';
  }

  @override
  String get solids => 'المجسمات';

  @override
  String get solidAdd => 'إضافة';

  @override
  String get solidBox => 'صندوق';

  @override
  String get solidWedge => 'إسفين';

  @override
  String get solidCylinder => 'أسطوانة';

  @override
  String get solidCone => 'مخروط';

  @override
  String get solidSphere => 'كرة';

  @override
  String get solidTorus => 'طارة';

  @override
  String get solidExtrusion => 'بثق';

  @override
  String get solidRevolution => 'دوران';

  @override
  String get solidExtrude => 'بثق المحيط';

  @override
  String get solidRevolve => 'تدوير المحيط';

  @override
  String get solidOutlineHint =>
      'للبثق أو التدوير، حدد أولاً محيطات مغلقة في الرسم. الخط المنفرد المحدد معها هو محور الدوران.';

  @override
  String get solidTopRadius => 'نصف القطر العلوي';

  @override
  String get solidTubeRadius => 'نصف قطر الأنبوب';

  @override
  String get solidVolume => 'الحجم';

  @override
  String get solidDelete => 'حذف المجسم';

  @override
  String get solidOpen => 'فتح مجسمات…';

  @override
  String get solidExportStep => 'تصدير STEP…';

  @override
  String get solidExportStl => 'تصدير STL…';

  @override
  String get solidNeedsOutline => 'حدد أولاً محيطًا مغلقًا.';

  @override
  String get statusTrack => 'تتبع';

  @override
  String get statusTrackTooltip => 'تتبع الالتقاط بالكائن (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. انقر بالزر الأيمن للإعدادات';
  }

  @override
  String get viewportLeave => 'العودة إلى الورقة';

  @override
  String get textStyles => 'أنماط النص';

  @override
  String get textStyle => 'نمط النص';

  @override
  String get textStyleEdit => 'تعديل أنماط النص';

  @override
  String get propFont => 'الخط';

  @override
  String get fontDefault => 'الخط الافتراضي';

  @override
  String get fontsOfComputer => 'استخدام خطوط هذا الكمبيوتر…';

  @override
  String get fontBold => 'غامق';

  @override
  String get fontItalic => 'مائل';

  @override
  String get textFixedHeight => 'ارتفاع ثابت (0: السؤال)';

  @override
  String get textWidthFactor => 'عامل العرض';

  @override
  String get textSlant => 'الميل (°)';

  @override
  String get dimStyles => 'أنماط الأبعاد';

  @override
  String get dimStyle => 'نمط البُعد';

  @override
  String get dimStyleAuto => 'تلقائي';

  @override
  String get dimStyleNew => 'نمط جديد';

  @override
  String get dimStyleTaken => 'يوجد نمط بهذا الاسم بالفعل.';

  @override
  String get dimStyleEdit => 'تعديل أنماط الأبعاد';

  @override
  String get dimTextHeight => 'ارتفاع النص';

  @override
  String get dimArrowSize => 'حجم السهم';

  @override
  String get dimDecimals => 'المنازل العشرية';

  @override
  String get dimTrailingZeros => 'إظهار الأصفار اللاحقة';

  @override
  String get dimScale => 'المقياس العام';

  @override
  String get dimFactor => 'معامل القياس';

  @override
  String get dimPrefix => 'بادئة';

  @override
  String get dimSuffix => 'لاحقة';

  @override
  String get dimArrowheads => 'رؤوس الأسهم';

  @override
  String get dimArrow => 'سهم';

  @override
  String get dimTick => 'شرطة مائلة';

  @override
  String get dimTextPlace => 'موضع النص';

  @override
  String get dimTextAbove => 'فوق الخط';

  @override
  String get dimTextInLine => 'ضمن الخط';

  @override
  String get dimTextBelow => 'تحت الخط';

  @override
  String get dimTextTurn => 'اتجاه النص';

  @override
  String get dimTextAlong => 'بمحاذاة الخط';

  @override
  String get dimTextLevel => 'أفقي';

  @override
  String get dimLineGap => 'المسافة عن العنصر';

  @override
  String get dimLinePast => 'الامتداد بعد الخط';

  @override
  String get sheetAddJog => 'إضافة درجة';

  @override
  String sheetJog(int number) {
    return 'درجة $number';
  }

  @override
  String get sheetJogKeeps => 'تحتفظ القطعة بحجمها';

  @override
  String get sheetJogAdds => 'تُضاف إلى القطعة';

  @override
  String get sheetRoundStamp => 'كبس دائري';

  @override
  String get sheetRectangularStamp => 'كبس مستطيل';

  @override
  String get sheetAddLouvre => 'فتحة تهوية';

  @override
  String sheetStamp(int number) {
    return 'كبس $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'فتحة تهوية $number';
  }

  @override
  String get sheetDepth => 'العمق';

  @override
  String get sheetCornerRadius => 'نصف قطر الزوايا';

  @override
  String get sheetOpenBottom => 'قاع مفتوح';

  @override
  String get sheetMakeStamp => 'تحويل إلى كبس';

  @override
  String get sheetDeleteForm => 'حذف';

  @override
  String get sheetProblemFormNoRoom =>
      'يوجد كبس أو فتحة تهوية أو تضليع قريب جدًا من حافة أو ثنية أو ثقب أو شكل آخر.';

  @override
  String get paperPortrait => 'عمودي';

  @override
  String get paperLandscape => 'أفقي';

  @override
  String get solidUnion => 'اتحاد';

  @override
  String get solidSubtraction => 'طرح';

  @override
  String get solidIntersection => 'تقاطع';

  @override
  String get solidPickOther => 'انقر على المجسم المراد دمجه.';

  @override
  String get solidPickTool => 'انقر على المجسم المراد طرحه.';

  @override
  String get solidSeparate => 'فصل';

  @override
  String get solidPickEdges => 'انقر أولاً على الحواف في العرض.';

  @override
  String get solidRestoreEdges => 'استعادة الحواف';

  @override
  String get view3d => 'عرض ثلاثي الأبعاد';

  @override
  String get backToPlan => 'العودة إلى المسقط';

  @override
  String get viewFrom => 'النظر من';

  @override
  String get viewSouthwest => 'أيزومتري جنوبي غربي';

  @override
  String get viewSoutheast => 'أيزومتري جنوبي شرقي';

  @override
  String get viewNortheast => 'أيزومتري شمالي شرقي';

  @override
  String get viewNorthwest => 'أيزومتري شمالي غربي';

  @override
  String get viewBottom => 'أسفل';

  @override
  String get viewBack => 'خلف';

  @override
  String get viewLeft => 'يسار';

  @override
  String get styleWireframe => 'إطار سلكي';

  @override
  String get styleHidden => 'خطوط مخفية';

  @override
  String get styleShaded => 'مظلل';

  @override
  String get styleShadedWithEdges => 'مظلل مع الحواف';

  @override
  String get importPdf => 'استيراد PDF…';

  @override
  String get importPdfAsDrawing => 'استيراد كرسم…';

  @override
  String get importPdfTitle => 'استيراد PDF';

  @override
  String get importButton => 'استيراد';

  @override
  String get importPdfPages => 'الصفحات';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'هذه الصفحة ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'كل الصفحات ($countString)';
  }

  @override
  String get importPdfScale => 'المقياس';

  @override
  String get importPdfScaleHelp =>
      'المقياس المطبوع على اللوحة، لتظهر الأطوال بحجمها الحقيقي.';

  @override
  String get importPdfScaleFound => 'موجود في ملف PDF.';

  @override
  String get importPdfInto => 'استيراد إلى';

  @override
  String get importPdfInclude => 'تضمين';

  @override
  String get importPdfText => 'النص';

  @override
  String get importPdfFills => 'المساحات المملوءة';

  @override
  String get importPdfPictures => 'الصور';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُورد $countString كائن من $name',
      many: 'استُورد $countString كائنًا من $name',
      few: 'استُوردت $countString كائنات من $name',
      two: 'استُورد كائنان ($countString) من $name',
      one: 'استُورد كائن واحد ($countString) من $name',
      zero: 'لم يُستورد أي كائن من $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'هذا مسح ضوئي أو صورة، لذا لا يمكن تحرير خطوطه واحدًا واحدًا.';

  @override
  String importPdfLeftOut(String items) {
    return 'لم يُضمَّن: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'لم يُعثر على شيء لاستيراده في $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return 'الملف $name محمي بكلمة مرور، لذا لا يمكن فتحه';
  }

  @override
  String picturesNotSaved(String files) {
    return 'هذه الصور من ملف PDF ليست في الملف: $files';
  }

  @override
  String get sketch => 'رسم تخطيطي';

  @override
  String get sketchEdit => 'تحرير الرسم التخطيطي';

  @override
  String get sketchFinish => 'إنهاء';

  @override
  String get sketchConflict => 'لا يمكن تحقيق ذلك مع القيود والأبعاد الأخرى.';

  @override
  String get sketchNeedless => 'الرسم التخطيطي يحقق ذلك بالفعل، فلا حاجة إليه.';

  @override
  String get sketchHintSelect =>
      'انقر على الخطوط والنقاط لتقييدها، أو اسحبها. يضيف Shift إلى التحديد.';

  @override
  String get sketchHintLine => 'انقر حيث يبدأ كل خط وحيث ينتهي. Esc للإيقاف.';

  @override
  String get sketchHintRectangle => 'انقر على ركنين متقابلين.';

  @override
  String get sketchHintCircle => 'انقر على المركز، ثم على نقطة على الدائرة.';

  @override
  String get sketchHintArc => 'انقر على طرفي القوس، ثم على نقطة عليه.';

  @override
  String get sketchHintFillet => 'انقر على ركن بين خطين لتدويره.';

  @override
  String get sketchHintDimension =>
      'انقر على خط أو دائرة أو عنصرين، ثم حيث يوضع البُعد.';

  @override
  String get sketchCoincident => 'متطابق';

  @override
  String get sketchParallel => 'متوازٍ';

  @override
  String get sketchCollinear => 'على استقامة واحدة';

  @override
  String get sketchEqual => 'متساوٍ';

  @override
  String get sketchSymmetric => 'متماثل';

  @override
  String get sketchConcentric => 'متحد المركز';

  @override
  String get sketchFixed => 'ثابت';

  @override
  String get sketchConstruction => 'خط إنشاء';

  @override
  String get sketchConstraints => 'القيود';

  @override
  String get sketchPickFirst => 'حدد خطوطًا أو دوائر أو نقاطًا لتقييدها.';

  @override
  String get sketchDimensions => 'الأبعاد';

  @override
  String get sketchDefined => 'محدد بالكامل';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count مقاس أو موضع غير محدد',
      many: 'بقي $count مقاسًا أو موضعًا غير محدد',
      few: 'بقيت $count مقاسات أو مواضع غير محددة',
      two: 'بقي مقاسان أو موضعان غير محددين',
      one: 'بقي مقاس أو موضع واحد غير محدد',
      zero: 'لا مقاسات أو مواضع متبقية',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'ملاءمة الورق';

  @override
  String get pdfScaleHelp => 'للنموذج. تحتفظ التخطيطات بمقياسها.';

  @override
  String get pdfCutOff => 'الرسم أكبر من الورق بهذا المقياس، لذا قُصّت حوافه.';

  @override
  String get pdfArea => 'جزء من النموذج';

  @override
  String get pdfAreaAll => 'الكل';

  @override
  String get pdfAreaView => 'ما تعرضه النافذة';

  @override
  String get workshopDrawing => 'رسم الورشة';

  @override
  String get workshopDrawingMenu => 'إنشاء رسم الورشة…';

  @override
  String get workshopTitle => 'العنوان';

  @override
  String get workshopNumber => 'رقم الرسم';

  @override
  String get workshopRevision => 'المراجعة';

  @override
  String get workshopMaterial => 'المادة';

  @override
  String get workshopFinish => 'التشطيب';

  @override
  String get workshopDrawnBy => 'رسمه';

  @override
  String get workshopDate => 'التاريخ';

  @override
  String get workshopHidden => 'الخطوط المخفية';

  @override
  String get workshopTangent => 'خطوط بداية الثنيات';

  @override
  String get workshopSection => 'مسقط القطاع';

  @override
  String workshopSectionName(String letters) {
    return 'قطاع $letters';
  }

  @override
  String get workshopIsometric => 'أيزومتري';

  @override
  String get workshopBend => 'الثنية';

  @override
  String get workshopSheet => 'اللوحة';

  @override
  String get sketchHintTrim =>
      'انقر على الجزء المراد قصه من خط أو قوس أو دائرة.';

  @override
  String get viewPerspective => 'منظور';

  @override
  String get sketchHintNew =>
      'ارسم محيطًا مغلقًا للوح، أو المنظر الجانبي المفتوح لقطعة لثنيها منه.';

  @override
  String get sheetProfile => 'المقطع';

  @override
  String get sheetEditProfile => 'تحرير المقطع';

  @override
  String get sheetProfileFlip => 'الصفيحة على الجانب الآخر من الخط';

  @override
  String get sheetProfileDrives => 'يحدد المقطع طولها وثنيتها.';

  @override
  String get assembly => 'التجميع';

  @override
  String assemblyPart(int number) {
    return 'القطعة $number';
  }

  @override
  String get assemblyNoParts => 'لا توجد قطع ثلاثية الأبعاد في هذا الرسم.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      many: '$count قطعة',
      few: '$count قطع',
      two: 'قطعتان',
      one: 'قطعة واحدة',
      zero: 'لا توجد قطع',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'تحديد';

  @override
  String get assemblyDrag => 'سحب';

  @override
  String get assemblyFit => 'تركيب';

  @override
  String get assemblySelectHint =>
      'انقر على القطع لتحديدها. اضغط باستمرار على Shift لإضافة المزيد.';

  @override
  String get assemblyDragHint =>
      'اسحب قطعة لتنزلق على امتداد الوجه الذي تمسكها منه.';

  @override
  String get assemblyFitFirst =>
      'انقر على وجه أو ثقب أو حافة في القطعة المراد نقلها.';

  @override
  String assemblyFitSecond(String part) {
    return 'انقر على موضعها في قطعة أخرى. ستُنقل $part.';
  }

  @override
  String get assemblyRefused => 'لا يمكن ذلك مع التركيبات السابقة.';

  @override
  String get assemblyDistance => 'المسافة بينهما';

  @override
  String get assemblyFlip => 'قلب';

  @override
  String get assemblyNoneSelected => 'لم تُحدَّد أي قطعة';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُدِّدت $count قطعة',
      many: 'حُدِّدت $count قطعة',
      few: 'حُدِّدت $count قطع',
      two: 'حُدِّدت قطعتان',
      one: 'حُدِّدت قطعة واحدة',
      zero: 'لم تُحدَّد أي قطعة',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'نقل';

  @override
  String get assemblyAngle => 'الزاوية';

  @override
  String assemblyTurn(String axis) {
    return 'تدوير حول $axis';
  }

  @override
  String get assemblyTurned => 'تدوير';

  @override
  String get assemblyCopies => 'نسخ في صف';

  @override
  String get assemblyCount => 'عدد النسخ';

  @override
  String get assemblySpacing => 'التباعد';

  @override
  String get assemblyCopy => 'نسخ';

  @override
  String get assemblyCheck => 'الفحص';

  @override
  String get assemblyClashes => 'فحص التداخل';

  @override
  String get assemblyNoClash => 'لا توجد قطع متداخلة.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count زوج من القطع متداخل',
      many: '$count زوجًا من القطع متداخلًا',
      few: '$count أزواج من القطع متداخلة',
      two: 'زوجان من القطع متداخلان',
      one: 'زوج واحد من القطع متداخل',
      zero: 'لا توجد قطع متداخلة',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في سطح $count قطعة فجوات، لذا فالفحص غير مؤكد لها.',
      many: 'في سطح $count قطعة فجوات، لذا فالفحص غير مؤكد لها.',
      few: 'في سطح $count قطع فجوات، لذا فالفحص غير مؤكد لها.',
      two: 'في سطح قطعتين فجوات، لذا فالفحص غير مؤكد لهما.',
      one: 'في سطح قطعة واحدة فجوات، لذا فالفحص غير مؤكد لها.',
      zero: 'لا توجد فجوات في سطح أي قطعة.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'بعمق $depth على الأقل';
  }

  @override
  String get assemblyPartsList => 'قائمة القطع';

  @override
  String get assemblyItem => 'البند';

  @override
  String get assemblyName => 'الاسم';

  @override
  String get assemblyQuantity => 'الكمية';

  @override
  String get assemblySize => 'الأبعاد الكلية';

  @override
  String get assemblyCopyList => 'نسخ كنص';

  @override
  String get lasercutMenu => 'إنشاء ملف القص بالليزر…';

  @override
  String get lasercutFile => 'ملف القص بالليزر';

  @override
  String get lasercutQuantity => 'الكمية';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استُبعد $countString مجسم لأنها ليست مثنية من لوح واحد.',
      many: 'استُبعد $countString مجسمًا لأنها ليست مثنية من لوح واحد.',
      few: 'استُبعدت $countString مجسمات لأنها ليست مثنية من لوح واحد.',
      two: 'استُبعد مجسمان لأنهما ليسا مثنيين من لوح واحد.',
      one: 'استُبعد مجسم واحد لأنه ليس مثنيًا من لوح واحد.',
      zero: 'لم تُستبعد أي مجسمات.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'لا توجد هنا قطعة صفائح معدنية لقصها. حدد قطعة أو انتقل إلى الرسم الذي يحتوي على القطعة ثلاثية الأبعاد.';

  @override
  String get visualStyle => 'النمط المرئي';

  @override
  String get styleRealistic => 'واقعي';

  @override
  String get styleConceptual => 'تصوري';

  @override
  String get styleShadesOfGray => 'تدرجات الرمادي';

  @override
  String get styleXRay => 'أشعة سينية';

  @override
  String get styleSketchy => 'رسم يدوي';

  @override
  String get styleNeedsViewport => 'حدد إطار عرض أولاً.';

  @override
  String get editPart => 'تحرير القطعة';

  @override
  String get turnOffLayer => 'إيقاف';

  @override
  String get sheetNewPart => 'قطعة جديدة';

  @override
  String get sheetHistory => 'السجل';

  @override
  String get sheetExport => 'تصدير';

  @override
  String get sheetClickEdge => 'انقر على حافة من حواف القطعة.';

  @override
  String get sheetRename => 'إعادة التسمية';

  @override
  String get sheetRollBack => 'الرجوع إلى هنا';

  @override
  String get sheetShowWhole => 'إظهار القطعة كاملة';

  @override
  String get sheetLeaveOut => 'تعطيل';

  @override
  String get sheetPutBack => 'إعادة التفعيل';

  @override
  String get sheetFeatureMenu => 'خيارات';

  @override
  String get sheetOtherStep => 'لا يمكن تغييره هنا';

  @override
  String get snapNextPoint => 'التقاط للنقطة التالية';

  @override
  String get copyHistory => 'نسخ السجل';

  @override
  String get solidFaceAdd => 'إضافة على الوجه';

  @override
  String get solidFaceCut => 'قص من الوجه';

  @override
  String get solidPickFace => 'انقر على وجه مستوٍ للرسم عليه.';

  @override
  String get solidFaceGone =>
      'الوجه الذي رُسم عليه هذا لم يعد موجودًا، لذا يبقى في مكانه.';

  @override
  String get solidSketchHint => 'ارسم محيطًا مغلقًا واحدًا أو أكثر.';

  @override
  String get closeTab => 'إغلاق علامة التبويب';

  @override
  String get closeOtherTabs => 'إغلاق الأخرى';

  @override
  String get closeTabsToRight => 'إغلاق علامات التبويب التالية';

  @override
  String get closeAllTabs => 'إغلاق الكل';

  @override
  String get sortTabsByName => 'ترتيب علامات التبويب حسب الاسم';

  @override
  String get viewAllTabs => 'عرض جميع علامات التبويب';

  @override
  String get openTabs => 'علامات التبويب المفتوحة';

  @override
  String get tabs => 'علامات التبويب';

  @override
  String get selectTabs => 'تحديد علامات التبويب';

  @override
  String get searchTabs => 'البحث في علامات التبويب';

  @override
  String get clearTabSearch => 'مسح البحث';

  @override
  String get noMatchingTabs => 'لا توجد علامات تبويب مطابقة';

  @override
  String get closeSelectedTabs => 'إغلاق المحدد';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString مفتوحة';
  }

  @override
  String get saveCopies => 'حفظ نسخ';

  @override
  String get saveChangesTitle => 'هل تريد حفظ التغييرات؟';

  @override
  String get dontSave => 'عدم الحفظ';

  @override
  String get saveAll => 'حفظ الكل';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString مستند يحتوي على تغييرات غير محفوظة.',
      many: '$countString مستندًا يحتوي على تغييرات غير محفوظة.',
      few: '$countString مستندات تحتوي على تغييرات غير محفوظة.',
      two: 'يحتوي مستندان على تغييرات غير محفوظة.',
      one: 'يحتوي مستند على تغييرات غير محفوظة.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'إظهار في المجلد';

  @override
  String get couldNotShowInFolder => 'تعذّر إظهار الملف في مجلده.';

  @override
  String get sheetAddBend => 'إضافة ثنية';

  @override
  String sheetBend(int number) {
    return 'ثنية $number';
  }

  @override
  String get sheetFromEdge => 'المسافة من الحافة';

  @override
  String get partFinishTip => 'وضع القطعة في الرسم والرجوع';

  @override
  String get partSaveFile => 'حفظ في ملف قطعة…';

  @override
  String get dockLeft => 'إرساء إلى اليسار';

  @override
  String get dockRight => 'إرساء إلى اليمين';

  @override
  String get dockTop => 'إرساء في الأعلى';

  @override
  String get dockBottom => 'إرساء في الأسفل';

  @override
  String get dockFloat => 'تعويم';

  @override
  String get dockCollapse => 'طي';

  @override
  String get dockExpand => 'توسيع';

  @override
  String get dockReset => 'إعادة تعيين تخطيط اللوحات';

  @override
  String get panels => 'اللوحات';

  @override
  String get commandLinePanel => 'سطر الأوامر';

  @override
  String get solidThroughAll => 'عبر الكل';

  @override
  String get assemblyFits => 'التركيبات';

  @override
  String get assemblyRemoveFit => 'إزالة التركيب';

  @override
  String get assemblyFixed => 'مثبتة في مكانها';

  @override
  String get photoTitle => 'رسم من صورة';

  @override
  String get photoSheet => 'ورقة العلامات';

  @override
  String get photoFile => 'صورة';

  @override
  String get photoStepPrint => 'اطبع ورقة العلامات بالحجم الكامل.';

  @override
  String get photoStepLay =>
      'ضع القطعة مسطحة بين المربعات، في ضوء ناعم من كل الجهات. الظلال الحادة تزيح الحواف.';

  @override
  String get photoStepTake => 'التقط الصورة من الأعلى بحيث تظهر كل المربعات.';

  @override
  String get photoRulerAcross => 'المسطرة، عرضًا';

  @override
  String get photoRulerDown => 'المسطرة، طولًا';

  @override
  String get photoRulerHelp =>
      'نادرًا ما تحافظ الطابعات على الحجم. قس الخطين المطبوعين وأدخل ما تشير إليه المسطرة.';

  @override
  String get photoEdge => 'قتامة الحافة';

  @override
  String get photoRound => 'تقريب القياسات إلى';

  @override
  String get photoLeaveOut => 'انقر على ثقب لاستبعاده.';

  @override
  String get photoMakePart => 'إنشاء قطعة صاج';

  @override
  String get photoPlace => 'إضافة إلى الرسم';

  @override
  String get photoUnreadable => 'لا يمكن فتح هذه الصورة هنا. جرّب JPEG أو PNG.';

  @override
  String get photoNoSheet =>
      'لم يُعثر على ورقة العلامات. يجب أن تكون أربعة مربعات على الأقل واضحة وظاهرة بالكامل.';

  @override
  String get photoNotFlat =>
      'المربعات غير متوافقة. ابسط الورقة والتقط الصورة مجددًا.';

  @override
  String get photoNoPart =>
      'لم يُعثر على قطعة على الورقة. جرّب تغيير قتامة الحافة.';

  @override
  String get photoCutOff =>
      'القطعة تغطي المربعات. استخدم ورقة أكبر أو انقل القطعة إلى الوسط.';

  @override
  String sheetCut(int number) {
    return 'قطع $number';
  }

  @override
  String get scanOpen => 'فتح';

  @override
  String get scanUnits => 'الوحدات في الملف';

  @override
  String get scanUp => 'الأعلى';

  @override
  String scanSize(String size) {
    return 'الحجم: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString نقطة',
      many: '$countString نقطة',
      few: '$countString نقاط',
      two: 'نقطتان',
      one: 'نقطة واحدة',
      zero: 'لا نقاط',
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
      other: '$countString مثلث',
      many: '$countString مثلثًا',
      few: '$countString مثلثات',
      two: 'مثلثان',
      one: 'مثلث واحد',
      zero: 'لا مثلثات',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'النقاط كثيرة جدًا، لذلك تُعرض نقطة واحدة من كل $countString.';
  }

  @override
  String get scanCompressed =>
      'لا يمكن فتح مسوحات LAZ المضغوطة. صدّر المسح بصيغة LAS.';

  @override
  String get scanEmpty => 'لا توجد نقاط في الملف.';

  @override
  String get scanUnreadable => 'الملف تالف أو ليس نوع مسح يعرفه DartCAD.';

  @override
  String scanKeepBeside(String files) {
    return 'احتفظ بهذا المسح في مجلد الرسم نفسه: $files';
  }

  @override
  String get ribbonHome => 'الرئيسية';

  @override
  String get ribbonInsert => 'إدراج';

  @override
  String get ribbonAnnotate => 'تعليقات';

  @override
  String get ribbonView => 'عرض';

  @override
  String get ribbonOutput => 'إخراج';

  @override
  String get ribbonLayout => 'تخطيط';

  @override
  String get ribbonBlock => 'محرر الكتل';

  @override
  String get ribbonCollapse => 'طي الشريط';

  @override
  String get ribbonExpand => 'توسيع الشريط';

  @override
  String get ribbonSelection => 'التحديد';

  @override
  String get ribbonUtilities => 'أدوات';

  @override
  String get ribbonClipboard => 'الحافظة';

  @override
  String get ribbonMarkup => 'ترميز';

  @override
  String get ribbonCombine => 'دمج';

  @override
  String get ribbonEdges => 'الحواف';

  @override
  String get ribbonNavigate => 'تنقل';

  @override
  String get ribbonViews2d => 'مساقط ثنائية الأبعاد';

  @override
  String get ribbonViewports => 'إطارات العرض';

  @override
  String get toolPolarArray => 'مصفوفة قطبية';

  @override
  String get toolDimLinear => 'خطي';

  @override
  String get toolDimAligned => 'محاذٍ';

  @override
  String get toolDimOrdinate => 'إحداثي';

  @override
  String get toolDimContinue => 'متابعة';

  @override
  String get toolDimBaseline => 'خط الأساس';

  @override
  String get toolLayerIsolate => 'عزل الطبقات';

  @override
  String get toolLayerRestore => 'استعادة الطبقات';

  @override
  String get toolLayerOff => 'إيقاف الطبقات';

  @override
  String get toolCopyClip => 'نسخ إلى الحافظة';

  @override
  String get toolList => 'سرد';

  @override
  String get toolCoordinates => 'الإحداثيات';

  @override
  String get toolCalculator => 'الآلة الحاسبة';

  @override
  String get toolFind => 'بحث';

  @override
  String get toolNewLayout => 'تخطيط جديد';

  @override
  String get toolModelSpace => 'النموذج في إطار العرض';

  @override
  String get toolFilletEdge => 'تدوير الحافة';

  @override
  String get toolChamferEdge => 'شطف الحافة';

  @override
  String get ribbonBends => 'الثنيات';

  @override
  String get ribbonCutouts => 'الثقوب والكبس';

  @override
  String get ribbonCustomize => 'تخصيص الشريط';

  @override
  String get ribbonCustomizeHint =>
      'اسحب الأدوات والأقسام إلى حيث تريد، أو انقر نقرًا مزدوجًا على أداة لإضافتها.';

  @override
  String get ribbonFindTool => 'البحث عن أداة';

  @override
  String get ribbonAdd => 'إضافة إلى الشريط';

  @override
  String get ribbonRemove => 'إزالة من الشريط';

  @override
  String get ribbonLarge => 'زر كبير';

  @override
  String get ribbonMoveUp => 'تحريك لأعلى';

  @override
  String get ribbonMoveDown => 'تحريك لأسفل';

  @override
  String get ribbonNewTab => 'علامة تبويب جديدة';

  @override
  String get ribbonNewGroup => 'قسم جديد';

  @override
  String get ribbonShowTab => 'إظهار علامة التبويب هذه';

  @override
  String get ribbonHideTab => 'إخفاء علامة التبويب هذه';

  @override
  String get ribbonReset => 'إعادة إلى الوضع القياسي';

  @override
  String get theme => 'المظهر';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get sheetAddBead => 'تضليع';

  @override
  String sheetBead(int number) {
    return 'تضليع $number';
  }

  @override
  String get sheetSection => 'المقطع العرضي';

  @override
  String get sheetSectionRound => 'دائري';

  @override
  String get sheetSectionFlat => 'قاع مسطح';

  @override
  String get sheetSectionV => 'على شكل V';

  @override
  String get moveToNewWindow => 'نقل إلى نافذة جديدة';

  @override
  String get newWindow => 'نافذة جديدة';

  @override
  String get newView => 'عرض جديد للرسم';

  @override
  String partEditing(String name) {
    return 'تحرير $name';
  }

  @override
  String get paperTitle => 'رسم من ورقة';

  @override
  String get paperStepTake =>
      'افتح مسحًا ضوئيًا، أو صورة ملتقطة من الأعلى تظهر فيها زوايا الورقة الأربع.';

  @override
  String get paperStepSize => 'اختر حجم الورق، أو أدخل الطول الحقيقي لخط واحد.';

  @override
  String get paperOther => 'آخر';

  @override
  String get paperCorners => 'نقل الزوايا';

  @override
  String get paperUseCorners => 'استخدام هذه الزوايا';

  @override
  String get paperCornersHelp =>
      'اسحب كل مقبض قرب زاوية من الورقة، ثم ينطبق على حافة الورقة.';

  @override
  String get paperSmooth => 'تنعيم الخطوط المهتزة';

  @override
  String get paperLetters => 'الاحتفاظ بالحروف';

  @override
  String get paperLength => 'الطول';

  @override
  String get paperDiameter => 'القطر';

  @override
  String get paperRadius => 'نصف القطر';

  @override
  String get paperSizeHelp => 'انقر على خط وأدخل طوله الحقيقي لتحديد المقياس.';

  @override
  String get paperNoLines => 'لم يُعثر على خطوط. جرّب تغيير قتامة الحافة.';

  @override
  String get sheetAddStiffener => 'ضلع تقوية';

  @override
  String sheetStiffener(int number) {
    return 'ضلع تقوية $number';
  }

  @override
  String get sheetAlongBend => 'المسافة على طول الثنية';

  @override
  String get sheetStiffenerLength => 'طول كل جانب';

  @override
  String get ribbonModify3d => 'تعديل ثلاثي الأبعاد';

  @override
  String get ribbonRotateAxis => 'تدوير حول خط';

  @override
  String get namedSizes => 'مقاسات مسمّاة';

  @override
  String get namedSizesHint =>
      'يمكن أن يكون المقاس رقمًا أو اسمًا أو صيغة، مثل width / 2 - 1.5. غيّره هنا فيتغيّر كل ما يستخدمه.';

  @override
  String get namedSizesFormula => 'المقاس أو الصيغة';

  @override
  String get namedSizesValue => 'القيمة';

  @override
  String get sheetBendRule => 'الفرد حسب';

  @override
  String get sheetOtherBends => 'الثنيات الأخرى';

  @override
  String sheetEditBendTable(int count) {
    return 'تحرير جدول الثني ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'ثنيات غير موجودة في الجدول: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'ثنيات مقاسة لكل سماكة ونصف قطر داخلي وزاوية. تُحسب أنصاف الأقطار والزوايا الواقعة بينها.';

  @override
  String get importCsv => 'استيراد CSV…';

  @override
  String get exportCsv => 'تصدير CSV…';

  @override
  String get sheetBendTableColumns =>
      'يجب أن يسمّي السطر الأول الأعمدة: Thickness وRadius وAngle وK-factor أو Allowance أو Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'السطر $line ليس ثنية.';
  }

  @override
  String get history3d => 'القطع والسجل';

  @override
  String get historyFilterHint => 'تصفية القطع والخطوات';

  @override
  String get historyNone => 'لا يحتوي هذا الرسم على قطع ثلاثية الأبعاد.';

  @override
  String get historyNoMatch => 'لا توجد قطعة أو خطوة مطابقة.';

  @override
  String get historyEditPart => 'تعديل القطعة';

  @override
  String get historyHide => 'إخفاء';

  @override
  String get historyShow => 'إظهار';

  @override
  String get scanAdd => 'إضافة مسح ثلاثي الأبعاد';

  @override
  String get scanFileType => 'عمليات المسح ثلاثية الأبعاد';

  @override
  String get ribbonScans => 'عمليات المسح ثلاثية الأبعاد';

  @override
  String get agents => 'وكلاء الذكاء الاصطناعي (MCP)';

  @override
  String get agentsAllow => 'السماح للوكلاء على هذا الكمبيوتر باستخدام DartCAD';

  @override
  String get agentsAbout =>
      'لا يمكن الاتصال إلا للبرامج الموجودة على هذا الكمبيوتر التي لديها المفتاح. يسألك DartCAD قبل أن يستبدل وكيل ملفًا.';

  @override
  String get agentsConnect =>
      'لتوصيل Claude Code، شغّل هذا الأمر مرة واحدة في الطرفية:';

  @override
  String get agentsCopy => 'نسخ الأمر';

  @override
  String get agentsNewKey => 'مفتاح جديد';

  @override
  String agentsFailed(String error) {
    return 'لا يمكن للوكلاء الاتصال: $error';
  }

  @override
  String get agentsReplaceTitle => 'هل تسمح للوكيل باستبدال هذا الملف؟';

  @override
  String agentsReplaceBody(String path) {
    return 'يريد وكيل الحفظ فوق $path. سيُفقد المحتوى الحالي للملف.';
  }

  @override
  String get viewportOtherView => 'منظر آخر';

  @override
  String get viewportCurrentView => 'المنظر ثلاثي الأبعاد الحالي';

  @override
  String get viewportsFilter => 'ابحث عن إطار عرض';

  @override
  String get viewportsNone => 'لا توجد إطارات عرض في هذا التخطيط بعد.';

  @override
  String get viewportsNoMatch => 'لا يوجد إطار عرض مطابق.';

  @override
  String get viewportsOnLayout => 'افتح تخطيطًا لعرض إطارات العرض فيه.';

  @override
  String get viewportShowAll => 'إظهار النموذج كاملًا';

  @override
  String get viewportWorkInside => 'العمل في الداخل';

  @override
  String get solidSlant => 'الميل';

  @override
  String get solidSlantDirection => 'اتجاه الميل';

  @override
  String get solidSmooth => 'جوانب ملساء';

  @override
  String get solidSquareStart => 'متعامد عند الأسفل';

  @override
  String get solidSquareEnd => 'متعامد عند الأعلى';

  @override
  String get stepAdd => 'إضافة ملف STEP/IGES/SAT';

  @override
  String get stepFileType => 'ملفات STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'توجد كتلة بهذا الاسم بالفعل.';

  @override
  String get blocksFilter => 'البحث عن كتلة';

  @override
  String get blocksNoMatch => 'لا توجد كتلة مطابقة.';

  @override
  String get blockOptions => 'خيارات الكتلة';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'موضوعة $count مرة في الرسم',
      many: 'موضوعة $count مرة في الرسم',
      few: 'موضوعة $count مرات في الرسم',
      two: 'موضوعة مرتين في الرسم',
      one: 'موضوعة مرة واحدة في الرسم',
      zero: 'غير مستخدمة في الرسم',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'زاوية كل ثنية في الأقواس (°)';

  @override
  String get sheetShellSeam => 'اتجاه الوصلة (°)';

  @override
  String get sheetShellOutside => 'المحيطان هما الجانب الخارجي';

  @override
  String get linksTitle => 'المراجع الخارجية';

  @override
  String get linksReload => 'إعادة تحميل الكل';

  @override
  String get linkOpen => 'فتح الملف';

  @override
  String get linkFind => 'البحث عن الملف…';

  @override
  String get linkBind => 'دمج في هذا الرسم';

  @override
  String get linkChanged => 'تغيّر الملف';

  @override
  String get linkMissing => 'الملف غير موجود';

  @override
  String get linkOutside => 'في مجلد لم يُفتح من قبل: استخدم البحث عن الملف';

  @override
  String get linkUnreadable => 'تتعذر قراءة الملف';

  @override
  String linksChanged(String names) {
    return 'ملفات تغيّرت: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'أُعيد تحميل: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'ملفات مراجع لم تُحمّل: $names';
  }

  @override
  String get linksShow => 'إظهار';

  @override
  String get linkSelf => 'لا يمكن للرسم أن يعرض نفسه.';

  @override
  String get chamferBy => 'المقاس حسب';

  @override
  String get chamferEqual => 'مسافتان متساويتان';

  @override
  String get chamferTwo => 'مسافتان مختلفتان';

  @override
  String get chamferAngle => 'مسافة وزاوية';

  @override
  String get chamferSwap => 'تبديل الجانبين';

  @override
  String get chamferSecond => 'المسافة الثانية';

  @override
  String get toolThread => 'سن لولبي';

  @override
  String get threadSize => 'مقاس السن';

  @override
  String get threadPitch => 'الخطوة';

  @override
  String get threadWhole => 'الطول كاملاً';

  @override
  String get threadRemove => 'إزالة السن اللولبي';

  @override
  String get devTools => 'أدوات المطوّر';

  @override
  String sheetBody(int number) {
    return 'مجسم مدمج $number';
  }

  @override
  String get threadNone => 'بدون';

  @override
  String get solidPulled => 'وجه مسحوب';

  @override
  String get solidPushed => 'وجه مدفوع';

  @override
  String get cutViewOff => 'إيقاف القص';

  @override
  String get shellRemove => 'ملؤه من جديد';

  @override
  String get propDensity => 'الكثافة (g/cm³)';

  @override
  String get propWeight => 'الوزن (kg)';

  @override
  String get crashTitle => 'تعطّل DartCAD في المرة السابقة';

  @override
  String get crashQuestion =>
      'هل تريد إرسال هذا التقرير للمساعدة في إصلاح المشكلة؟ هذا كل ما سيُرسل.';

  @override
  String get crashSend => 'إرسال';

  @override
  String get crashDecline => 'عدم الإرسال';

  @override
  String get crashSent => 'تم إرسال تقرير التعطّل';

  @override
  String get crashFailure =>
      'تعذّر إرسال التقرير. تحقّق من اتصالك وحاول مرة أخرى.';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get crashWebTitle => 'حدث خطأ في DartCAD في المرة السابقة';

  @override
  String get saveAsDwg => 'حفظ بتنسيق DWG…';

  @override
  String get dwgCheckFile =>
      'الحفظ بتنسيق DWG ميزة جديدة. تحقق من النسخة في برنامج CAD الذي ستستخدمه قبل الاعتماد عليها.';

  @override
  String get dwgInUse => 'هذا الملف مفتوح';

  @override
  String get dwgChooseAnother => 'اختيار اسم آخر';

  @override
  String get dwgTransparency => 'عناصر وطبقات ستفقد الشفافية';

  @override
  String get dwgClip => 'حدود القص';

  @override
  String get dwgLinks => 'الروابط بين العناصر';

  @override
  String get dwgPartEdits => 'لن تتضمن النسخة كل تعديلات القطعة.';

  @override
  String get dwgOtherData => 'بيانات خزّنتها برامج أخرى ولا يعرضها DartCAD';

  @override
  String get dwgCopyTitle => 'هل تريد حفظ نسخة DWG؟';

  @override
  String get dwgNearestColor =>
      'ألوان ستتغير إلى أقرب لون من الألوان القياسية البالغ عددها 255';

  @override
  String get dwgRenamed => 'عناصر ستتغير أسماؤها';

  @override
  String get dwgViewportLayers => 'إعدادات الطبقات في منفذ العرض';

  @override
  String get dwgSolidEdges => 'مجسمات ثلاثية الأبعاد ستُحفظ حوافها فقط';

  @override
  String get dwgSolidFaces => 'أوجه المجسمات ثلاثية الأبعاد';

  @override
  String dwgCheckLinks(String names) {
    return 'تعذر التحقق من مسارات المراجع التالية في النسخة\n$names';
  }
}
