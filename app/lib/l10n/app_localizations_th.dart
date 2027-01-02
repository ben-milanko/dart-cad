// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'ดูและแก้ไขแบบ DWG, DXF และ DGN';

  @override
  String get openDrawing => 'เปิดแบบ';

  @override
  String get newDrawing => 'แบบใหม่';

  @override
  String get sampleModel => 'โมเดลตัวอย่าง';

  @override
  String dropHint(String shortcut) {
    return 'หรือวางไฟล์ที่นี่ · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 และ V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'ล่าสุด';

  @override
  String get clearRecent => 'ล้าง';

  @override
  String get removeFromList => 'นำออกจากรายการ';

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get ok => 'ตกลง';

  @override
  String get close => 'ปิด';

  @override
  String get discardTitle => 'ละทิ้งการเปลี่ยนแปลง?';

  @override
  String discardBody(String name) {
    return '$name มีการเปลี่ยนแปลงที่ยังไม่ได้บันทึก';
  }

  @override
  String get discard => 'ละทิ้ง';

  @override
  String overwriteTitle(String name) {
    return 'เขียนทับ $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'จะถูกลบออกจากไฟล์: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'จะถูกบันทึกในรูปแบบที่เรียบง่ายลง: $items';
  }

  @override
  String get overwriteUnreadable => 'บางส่วนของไฟล์นี้อ่านไม่ได้และจะสูญหาย';

  @override
  String dgnUnsaved(String items) {
    return 'การเปลี่ยนแปลงที่บันทึกเป็น DGN ไม่ได้: $items';
  }

  @override
  String get dgnCheckFile =>
      'การบันทึกเป็น DGN เป็นความสามารถใหม่ โปรดตรวจสอบไฟล์ที่บันทึกใน MicroStation ก่อนนำไปใช้งานจริง';

  @override
  String get saveCopy => 'บันทึกสำเนา…';

  @override
  String get overwrite => 'เขียนทับ';

  @override
  String get untitled => 'ไม่มีชื่อ';

  @override
  String get drawing => 'แบบ';

  @override
  String get dxfFileType => 'แบบ DXF';

  @override
  String get dgnFileType => 'แบบ DGN';

  @override
  String get drawingsFileType => 'แบบ';

  @override
  String couldNotSave(String name, String error) {
    return 'บันทึก $name ไม่ได้: $error';
  }

  @override
  String saved(String name) {
    return 'บันทึก $name แล้ว';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'เปิดตัวเลือกไฟล์ไม่ได้: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'อ่าน $name ไม่ได้ ไฟล์อาจถูกย้ายหรือลบไปแล้ว';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'อ่านบางส่วนของแบบนี้ไม่ได้ ($countString ข้อผิดพลาด) ดูข้อมูลแบบ',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'ไม่ใช่ไฟล์ DWG, DXF, DGN, STEP, IGES, SAT หรือ PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'อ่าน $name ไม่ได้: $error';
  }

  @override
  String opening(String name) {
    return 'กำลังเปิด $name…';
  }

  @override
  String get dropToOpen =>
      'วางไฟล์ DWG, DXF, DGN, STEP, IGES, SAT หรือ PDF เพื่อเปิด';

  @override
  String get info => 'ข้อมูล';

  @override
  String get dismiss => 'ปิด';

  @override
  String repeatCommand(String command) {
    return 'ทำซ้ำ $command';
  }

  @override
  String get undo => 'เลิกทำ';

  @override
  String undoNamed(String label) {
    return 'เลิกทำ $label';
  }

  @override
  String get redo => 'ทำซ้ำ';

  @override
  String redoNamed(String label) {
    return 'ทำซ้ำ $label';
  }

  @override
  String get deselectAll => 'ยกเลิกการเลือกทั้งหมด';

  @override
  String get selectAll => 'เลือกทั้งหมด';

  @override
  String get undoPaste => 'วาง';

  @override
  String get propertiesTab => 'คุณสมบัติ';

  @override
  String get layersTab => 'เลเยอร์';

  @override
  String get zoomOut => 'ซูมออก (−)';

  @override
  String get zoomIn => 'ซูมเข้า (+)';

  @override
  String get zoomExtentsHome => 'ซูมทั้งหมด (Home)';

  @override
  String get zoomExtents => 'ซูมทั้งหมด';

  @override
  String get zoomSelection => 'ซูมไปยังสิ่งที่เลือก';

  @override
  String get propertiesAndLayers => 'คุณสมบัติและเลเยอร์';

  @override
  String get fileMenu => 'ไฟล์';

  @override
  String get openFile => 'เปิด…';

  @override
  String get save => 'บันทึก';

  @override
  String get saveAsDxf => 'บันทึกเป็น DXF…';

  @override
  String get saveAsDgn => 'บันทึกเป็น DGN…';

  @override
  String get addShxFonts => 'เพิ่มฟอนต์…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เพิ่มฟอนต์ $countString รายการแล้ว',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'ไม่มีไฟล์ใดเป็นฟอนต์';

  @override
  String get language => 'ภาษา';

  @override
  String get languageSystem => 'ตามระบบ';

  @override
  String get toolSelect => 'เลือก';

  @override
  String get toolPan => 'แพน';

  @override
  String get toolZoomWindow => 'ซูมตามกรอบ (Z)';

  @override
  String get toolMeasure => 'วัด (DI)';

  @override
  String get showLineweights => 'แสดงความหนาเส้น';

  @override
  String get darkBackground => 'พื้นหลังสีเข้ม';

  @override
  String get backgroundColors => 'สีพื้นหลัง';

  @override
  String get colorTypedHint =>
      'เลือกสี หรือพิมพ์สี เช่น #F5F0E1 หรือ 245,240,225 แบบและงานพิมพ์จะไม่เปลี่ยน';

  @override
  String get colorBlack => 'ดำ';

  @override
  String get colorCream => 'ครีม';

  @override
  String get displayMenu => 'การแสดงผล';

  @override
  String get drawingInfo => 'ข้อมูลแบบ';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ข้อมูลแบบ ($countString ข้อความจากตัวอ่าน)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'วาดและแก้ไข';

  @override
  String get paletteDraw => 'วาด';

  @override
  String get paletteModify => 'แก้ไข';

  @override
  String get hintDragZoomBox => 'ลากกรอบเพื่อซูมไปยังบริเวณนั้น';

  @override
  String get hintMeasureFirstClick => 'คลิกจุดแรก · สแนปไปที่จุดยอด';

  @override
  String get hintMeasureFirstTap => 'แตะจุดแรก · สแนปไปที่จุดยอด';

  @override
  String get hintMeasureSecondClick => 'คลิกจุดที่สอง';

  @override
  String get hintMeasureSecondTap => 'แตะจุดที่สอง';

  @override
  String get doneEsc => 'เสร็จ (Esc)';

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
      other: '$visibleString/$totalString เลเยอร์',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'เลือก $countString';
  }

  @override
  String get statusGrid => 'GRID';

  @override
  String get statusSnap => 'SNAP';

  @override
  String get statusPolar => 'POLAR';

  @override
  String get statusOsnap => 'OSNAP';

  @override
  String get statusOrtho => 'ORTHO';

  @override
  String get statusGridTooltip => 'แสดงกริด (F7)';

  @override
  String get statusSnapTooltip => 'สแนปกริด (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'การติดตามแบบโพลาร์, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'สแนปวัตถุ (F3)';

  @override
  String get statusOrthoTooltip => 'โหมดออร์โธ (F8)';

  @override
  String get typeACommand => 'พิมพ์คำสั่ง';

  @override
  String get typeAValue => 'พิมพ์ค่า';

  @override
  String get valueHint => 'ค่า, x,y หรือ @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'รูปแบบ';

  @override
  String get infoVersion => 'เวอร์ชัน';

  @override
  String get infoUnits => 'หน่วย';

  @override
  String get infoModelEntities => 'วัตถุใน Model';

  @override
  String get infoLayers => 'เลเยอร์';

  @override
  String get infoBlocks => 'บล็อก';

  @override
  String get infoLayouts => 'เลย์เอาต์';

  @override
  String get infoNone => 'ไม่มี';

  @override
  String get unitsNotSet => 'ไม่ได้ตั้งค่า';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'นิ้ว',
      'feet': 'ฟุต',
      'miles': 'ไมล์',
      'millimeters': 'มิลลิเมตร',
      'centimeters': 'เซนติเมตร',
      'meters': 'เมตร',
      'kilometers': 'กิโลเมตร',
      'other': 'ไม่มีหน่วย',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'อ่านได้โดยไม่มีปัญหา';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ข้อความจากตัวอ่าน ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…และอีก $countString รายการ';
  }

  @override
  String get noSelection => 'ไม่มีการเลือก';

  @override
  String get currentLayer => 'เลเยอร์ปัจจุบัน';

  @override
  String get selectionHelp =>
      'เลือกวัตถุเพื่อดูและเปลี่ยนคุณสมบัติ คลิกเพื่อเลือก ลากจากซ้ายไปขวาเพื่อเลือกแบบกรอบ หรือจากขวาไปซ้ายเพื่อเลือกแบบตัดผ่าน';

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

    return 'ทั้งหมด ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'ทั่วไป';

  @override
  String get sectionGeometry => 'เรขาคณิต';

  @override
  String get sectionAttributes => 'แอตทริบิวต์';

  @override
  String get propLayer => 'เลเยอร์';

  @override
  String get propColor => 'สี';

  @override
  String get propLinetype => 'ชนิดเส้น';

  @override
  String get propLineweight => 'ความหนาเส้น';

  @override
  String get varies => '*หลากหลาย*';

  @override
  String lineweightMm(String value) {
    return '$value มม.';
  }

  @override
  String get propStartX => 'X เริ่มต้น';

  @override
  String get propStartY => 'Y เริ่มต้น';

  @override
  String get propEndX => 'X สิ้นสุด';

  @override
  String get propEndY => 'Y สิ้นสุด';

  @override
  String get propLength => 'ความยาว';

  @override
  String get propAngle => 'มุม';

  @override
  String get propCenterX => 'X ศูนย์กลาง';

  @override
  String get propCenterY => 'Y ศูนย์กลาง';

  @override
  String get propRadius => 'รัศมี';

  @override
  String get propDiameter => 'เส้นผ่านศูนย์กลาง';

  @override
  String get propCircumference => 'เส้นรอบวง';

  @override
  String get propArea => 'พื้นที่';

  @override
  String get propStartAngle => 'มุมเริ่มต้น';

  @override
  String get propEndAngle => 'มุมสิ้นสุด';

  @override
  String get propArcLength => 'ความยาวส่วนโค้ง';

  @override
  String get propVertices => 'จุดยอด';

  @override
  String get propClosed => 'ปิด';

  @override
  String get propGlobalWidth => 'ความกว้างรวม';

  @override
  String get propContents => 'เนื้อหา';

  @override
  String get propHeight => 'ความสูง';

  @override
  String get propRotation => 'การหมุน';

  @override
  String get propPosition => 'ตำแหน่ง';

  @override
  String get propName => 'ชื่อ';

  @override
  String get propScale => 'มาตราส่วน';

  @override
  String get propScaleX => 'มาตราส่วน X';

  @override
  String get propScaleY => 'มาตราส่วน Y';

  @override
  String get propAttribute => 'แอตทริบิวต์';

  @override
  String get propTag => 'แท็ก';

  @override
  String get propPrompt => 'คำถาม';

  @override
  String get propDefault => 'ค่าเริ่มต้น';

  @override
  String get propInvisible => 'มองไม่เห็น';

  @override
  String get propConstant => 'คงที่';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'ขอบเขตต่ำสุด';

  @override
  String get propExtentsMax => 'ขอบเขตสูงสุด';

  @override
  String get editText => 'แก้ไขข้อความ';

  @override
  String get editAttributes => 'แก้ไขแอตทริบิวต์';

  @override
  String get editDefinition => 'แก้ไขนิยามแอตทริบิวต์';

  @override
  String hintEditingBlock(String name) {
    return 'กำลังแก้ไขบล็อก $name การเปลี่ยนแปลงจะแสดงในทุกที่ที่วางไว้';
  }

  @override
  String get closeBlock => 'ปิดบล็อก';

  @override
  String get attributesNeedBlock => 'เลือกบล็อกที่มีแอตทริบิวต์ก่อน';

  @override
  String get editNeedsText => 'เลือกข้อความก่อน';

  @override
  String get cut => 'ตัด';

  @override
  String get sheetMetal => 'งานโลหะแผ่น';

  @override
  String get sheetNeedsOutline =>
      'เลือกเส้นรอบรูปปิดก่อน รูปปิดด้านในจะกลายเป็นรู';

  @override
  String get sheetPart => 'ชิ้นงาน';

  @override
  String get sheetThickness => 'ความหนา';

  @override
  String get sheetBendRadius => 'รัศมีการพับ';

  @override
  String get sheetKFactor => 'ค่า K';

  @override
  String get sheetAddFlange => 'เพิ่มปีกพับ';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'ปีกพับ $numberString';
  }

  @override
  String get sheetDirection => 'ทิศทาง';

  @override
  String get sheetUp => 'ขึ้น';

  @override
  String get sheetDown => 'ลง';

  @override
  String get sheetBendOutside => 'รอยพับด้านนอก';

  @override
  String get sheetMaterialOutside => 'วัสดุด้านนอก';

  @override
  String get sheetMaterialInside => 'วัสดุด้านใน';

  @override
  String get sheetStartInset => 'ระยะเว้นต้น';

  @override
  String get sheetEndInset => 'ระยะเว้นท้าย';

  @override
  String get sheetRelief => 'ร่องคลายรอยพับ';

  @override
  String get sheetReliefNone => 'ไม่มี';

  @override
  String get sheetReliefRectangular => 'สี่เหลี่ยม';

  @override
  String get sheetReliefRound => 'โค้งมน';

  @override
  String get sheetUnbend => 'คลี่รอยพับ';

  @override
  String get sheetFlat => 'แบน';

  @override
  String get sheetFolded => 'พับ';

  @override
  String get sheetFlatPattern => 'แบบแผ่คลี่';

  @override
  String get sheetFlatSize => 'ขนาด';

  @override
  String get sheetBendTable => 'ตารางการพับ';

  @override
  String get sheetAllowance => 'ระยะเผื่อพับ';

  @override
  String get sheetDeduction => 'ระยะหักพับ';

  @override
  String get sheetProblemOverlap => 'ปีกพับซ้อนทับกันในแบบแผ่คลี่';

  @override
  String get sheetProblemHoleOutside => 'มีรูเลยขอบออกไป';

  @override
  String get sheetProblemHoleNearBend => 'มีรูอยู่ใกล้รอยพับจนจะบิดเบี้ยว';

  @override
  String get sheetSquared =>
      'ผนังของชิ้นงานนี้บรรจบกันด้วยรอยตัดเฉียงผ่านความหนาของแผ่น ที่นี่ตัดเป็นมุมฉาก โดยกว้างเท่ากับด้านใน';

  @override
  String sheetCantMake(String reason) {
    return 'ไม่สามารถทำได้: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'บน';

  @override
  String get sheetViewFront => 'หน้า';

  @override
  String get sheetViewRight => 'ขวา';

  @override
  String get sheetOpenPart => 'เปิดชิ้นงาน…';

  @override
  String get sheetPlaceFlat => 'วางแบบแผ่คลี่ในแบบวาด';

  @override
  String get sheetExportStl => 'ส่งออกชิ้นงานที่พับแล้ว (STL)…';

  @override
  String get sheetPartFileType => 'ชิ้นงานโลหะแผ่น';

  @override
  String get exportPdf => 'ส่งออกเป็น PDF…';

  @override
  String get print => 'พิมพ์…';

  @override
  String get exportPdfTitle => 'ส่งออกเป็น PDF';

  @override
  String get printTitle => 'พิมพ์';

  @override
  String get exportButton => 'ส่งออก';

  @override
  String get printPreview => 'ดูตัวอย่าง';

  @override
  String get pdfSheets => 'แผ่นงาน';

  @override
  String get pdfPaper => 'ขนาดกระดาษ';

  @override
  String get pdfPaperFromDrawing => 'ตามแบบ';

  @override
  String get pdfPaperFit => 'ปรับสเกลแบบให้พอดีกับกระดาษ';

  @override
  String get pdfColors => 'สี';

  @override
  String get pdfColorsDrawn => 'ตามที่เขียนไว้';

  @override
  String get pdfColorsGray => 'ระดับสีเทา';

  @override
  String get pdfColorsBlack => 'สีดำทั้งหมด';

  @override
  String get pdfFileType => 'เอกสาร PDF';

  @override
  String get preparingPdf => 'กำลังเตรียม PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'ไม่สามารถใส่อักขระเหล่านี้ได้ จึงแสดงเป็น ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'รูปภาพที่ไม่ได้ใส่: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'พิมพ์ไม่ได้: $error';
  }

  @override
  String get sheetBase => 'ฐาน';

  @override
  String get sheetAddHem => 'เพิ่มพับขอบ';

  @override
  String get sheetStartMiter => 'มุมตัดต้น';

  @override
  String get sheetEndMiter => 'มุมตัดท้าย';

  @override
  String get sheetReliefWidth => 'ความกว้างร่องคลาย';

  @override
  String get sheetReliefDepth => 'ความลึกร่องคลาย';

  @override
  String get sheetMeasure => 'วัดความยาวจาก';

  @override
  String get sheetMeasureOutside => 'ผิวด้านนอก';

  @override
  String get sheetMeasureTangent => 'ปลายรอยพับ';

  @override
  String get sheetMeasureInside => 'ผิวด้านใน';

  @override
  String get sheetBendOffset => 'ระยะเยื้อง';

  @override
  String get sheetEdgeOptions => 'ตัวเลือกขอบ';

  @override
  String get sheetRadiusType => 'ชนิดรัศมี';

  @override
  String get sheetRadiusInside => 'ด้านใน';

  @override
  String get sheetRadiusOutside => 'ด้านนอก';

  @override
  String get sheetAngleType => 'ชนิดมุม';

  @override
  String get sheetAngleBend => 'มุมพับ';

  @override
  String get sheetAngleIncluded => 'มุมระหว่างผิว';

  @override
  String get sheetBendTangent => 'สัมผัสกับรอยพับ';

  @override
  String get sheetStartExtension => 'ส่วนขยายต้น';

  @override
  String get sheetEndExtension => 'ส่วนขยายท้าย';

  @override
  String get sheetAsPart => 'ตามชิ้นงาน';

  @override
  String get sheetAddEdge => 'พับขอบอื่นเพิ่ม';

  @override
  String sheetHole(int number) {
    return 'รู $number';
  }

  @override
  String get sheetRoundHole => 'รูกลม';

  @override
  String get sheetRectangularHole => 'รูสี่เหลี่ยม';

  @override
  String get sheetWidth => 'ความกว้าง';

  @override
  String get sheetStartCorner => 'มุมต้น';

  @override
  String get sheetEndCorner => 'มุมท้าย';

  @override
  String get sheetCornerOpen => 'เปิด';

  @override
  String get sheetCornerMeet => 'ขอบชนกัน';

  @override
  String get sheetCornerCovers => 'ทับอีกปีก';

  @override
  String get sheetCornerCovered => 'ถูกอีกปีกทับ';

  @override
  String get sheetGap => 'ช่องว่าง';

  @override
  String get sheetCloseCorners => 'ปิดมุม';

  @override
  String get propWidth => 'ความกว้าง';

  @override
  String get propViewLocked => 'ล็อกมุมมอง';

  @override
  String get propViewOn => 'เปิด';

  @override
  String get propFrozenLayers => 'เลเยอร์ที่ตรึง';

  @override
  String statusHidden(int count) {
    return 'ซ่อน $count';
  }

  @override
  String get solids => 'ทรงตัน';

  @override
  String get solidAdd => 'เพิ่ม';

  @override
  String get solidBox => 'กล่อง';

  @override
  String get solidWedge => 'ลิ่ม';

  @override
  String get solidCylinder => 'ทรงกระบอก';

  @override
  String get solidCone => 'กรวย';

  @override
  String get solidSphere => 'ทรงกลม';

  @override
  String get solidTorus => 'ห่วงยาง';

  @override
  String get solidExtrusion => 'รูปดันยืด';

  @override
  String get solidRevolution => 'รูปหมุน';

  @override
  String get solidExtrude => 'ดันยืดเส้นรอบรูป';

  @override
  String get solidRevolve => 'หมุนเส้นรอบรูป';

  @override
  String get solidOutlineHint =>
      'หากต้องการดันยืดหรือหมุน ให้เลือกเส้นรอบรูปปิดในแบบวาดก่อน เส้นเดี่ยวที่เลือกไว้ด้วยกันคือแกนหมุน';

  @override
  String get solidTopRadius => 'รัศมีด้านบน';

  @override
  String get solidTubeRadius => 'รัศมีท่อ';

  @override
  String get solidVolume => 'ปริมาตร';

  @override
  String get solidDelete => 'ลบทรงตัน';

  @override
  String get solidOpen => 'เปิดทรงตัน…';

  @override
  String get solidExportStep => 'ส่งออก STEP…';

  @override
  String get solidExportStl => 'ส่งออก STL…';

  @override
  String get solidNeedsOutline => 'เลือกเส้นรอบรูปปิดก่อน';

  @override
  String get statusTrack => 'TRACK';

  @override
  String get statusTrackTooltip => 'การติดตามสแนปวัตถุ (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode คลิกขวาเพื่อตั้งค่า';
  }

  @override
  String get viewportLeave => 'กลับไปที่แผ่นงาน';

  @override
  String get textStyles => 'สไตล์ข้อความ';

  @override
  String get textStyle => 'สไตล์ข้อความ';

  @override
  String get textStyleEdit => 'แก้ไขสไตล์ข้อความ';

  @override
  String get propFont => 'ฟอนต์';

  @override
  String get fontDefault => 'ฟอนต์เริ่มต้น';

  @override
  String get fontsOfComputer => 'ใช้ฟอนต์ของคอมพิวเตอร์นี้…';

  @override
  String get fontBold => 'ตัวหนา';

  @override
  String get fontItalic => 'ตัวเอียง';

  @override
  String get textFixedHeight => 'ความสูงคงที่ (0: ถาม)';

  @override
  String get textWidthFactor => 'ตัวคูณความกว้าง';

  @override
  String get textSlant => 'ความเอียง (°)';

  @override
  String get dimStyles => 'สไตล์มิติ';

  @override
  String get dimStyle => 'สไตล์มิติ';

  @override
  String get dimStyleAuto => 'อัตโนมัติ';

  @override
  String get dimStyleNew => 'สไตล์ใหม่';

  @override
  String get dimStyleTaken => 'มีสไตล์ชื่อนี้อยู่แล้ว';

  @override
  String get dimStyleEdit => 'แก้ไขสไตล์มิติ';

  @override
  String get dimTextHeight => 'ความสูงข้อความ';

  @override
  String get dimArrowSize => 'ขนาดลูกศร';

  @override
  String get dimDecimals => 'ตำแหน่งทศนิยม';

  @override
  String get dimTrailingZeros => 'แสดงเลขศูนย์ต่อท้าย';

  @override
  String get dimScale => 'มาตราส่วนโดยรวม';

  @override
  String get dimFactor => 'ตัวคูณการวัด';

  @override
  String get dimPrefix => 'คำนำหน้า';

  @override
  String get dimSuffix => 'คำต่อท้าย';

  @override
  String get dimArrowheads => 'หัวลูกศร';

  @override
  String get dimArrow => 'ลูกศร';

  @override
  String get dimTick => 'ขีดเฉียง';

  @override
  String get dimTextPlace => 'ตำแหน่งข้อความ';

  @override
  String get dimTextAbove => 'เหนือเส้น';

  @override
  String get dimTextInLine => 'ในเส้น';

  @override
  String get dimTextBelow => 'ใต้เส้น';

  @override
  String get dimTextTurn => 'ทิศทางข้อความ';

  @override
  String get dimTextAlong => 'ตามแนวเส้น';

  @override
  String get dimTextLevel => 'แนวนอน';

  @override
  String get dimLineGap => 'ระยะห่างจากวัตถุ';

  @override
  String get dimLinePast => 'ส่วนที่ยื่นเลยเส้น';

  @override
  String get sheetAddJog => 'เพิ่มรอยพับขั้น';

  @override
  String sheetJog(int number) {
    return 'รอยพับขั้น $number';
  }

  @override
  String get sheetJogKeeps => 'ชิ้นงานคงขนาดเดิม';

  @override
  String get sheetJogAdds => 'เพิ่มขนาดชิ้นงาน';

  @override
  String get sheetRoundStamp => 'รอยปั๊มกลม';

  @override
  String get sheetRectangularStamp => 'รอยปั๊มสี่เหลี่ยม';

  @override
  String get sheetAddLouvre => 'บานเกล็ด';

  @override
  String sheetStamp(int number) {
    return 'รอยปั๊ม $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'บานเกล็ด $number';
  }

  @override
  String get sheetDepth => 'ความลึก';

  @override
  String get sheetCornerRadius => 'รัศมีมุม';

  @override
  String get sheetOpenBottom => 'ก้นเปิด';

  @override
  String get sheetMakeStamp => 'เปลี่ยนเป็นรอยปั๊ม';

  @override
  String get sheetDeleteForm => 'ลบ';

  @override
  String get sheetProblemFormNoRoom =>
      'รอยปั๊ม บานเกล็ด หรือร่องเสริมแรงอยู่ใกล้ขอบ รอยพับ รู หรือรูปอื่นเกินไป';

  @override
  String get paperPortrait => 'แนวตั้ง';

  @override
  String get paperLandscape => 'แนวนอน';

  @override
  String get solidUnion => 'รวม';

  @override
  String get solidSubtraction => 'ลบออก';

  @override
  String get solidIntersection => 'ส่วนร่วม';

  @override
  String get solidPickOther => 'คลิกทรงตันที่ต้องการนำมารวม';

  @override
  String get solidPickTool => 'คลิกทรงตันที่ต้องการตัดออก';

  @override
  String get solidSeparate => 'แยกออก';

  @override
  String get solidPickEdges => 'คลิกขอบในมุมมองก่อน';

  @override
  String get solidRestoreEdges => 'คืนค่าขอบ';

  @override
  String get view3d => 'มุมมอง 3 มิติ';

  @override
  String get backToPlan => 'กลับไปที่แปลน';

  @override
  String get viewFrom => 'มองจาก';

  @override
  String get viewSouthwest => 'ไอโซเมตริกตะวันตกเฉียงใต้';

  @override
  String get viewSoutheast => 'ไอโซเมตริกตะวันออกเฉียงใต้';

  @override
  String get viewNortheast => 'ไอโซเมตริกตะวันออกเฉียงเหนือ';

  @override
  String get viewNorthwest => 'ไอโซเมตริกตะวันตกเฉียงเหนือ';

  @override
  String get viewBottom => 'ด้านล่าง';

  @override
  String get viewBack => 'ด้านหลัง';

  @override
  String get viewLeft => 'ด้านซ้าย';

  @override
  String get styleWireframe => 'โครงลวด';

  @override
  String get styleHidden => 'ซ่อนเส้น';

  @override
  String get styleShaded => 'แรเงา';

  @override
  String get styleShadedWithEdges => 'แรเงาพร้อมขอบ';

  @override
  String get importPdf => 'นำเข้า PDF…';

  @override
  String get importPdfAsDrawing => 'นำเข้าเป็นแบบ…';

  @override
  String get importPdfTitle => 'นำเข้า PDF';

  @override
  String get importButton => 'นำเข้า';

  @override
  String get importPdfPages => 'หน้า';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'หน้านี้ ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ทั้งหมด $countString หน้า';
  }

  @override
  String get importPdfScale => 'มาตราส่วน';

  @override
  String get importPdfScaleHelp =>
      'มาตราส่วนที่พิมพ์อยู่บนแผ่นแบบ เพื่อให้ความยาวเท่าขนาดจริง';

  @override
  String get importPdfScaleFound => 'พบใน PDF';

  @override
  String get importPdfInto => 'นำเข้าไปยัง';

  @override
  String get importPdfInclude => 'รวม';

  @override
  String get importPdfText => 'ข้อความ';

  @override
  String get importPdfFills => 'พื้นที่ระบาย';

  @override
  String get importPdfPictures => 'รูปภาพ';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'นำเข้า $countString วัตถุจาก $name แล้ว',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'นี่คือภาพสแกนหรือรูปภาพ จึงแก้ไขเส้นทีละเส้นไม่ได้';

  @override
  String importPdfLeftOut(String items) {
    return 'ไม่ได้นำเข้า: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'ไม่พบสิ่งที่จะนำเข้าใน $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name มีรหัสผ่านป้องกัน จึงเปิดไม่ได้';
  }

  @override
  String picturesNotSaved(String files) {
    return 'รูปภาพจาก PDF เหล่านี้ไม่ได้อยู่ในไฟล์: $files';
  }

  @override
  String get sketch => 'สเก็ตช์';

  @override
  String get sketchEdit => 'แก้ไขสเก็ตช์';

  @override
  String get sketchFinish => 'เสร็จสิ้น';

  @override
  String get sketchConflict =>
      'ไม่สามารถเป็นจริงพร้อมกับข้อกำหนดและขนาดอื่นได้';

  @override
  String get sketchNeedless => 'สเก็ตช์เป็นเช่นนั้นอยู่แล้ว จึงไม่จำเป็น';

  @override
  String get sketchHintSelect =>
      'คลิกเส้นและจุดเพื่อกำหนดเงื่อนไข หรือลากเพื่อย้าย กด Shift เพื่อเลือกเพิ่ม';

  @override
  String get sketchHintLine =>
      'คลิกจุดเริ่มและจุดสิ้นสุดของแต่ละเส้น กด Esc เพื่อหยุด';

  @override
  String get sketchHintRectangle => 'คลิกมุมที่อยู่ตรงข้ามกันสองมุม';

  @override
  String get sketchHintCircle => 'คลิกจุดศูนย์กลาง แล้วคลิกจุดบนวงกลม';

  @override
  String get sketchHintArc =>
      'คลิกปลายทั้งสองของส่วนโค้ง แล้วคลิกจุดบนส่วนโค้ง';

  @override
  String get sketchHintFillet => 'คลิกมุมระหว่างเส้นสองเส้นเพื่อทำให้มน';

  @override
  String get sketchHintDimension =>
      'คลิกเส้น วงกลม หรือวัตถุสองชิ้น แล้วคลิกตำแหน่งของขนาด';

  @override
  String get sketchCoincident => 'ทับกัน';

  @override
  String get sketchParallel => 'ขนาน';

  @override
  String get sketchCollinear => 'อยู่แนวเดียวกัน';

  @override
  String get sketchEqual => 'เท่ากัน';

  @override
  String get sketchSymmetric => 'สมมาตร';

  @override
  String get sketchConcentric => 'ร่วมศูนย์กลาง';

  @override
  String get sketchFixed => 'ตรึง';

  @override
  String get sketchConstruction => 'เส้นช่วยสร้าง';

  @override
  String get sketchConstraints => 'ข้อกำหนด';

  @override
  String get sketchPickFirst => 'เลือกเส้น วงกลม หรือจุดเพื่อกำหนดเงื่อนไข';

  @override
  String get sketchDimensions => 'ขนาด';

  @override
  String get sketchDefined => 'กำหนดครบแล้ว';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ยังมีขนาดหรือตำแหน่งที่ไม่กำหนดอีก $count รายการ',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'พอดีกับกระดาษ';

  @override
  String get pdfScaleHelp => 'สำหรับโมเดล ส่วนเลย์เอาต์ใช้มาตราส่วนของตัวเอง';

  @override
  String get pdfCutOff => 'ที่มาตราส่วนนี้แบบใหญ่กว่ากระดาษ ขอบจึงถูกตัดออก';

  @override
  String get pdfArea => 'ส่วนของโมเดล';

  @override
  String get pdfAreaAll => 'ทั้งหมด';

  @override
  String get pdfAreaView => 'ส่วนที่แสดงในหน้าต่าง';

  @override
  String get workshopDrawing => 'แบบสั่งผลิต';

  @override
  String get workshopDrawingMenu => 'สร้างแบบสั่งผลิต…';

  @override
  String get workshopTitle => 'ชื่อแบบ';

  @override
  String get workshopNumber => 'หมายเลขแบบ';

  @override
  String get workshopRevision => 'ฉบับแก้ไข';

  @override
  String get workshopMaterial => 'วัสดุ';

  @override
  String get workshopFinish => 'ผิวสำเร็จ';

  @override
  String get workshopDrawnBy => 'เขียนโดย';

  @override
  String get workshopDate => 'วันที่';

  @override
  String get workshopHidden => 'เส้นประ (ส่วนที่ถูกบัง)';

  @override
  String get workshopTangent => 'เส้นเริ่มรอยพับ';

  @override
  String get workshopSection => 'มุมมองภาพตัด';

  @override
  String workshopSectionName(String letters) {
    return 'ภาพตัด $letters';
  }

  @override
  String get workshopIsometric => 'ไอโซเมตริก';

  @override
  String get workshopBend => 'รอยพับ';

  @override
  String get workshopSheet => 'แผ่น';

  @override
  String get sketchHintTrim =>
      'คลิกส่วนของเส้น ส่วนโค้ง หรือวงกลมที่ต้องการตัดออก';

  @override
  String get viewPerspective => 'เพอร์สเปกทีฟ';

  @override
  String get sketchHintNew =>
      'วาดเส้นรอบรูปปิดสำหรับแผ่น หรือมุมมองด้านข้างแบบเปิดของชิ้นส่วนที่จะพับ';

  @override
  String get sheetProfile => 'โพรไฟล์';

  @override
  String get sheetEditProfile => 'แก้ไขโพรไฟล์';

  @override
  String get sheetProfileFlip => 'แผ่นอยู่อีกด้านของเส้น';

  @override
  String get sheetProfileDrives => 'โพรไฟล์กำหนดความยาวและการพับ';

  @override
  String get assembly => 'การประกอบ';

  @override
  String assemblyPart(int number) {
    return 'ชิ้นส่วน $number';
  }

  @override
  String get assemblyNoParts => 'แบบนี้ไม่มีชิ้นส่วน 3 มิติ';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ชิ้นส่วน $count ชิ้น',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'เลือก';

  @override
  String get assemblyDrag => 'ลาก';

  @override
  String get assemblyFit => 'ประกบ';

  @override
  String get assemblySelectHint =>
      'คลิกชิ้นส่วนเพื่อเลือก กด Shift ค้างไว้เพื่อเลือกเพิ่ม';

  @override
  String get assemblyDragHint => 'ลากชิ้นส่วนเพื่อเลื่อนไปตามผิวหน้าที่จับ';

  @override
  String get assemblyFitFirst => 'คลิกผิวหน้า รู หรือขอบบนชิ้นส่วนที่จะย้าย';

  @override
  String assemblyFitSecond(String part) {
    return 'คลิกตำแหน่งปลายทางบนชิ้นส่วนอื่น $part จะถูกย้าย';
  }

  @override
  String get assemblyRefused => 'ทำไม่ได้เมื่อรวมกับการประกบก่อนหน้า';

  @override
  String get assemblyDistance => 'ระยะห่างระหว่างกัน';

  @override
  String get assemblyFlip => 'พลิกกลับ';

  @override
  String get assemblyNoneSelected => 'ไม่ได้เลือกชิ้นส่วน';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เลือกชิ้นส่วน $count ชิ้น',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'ย้าย';

  @override
  String get assemblyAngle => 'มุม';

  @override
  String assemblyTurn(String axis) {
    return 'หมุนรอบแกน $axis';
  }

  @override
  String get assemblyTurned => 'หมุน';

  @override
  String get assemblyCopies => 'สำเนาเรียงเป็นแถว';

  @override
  String get assemblyCount => 'จำนวนสำเนา';

  @override
  String get assemblySpacing => 'ระยะห่าง';

  @override
  String get assemblyCopy => 'คัดลอก';

  @override
  String get assemblyCheck => 'ตรวจสอบ';

  @override
  String get assemblyClashes => 'ตรวจหาการชนกัน';

  @override
  String get assemblyNoClash => 'ไม่มีชิ้นส่วนซ้อนทับกัน';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ชิ้นส่วนซ้อนทับกัน $count คู่',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ชิ้นส่วน $count ชิ้นมีช่องว่างบนพื้นผิว ผลการตรวจจึงไม่แน่นอน',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'ลึกอย่างน้อย $depth';
  }

  @override
  String get assemblyPartsList => 'รายการชิ้นส่วน';

  @override
  String get assemblyItem => 'ลำดับ';

  @override
  String get assemblyName => 'ชื่อ';

  @override
  String get assemblyQuantity => 'จำนวน';

  @override
  String get assemblySize => 'ขนาดโดยรวม';

  @override
  String get assemblyCopyList => 'คัดลอกเป็นข้อความ';

  @override
  String get lasercutMenu => 'สร้างไฟล์ตัดเลเซอร์…';

  @override
  String get lasercutFile => 'ไฟล์ตัดเลเซอร์';

  @override
  String get lasercutQuantity => 'จำนวน';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ข้ามโซลิด $countString ชิ้น เพราะไม่ได้พับจากแผ่นเดียว',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'ไม่มีชิ้นงานโลหะแผ่นให้ตัดที่นี่ เลือกชิ้นงาน หรือเปิดแบบที่มีชิ้นงาน 3D';

  @override
  String get visualStyle => 'รูปแบบการแสดงผล';

  @override
  String get styleRealistic => 'เสมือนจริง';

  @override
  String get styleConceptual => 'เชิงแนวคิด';

  @override
  String get styleShadesOfGray => 'เฉดสีเทา';

  @override
  String get styleXRay => 'เอกซเรย์';

  @override
  String get styleSketchy => 'แบบร่าง';

  @override
  String get styleNeedsViewport => 'เลือกวิวพอร์ตก่อน';

  @override
  String get editPart => 'แก้ไขชิ้นงาน';

  @override
  String get turnOffLayer => 'ปิด';

  @override
  String get sheetNewPart => 'ชิ้นส่วนใหม่';

  @override
  String get sheetHistory => 'ประวัติ';

  @override
  String get sheetExport => 'ส่งออก';

  @override
  String get sheetClickEdge => 'คลิกขอบของชิ้นส่วน';

  @override
  String get sheetRename => 'เปลี่ยนชื่อ';

  @override
  String get sheetRollBack => 'ย้อนกลับมาที่นี่';

  @override
  String get sheetShowWhole => 'แสดงชิ้นส่วนทั้งหมด';

  @override
  String get sheetLeaveOut => 'ระงับ';

  @override
  String get sheetPutBack => 'ยกเลิกการระงับ';

  @override
  String get sheetFeatureMenu => 'ตัวเลือก';

  @override
  String get sheetOtherStep => 'เปลี่ยนที่นี่ไม่ได้';

  @override
  String get snapNextPoint => 'สแนปสำหรับจุดถัดไป';

  @override
  String get copyHistory => 'คัดลอกประวัติ';

  @override
  String get solidFaceAdd => 'เพิ่มบนผิวหน้า';

  @override
  String get solidFaceCut => 'ตัดจากผิวหน้า';

  @override
  String get solidPickFace => 'คลิกผิวหน้าเรียบเพื่อสเก็ตช์บนนั้น';

  @override
  String get solidFaceGone =>
      'ผิวหน้าที่ใช้สเก็ตช์ไม่มีอยู่แล้ว จึงคงอยู่ที่ตำแหน่งเดิม';

  @override
  String get solidSketchHint => 'วาดเส้นรอบรูปปิดหนึ่งเส้นขึ้นไป';

  @override
  String get closeTab => 'ปิดแท็บ';

  @override
  String get closeOtherTabs => 'ปิดอันอื่น';

  @override
  String get closeTabsToRight => 'ปิดแท็บทางขวา';

  @override
  String get closeAllTabs => 'ปิดทั้งหมด';

  @override
  String get sortTabsByName => 'เรียงแท็บตามชื่อ';

  @override
  String get viewAllTabs => 'ดูแท็บทั้งหมด';

  @override
  String get openTabs => 'แท็บที่เปิด';

  @override
  String get tabs => 'แท็บ';

  @override
  String get selectTabs => 'เลือกแท็บ';

  @override
  String get searchTabs => 'ค้นหาแท็บ';

  @override
  String get clearTabSearch => 'ล้างการค้นหา';

  @override
  String get noMatchingTabs => 'ไม่มีแท็บที่ตรงกัน';

  @override
  String get closeSelectedTabs => 'ปิดที่เลือก';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'เปิดอยู่ $countString';
  }

  @override
  String get saveCopies => 'บันทึกสำเนา';

  @override
  String get saveChangesTitle => 'บันทึกการเปลี่ยนแปลงหรือไม่';

  @override
  String get dontSave => 'ไม่บันทึก';

  @override
  String get saveAll => 'บันทึกทั้งหมด';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เอกสาร $countString รายการมีการเปลี่ยนแปลงที่ยังไม่ได้บันทึก',
      one: 'เอกสารมีการเปลี่ยนแปลงที่ยังไม่ได้บันทึก',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'แสดงในโฟลเดอร์';

  @override
  String get couldNotShowInFolder => 'ไม่สามารถแสดงไฟล์ในโฟลเดอร์ได้';

  @override
  String get sheetAddBend => 'เพิ่มรอยพับ';

  @override
  String sheetBend(int number) {
    return 'รอยพับ $number';
  }

  @override
  String get sheetFromEdge => 'ระยะจากขอบ';

  @override
  String get partFinishTip => 'ใส่ชิ้นงานลงในแบบแล้วกลับไป';

  @override
  String get partSaveFile => 'บันทึกเป็นไฟล์ชิ้นงาน…';

  @override
  String get dockLeft => 'ยึดทางซ้าย';

  @override
  String get dockRight => 'ยึดทางขวา';

  @override
  String get dockTop => 'ยึดด้านบน';

  @override
  String get dockBottom => 'ยึดด้านล่าง';

  @override
  String get dockFloat => 'ทำให้ลอย';

  @override
  String get dockCollapse => 'ยุบ';

  @override
  String get dockExpand => 'ขยาย';

  @override
  String get dockReset => 'รีเซ็ตการจัดวางแผง';

  @override
  String get panels => 'แผง';

  @override
  String get commandLinePanel => 'บรรทัดคำสั่ง';

  @override
  String get solidThroughAll => 'ทะลุทั้งหมด';

  @override
  String get assemblyFits => 'การประกบ';

  @override
  String get assemblyRemoveFit => 'ยกเลิกการประกบ';

  @override
  String get assemblyFixed => 'ตรึงอยู่กับที่';

  @override
  String get photoTitle => 'ลอกแบบจากภาพถ่าย';

  @override
  String get photoSheet => 'แผ่นเครื่องหมาย';

  @override
  String get photoFile => 'ภาพถ่าย';

  @override
  String get photoStepPrint => 'พิมพ์แผ่นเครื่องหมายขนาดเต็ม';

  @override
  String get photoStepLay =>
      'วางชิ้นงานให้ราบระหว่างสี่เหลี่ยม ใช้แสงนุ่มจากทุกด้าน เงาแข็งทำให้ขอบเลื่อน';

  @override
  String get photoStepTake => 'ถ่ายจากด้านบนให้เห็นสี่เหลี่ยมทุกอัน';

  @override
  String get photoRulerAcross => 'ไม้บรรทัด แนวนอน';

  @override
  String get photoRulerDown => 'ไม้บรรทัด แนวตั้ง';

  @override
  String get photoRulerHelp =>
      'เครื่องพิมพ์มักไม่รักษาขนาด วัดเส้นที่พิมพ์ทั้งสองแล้วป้อนค่าที่อ่านได้';

  @override
  String get photoEdge => 'ความเข้มของขอบ';

  @override
  String get photoRound => 'ปัดขนาดเป็น';

  @override
  String get photoLeaveOut => 'คลิกรูเพื่อไม่รวมรูนั้น';

  @override
  String get photoMakePart => 'สร้างชิ้นงานโลหะแผ่น';

  @override
  String get photoPlace => 'เพิ่มลงในแบบ';

  @override
  String get photoUnreadable => 'เปิดภาพนี้ที่นี่ไม่ได้ ลองใช้ JPEG หรือ PNG';

  @override
  String get photoNoSheet =>
      'ไม่พบแผ่นเครื่องหมาย ต้องเห็นสี่เหลี่ยมคมชัดและเต็มอันอย่างน้อยสี่อัน';

  @override
  String get photoNotFlat => 'สี่เหลี่ยมไม่ตรงแนวกัน วางแผ่นให้ราบแล้วถ่ายใหม่';

  @override
  String get photoNoPart => 'ไม่พบชิ้นงานบนแผ่น ลองปรับความเข้มของขอบ';

  @override
  String get photoCutOff =>
      'ชิ้นงานทับสี่เหลี่ยม ใช้แผ่นที่ใหญ่ขึ้นหรือเลื่อนชิ้นงานมาตรงกลาง';

  @override
  String sheetCut(int number) {
    return 'รอยตัด $number';
  }

  @override
  String get scanOpen => 'เปิด';

  @override
  String get scanUnits => 'หน่วยในไฟล์';

  @override
  String get scanUp => 'ทิศขึ้น';

  @override
  String scanSize(String size) {
    return 'ขนาด: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString จุด',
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
      other: '$countString สามเหลี่ยม',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'มีจุดมากเกินไป จึงแสดง 1 จุดจากทุก $countString จุด';
  }

  @override
  String get scanCompressed => 'เปิดสแกน LAZ ที่บีบอัดไม่ได้ ให้ส่งออกเป็น LAS';

  @override
  String get scanEmpty => 'ไม่มีจุดในไฟล์';

  @override
  String get scanUnreadable =>
      'ไฟล์เสียหายหรือไม่ใช่สแกนชนิดที่ DartCAD รู้จัก';

  @override
  String scanKeepBeside(String files) {
    return 'เก็บสแกนนี้ไว้ในโฟลเดอร์เดียวกับแบบ: $files';
  }

  @override
  String get ribbonHome => 'หน้าหลัก';

  @override
  String get ribbonInsert => 'แทรก';

  @override
  String get ribbonAnnotate => 'คำอธิบาย';

  @override
  String get ribbonView => 'มุมมอง';

  @override
  String get ribbonOutput => 'เอาต์พุต';

  @override
  String get ribbonLayout => 'เลย์เอาต์';

  @override
  String get ribbonBlock => 'ตัวแก้ไขบล็อก';

  @override
  String get ribbonCollapse => 'ยุบริบบอน';

  @override
  String get ribbonExpand => 'ขยายริบบอน';

  @override
  String get ribbonSelection => 'การเลือก';

  @override
  String get ribbonUtilities => 'ยูทิลิตี';

  @override
  String get ribbonClipboard => 'คลิปบอร์ด';

  @override
  String get ribbonMarkup => 'มาร์กอัป';

  @override
  String get ribbonCombine => 'รวมกัน';

  @override
  String get ribbonEdges => 'ขอบ';

  @override
  String get ribbonNavigate => 'นำทาง';

  @override
  String get ribbonViews2d => 'มุมมอง 2D';

  @override
  String get ribbonViewports => 'วิวพอร์ต';

  @override
  String get toolPolarArray => 'อาร์เรย์เชิงขั้ว';

  @override
  String get toolDimLinear => 'เชิงเส้น';

  @override
  String get toolDimAligned => 'ขนานแนว';

  @override
  String get toolDimOrdinate => 'พิกัดแกน';

  @override
  String get toolDimContinue => 'ต่อเนื่อง';

  @override
  String get toolDimBaseline => 'เส้นฐาน';

  @override
  String get toolLayerIsolate => 'แยกแสดงเลเยอร์';

  @override
  String get toolLayerRestore => 'คืนค่าเลเยอร์';

  @override
  String get toolLayerOff => 'ปิดเลเยอร์';

  @override
  String get toolCopyClip => 'คัดลอกไปยังคลิปบอร์ด';

  @override
  String get toolList => 'รายการ';

  @override
  String get toolCoordinates => 'พิกัด';

  @override
  String get toolCalculator => 'เครื่องคิดเลข';

  @override
  String get toolFind => 'ค้นหา';

  @override
  String get toolNewLayout => 'เลย์เอาต์ใหม่';

  @override
  String get toolModelSpace => 'โมเดลในวิวพอร์ต';

  @override
  String get toolFilletEdge => 'ลบมุมโค้งที่ขอบ';

  @override
  String get toolChamferEdge => 'ลบมุมเฉียงที่ขอบ';

  @override
  String get ribbonBends => 'รอยพับ';

  @override
  String get ribbonCutouts => 'รูและปั๊มขึ้นรูป';

  @override
  String get ribbonCustomize => 'ปรับแต่งริบบอน';

  @override
  String get ribbonCustomizeHint =>
      'ลากเครื่องมือและส่วนไปยังตำแหน่งที่ต้องการ หรือดับเบิลคลิกเครื่องมือเพื่อเพิ่ม';

  @override
  String get ribbonFindTool => 'ค้นหาเครื่องมือ';

  @override
  String get ribbonAdd => 'เพิ่มลงในริบบอน';

  @override
  String get ribbonRemove => 'นำออกจากริบบอน';

  @override
  String get ribbonLarge => 'ปุ่มใหญ่';

  @override
  String get ribbonMoveUp => 'เลื่อนขึ้น';

  @override
  String get ribbonMoveDown => 'เลื่อนลง';

  @override
  String get ribbonNewTab => 'แท็บใหม่';

  @override
  String get ribbonNewGroup => 'ส่วนใหม่';

  @override
  String get ribbonShowTab => 'แสดงแท็บนี้';

  @override
  String get ribbonHideTab => 'ซ่อนแท็บนี้';

  @override
  String get ribbonReset => 'คืนค่ามาตรฐาน';

  @override
  String get theme => 'ธีม';

  @override
  String get themeLight => 'สว่าง';

  @override
  String get themeDark => 'มืด';

  @override
  String get sheetAddBead => 'ร่องเสริมแรง';

  @override
  String sheetBead(int number) {
    return 'ร่องเสริมแรง $number';
  }

  @override
  String get sheetSection => 'หน้าตัด';

  @override
  String get sheetSectionRound => 'โค้งมน';

  @override
  String get sheetSectionFlat => 'ก้นแบน';

  @override
  String get sheetSectionV => 'รูปตัว V';

  @override
  String get moveToNewWindow => 'ย้ายไปยังหน้าต่างใหม่';

  @override
  String get newWindow => 'หน้าต่างใหม่';

  @override
  String get newView => 'มุมมองใหม่ของแบบนี้';

  @override
  String partEditing(String name) {
    return 'กำลังแก้ไข $name';
  }

  @override
  String get paperTitle => 'ลอกแบบจากกระดาษ';

  @override
  String get paperStepTake =>
      'เปิดภาพสแกน หรือภาพถ่ายจากด้านบนที่เห็นมุมกระดาษครบทั้งสี่มุม';

  @override
  String get paperStepSize =>
      'เลือกขนาดกระดาษ หรือป้อนความยาวจริงของเส้นหนึ่งเส้น';

  @override
  String get paperOther => 'อื่นๆ';

  @override
  String get paperCorners => 'ย้ายมุม';

  @override
  String get paperUseCorners => 'ใช้มุมเหล่านี้';

  @override
  String get paperCornersHelp =>
      'ลากจุดจับแต่ละจุดไปใกล้มุมกระดาษ แล้วจุดจับจะเข้าไปชิดขอบกระดาษ';

  @override
  String get paperSmooth => 'ทำเส้นที่สั่นให้เรียบ';

  @override
  String get paperLetters => 'เก็บตัวอักษร';

  @override
  String get paperLength => 'ความยาว';

  @override
  String get paperDiameter => 'เส้นผ่านศูนย์กลาง';

  @override
  String get paperRadius => 'รัศมี';

  @override
  String get paperSizeHelp =>
      'คลิกเส้นหนึ่งแล้วป้อนความยาวจริงเพื่อกำหนดมาตราส่วน';

  @override
  String get paperNoLines => 'ไม่พบเส้น ลองปรับความเข้มของขอบ';

  @override
  String get sheetAddStiffener => 'ครีบเสริมแรง';

  @override
  String sheetStiffener(int number) {
    return 'ครีบเสริมแรง $number';
  }

  @override
  String get sheetAlongBend => 'ระยะตามแนวพับ';

  @override
  String get sheetStiffenerLength => 'ความยาวแต่ละด้าน';

  @override
  String get ribbonModify3d => 'แก้ไขแบบ 3 มิติ';

  @override
  String get ribbonRotateAxis => 'หมุนรอบเส้นตรง';

  @override
  String get namedSizes => 'ขนาดที่มีชื่อ';

  @override
  String get namedSizesHint =>
      'ขนาดเป็นตัวเลข ชื่อ หรือสูตรก็ได้ เช่น width / 2 - 1.5 เปลี่ยนที่นี่แล้วทุกอย่างที่ใช้ขนาดนี้จะเปลี่ยนตาม';

  @override
  String get namedSizesFormula => 'ขนาดหรือสูตร';

  @override
  String get namedSizesValue => 'ค่า';

  @override
  String get sheetBendRule => 'คลี่ตาม';

  @override
  String get sheetOtherBends => 'รอยพับอื่น';

  @override
  String sheetEditBendTable(int count) {
    return 'แก้ไขตารางพับ ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'รอยพับที่ไม่อยู่ในตาราง: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'รอยพับที่วัดไว้สำหรับแต่ละความหนา รัศมีด้านใน และมุม ค่ารัศมีและมุมระหว่างนั้นจะคำนวณให้';

  @override
  String get importCsv => 'นำเข้า CSV…';

  @override
  String get exportCsv => 'ส่งออก CSV…';

  @override
  String get sheetBendTableColumns =>
      'บรรทัดแรกต้องระบุชื่อคอลัมน์: Thickness, Radius, Angle และ K-factor, Allowance หรือ Deduction';

  @override
  String sheetBendTableLine(int line) {
    return 'บรรทัดที่ $line ไม่ใช่รอยพับ';
  }

  @override
  String get history3d => 'ชิ้นงานและประวัติ';

  @override
  String get historyFilterHint => 'กรองชิ้นงานและขั้นตอน';

  @override
  String get historyNone => 'แบบนี้ไม่มีชิ้นงาน 3 มิติ';

  @override
  String get historyNoMatch => 'ไม่มีชิ้นงานหรือขั้นตอนที่ตรงกัน';

  @override
  String get historyEditPart => 'แก้ไขชิ้นงาน';

  @override
  String get historyHide => 'ซ่อน';

  @override
  String get historyShow => 'แสดง';

  @override
  String get scanAdd => 'เพิ่มสแกน 3 มิติ';

  @override
  String get scanFileType => 'สแกน 3 มิติ';

  @override
  String get ribbonScans => 'สแกน 3 มิติ';

  @override
  String get agents => 'เอเจนต์ AI (MCP)';

  @override
  String get agentsAllow => 'อนุญาตให้เอเจนต์บนคอมพิวเตอร์นี้ใช้ DartCAD';

  @override
  String get agentsAbout =>
      'เฉพาะโปรแกรมบนคอมพิวเตอร์นี้ที่มีคีย์เท่านั้นที่เชื่อมต่อได้ DartCAD จะถามคุณก่อนที่เอเจนต์จะแทนที่ไฟล์';

  @override
  String get agentsConnect =>
      'หากต้องการเชื่อมต่อ Claude Code ให้เรียกใช้คำสั่งนี้หนึ่งครั้งในเทอร์มินัล:';

  @override
  String get agentsCopy => 'คัดลอกคำสั่ง';

  @override
  String get agentsNewKey => 'คีย์ใหม่';

  @override
  String agentsFailed(String error) {
    return 'เอเจนต์เชื่อมต่อไม่ได้: $error';
  }

  @override
  String get agentsReplaceTitle => 'อนุญาตให้เอเจนต์แทนที่ไฟล์นี้ไหม';

  @override
  String agentsReplaceBody(String path) {
    return 'เอเจนต์ต้องการบันทึกทับ $path เนื้อหาปัจจุบันของไฟล์จะหายไป';
  }

  @override
  String get viewportOtherView => 'มุมมองอื่น';

  @override
  String get viewportCurrentView => 'มุมมอง 3 มิติปัจจุบัน';

  @override
  String get viewportsFilter => 'ค้นหาวิวพอร์ต';

  @override
  String get viewportsNone => 'เลย์เอาต์นี้ยังไม่มีวิวพอร์ต';

  @override
  String get viewportsNoMatch => 'ไม่มีวิวพอร์ตที่ตรงกัน';

  @override
  String get viewportsOnLayout => 'เปิดเลย์เอาต์เพื่อดูวิวพอร์ต';

  @override
  String get viewportShowAll => 'แสดงโมเดลทั้งหมด';

  @override
  String get viewportWorkInside => 'ทำงานภายใน';

  @override
  String get solidSlant => 'ความเอียง';

  @override
  String get solidSlantDirection => 'ทิศทางความเอียง';

  @override
  String get solidSmooth => 'ด้านข้างเรียบ';

  @override
  String get solidSquareStart => 'ตั้งฉากที่ด้านล่าง';

  @override
  String get solidSquareEnd => 'ตั้งฉากที่ด้านบน';

  @override
  String get stepAdd => 'เพิ่มไฟล์ STEP/IGES/SAT';

  @override
  String get stepFileType => 'ไฟล์ STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'มีบล็อกชื่อนี้อยู่แล้ว';

  @override
  String get blocksFilter => 'ค้นหาบล็อก';

  @override
  String get blocksNoMatch => 'ไม่มีบล็อกที่ตรงกัน';

  @override
  String get blockOptions => 'ตัวเลือกบล็อก';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'วางไว้ $count ครั้งในแบบ',
      zero: 'ไม่ได้ใช้ในแบบ',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'มุมต่อการพับในส่วนโค้ง (°)';

  @override
  String get sheetShellSeam => 'ทิศของรอยต่อ (°)';

  @override
  String get sheetShellOutside => 'เส้นรอบรูปคือด้านนอก';

  @override
  String get linksTitle => 'การอ้างอิงภายนอก';

  @override
  String get linksReload => 'โหลดใหม่ทั้งหมด';

  @override
  String get linkOpen => 'เปิดไฟล์';

  @override
  String get linkFind => 'ค้นหาไฟล์…';

  @override
  String get linkBind => 'รวมเข้ากับแบบวาดนี้';

  @override
  String get linkChanged => 'ไฟล์เปลี่ยนแปลงแล้ว';

  @override
  String get linkMissing => 'ไม่พบไฟล์';

  @override
  String get linkOutside => 'อยู่ในโฟลเดอร์ที่ยังไม่เคยเปิด: ใช้ค้นหาไฟล์';

  @override
  String get linkUnreadable => 'อ่านไฟล์ไม่ได้';

  @override
  String linksChanged(String names) {
    return 'ไฟล์ที่เปลี่ยนแปลง: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'โหลดใหม่แล้ว: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'ไฟล์อ้างอิงที่ไม่ได้โหลด: $names';
  }

  @override
  String get linksShow => 'แสดง';

  @override
  String get linkSelf => 'แบบวาดไม่สามารถแสดงตัวเองได้';

  @override
  String get chamferBy => 'กำหนดขนาดโดย';

  @override
  String get chamferEqual => 'ระยะเท่ากัน';

  @override
  String get chamferTwo => 'สองระยะ';

  @override
  String get chamferAngle => 'ระยะและมุม';

  @override
  String get chamferSwap => 'สลับด้าน';

  @override
  String get chamferSecond => 'ระยะที่สอง';

  @override
  String get toolThread => 'เกลียว';

  @override
  String get threadSize => 'ขนาดเกลียว';

  @override
  String get threadPitch => 'ระยะพิตช์';

  @override
  String get threadWhole => 'ตลอดความยาว';

  @override
  String get threadRemove => 'ลบเกลียว';

  @override
  String get devTools => 'เครื่องมือสำหรับนักพัฒนา';

  @override
  String sheetBody(int number) {
    return 'ของแข็งที่เชื่อม $number';
  }

  @override
  String get threadNone => 'ไม่มี';

  @override
  String get solidPulled => 'หน้าที่ดึงออก';

  @override
  String get solidPushed => 'หน้าที่ดันเข้า';

  @override
  String get cutViewOff => 'เลิกผ่า';

  @override
  String get shellRemove => 'เติมให้ตันอีกครั้ง';

  @override
  String get propDensity => 'ความหนาแน่น (g/cm³)';

  @override
  String get propWeight => 'น้ำหนัก (kg)';

  @override
  String get crashTitle => 'ครั้งที่แล้ว DartCAD ขัดข้อง';

  @override
  String get crashQuestion =>
      'ส่งรายงานนี้เพื่อช่วยแก้ปัญหาไหม ข้อมูลที่จะส่งมีเพียงเท่านี้';

  @override
  String get crashSend => 'ส่ง';

  @override
  String get crashDecline => 'ไม่ส่ง';

  @override
  String get crashSent => 'ส่งรายงานข้อขัดข้องแล้ว';

  @override
  String get crashFailure =>
      'ส่งรายงานไม่ได้ โปรดตรวจสอบการเชื่อมต่อแล้วลองอีกครั้ง';

  @override
  String get privacyPolicy => 'นโยบายความเป็นส่วนตัว';

  @override
  String get crashWebTitle => 'ครั้งที่แล้วเกิดข้อผิดพลาดใน DartCAD';

  @override
  String get saveAsDwg => 'บันทึกเป็น DWG…';

  @override
  String get dwgCheckFile =>
      'การบันทึกเป็น DWG เป็นฟีเจอร์ใหม่ โปรดตรวจสอบสำเนาในโปรแกรม CAD ปลายทางก่อนใช้งานจริง';

  @override
  String get dwgInUse => 'ไฟล์นี้เปิดอยู่';

  @override
  String get dwgChooseAnother => 'เลือกชื่ออื่น';

  @override
  String get dwgTransparency => 'วัตถุและเลเยอร์ที่จะสูญเสียความโปร่งใส';

  @override
  String get dwgClip => 'ขอบเขตการตัด';

  @override
  String get dwgLinks => 'การเชื่อมโยงระหว่างวัตถุ';

  @override
  String get dwgPartEdits => 'สำเนาจะไม่รวมการแก้ไขชิ้นส่วนทั้งหมด';

  @override
  String get dwgOtherData => 'ข้อมูลที่โปรแกรมอื่นบันทึกไว้และ DartCAD ไม่แสดง';

  @override
  String get dwgCopyTitle => 'บันทึกสำเนา DWG ไหม';

  @override
  String get dwgNearestColor =>
      'สีที่จะเปลี่ยนเป็นสีที่ใกล้ที่สุดจาก 255 สีมาตรฐาน';

  @override
  String get dwgRenamed => 'รายการที่เปลี่ยนชื่อ';

  @override
  String get dwgViewportLayers => 'การตั้งค่าเลเยอร์ของวิวพอร์ต';

  @override
  String get dwgSolidEdges => 'วัตถุตัน 3 มิติที่เก็บเฉพาะขอบ';

  @override
  String get dwgSolidFaces => 'ผิวหน้าของวัตถุตัน 3 มิติ';

  @override
  String dwgCheckLinks(String names) {
    return 'ไม่สามารถตรวจสอบเส้นทางอ้างอิงเหล่านี้ในสำเนาได้\n$names';
  }
}
