// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class DartCadViewerLocalizationsTh extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get create => 'สร้าง';

  @override
  String get clear => 'ล้าง';

  @override
  String get layersTitle => 'เลเยอร์';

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
  String get newLayer => 'เลเยอร์ใหม่';

  @override
  String get layersShowAll => 'ทั้งหมด';

  @override
  String get layersShowNone => 'ไม่มี';

  @override
  String get layersFilterHint => 'กรองเลเยอร์';

  @override
  String get noLayers => 'ไม่มีเลเยอร์';

  @override
  String get noLayersMatch => 'ไม่มีเลเยอร์ที่ตรงกัน';

  @override
  String get layerNameLabel => 'ชื่อ';

  @override
  String get layerNameEmpty => 'ป้อนชื่อ';

  @override
  String get layerNameTaken => 'มีเลเยอร์ชื่อนี้อยู่แล้ว';

  @override
  String get currentLayerTooltip => 'เลเยอร์ปัจจุบัน: วัตถุใหม่จะอยู่ที่นี่';

  @override
  String get lockedLayerTooltip => 'ล็อกอยู่: เลือกไม่ได้';

  @override
  String get showOnlyThisLayer => 'แสดงเฉพาะเลเยอร์นี้';

  @override
  String get makeLayerCurrent => 'ตั้งเป็นปัจจุบัน';

  @override
  String get lockLayer => 'ล็อก';

  @override
  String get unlockLayer => 'ปลดล็อก';

  @override
  String get layerColor => 'สี';

  @override
  String get layerOptions => 'ตัวเลือกเลเยอร์';

  @override
  String get undoLayerColor => 'สีเลเยอร์';

  @override
  String get undoLockLayer => 'ล็อกเลเยอร์';

  @override
  String get undoUnlockLayer => 'ปลดล็อกเลเยอร์';

  @override
  String get freezeLayer => 'ตรึง';

  @override
  String get thawLayer => 'เลิกตรึง';

  @override
  String get renameLayer => 'เปลี่ยนชื่อ';

  @override
  String get deleteLayer => 'ลบ';

  @override
  String get deleteLayerBlocked =>
      'ลบเลเยอร์ 0 เลเยอร์ปัจจุบัน และเลเยอร์ที่ใช้งานอยู่ไม่ได้';

  @override
  String get frozenLayerTooltip => 'ตรึงอยู่: ซ่อนพร้อมบล็อกที่วางบนเลเยอร์นี้';

  @override
  String get undoFreezeLayer => 'ตรึงเลเยอร์';

  @override
  String get undoThawLayer => 'เลิกตรึงเลเยอร์';

  @override
  String get undoRenameLayer => 'เปลี่ยนชื่อเลเยอร์';

  @override
  String get undoDeleteLayer => 'ลบเลเยอร์';

  @override
  String get undoLayerVisibility => 'การมองเห็นเลเยอร์';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'แดง';

  @override
  String get colorYellow => 'เหลือง';

  @override
  String get colorGreen => 'เขียว';

  @override
  String get colorCyan => 'ฟ้าอมเขียว';

  @override
  String get colorBlue => 'น้ำเงิน';

  @override
  String get colorMagenta => 'ม่วงแดง';

  @override
  String get colorWhite => 'ขาว';

  @override
  String get colorGray => 'เทา';

  @override
  String get colorLightGray => 'เทาอ่อน';

  @override
  String get linetypeContinuous => 'เส้นทึบ';

  @override
  String get lineweightDefault => 'ค่าเริ่มต้น';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'บล็อก: $name';
  }

  @override
  String get formatUnknown => 'ไม่ทราบ';

  @override
  String get osnapEndpoint => 'จุดปลาย';

  @override
  String get osnapMidpoint => 'จุดกึ่งกลาง';

  @override
  String get osnapCenter => 'จุดศูนย์กลาง';

  @override
  String get osnapQuadrant => 'จุดควอดแรนต์';

  @override
  String get osnapNode => 'โหนด';

  @override
  String get osnapInsertion => 'จุดแทรก';

  @override
  String get osnapIntersection => 'จุดตัด';

  @override
  String get osnapPerpendicular => 'ตั้งฉาก';

  @override
  String get osnapNearest => 'ใกล้ที่สุด';

  @override
  String polarReadout(String angle) {
    return 'โพลาร์ $angle°';
  }

  @override
  String get entityLine => 'เส้นตรง';

  @override
  String get entityPoint => 'จุด';

  @override
  String get entityCircle => 'วงกลม';

  @override
  String get entityArc => 'ส่วนโค้ง';

  @override
  String get entityEllipse => 'วงรี';

  @override
  String get entityPolyline => 'โพลีไลน์';

  @override
  String get entity3dPolyline => 'โพลีไลน์ 3D';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => 'พื้นผิว 3D';

  @override
  String get entitySpline => 'สไปลน์';

  @override
  String get entityText => 'ข้อความ';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'มิติ';

  @override
  String get entityBlockReference => 'การอ้างอิงบล็อก';

  @override
  String get entityViewport => 'วิวพอร์ต';

  @override
  String get entityHatch => 'แฮทช์';

  @override
  String get entityLeader => 'เส้นชี้';

  @override
  String get entityImage => 'รูปภาพ';

  @override
  String get entityWipeout => 'พื้นที่ปิดทับ';

  @override
  String get entityMultiline => 'เส้นหลายแนว';

  @override
  String get entityConstructionLine => 'เส้นช่วยสร้าง';

  @override
  String get entityRay => 'รังสี';

  @override
  String get entityTolerance => 'พิกัดความเผื่อ';

  @override
  String get entityAttributeDefinition => 'นิยามแอตทริบิวต์';

  @override
  String get commandLine => 'เส้นตรง';

  @override
  String get commandPolyline => 'โพลีไลน์';

  @override
  String get commandCircle => 'วงกลม';

  @override
  String get commandArc => 'ส่วนโค้ง';

  @override
  String get commandRectangle => 'สี่เหลี่ยม';

  @override
  String get commandText => 'ข้อความ';

  @override
  String get commandAttribute => 'แอตทริบิวต์';

  @override
  String get commandBlock => 'บล็อก';

  @override
  String get commandInsert => 'แทรกบล็อก';

  @override
  String get commandEditBlock => 'แก้ไขบล็อก';

  @override
  String get commandUpdateAttributes => 'อัปเดตแอตทริบิวต์';

  @override
  String get commandPoint => 'จุด';

  @override
  String get commandPolygon => 'รูปหลายเหลี่ยม';

  @override
  String get commandDimension => 'มิติ';

  @override
  String get commandHatch => 'แฮทช์';

  @override
  String get commandMove => 'ย้าย';

  @override
  String get commandCut => 'ตัด';

  @override
  String get commandCopyBase => 'คัดลอกพร้อมจุดฐาน';

  @override
  String get commandPaste => 'วาง';

  @override
  String get commandPasteOriginal => 'วางที่พิกัดเดิม';

  @override
  String get keywordOriginal => 'ตำแหน่งเดิม';

  @override
  String get noteClipboardEmpty => 'ยังไม่ได้คัดลอกอะไร';

  @override
  String get helpCopyclip => 'คัดลอกวัตถุไปยังคลิปบอร์ด';

  @override
  String get helpCutclip => 'ย้ายวัตถุไปยังคลิปบอร์ด';

  @override
  String get helpCopybase => 'คัดลอกวัตถุไปยังคลิปบอร์ดพร้อมจุดฐาน';

  @override
  String get helpPasteclip => 'วางสิ่งที่คัดลอกไว้ที่ตัวชี้';

  @override
  String get helpPasteorig => 'วางสิ่งที่คัดลอกไว้ที่ตำแหน่งเดิม';

  @override
  String get commandCopy => 'คัดลอก';

  @override
  String get commandRotate => 'หมุน';

  @override
  String get commandScale => 'ย่อ/ขยาย';

  @override
  String get commandMirror => 'สะท้อน';

  @override
  String get commandOffset => 'ออฟเซ็ต';

  @override
  String get commandStretch => 'ยืด';

  @override
  String get commandTrim => 'ตัด';

  @override
  String get commandExtend => 'ต่อยาว';

  @override
  String get commandFillet => 'ลบมุมโค้ง';

  @override
  String get commandChamfer => 'ลบมุมเฉียง';

  @override
  String get commandBreak => 'ตัดแยก';

  @override
  String get commandArray => 'อาร์เรย์';

  @override
  String get commandJoin => 'เชื่อม';

  @override
  String get commandExplode => 'ระเบิด';

  @override
  String get commandMatchProperties => 'จับคู่คุณสมบัติ';

  @override
  String get commandErase => 'ลบ';

  @override
  String get helpLine => 'วาดส่วนของเส้นตรง';

  @override
  String get helpPline => 'วาดโพลีไลน์';

  @override
  String get helpCircle => 'วงกลมจากจุดศูนย์กลางและรัศมี';

  @override
  String get helpArc => 'ส่วนโค้งผ่านสามจุด';

  @override
  String get helpRectang => 'สี่เหลี่ยมจากสองมุม';

  @override
  String get helpEllipse => 'วงรีจากแกน';

  @override
  String get helpPolygon => 'รูปหลายเหลี่ยมด้านเท่าจากจุดศูนย์กลางหรือด้าน';

  @override
  String get helpText => 'ข้อความบรรทัดเดียว';

  @override
  String get helpMtext => 'ข้อความหลายบรรทัด ตัดบรรทัดในกรอบ';

  @override
  String get helpPoint => 'จุด';

  @override
  String get helpAttdef => 'ข้อความที่การอ้างอิงบล็อกแต่ละตัวมีค่าของตัวเอง';

  @override
  String get helpBlock => 'สร้างบล็อกจากวัตถุเพื่อแทรกซ้ำได้หลายครั้ง';

  @override
  String get helpInsert => 'แทรกบล็อก';

  @override
  String get helpBedit => 'เปลี่ยนบล็อกในทุกที่ที่วางไว้';

  @override
  String get helpBclose => 'ออกจากบล็อกที่กำลังแก้ไข';

  @override
  String get helpAttsync => 'ให้บล็อกที่วางไว้มีแอตทริบิวต์ปัจจุบันของบล็อก';

  @override
  String get helpDimlinear => 'มิติแนวนอนหรือแนวตั้ง';

  @override
  String get helpDimaligned => 'มิติที่ขนานกับสองจุด';

  @override
  String get helpHatch => 'เติมพื้นที่หรือวัตถุปิด';

  @override
  String get helpStretch => 'ยืดจุดที่อยู่ในกรอบเลือกแบบตัดผ่าน';

  @override
  String get helpMatchprop => 'คัดลอกคุณสมบัติจากวัตถุหนึ่งไปยังวัตถุอื่น';

  @override
  String get helpJoin => 'เชื่อมเส้นตรง ส่วนโค้ง และโพลีไลน์ที่ต่อกัน';

  @override
  String get helpMove => 'ย้ายวัตถุ';

  @override
  String get helpCopy => 'คัดลอกวัตถุ';

  @override
  String get helpRotate => 'หมุนวัตถุ';

  @override
  String get helpScale => 'ย่อ/ขยายวัตถุ';

  @override
  String get helpMirror => 'สะท้อนวัตถุ';

  @override
  String get helpOffset => 'ออฟเซ็ตเส้นตรง วงกลม ส่วนโค้ง และโพลีไลน์';

  @override
  String get helpTrim => 'ตัดวัตถุที่จุดตัด';

  @override
  String get helpExtend =>
      'ต่อเส้นตรง ส่วนโค้ง และโพลีไลน์ไปยังขอบเขตที่ใกล้ที่สุด';

  @override
  String get helpFillet =>
      'ทำมุมโค้งหรือมุมแหลมระหว่างเส้นตรง ส่วนโค้ง วงกลม หรือส่วนของโพลีไลน์';

  @override
  String get helpChamfer => 'ลบมุมเฉียงระหว่างสองเส้น';

  @override
  String get helpBreak => 'ลบบางส่วนของวัตถุหรือแยกวัตถุ';

  @override
  String get helpExplode => 'แตกบล็อกและโพลีไลน์เป็นส่วนย่อย';

  @override
  String get helpArray => 'คัดลอกวัตถุเป็นแถวและคอลัมน์';

  @override
  String get helpArraypolar => 'คัดลอกวัตถุรอบจุดศูนย์กลาง';

  @override
  String get helpErase => 'ลบวัตถุ';

  @override
  String get helpUndo => 'เลิกทำการเปลี่ยนแปลงล่าสุด';

  @override
  String get helpRedo => 'ทำซ้ำ';

  @override
  String get helpZoom => 'ซูมทั้งหมดหรือซูมตามกรอบ';

  @override
  String get helpDist => 'วัดระยะทาง';

  @override
  String get promptFirstPoint => 'ระบุจุดแรก';

  @override
  String get promptNextPoint => 'ระบุจุดถัดไป';

  @override
  String get promptStartPoint => 'ระบุจุดเริ่มต้น';

  @override
  String get promptCenterPoint => 'ระบุจุดศูนย์กลาง';

  @override
  String get promptRadius => 'ระบุรัศมี (พิมพ์ค่าหรือเลือกจุด)';

  @override
  String get promptArcStart => 'ระบุจุดเริ่มต้นของส่วนโค้ง';

  @override
  String get promptArcSecond => 'ระบุจุดที่สองของส่วนโค้ง';

  @override
  String get promptArcEnd => 'ระบุจุดสิ้นสุดของส่วนโค้ง';

  @override
  String get promptFirstCorner => 'ระบุมุมแรก';

  @override
  String get promptOtherCorner => 'ระบุมุมตรงข้าม (หรือ @กว้าง,สูง)';

  @override
  String get promptEllipseAxisStart => 'ระบุจุดปลายของแกน';

  @override
  String get promptEllipseAxisEnd => 'ระบุจุดปลายอีกด้านของแกน';

  @override
  String get promptEllipseCenter => 'ระบุจุดศูนย์กลางของวงรี';

  @override
  String get promptEllipseOther => 'ระบุระยะถึงอีกแกน';

  @override
  String promptPolygonSides(String count) {
    return 'ป้อนจำนวนด้าน <$count>';
  }

  @override
  String get promptPolygonCenter => 'ระบุจุดศูนย์กลางของรูปหลายเหลี่ยม';

  @override
  String get promptPolygonFit => 'แนบในวงกลมหรือล้อมรอบวงกลม? <แนบใน>';

  @override
  String get promptPolygonEdgeStart => 'ระบุจุดปลายแรกของด้าน';

  @override
  String get promptPolygonEdgeEnd => 'ระบุจุดปลายที่สองของด้าน';

  @override
  String get promptPoint => 'ระบุจุด';

  @override
  String get promptTextStart => 'ระบุจุดเริ่มต้นของข้อความ';

  @override
  String promptTextHeight(String height) {
    return 'ระบุความสูง <$height>';
  }

  @override
  String get promptTextRotation => 'ระบุมุมหมุนของข้อความ <0>';

  @override
  String promptTextStyle(String name) {
    return 'ป้อนชื่อสไตล์ข้อความ <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'ไม่มีสไตล์ข้อความชื่อ $name';
  }

  @override
  String get promptEnterText => 'ป้อนข้อความ';

  @override
  String get promptAttributeTag =>
      'ป้อนแท็กของแอตทริบิวต์ (ชื่อ ไม่มีช่องว่าง)';

  @override
  String get promptAttributeQuestion =>
      'ป้อนคำถามที่จะถามเมื่อแทรกบล็อก หรือกด Enter หากไม่มี';

  @override
  String get promptAttributeDefault => 'ป้อนค่าเริ่มต้น หรือกด Enter หากไม่มี';

  @override
  String get promptBlockName => 'ป้อนชื่อสำหรับบล็อก';

  @override
  String promptRedefineBlock(String name) {
    return 'มีบล็อก \"$name\" อยู่แล้ว แทนที่ทุกแห่งหรือไม่ <ไม่>';
  }

  @override
  String get promptInsertName => 'ป้อนชื่อบล็อกที่จะแทรก';

  @override
  String get promptEditBlock => 'ป้อนชื่อบล็อกที่จะแก้ไข';

  @override
  String get promptSyncBlock => 'ป้อนชื่อบล็อกที่จะอัปเดตการอ้างอิง';

  @override
  String get promptInsertionPoint => 'ระบุจุดแทรก';

  @override
  String get promptMtextCorner => 'ระบุมุมตรงข้าม (หรือพิมพ์ความกว้าง)';

  @override
  String get promptMtextNext => 'ป้อนบรรทัดถัดไป (Enter เพื่อเสร็จสิ้น)';

  @override
  String get promptSelectObjects => 'เลือกวัตถุ';

  @override
  String get promptBasePoint => 'ระบุจุดฐาน';

  @override
  String get promptSecondPoint => 'ระบุจุดที่สอง';

  @override
  String get promptSecondPointOrEnter => 'ระบุจุดที่สอง (Enter เพื่อเสร็จสิ้น)';

  @override
  String get promptRotationAngle => 'ระบุมุมหมุน';

  @override
  String get promptScaleFactor => 'ระบุตัวคูณมาตราส่วน';

  @override
  String get promptMirrorFirst => 'ระบุจุดแรกของเส้นสะท้อน';

  @override
  String get promptMirrorSecond => 'ระบุจุดที่สองของเส้นสะท้อน';

  @override
  String get promptEraseSource => 'ลบวัตถุต้นฉบับหรือไม่? <ไม่>';

  @override
  String get promptOffsetDistance => 'ระบุระยะออฟเซ็ต';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'ระบุระยะออฟเซ็ต <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'เลือกวัตถุที่จะออฟเซ็ต (Enter เพื่อเสร็จสิ้น)';

  @override
  String get promptOffsetSide => 'ระบุจุดด้านที่จะออฟเซ็ต';

  @override
  String get promptTrimSelect => 'เลือกวัตถุที่จะตัด (Enter เพื่อเสร็จสิ้น)';

  @override
  String get promptExtendSelect =>
      'เลือกวัตถุที่จะต่อยาว (Enter เพื่อเสร็จสิ้น)';

  @override
  String promptFilletRadius(String radius) {
    return 'ระบุรัศมีมุมโค้ง <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'เลือกวัตถุแรก (รัศมี $radius)';
  }

  @override
  String get promptFilletSecond => 'เลือกวัตถุที่สอง';

  @override
  String get promptChamferSecond => 'เลือกเส้นที่สอง';

  @override
  String promptChamferDistance1(String distance) {
    return 'ระบุระยะลบมุมแรก <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'ระบุระยะลบมุมที่สอง <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'เลือกเส้นแรก (ระยะ $first, $second)';
  }

  @override
  String get promptBreakSelect => 'เลือกวัตถุที่จะตัดแยก';

  @override
  String get promptBreakFirst => 'ระบุจุดตัดแรก';

  @override
  String get promptBreakSecond => 'ระบุจุดตัดที่สอง (@ แยกโดยไม่มีช่องว่าง)';

  @override
  String get promptArrayRows => 'ป้อนจำนวนแถว <1>';

  @override
  String get promptArrayColumns => 'ป้อนจำนวนคอลัมน์ <4>';

  @override
  String get promptArrayRowGap => 'ระบุระยะห่างระหว่างแถว';

  @override
  String get promptArrayColumnGap => 'ระบุระยะห่างระหว่างคอลัมน์';

  @override
  String get promptPolarCenter => 'ระบุจุดศูนย์กลางของอาร์เรย์';

  @override
  String get promptPolarCount => 'ป้อนจำนวนรายการ <6>';

  @override
  String get promptPolarAngle => 'ระบุมุมที่จะกระจาย <360>';

  @override
  String get promptDimFirst => 'ระบุจุดเริ่มเส้นช่วยมิติแรก';

  @override
  String get promptDimSecond => 'ระบุจุดเริ่มเส้นช่วยมิติที่สอง';

  @override
  String get promptDimLocation => 'ระบุตำแหน่งเส้นมิติ';

  @override
  String promptHatchPick(String pattern) {
    return 'คลิกภายในพื้นที่ที่จะแฮตช์ ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'เลือกขอบเขตปิด กด Enter เพื่อแฮทช์ ($pattern)';
  }

  @override
  String get promptStretchFirst => 'ระบุมุมแรกของกรอบเลือกแบบตัดผ่าน';

  @override
  String get promptStretchOpposite => 'ระบุมุมตรงข้าม';

  @override
  String get promptMatchSource => 'เลือกวัตถุต้นแบบ';

  @override
  String get promptMatchDestination =>
      'เลือกวัตถุปลายทาง (Enter เพื่อเสร็จสิ้น)';

  @override
  String get keywordClose => 'ปิด';

  @override
  String get keywordUndo => 'เลิกทำ';

  @override
  String get keywordYes => 'ใช่';

  @override
  String get keywordNo => 'ไม่';

  @override
  String get keywordRadius => 'รัศมี';

  @override
  String get keywordCenter => 'จุดศูนย์กลาง';

  @override
  String get keywordEdge => 'ด้าน';

  @override
  String get keywordInscribed => 'แนบใน';

  @override
  String get keywordCircumscribed => 'ล้อมรอบ';

  @override
  String get keywordHeight => 'ความสูง';

  @override
  String get keywordDistance => 'ระยะ';

  @override
  String get keywordFirst => 'จุดแรก';

  @override
  String get keywordSolid => 'ทึบ';

  @override
  String get keywordLines => 'เส้น';

  @override
  String get keywordCross => 'ไขว้';

  @override
  String get noteOffsetNothing => 'ไม่มีส่วนใดของวัตถุเหลืออยู่ที่ระยะนั้น';

  @override
  String get noteNoBoundary => 'ไม่มีขอบเขตในทิศทางนั้น';

  @override
  String get noteNoCuttingEdge => 'วัตถุไม่ได้ตัดผ่านขอบตัด';

  @override
  String get noteFilletUnsupported =>
      'FILLET ใช้ได้กับเส้นตรง ส่วนโค้ง วงกลม และโพลีไลน์ 2D';

  @override
  String get noteFilletFailed => 'มุมโค้งรัศมีนั้นใส่ตรงนั้นไม่ได้';

  @override
  String get noteChamferFailed =>
      'เส้นขนานกันหรือสั้นเกินไปสำหรับระยะเหล่านั้น';

  @override
  String get noteBreakUnsupported =>
      'BREAK ใช้ได้กับเส้นตรง ส่วนโค้ง วงกลม วงรี และโพลีไลน์';

  @override
  String get noteBreakFailed => 'ไม่มีสิ่งที่จะตัดระหว่างจุดเหล่านั้น';

  @override
  String get noteNothingExplodes => 'ไม่มีวัตถุที่เลือกใดระเบิดได้';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ระเบิดวัตถุ $countString ชิ้นไม่ได้',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => 'วัตถุที่เลือกไม่ได้ล้อมรอบพื้นที่ปิด';

  @override
  String get noteHatchNoArea => 'ไม่มีพื้นที่ปิดรอบจุดนั้น';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ขอบเขตมีช่องว่าง $countString จุด กว้างที่สุด $size ที่ $point',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => 'ไม่มีวัตถุที่เลือกใดต่อกันปลายชนปลาย';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'เชื่อมวัตถุ $countString ชิ้นเป็นโพลีไลน์แล้ว',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'ใช้ชื่อนี้เป็นชื่อบล็อกไม่ได้';

  @override
  String noteBlockInItself(String name) {
    return 'บล็อก \"$name\" ไม่สามารถมีตัวเองอยู่ภายในได้';
  }

  @override
  String get noteNoBlocks => 'แบบเขียนนี้ไม่มีบล็อก สร้างด้วยคำสั่ง BLOCK';

  @override
  String noteNoSuchBlock(String name) {
    return 'ไม่มีบล็อก \"$name\"';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'อัปเดตการอ้างอิงบล็อก $countString รายการแล้ว',
      zero: 'ไม่มีสิ่งที่ต้องอัปเดต',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'คำสั่ง: $name';
  }

  @override
  String get historyCancel => '*ยกเลิก*';

  @override
  String historyUndid(String label) {
    return 'เลิกทำ $label แล้ว';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'ไม่รู้จักคำสั่ง \"$name\"';
  }

  @override
  String historyInvalidInput(String input) {
    return 'ข้อมูลป้อนไม่ถูกต้อง \"$input\"';
  }

  @override
  String get undoEdit => 'แก้ไข';

  @override
  String get undoAdd => 'เพิ่ม';

  @override
  String get undoProperties => 'คุณสมบัติ';

  @override
  String get undoGripEdit => 'แก้ไขด้วยกริป';

  @override
  String get promptAreaObject => 'เลือกวัตถุปิด';

  @override
  String get keywordObject => 'วัตถุ';

  @override
  String noteArea(String area, String perimeter) {
    return 'พื้นที่ $area เส้นรอบรูป $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'พื้นที่รวม $area';
  }

  @override
  String get noteAreaNotClosed => 'วัตถุนี้ไม่ได้ปิด จึงไม่มีพื้นที่';

  @override
  String get helpArea => 'วัดพื้นที่และเส้นรอบรูป';

  @override
  String get helpFind => 'ค้นหาข้อความในแบบ';

  @override
  String get findHint => 'ค้นหาข้อความ';

  @override
  String get findNoMatches => 'ไม่พบรายการที่ตรงกัน';

  @override
  String get findPrevious => 'รายการก่อนหน้า (Shift+Enter)';

  @override
  String get findNext => 'รายการถัดไป (Enter)';

  @override
  String get findClose => 'ปิด (Esc)';

  @override
  String get keywordAngle => 'มุม';

  @override
  String get keywordDiameter => 'เส้นผ่านศูนย์กลาง';

  @override
  String get keywordDirection => 'ทิศทาง';

  @override
  String get keywordHalfwidth => 'ครึ่งความกว้าง';

  @override
  String get keywordLength => 'ความยาว';

  @override
  String get keywordPoints => 'จุด';

  @override
  String get keywordReference => 'อ้างอิง';

  @override
  String get keywordSecond => 'จุดที่สอง';

  @override
  String get keywordWidth => 'ความกว้าง';

  @override
  String get promptCircleFirst => 'ระบุจุดแรกบนวงกลม';

  @override
  String get promptCircleSecond => 'ระบุจุดที่สองบนวงกลม';

  @override
  String get promptCircleThird => 'ระบุจุดที่สามบนวงกลม';

  @override
  String get promptDiameter => 'ระบุเส้นผ่านศูนย์กลาง (พิมพ์ค่าหรือเลือกจุด)';

  @override
  String get promptDiameterFirst => 'ระบุจุดปลายแรกของเส้นผ่านศูนย์กลาง';

  @override
  String get promptDiameterSecond => 'ระบุจุดปลายที่สองของเส้นผ่านศูนย์กลาง';

  @override
  String promptWidthStart(String width) {
    return 'ระบุความกว้างเริ่มต้น <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'ระบุความกว้างสิ้นสุด <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'ระบุครึ่งความกว้างเริ่มต้น <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'ระบุครึ่งความกว้างสิ้นสุด <$width>';
  }

  @override
  String get promptSegmentLength => 'ระบุความยาวของส่วนเส้น';

  @override
  String get promptArcAngle => 'ระบุมุมของส่วนโค้ง';

  @override
  String get promptArcRadius => 'ระบุรัศมีของส่วนโค้ง';

  @override
  String get promptArcDirection => 'ระบุทิศทางเริ่มต้นของส่วนโค้ง';

  @override
  String get promptChordLength => 'ระบุความยาวคอร์ด';

  @override
  String get promptChordDirection => 'ระบุทิศทางของคอร์ด';

  @override
  String get promptReferenceAngle => 'ระบุมุมอ้างอิง <0>';

  @override
  String get promptReferenceLength => 'ระบุความยาวอ้างอิง <1>';

  @override
  String get promptNewAngle => 'ระบุมุมใหม่';

  @override
  String get promptNewLength => 'ระบุความยาวใหม่';

  @override
  String notePolylineWidth(String width) {
    return 'ความกว้างเส้นปัจจุบันคือ $width';
  }

  @override
  String get keywordAll => 'ทั้งหมด';

  @override
  String get keywordLast => 'ล่าสุด';

  @override
  String get keywordPrevious => 'ก่อนหน้า';

  @override
  String get keywordExtents => 'ขอบเขต';

  @override
  String get promptZoom => 'ลากกรอบ หรือพิมพ์มาตราส่วน เช่น 2x';

  @override
  String get keywordFence => 'เส้นรั้ว';

  @override
  String get keywordBase => 'ฐาน';

  @override
  String get keywordExit => 'ออก';

  @override
  String get promptStretchPoint => 'ระบุจุดยืด';

  @override
  String get promptRemoveObjects => 'เลือกวัตถุที่จะเอาออกจากการเลือก';

  @override
  String get commandLengthen => 'ปรับความยาว';

  @override
  String get commandDivide => 'แบ่ง';

  @override
  String get commandMeasure => 'วัดระยะ';

  @override
  String get commandAlign => 'จัดแนว';

  @override
  String get helpLengthen => 'เปลี่ยนความยาวของเส้นตรง ส่วนโค้ง และโพลีไลน์';

  @override
  String get helpDivide => 'วางจุดระหว่างส่วนที่เท่ากันของวัตถุ';

  @override
  String get helpMeasure => 'วางจุดห่างเท่า ๆ กันตามวัตถุ';

  @override
  String get helpAlign => 'ย้ายและหมุนวัตถุให้ตรงกับจุด';

  @override
  String get keywordDelta => 'ส่วนต่าง';

  @override
  String get keywordDynamic => 'ไดนามิก';

  @override
  String get keywordPercent => 'เปอร์เซ็นต์';

  @override
  String get keywordTotal => 'ทั้งหมด';

  @override
  String get promptLengthenFirst =>
      'เลือกวิธีเปลี่ยนความยาว หรือเลือกวัตถุเพื่อดูความยาว';

  @override
  String get promptLengthenSelect => 'เลือกวัตถุที่จะเปลี่ยน (Enter เพื่อจบ)';

  @override
  String get promptLengthenEnd => 'ระบุจุดปลายใหม่';

  @override
  String get promptLengthenDelta => 'ใส่ความยาวที่เปลี่ยน';

  @override
  String get promptLengthenDeltaAngle => 'ใส่มุมที่เปลี่ยน';

  @override
  String get promptLengthenPercent => 'ใส่เปอร์เซ็นต์ของความยาวปัจจุบัน';

  @override
  String get promptLengthenTotal => 'ใส่ความยาวทั้งหมด';

  @override
  String get promptLengthenTotalAngle => 'ใส่มุมทั้งหมด';

  @override
  String noteLength(String length) {
    return 'ความยาว $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'ความยาว $length มุมของส่วนโค้ง $angle';
  }

  @override
  String get noteLengthenFailed => 'วัตถุมีความยาวเท่านั้นไม่ได้';

  @override
  String get noteLengthenUnsupported =>
      'ปรับความยาวได้เฉพาะเส้นตรง ส่วนโค้ง และโพลีไลน์เปิด';

  @override
  String get noteLengthenArcsOnly => 'ปรับความยาวด้วยมุมได้เฉพาะส่วนโค้ง';

  @override
  String get promptDivideSelect => 'เลือกวัตถุที่จะแบ่ง';

  @override
  String get promptDivideCount => 'ใส่จำนวนส่วน';

  @override
  String get promptMeasureSelect => 'เลือกวัตถุที่จะวัดระยะ';

  @override
  String get promptMeasureStep => 'ใส่ความยาวของแต่ละส่วน';

  @override
  String get noteDivideUnsupported => 'วางจุดตามวัตถุนั้นไม่ได้';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'จุดที่เพิ่ม: $countString';
  }

  @override
  String get promptAlignFrom1 => 'ระบุจุดต้นทางแรก';

  @override
  String get promptAlignTo1 => 'ระบุจุดปลายทางแรก';

  @override
  String get promptAlignFrom2 =>
      'ระบุจุดต้นทางที่สอง (Enter เพื่อย้ายอย่างเดียว)';

  @override
  String get promptAlignTo2 => 'ระบุจุดปลายทางที่สอง';

  @override
  String get promptAlignFrom3 => 'ระบุจุดต้นทางที่สาม (Enter เพื่อทำต่อ)';

  @override
  String get promptAlignTo3 => 'ระบุจุดปลายทางที่สาม';

  @override
  String get promptAlignScale => 'ปรับขนาดวัตถุตามจุดจัดแนวหรือไม่ <ไม่>';

  @override
  String get helpMview => 'แสดงโมเดลบนเลย์เอาต์ในวิวพอร์ต';

  @override
  String get keywordFit => 'พอดี';

  @override
  String get noteViewportOnLayout =>
      'วิวพอร์ตต้องอยู่บนเลย์เอาต์ เปิดเลย์เอาต์ก่อน';

  @override
  String get commandSelectSimilar => 'เลือกวัตถุที่คล้ายกัน';

  @override
  String get commandIsolateObjects => 'แยกแสดงวัตถุ';

  @override
  String get commandHideObjects => 'ซ่อนวัตถุ';

  @override
  String get commandShowHidden => 'แสดงวัตถุที่ซ่อน';

  @override
  String get helpSelectSimilar => 'เลือกวัตถุที่คล้ายกับที่เลือกไว้';

  @override
  String get helpIsolateObjects => 'ซ่อนทุกอย่างยกเว้นวัตถุที่เลือก';

  @override
  String get helpLayiso => 'แสดงเฉพาะเลเยอร์ของวัตถุที่เลือก';

  @override
  String get helpLayuniso => 'นำเลเยอร์ที่ LAYISO ซ่อนหรือล็อกกลับมา';

  @override
  String get helpLayoff => 'ปิดเลเยอร์ของวัตถุที่เลือก';

  @override
  String get keywordSettings => 'การตั้งค่า';

  @override
  String get keywordOff => 'ปิด';

  @override
  String promptSimilarBy(String properties) {
    return 'ชนิดเดียวกันและ: $properties';
  }

  @override
  String get promptLayisoOthers => 'เลเยอร์อื่น';

  @override
  String get noteNothingHidden => 'ไม่มีวัตถุที่ซ่อนอยู่';

  @override
  String get noteNoIsolatedLayers => 'ไม่มีเลเยอร์ให้นำกลับมา';

  @override
  String get keywordLayer => 'เลเยอร์';

  @override
  String get keywordColor => 'สี';

  @override
  String get keywordLinetype => 'ชนิดเส้น';

  @override
  String get keywordLineweight => 'ความหนาเส้น';

  @override
  String get keywordName => 'ชื่อ';

  @override
  String get keywordLock => 'ล็อก';

  @override
  String get commandDonut => 'โดนัท';

  @override
  String get helpSpline => 'เส้นโค้งเรียบผ่านจุด';

  @override
  String get helpXline => 'เส้นก่อสร้างไม่มีปลาย';

  @override
  String get helpRay => 'เส้นที่เริ่มจากจุดและไม่สิ้นสุด';

  @override
  String get helpDonut => 'วงแหวนหรือแผ่นกลมทึบ';

  @override
  String get helpList => 'บอกเลเยอร์ ตำแหน่ง และขนาดของวัตถุ';

  @override
  String get helpId => 'บอกพิกัดของจุด';

  @override
  String get helpCal => 'คำนวณ';

  @override
  String get promptExpression => 'พิมพ์การคำนวณ';

  @override
  String get keywordHorizontal => 'แนวนอน';

  @override
  String get keywordVertical => 'แนวตั้ง';

  @override
  String get keywordBisect => 'แบ่งครึ่งมุม';

  @override
  String get keywordThrough => 'ผ่านจุด';

  @override
  String get keywordMethod => 'วิธี';

  @override
  String get keywordFitPoints => 'พอดี';

  @override
  String get keywordControl => 'ควบคุม';

  @override
  String get promptThroughPoint => 'ระบุจุดที่ผ่าน';

  @override
  String get promptXlineAngle => 'ใส่มุมของเส้น <0>';

  @override
  String get promptSelectLine => 'เลือกเส้นตรง';

  @override
  String get promptAngleVertex => 'ระบุจุดยอดมุม';

  @override
  String get promptAngleStart => 'ระบุจุดเริ่มมุม';

  @override
  String get promptAngleEnd => 'ระบุจุดสิ้นสุดมุม';

  @override
  String get promptOffsetOrThrough => 'ระบุระยะออฟเซ็ต <ผ่านจุด>';

  @override
  String get noteNotALine => 'วัตถุนั้นไม่ใช่เส้นตรง';

  @override
  String get promptSplineMethod => 'วาดผ่านจุดหรือวาดด้วยจุดควบคุม';

  @override
  String get promptFirstControlPoint => 'ระบุจุดควบคุมแรก';

  @override
  String get promptNextControlPoint => 'ระบุจุดควบคุมถัดไป';

  @override
  String get promptStartTangent =>
      'ระบุเส้นสัมผัสเริ่มต้น (Enter เพื่อปลายตามธรรมชาติ)';

  @override
  String get promptEndTangent =>
      'ระบุเส้นสัมผัสสิ้นสุด (Enter เพื่อปลายตามธรรมชาติ)';

  @override
  String promptDonutInner(String diameter) {
    return 'ระบุเส้นผ่านศูนย์กลางใน <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'ระบุเส้นผ่านศูนย์กลางนอก <$diameter>';
  }

  @override
  String get promptDonutCenter => 'ระบุจุดศูนย์กลางของโดนัท (Enter เพื่อจบ)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'วัตถุ: $countString ความยาวรวม $length';
  }

  @override
  String get helpDimradius => 'รัศมีของวงกลมหรือส่วนโค้ง';

  @override
  String get helpDimdiameter => 'เส้นผ่านศูนย์กลางของวงกลมหรือส่วนโค้ง';

  @override
  String get helpDimangular => 'มุมระหว่างเส้น ของส่วนโค้ง หรือที่จุดยอด';

  @override
  String get helpDimordinate => 'พิกัด X หรือ Y ของจุด';

  @override
  String get helpDimcontinue => 'มิติที่เรียงต่อจากมิติล่าสุด';

  @override
  String get helpDimbaseline => 'มิติที่เริ่มจากจุดเดียวกับมิติล่าสุด';

  @override
  String get keywordAligned => 'ขนานแนว';

  @override
  String get keywordAngular => 'มิติมุม';

  @override
  String get keywordOrdinate => 'พิกัด';

  @override
  String get keywordContinue => 'ต่อเนื่อง';

  @override
  String get keywordBaseline => 'เส้นฐาน';

  @override
  String get keywordSelect => 'เลือก';

  @override
  String get keywordXdatum => 'พิกัด X';

  @override
  String get keywordYdatum => 'พิกัด Y';

  @override
  String get promptDimArc => 'เลือกส่วนโค้งหรือวงกลม';

  @override
  String get promptDimAngle =>
      'เลือกส่วนโค้ง วงกลม หรือเส้น (กด Enter เพื่อระบุจุดยอด)';

  @override
  String get promptDimSecondLine => 'เลือกเส้นที่สอง';

  @override
  String get promptDimVertex => 'ระบุจุดยอดของมุม';

  @override
  String get promptDimAngleFirst => 'ระบุจุดปลายแรกของมุม';

  @override
  String get promptDimAngleSecond => 'ระบุจุดปลายที่สองของมุม';

  @override
  String get promptDimArcLocation => 'ระบุตำแหน่งส่วนโค้งมิติ';

  @override
  String get promptDimFeature => 'ระบุจุดที่จะวัด';

  @override
  String get promptDimLeaderEnd => 'ระบุจุดปลายเส้นชี้';

  @override
  String get promptDimSelect => 'เลือกมิติที่จะทำต่อ ใกล้ปลายที่จะใช้';

  @override
  String get noteDimArc => 'เลือกส่วนโค้งหรือวงกลม';

  @override
  String get noteDimAngle => 'เลือกส่วนโค้ง วงกลม หรือเส้น';

  @override
  String get noteDimLine => 'เลือกเส้น';

  @override
  String get noteDimParallel => 'เส้นเหล่านั้นขนานกัน จึงไม่มีมุมระหว่างกัน';

  @override
  String get noteDimNone => 'ยังไม่มีมิติให้ทำต่อ';

  @override
  String get noteDimContinue => 'มิติรัศมีและเส้นผ่านศูนย์กลางทำต่อไม่ได้';

  @override
  String get commandPedit => 'แก้ไขโพลีไลน์';

  @override
  String get helpPedit => 'แก้ไขโพลีไลน์: ต่อ ความกว้าง จุดยอด เส้นโค้ง';

  @override
  String get keywordOpen => 'เปิด';

  @override
  String get keywordDecurve => 'ทำให้ตรง';

  @override
  String get keywordReverse => 'กลับทิศ';

  @override
  String get keywordAddVertex => 'เพิ่มจุดยอด';

  @override
  String get keywordRemoveVertex => 'ลบจุดยอด';

  @override
  String get keywordMultiple => 'หลายรายการ';

  @override
  String get promptPedit => 'เลือกโพลีไลน์ เส้น หรือส่วนโค้ง';

  @override
  String get promptPeditOption => 'เลือกสิ่งที่จะเปลี่ยน (Enter เพื่อจบ)';

  @override
  String get promptPeditWidth => 'ระบุความกว้างใหม่ของทุกส่วน';

  @override
  String get promptAddVertex =>
      'คลิกโพลีไลน์ตรงที่จะเพิ่มจุดยอด (Enter เมื่อเสร็จ)';

  @override
  String get promptPlaceVertex => 'ระบุตำแหน่งของจุดยอดใหม่';

  @override
  String get promptRemoveVertex => 'คลิกจุดยอดที่จะลบ (Enter เมื่อเสร็จ)';

  @override
  String get notePeditUnsupported =>
      'แก้ไขแบบนี้ได้เฉพาะโพลีไลน์ เส้น และส่วนโค้ง';

  @override
  String get notePeditNoCurve => 'เส้นโค้งต้องมีอย่างน้อยสามจุด';

  @override
  String get noteVertexNeeded => 'โพลีไลน์ต้องมีจุดยอดที่เหลืออยู่';

  @override
  String get osnapTangent => 'สัมผัส';

  @override
  String get osnapNone => 'ไม่มี';

  @override
  String noteNoSnap(String snap) {
    return 'ไม่พบที่นี่: $snap';
  }

  @override
  String get noteHeightIgnored => 'ค่า Z ถูกละเว้น';

  @override
  String get helpMspace => 'ทำงานกับโมเดลในวิวพอร์ตของเลย์เอาต์';

  @override
  String get helpPspace => 'กลับจากวิวพอร์ตไปที่เลย์เอาต์';

  @override
  String get noteNoViewport =>
      'เลย์เอาต์นี้ไม่มีวิวพอร์ตให้ทำงาน วาดด้วย MVIEW';

  @override
  String get freezeInViewport => 'ตรึงในวิวพอร์ตนี้';

  @override
  String get thawInViewport => 'เลิกตรึงในวิวพอร์ตนี้';

  @override
  String get keywordStyle => 'สไตล์';

  @override
  String get newLayout => 'เลย์เอาต์ใหม่';

  @override
  String get copyLayout => 'คัดลอกเลย์เอาต์';

  @override
  String get renameLayout => 'เปลี่ยนชื่อเลย์เอาต์';

  @override
  String get deleteLayout => 'ลบเลย์เอาต์';

  @override
  String get pageSetup => 'ตั้งค่าหน้ากระดาษ';

  @override
  String get layoutMenu => 'ตัวเลือกเลย์เอาต์';

  @override
  String get layoutNameTaken => 'มีเลย์เอาต์ชื่อนี้อยู่แล้ว';

  @override
  String get layoutNameInvalid =>
      'ชื่อต้องยาวไม่เกิน 255 อักขระ และต้องไม่มี < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'เมฆแก้ไข';

  @override
  String get commandOverkill => 'ลบรายการซ้ำ';

  @override
  String get commandPurge => 'ล้าง';

  @override
  String get helpCloud => 'เมฆแก้ไขรอบส่วนที่เปลี่ยน';

  @override
  String get helpOverkill => 'ลบวัตถุที่ซ้ำและซ้อนทับกัน';

  @override
  String get helpPurge => 'ลบบล็อก เลเยอร์ และสไตล์ที่ไม่มีการใช้';

  @override
  String get keywordArcLength => 'ความยาวส่วนโค้ง';

  @override
  String get keywordRectangular => 'สี่เหลี่ยม';

  @override
  String get keywordPolygonal => 'หลายเหลี่ยม';

  @override
  String get keywordBlocks => 'บล็อก';

  @override
  String get keywordLayers => 'เลเยอร์';

  @override
  String get keywordLinetypes => 'ชนิดเส้น';

  @override
  String get keywordTextStyles => 'สไตล์ข้อความ';

  @override
  String get keywordDimStyles => 'สไตล์มิติ';

  @override
  String promptCloudArc(String length) {
    return 'ระบุความยาวส่วนโค้ง <$length>';
  }

  @override
  String get promptCloudObject => 'เลือกวัตถุที่จะเปลี่ยนเป็นเมฆ';

  @override
  String get promptPurge => 'เลือกสิ่งที่จะลบ (Enter เพื่อจบ)';

  @override
  String get noteCloudUnsupported => 'เปลี่ยนวัตถุนั้นเป็นเมฆไม่ได้';

  @override
  String get noteNoDuplicates => 'ไม่พบวัตถุที่ซ้ำหรือซ้อนทับกัน';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'ลบรายการซ้ำ: $duplicatesString รวมเข้ากับวัตถุอื่น: $joinedString';
  }

  @override
  String get noteNothingUnused => 'ไม่มีสิ่งที่ไม่ได้ใช้ให้ลบ';

  @override
  String noteUnused(String list) {
    return 'ไม่ได้ใช้: $list';
  }

  @override
  String notePurged(String list) {
    return 'ลบแล้ว: $list';
  }

  @override
  String get promptBlocksAlong => 'หมุนบล็อกตามแนววัตถุหรือไม่ <ใช่>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'เพิ่มบล็อกแล้ว: $countString';
  }

  @override
  String get commandClipViewport => 'ตัดวิวพอร์ต';

  @override
  String get helpVpclip => 'ตัดวิวพอร์ตเป็นรูปทรงอื่น';

  @override
  String get promptViewport => 'เลือกวิวพอร์ต';

  @override
  String get promptViewportShape => 'เลือกวัตถุปิดเพื่อใช้เป็นขอบวิวพอร์ต';

  @override
  String get noteViewportShape =>
      'ตัดวิวพอร์ตได้ตามโพลีไลน์ปิด วงกลม วงรี หรือสไปลน์ปิดที่วางราบบนแผ่นงาน';

  @override
  String get keywordDelete => 'ลบ';

  @override
  String get promptLeaderStart => 'ระบุจุดที่ลูกศรชี้';

  @override
  String get promptLeaderNext => 'ระบุจุดถัดไป (Enter เพื่อพิมพ์หมายเหตุ)';

  @override
  String get promptLeaderText => 'ป้อนหมายเหตุ (Enter หากไม่มี)';

  @override
  String get helpLeader => 'ลูกศรพร้อมหมายเหตุ';

  @override
  String get promptPolyline2d => 'เลือกโพลีไลน์ 2D';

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

    return 'มุมที่เปลี่ยน: $doneString คงเดิม: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER ใช้ได้กับเส้นตรง และกับสองส่วนของโพลีไลน์ 2D เส้นเดียวกัน';

  @override
  String get keywordArea => 'พื้นที่';

  @override
  String get keywordDimensions => 'ขนาด';

  @override
  String promptLineWidth(String width) {
    return 'ระบุความกว้างเส้น <$width>';
  }

  @override
  String get promptRectArea => 'ป้อนพื้นที่ของสี่เหลี่ยมผืนผ้า';

  @override
  String get promptRectWidth => 'ระบุความกว้างของสี่เหลี่ยมผืนผ้า';

  @override
  String get promptRectHeight => 'ระบุความสูงของสี่เหลี่ยมผืนผ้า';

  @override
  String get promptRectSide => 'คลิกด้านของมุมที่จะวางสี่เหลี่ยมผืนผ้า';

  @override
  String get keywordTwoTangents => 'สัมผัส 2 จุด รัศมี';

  @override
  String get keywordThreeTangents => 'สัมผัส 3 จุด';

  @override
  String get promptTangentFirst => 'เลือกวัตถุแรกที่วงกลมสัมผัส';

  @override
  String get promptTangentSecond => 'เลือกวัตถุที่สองที่วงกลมสัมผัส';

  @override
  String get promptTangentThird => 'เลือกวัตถุที่สามที่วงกลมสัมผัส';

  @override
  String promptTangentRadius(String radius) {
    return 'ระบุรัศมีวงกลม <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'วงกลมสัมผัสได้กับเส้นตรง ส่วนโค้ง วงกลม และโพลีไลน์ 2D';

  @override
  String get noteNoTangentCircle => 'ไม่มีวงกลมแบบนั้นที่สัมผัสวัตถุเหล่านี้';

  @override
  String get commandExtrude => 'ดันยืด';

  @override
  String get commandRevolve => 'หมุนรอบแกน';

  @override
  String get commandSweep => 'กวาดตามเส้นทาง';

  @override
  String get commandLoft => 'ลอฟต์';

  @override
  String get helpExtrude => 'สร้างรูปทรงตันโดยยกเส้นรอบรูปขึ้น';

  @override
  String get helpRevolve => 'สร้างรูปทรงตันโดยหมุนเส้นรอบรูปรอบแกน';

  @override
  String get helpSweep => 'สร้างรูปทรงตันโดยพาเส้นรอบรูปไปตามเส้นทาง';

  @override
  String get helpLoft => 'สร้างรูปทรงตันระหว่างเส้นรอบรูปที่อยู่ซ้อนกัน';

  @override
  String get keywordTaper => 'ความเรียว';

  @override
  String promptExtrudeHeight(String height) {
    return 'ระบุความสูงของการดันยืด <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'ระบุมุมเรียว <$angle>';
  }

  @override
  String get promptAxisStart => 'ระบุจุดเริ่มต้นของแกน';

  @override
  String get promptAxisEnd => 'ระบุจุดสิ้นสุดของแกน';

  @override
  String get promptAxisObject => 'เลือกเส้นตรงเป็นแกน';

  @override
  String promptRevolveAngle(String angle) {
    return 'ระบุมุมการหมุนรอบแกน <$angle>';
  }

  @override
  String get promptSweepPath => 'เลือกเส้นทางการกวาด';

  @override
  String get notePathUnsupported =>
      'เส้นทางเป็นเส้นตรง เส้นโค้ง เกลียว หรือโพลีไลน์ 2D ได้ ยังใช้โพลีไลน์ 3D และเส้นตรงที่ลาดเอียงไม่ได้';

  @override
  String get promptLoftSection =>
      'เลือกเส้นรอบรูปปิดจากล่างขึ้นบน (กด Enter เมื่อเสร็จ)';

  @override
  String get promptLoftTip => 'ระบุจุดที่รูปทรงตันสิ้นสุด';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'ระบุความสูงของเส้นรอบรูปที่ $number เหนืออันก่อนหน้า <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'ต้องมีเส้นรอบรูปปิด: วงกลม โพลีไลน์ปิด หรือเส้นตรงและส่วนโค้งที่ต่อกัน';

  @override
  String noteSolidFailed(String reason) {
    return 'สร้างรูปทรงตันไม่ได้: $reason';
  }

  @override
  String get commandUnion => 'รวม';

  @override
  String get commandSubtract => 'ลบออก';

  @override
  String get commandIntersect => 'ส่วนร่วม';

  @override
  String get helpUnion => 'รวมทรงตันเป็นชิ้นเดียว';

  @override
  String get helpSubtract => 'ตัดทรงตันออกจากทรงตันอื่น';

  @override
  String get helpIntersect => 'เก็บเฉพาะส่วนที่ทรงตันมีร่วมกัน';

  @override
  String get promptSolidsToCombine =>
      'เลือกทรงตันที่ต้องการนำมารวม (กด Enter เมื่อเสร็จ)';

  @override
  String get promptSolidsToCutAway =>
      'เลือกทรงตันที่ต้องการตัดออก (กด Enter เมื่อเสร็จ)';

  @override
  String get noteNeedsSolids => 'เลือกทรงตันไม่พอ';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ข้ามไป: $countString ชิ้นส่วนโลหะแผ่น ชิ้นส่วนที่กลับด้านหรือยืด และวัตถุอื่นนำมารวมไม่ได้';
  }

  @override
  String get noteSeenFromEdge =>
      'หมุนมุมมองเล็กน้อย: ระนาบการเขียนถูกมองจากด้านขอบ';

  @override
  String get showAllLayers => 'แสดงเลเยอร์ทั้งหมด';

  @override
  String get hideAllLayers => 'ซ่อนเลเยอร์ทั้งหมด';

  @override
  String get promptPartsToCutFrom =>
      'เลือกทรงตันหรือชิ้นส่วนโลหะแผ่นหนึ่งชิ้นที่จะถูกตัด (กด Enter เมื่อเสร็จ)';

  @override
  String get noteSheetAlone =>
      'โลหะแผ่นตัดได้ครั้งละหนึ่งชิ้น ชิ้นส่วนอื่นถูกข้ามไป';

  @override
  String get commandScanAlign => 'จัดแนวสแกน';

  @override
  String get helpScanAlign =>
      'จัดสแกน 3 มิติให้ได้ระดับ ได้ฉาก และอยู่ที่ศูนย์';

  @override
  String get promptScanLevel =>
      'คลิกพื้นหรือผิวอื่นเพื่อปรับให้ได้ระดับ หรือกด Enter เพื่อข้าม';

  @override
  String get promptScanSquare =>
      'คลิกผนังหรือด้านข้างเพื่อให้ขนานกับ X และ Y หรือกด Enter เพื่อข้าม';

  @override
  String get promptScanZero =>
      'คลิกจุดที่จะวางที่ X 0, Y 0 หรือกด Enter เพื่อจบ';

  @override
  String get promptScanLooking => 'กำลังหาพื้นและผนัง…';

  @override
  String get keywordAutomatic => 'อัตโนมัติ';

  @override
  String get noteNeedsScan => 'คลิกสแกน 3 มิติในมุมมอง 3 มิติ';

  @override
  String get noteScanNotFlat => 'ไม่พบผิวเรียบตรงนั้น';

  @override
  String get noteScanNotUpright => 'นั่นเป็นแนวนอน คลิกสิ่งที่ตั้งตรง';

  @override
  String measureGap(String length) {
    return 'ระหว่างผิว $length';
  }

  @override
  String get helpMove3d => 'ย้ายวัตถุไปได้ทุกทิศทาง รวมทั้งขึ้นและลง';

  @override
  String get helpRotate3d => 'หมุนวัตถุรอบแกนที่ผ่านจุดหนึ่ง';

  @override
  String get helpRotateAxis => 'หมุนวัตถุรอบเส้นตรงใดก็ได้ในปริภูมิ';

  @override
  String get helpScale3d => 'ปรับขนาดวัตถุรอบจุดในปริภูมิ';

  @override
  String get helpMirror3d => 'สะท้อนวัตถุในระนาบใดก็ได้';

  @override
  String get helpArray3d => 'คัดลอกวัตถุเป็นแถว คอลัมน์ และชั้น หรือรอบแกน';

  @override
  String get promptAxisThrough => 'ระบุจุดบนแกน';

  @override
  String get promptAxisCurve => 'เลือกเส้น วงกลม หรือส่วนโค้ง';

  @override
  String get promptAxisDirection => 'ระบุทิศทางของแกน';

  @override
  String get promptAngleOrStart => 'ระบุมุมหมุนหรือจุดเริ่มต้น';

  @override
  String get promptPlaneFirst => 'ระบุจุดแรกบนระนาบสะท้อน';

  @override
  String get promptPlaneSecond => 'ระบุจุดที่สองบนระนาบสะท้อน';

  @override
  String get promptPlaneThird => 'ระบุจุดที่สามบนระนาบสะท้อน';

  @override
  String get promptPlaneThrough => 'ระบุจุดบนระนาบ';

  @override
  String get promptPlaneFacing => 'ระบุจุดที่ระนาบหันไปหา';

  @override
  String get promptPlaneObject =>
      'เลือกวงกลม ส่วนโค้ง โพลีไลน์แบบแบน หรือผิวหน้า';

  @override
  String get promptArrayType => 'ระบุชนิดของอาร์เรย์';

  @override
  String get promptArrayLevels => 'ป้อนจำนวนชั้น <1>';

  @override
  String get promptArrayLevelGap => 'ระบุระยะห่างระหว่างชั้น';

  @override
  String get promptArrayTurn => 'หมุนสำเนาด้วยหรือไม่?';

  @override
  String get noteNoAxis => 'วัตถุนั้นไม่มีแกน';

  @override
  String get noteNoPlane => 'วัตถุนั้นไม่แบน';

  @override
  String get keywordXaxis => 'แกน X';

  @override
  String get keywordYaxis => 'แกน Y';

  @override
  String get keywordZaxis => 'แกน Z';

  @override
  String get keywordFree => 'อิสระ';

  @override
  String get keywordView => 'มุมมอง';

  @override
  String get keywordPolar => 'เชิงขั้ว';

  @override
  String get commandScanSlice => 'ตัดสแกน';

  @override
  String get helpScanSlice => 'ตัดสแกน 3 มิติเป็นเส้น ส่วนโค้ง และวงกลม';

  @override
  String get promptScanSlice => 'คลิกสแกนที่ความสูงที่จะตัด หรือพิมพ์ความสูง';

  @override
  String get promptScanSliceFrom => 'คลิกจุดที่แนวตัดตั้งผ่าน';

  @override
  String get promptScanSliceTo => 'คลิกจุดที่สองของแนวตัดตั้ง';

  @override
  String get promptScanThickness =>
      'พิมพ์ความหนาของชั้นจุด หรือกด Enter เพื่อใช้ค่าอัตโนมัติ';

  @override
  String get promptScanCutting => 'กำลังหาเส้นและส่วนโค้ง…';

  @override
  String get keywordUpright => 'แนวตั้ง';

  @override
  String get keywordLevel => 'แนวราบ';

  @override
  String get keywordThickness => 'ความหนา';

  @override
  String get noteScanNothingCut => 'ไม่พบเส้นตรงนั้น ลองความสูงหรือตำแหน่งอื่น';

  @override
  String noteScanCut(int count) {
    return 'วาดเส้นขอบ $count เส้นบนเลเยอร์ Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'ชิ้นงานโลหะแผ่นจะไม่ถูกปรับขนาด: ให้แก้ไขขนาดของชิ้นงานแทน';

  @override
  String get noteDimUnsure =>
      'ไม่สามารถทราบขนาดจริงระหว่างจุดเหล่านี้จากมุมมองนี้ได้ เส้นบอกขนาดจึงแสดงเครื่องหมายคำถามสีแดง เลือกจุดบนขอบของชิ้นงาน หรือใช้มุมมองที่แสดงชิ้นงานจากด้านหน้าตรง';

  @override
  String get noteDimAtAngle =>
      'มุมมองนี้เอียง ขนาดจึงเป็นขนาดบนแผ่นงาน เลือกจุดทั้งสองบนขอบของโมเดลเพื่อให้ได้ขนาดจริง';

  @override
  String get commandHelix => 'เกลียว';

  @override
  String get helpHelix => 'วาดเส้นเกลียว เพื่อกวาดสปริงหรือเกลียวสกรูไปตามเส้น';

  @override
  String promptHelixTopRadius(String radius) {
    return 'ระบุรัศมีด้านบน <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'ระบุเส้นผ่านศูนย์กลางด้านบน <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'ระบุความสูงของเกลียว <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'ระบุจำนวนรอบ <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'ระบุความสูงของแต่ละรอบ <$pitch>';
  }

  @override
  String get noteHelixTurns => 'เกลียวมีได้สูงสุด 500 รอบ';

  @override
  String get keywordTurns => 'จำนวนรอบ';

  @override
  String get keywordPitch => 'ระยะพิทช์';

  @override
  String get keywordLeftHand => 'เวียนซ้าย';

  @override
  String get keywordRightHand => 'เวียนขวา';

  @override
  String get noteFitsRefuse => 'การประกบไม่อนุญาต จึงไม่มีอะไรถูกย้าย';

  @override
  String get noteFitsShort => 'การประกบทำให้ไปไม่ถึงตำแหน่งนั้น';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ชิ้นงานที่ประกบซึ่งย้ายตามไปด้วย: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ชิ้นงานที่เสียการประกบ: $countString';
  }

  @override
  String get commandViewportSettings => 'การตั้งค่าวิวพอร์ต';

  @override
  String get helpVpset => 'ชื่อ มาตราส่วน มุมมอง และการล็อกของวิวพอร์ต';

  @override
  String get promptViewportSetting => 'สิ่งที่จะเปลี่ยน';

  @override
  String get promptViewportName => 'ชื่อวิวพอร์ต';

  @override
  String get promptViewportScale => 'มาตราส่วน เช่น 1:50';

  @override
  String get promptViewportView => 'มองจากทิศใด';

  @override
  String get noteViewportLocked =>
      'วิวพอร์ตถูกล็อกอยู่ ปลดล็อกเพื่อเปลี่ยนมาตราส่วนหรือมุมมอง';

  @override
  String get keywordOn => 'เปิด';

  @override
  String get keywordUnlock => 'ปลดล็อก';

  @override
  String get viewCurrent => 'มุมมอง 3 มิติปัจจุบัน';

  @override
  String get viewTop => 'บน';

  @override
  String get viewBottom => 'ด้านล่าง';

  @override
  String get viewFront => 'หน้า';

  @override
  String get viewBack => 'ด้านหลัง';

  @override
  String get viewLeft => 'ด้านซ้าย';

  @override
  String get viewRight => 'ขวา';

  @override
  String get viewSouthwest => 'ไอโซเมตริกตะวันตกเฉียงใต้';

  @override
  String get viewSoutheast => 'ไอโซเมตริกตะวันออกเฉียงใต้';

  @override
  String get viewNortheast => 'ไอโซเมตริกตะวันออกเฉียงเหนือ';

  @override
  String get viewNorthwest => 'ไอโซเมตริกตะวันตกเฉียงเหนือ';

  @override
  String get commandViewBase => 'มุมมอง 2D';

  @override
  String get commandViewProj => 'มุมมองฉาย';

  @override
  String get commandFlatshot => 'เส้นแบน';

  @override
  String get helpViewBase =>
      'เขียนชิ้นส่วน 3D จากด้านหนึ่ง แล้วเขียนด้านข้างเคียง';

  @override
  String get helpViewProj => 'เขียนด้านข้างเคียงของมุมมอง 2D';

  @override
  String get helpFlatshot => 'เขียนชิ้นส่วน 3D ตามที่เห็นตอนนี้เป็นเส้นธรรมดา';

  @override
  String get promptSelectParts =>
      'เลือกชิ้นส่วน 3D หรือกด Enter เพื่อใช้ทั้งโมเดล';

  @override
  String get promptViewSide => 'เลือกด้านที่จะมอง';

  @override
  String promptViewScale(String scale) {
    return 'ระบุมาตราส่วนของมุมมอง เช่น 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'เลือกมุมมอง 2D';

  @override
  String get promptViewPosition => 'ระบุตำแหน่งของมุมมอง';

  @override
  String get promptProjectedView =>
      'ระบุตำแหน่งของมุมมองฉาย หรือกด Enter เพื่อจบ';

  @override
  String get noteNoParts => 'ไม่มีชิ้นส่วน 3D ให้เขียน';

  @override
  String get noteHiddenLinesOn => 'จะแสดงเส้นที่ซ่อนอยู่';

  @override
  String get noteHiddenLinesOff => 'จะไม่แสดงเส้นที่ซ่อนอยู่';

  @override
  String get noteTangentLinesOn => 'จะแสดงเส้นสัมผัส';

  @override
  String get noteTangentLinesOff => 'จะไม่แสดงเส้นสัมผัส';

  @override
  String noteNotAScale(String text) {
    return '$text ไม่ใช่มาตราส่วน';
  }

  @override
  String get keywordOrientation => 'ทิศทาง';

  @override
  String get keywordHidden => 'เส้นที่ซ่อนอยู่';

  @override
  String get keywordTangent => 'เส้นสัมผัส';

  @override
  String get keywordThirdAngle => 'มุมที่สาม';

  @override
  String get keywordFirstAngle => 'มุมที่หนึ่ง';

  @override
  String get keywordSwIso => 'ไอโซเมตริกตะวันตกเฉียงใต้';

  @override
  String get keywordSeIso => 'ไอโซเมตริกตะวันออกเฉียงใต้';

  @override
  String get keywordNeIso => 'ไอโซเมตริกตะวันออกเฉียงเหนือ';

  @override
  String get keywordNwIso => 'ไอโซเมตริกตะวันตกเฉียงเหนือ';

  @override
  String get promptExtrudeFrom =>
      'ระบุจุด แล้วระบุว่าปลายอีกด้านเลื่อนไปด้านข้างเท่าใด';

  @override
  String get promptExtrudeTo => 'ระบุตำแหน่งปลายอีกด้านจากจุดนั้น';

  @override
  String get promptExtrudePath => 'เลือกเส้นตรงที่ลาดเอียงหรือเส้นโค้งที่จะตาม';

  @override
  String get keywordPath => 'เส้นทาง';

  @override
  String get keywordSmooth => 'เรียบ';

  @override
  String get keywordStraight => 'ตรง';

  @override
  String get keywordNormal => 'ปลายตั้งฉาก';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ขนาด $count รายการบนเลย์เอาต์ไม่ตรงกับโมเดลแล้ว ทำเครื่องหมายสีแดงไว้: ลากปลายไปยังตำแหน่งที่ถูกต้อง',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'มุมมองตัด';

  @override
  String get helpViewSection => 'ตัดชิ้นส่วนตามเส้นบนมุมมอง 2D';

  @override
  String get promptSectionStart => 'ระบุจุดเริ่มของเส้นตัด';

  @override
  String get promptSectionNext => 'ระบุจุดถัดไปของเส้นตัด';

  @override
  String get promptSectionMiddle =>
      'ระบุตำแหน่งที่การตัดสิ้นสุดตรงกลางชิ้นส่วน';

  @override
  String get promptSectionPosition => 'ระบุตำแหน่งของมุมมองตัด';

  @override
  String get keywordFullSection => 'ภาพตัดเต็ม';

  @override
  String get keywordHalfSection => 'ภาพตัดครึ่ง';

  @override
  String get keywordSteppedSection => 'ภาพตัดเยื้อง';

  @override
  String get commandScanFit => 'ปรับชิ้นส่วนให้เข้ากับสแกน';

  @override
  String get helpScanFit =>
      'ปรับชิ้นส่วนโลหะแผ่นที่แก้ไขได้ให้เข้ากับสแกน 3 มิติของชิ้นนั้น';

  @override
  String get commandScanCompare => 'เปรียบเทียบสแกนกับชิ้นส่วน';

  @override
  String get helpScanCompare => 'แสดงเป็นสีว่าสแกน 3 มิติห่างจากชิ้นส่วนเท่าใด';

  @override
  String get keywordRound => 'ปัดเศษ';

  @override
  String get keywordOtherside => 'อีกด้าน';

  @override
  String promptScanFit(String size) {
    return 'กด Enter เพื่อปรับชิ้นส่วนโลหะแผ่นให้เข้ากับสแกน โดยปัดขนาดเป็น $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'คลิกสแกนที่จะปรับชิ้นส่วนโลหะแผ่นให้เข้ากัน โดยปัดขนาดเป็น $size';
  }

  @override
  String get promptScanFitRound =>
      'พิมพ์ค่าที่จะปัดขนาด หรือ 0 เพื่อคงไว้ตามที่วัดได้';

  @override
  String get promptScanFitThickness =>
      'พิมพ์ความหนาของแผ่น หรือกด Enter เพื่อวัด';

  @override
  String get promptScanFitting => 'กำลังหาด้านเรียบ รอยพับ และรู…';

  @override
  String get promptScanComparing => 'กำลังวัดจากสแกนถึงชิ้นส่วน…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'โลหะแผ่นหนา $thickness (วัดได้ $measured) รอยพับ: $bends รู: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'โลหะแผ่นหนา $thickness รอยพับ: $bends รู: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'ครึ่งหนึ่งของสแกนอยู่ห่างจากชิ้นส่วนไม่เกิน $half และ 95% ไม่เกิน $most';
  }

  @override
  String get noteScanUnproven =>
      'ยังไม่ได้พิสูจน์กับสแกนจริง ตรวจสอบขนาดบนชิ้นส่วนจริงก่อนผลิตสิ่งใด';

  @override
  String get noteScanSideUnknown =>
      'สแกนไม่ได้บอกว่าเนื้อวัสดุอยู่ด้านใด หากผิด ให้เลิกทำแล้วใช้ “อีกด้าน”';

  @override
  String get noteScanOtherSideOn => 'เนื้อวัสดุจะอยู่อีกด้านของสแกน';

  @override
  String get noteScanOtherSideOff => 'เนื้อวัสดุจะอยู่ด้านที่น่าจะเป็นของสแกน';

  @override
  String noteScanLeftOut(int count) {
    return 'ชิ้นแบนที่ถูกละไว้เพราะไม่พบรอยพับที่เชื่อมต่อ: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'ช่องว่างในสแกนที่เติมแล้ว: $count ตรวจสอบว่าไม่มีช่องใดเป็นรู';
  }

  @override
  String get noteScanFewEdges =>
      'ขอบของแผ่นแทบไม่มีในสแกน เส้นรอบรูปจึงแน่นอนน้อยลง';

  @override
  String get noteScanOneSide =>
      'มีเพียงด้านเดียวของแผ่นในสแกน จึงวัดความหนาไม่ได้';

  @override
  String get noteScanNoSheet => 'ไม่พบแผ่นเรียบในสแกน';

  @override
  String get noteScanNoFit => 'ไม่มีชิ้นส่วนโลหะแผ่นที่เข้ากับสแกน';

  @override
  String get noteScanNoPart => 'ไม่มีชิ้นส่วนใกล้สแกน';

  @override
  String get scanLegendInside => 'ด้านใน';

  @override
  String get scanLegendOutside => 'ด้านนอก';

  @override
  String get scanLegendFar => 'สีเทาคือไม่อยู่ใกล้ชิ้นส่วน';

  @override
  String get commandViewEdit => 'แก้ไขมุมมอง';

  @override
  String get helpViewEdit => 'เปลี่ยนเส้นและมาตราส่วนของมุมมอง 2D';

  @override
  String get promptSelectViews => 'เลือกมุมมอง 2D';

  @override
  String get promptEditView =>
      'เลือกสิ่งที่จะเปลี่ยน หรือกด Enter เพื่อสิ้นสุด';

  @override
  String get noteNoViews => 'ไม่มีมุมมอง 2D ของชิ้นส่วน 3D ในวัตถุเหล่านี้';

  @override
  String get noteCenterLinesOn => 'จะแสดงเส้นศูนย์กลาง';

  @override
  String get noteCenterLinesOff => 'จะไม่แสดงเส้นศูนย์กลาง';

  @override
  String get keywordCenterLines => 'เส้นศูนย์กลาง';

  @override
  String get commandFourViews => 'สี่มุมมอง';

  @override
  String get helpVports =>
      'มุมมองด้านหน้า ด้านบน ด้านข้าง และมุมของโมเดลบนเลย์เอาต์';

  @override
  String promptFourViews(String projection) {
    return 'มุมแรกของสี่มุมมอง ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'ไม่มีอะไรในโมเดลให้แสดง หรือไม่มีที่ว่างสำหรับมุมมอง';

  @override
  String get commandAlignViewport => 'จัดแนววิวพอร์ต';

  @override
  String get helpVpalign => 'จัดแนวสิ่งที่วิวพอร์ตแสดงให้ตรงกับอีกวิวพอร์ต';

  @override
  String get promptAlignViewportTo => 'วิวพอร์ตที่จะใช้เป็นแนว';

  @override
  String get promptAlignViewport => 'วิวพอร์ตที่จะจัดแนว';

  @override
  String get noteViewportsNotInLine =>
      'สองมุมมองนี้ไม่มีทิศทางร่วมกันให้จัดแนว';

  @override
  String get selectLayerObjects => 'เลือกวัตถุในเลเยอร์นี้';

  @override
  String get zoomToLayer => 'ซูมไปที่เลเยอร์';

  @override
  String noteNothingOnLayer(String layer) {
    return 'ไม่มีสิ่งใดในเลเยอร์ $layer ให้แสดงหรือเลือกที่นี่';
  }

  @override
  String get commandLayerCurrent => 'ตั้งเลเยอร์เป็นปัจจุบัน';

  @override
  String get commandToCurrentLayer => 'ย้ายไปเลเยอร์ปัจจุบัน';

  @override
  String get commandThawLayers => 'เลิกตรึงเลเยอร์ทั้งหมด';

  @override
  String get commandTurnOnLayers => 'เปิดเลเยอร์ทั้งหมด';

  @override
  String get promptLayerObject => 'เลือกวัตถุบนเลเยอร์';

  @override
  String noteCurrentLayer(String name) {
    return 'เลเยอร์ปัจจุบัน: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'ไม่สามารถตรึงเลเยอร์ปัจจุบันได้';

  @override
  String get commandViewportLayers => 'เลเยอร์ของวิวพอร์ต';

  @override
  String get helpVplayer => 'ซ่อนหรือเปลี่ยนสีเลเยอร์ในวิวพอร์ตเดียวเท่านั้น';

  @override
  String get promptViewportLayers => 'คลิกวัตถุบนเลเยอร์ หรือพิมพ์ชื่อเลเยอร์';

  @override
  String promptViewportLayer(String layers) {
    return '$layers ในวิวพอร์ตนี้';
  }

  @override
  String get promptLayerColor => 'หมายเลขสี (1 ถึง 255) หรือ แดง,เขียว,น้ำเงิน';

  @override
  String noteNoSuchLayer(String name) {
    return 'ไม่มีเลเยอร์ชื่อ $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name ไม่ใช่สี';
  }

  @override
  String get keywordReset => 'รีเซ็ต';

  @override
  String onlyInViewport(String viewport) {
    return 'เฉพาะใน $viewport';
  }

  @override
  String get colorInViewport => 'สีในวิวพอร์ตนี้';

  @override
  String get colorAsLayer => 'เหมือนเลเยอร์';

  @override
  String get undoRenameBlock => 'เปลี่ยนชื่อบล็อก';

  @override
  String get undoDeleteBlock => 'ลบบล็อก';

  @override
  String get selectBlockCopies => 'เลือกสำเนาของบล็อก';

  @override
  String get zoomToBlockCopies => 'ซูมไปที่สำเนาของบล็อก';

  @override
  String noteBlockNotHere(String name) {
    return 'ที่นี่ไม่มีสำเนาของบล็อก \"$name\" ให้แสดงหรือเลือก';
  }

  @override
  String get commandViewDetail => 'มุมมองขยาย';

  @override
  String get helpViewDetail =>
      'เขียนบางส่วนของมุมมอง 2D ด้วยมาตราส่วนที่ใหญ่ขึ้น';

  @override
  String get promptDetailCenter => 'ระบุจุดศูนย์กลางของส่วนขยาย';

  @override
  String get promptDetailRadius => 'ระบุรัศมีของส่วนขยาย';

  @override
  String get promptDetailPosition => 'ระบุตำแหน่งของมุมมองขยาย';

  @override
  String get commandViewBreak => 'ตัดย่อมุมมอง';

  @override
  String get helpViewBreak => 'ละส่วนกลางของมุมมอง 2D ที่ยาว';

  @override
  String get promptBreakStart => 'ระบุจุดเริ่มของการตัดย่อ';

  @override
  String get promptBreakEnd => 'ระบุจุดสิ้นสุดของการตัดย่อ';

  @override
  String get noteBreakTooShort => 'ช่วงตัดย่อสั้นเกินกว่าจะละส่วนใดได้';

  @override
  String get keywordRestoreView => 'คืนค่า';

  @override
  String get commandViewUpdate => 'อัปเดตมุมมอง';

  @override
  String get helpViewUpdate => 'เขียนมุมมอง 2D ใหม่หลังจากชิ้นส่วนเปลี่ยนแปลง';

  @override
  String get promptUpdateViews =>
      'เลือกมุมมอง 2D หรือกด Enter เพื่อเลือกทั้งหมด';

  @override
  String get noteViewsUpdated => 'มุมมองเป็นปัจจุบันแล้ว';

  @override
  String get noteViewsKept =>
      'มุมมองของชิ้นส่วนที่ไม่มีแล้วถูกคงไว้ตามเดิม ส่วนมุมมองอื่นเป็นปัจจุบันแล้ว';

  @override
  String get commandRuledShell => 'เปลือกเส้นตรง';

  @override
  String get helpRuledShell => 'พับแผ่นระหว่างเส้นรอบรูปสองเส้น เช่น ท่อลม';

  @override
  String get keywordInside => 'ด้านใน';

  @override
  String get keywordOutside => 'ด้านนอก';

  @override
  String get promptRuledLower => 'เลือกเส้นรอบรูปล่าง แบบปิดหรือเปิด';

  @override
  String get promptRuledUpper => 'เลือกเส้นรอบรูปบน';

  @override
  String promptRuledHeight(String distance) {
    return 'ระบุความสูงของเส้นรอบรูปบนเหนือเส้นล่าง <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'ระบุความหนาแผ่น <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'ระบุรัศมีการพับด้านใน <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'เลือกวงกลม ส่วนโค้ง หรือโพลีไลน์ที่ไม่มีเส้นโค้งอิสระ';

  @override
  String get noteRuledMixed => 'เส้นรอบรูปทั้งสองต้องปิดทั้งคู่หรือเปิดทั้งคู่';

  @override
  String get commandXattach => 'แนบแบบวาด';

  @override
  String get commandXref => 'การอ้างอิงภายนอก';

  @override
  String get helpXref => 'โหลดใหม่ ถอด หรือรวมการอ้างอิงภายนอก';

  @override
  String promptXrefPlace(String name) {
    return 'ระบุตำแหน่งของ $name';
  }

  @override
  String get promptXrefName => 'ป้อนชื่อการอ้างอิง';

  @override
  String promptXrefAction(String name) {
    return 'จะทำอะไรกับ $name?';
  }

  @override
  String get noteNoXrefs => 'แบบวาดนี้ไม่ได้แสดงไฟล์อื่น';

  @override
  String noteXrefNotRead(String name) {
    return 'ยังไม่ได้อ่านไฟล์ของ $name';
  }

  @override
  String get keywordReload => 'โหลดใหม่';

  @override
  String get keywordDetach => 'ถอด';

  @override
  String get keywordBind => 'รวม';

  @override
  String get noteSheetJoinAlone =>
      'เชื่อมของแข็งเข้ากับชิ้นงานโลหะแผ่นได้ครั้งละหนึ่งชิ้น ชิ้นส่วนอื่นถูกข้ามไป';

  @override
  String get commandPull => 'ดันและดึง';

  @override
  String get helpPull => 'ดึงหน้าเรียบของของแข็งออก หรือดันเข้า';

  @override
  String get promptPullFace => 'เลือกหน้าเรียบของของแข็ง';

  @override
  String get promptPullDistance =>
      'ระบุระยะที่จะดึงหน้าออก ต่ำกว่าศูนย์เพื่อดันเข้า';

  @override
  String get notePullFlat => 'ดึงได้เฉพาะหน้าเรียบของของแข็งเท่านั้น';

  @override
  String get notePullSheet =>
      'ดึงหน้าของชิ้นงานโลหะแผ่นไม่ได้ ให้เปลี่ยนความยาวปีกแทน';

  @override
  String get notePullLinked => 'ชิ้นส่วนนั้นอยู่ในไฟล์อื่น ให้แก้ไขที่นั่น';

  @override
  String get notePullNone => 'ไม่มีของแข็งที่จุดนั้น';

  @override
  String get commandCutView => 'ผ่าดูภายใน';

  @override
  String get helpCutView => 'ผ่ามุมมอง 3 มิติด้วยระนาบเพื่อดูภายใน';

  @override
  String get promptCutFace =>
      'คลิกหน้าเพื่อผ่าตามแนวนั้น หรือคลิกด้านในรูเพื่อผ่าผ่านกึ่งกลาง';

  @override
  String get promptCutAt => 'คลิกหรือพิมพ์ตำแหน่งที่จะผ่า';

  @override
  String get noteCutNothing => 'ไม่มีสิ่งใดใน 3 มิติให้ผ่า';

  @override
  String get keywordFlip => 'กลับด้าน';

  @override
  String get commandShell => 'ทำให้กลวง';

  @override
  String get helpShell => 'ทำให้ทรงตันกลวงโดยเปิดบางหน้าไว้';

  @override
  String get promptShellFaces => 'คลิกหน้าของทรงตันที่จะเปิดไว้';

  @override
  String promptShellWall(String thickness) {
    return 'คลิกหน้าที่จะเปิดเพิ่ม หรือพิมพ์ความหนาผนัง ต่ำกว่าศูนย์สำหรับผนังด้านนอก <$thickness>';
  }

  @override
  String get noteShellOther => 'ทุกหน้าต้องอยู่บนทรงตันเดียวกัน';

  @override
  String get noteShellSheet => 'ชิ้นงานโลหะแผ่นทำให้กลวงไม่ได้';

  @override
  String get keywordClosed => 'ปิด';

  @override
  String get commandMaterial => 'วัสดุ';

  @override
  String get helpMaterial => 'ระบุวัสดุของชิ้นส่วน เพื่อรูปลักษณ์และน้ำหนัก';

  @override
  String get promptMaterialParts => 'เลือกชิ้นส่วน';

  @override
  String promptMaterialNow(String material) {
    return 'เลือกวัสดุ ตอนนี้คือ $material';
  }

  @override
  String get promptMaterial => 'เลือกวัสดุ';

  @override
  String get promptMaterialName => 'พิมพ์ชื่อวัสดุ';

  @override
  String promptMaterialDensity(String density) {
    return 'พิมพ์ความหนาแน่นเป็น g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'เลือกความเงาของพื้นผิว';

  @override
  String get noteMaterialNone => 'ไม่มีชิ้นส่วนใดที่กำหนดวัสดุได้';

  @override
  String get noteMaterialDensity => 'ความหนาแน่นต้องมากกว่าศูนย์';

  @override
  String noteMaterialMass(String mass) {
    return 'น้ำหนัก: $mass kg';
  }

  @override
  String get keywordOther => 'อื่นๆ';

  @override
  String get keywordNone => 'ไม่มี';

  @override
  String get keywordFinish => 'พื้นผิว';

  @override
  String get materialSteel => 'เหล็กกล้า';

  @override
  String get materialStainless => 'สเตนเลส';

  @override
  String get materialGalvanized => 'เหล็กชุบสังกะสี';

  @override
  String get materialPainted => 'เหล็กพ่นสี';

  @override
  String get materialAluminum => 'อะลูมิเนียม';

  @override
  String get materialBrass => 'ทองเหลือง';

  @override
  String get materialCopper => 'ทองแดง';

  @override
  String get materialPlastic => 'พลาสติก';

  @override
  String get materialRubber => 'ยาง';

  @override
  String get materialWood => 'ไม้';

  @override
  String get finishPlain => 'ธรรมดา';

  @override
  String get finishMatte => 'ด้าน';

  @override
  String get finishGlossy => 'เงา';

  @override
  String get finishBrushed => 'ขัดลาย';

  @override
  String get finishPolished => 'ขัดเงา';

  @override
  String get commandLight => 'แสง';

  @override
  String get helpLight => 'เลือกว่าแสงในมุมมอง 3D มาจากทางใด';

  @override
  String get promptLight => 'คลิกตำแหน่งที่แสงส่องมา';

  @override
  String promptLightSide(String angle) {
    return 'พิมพ์มุมที่แสงมาจากทางขวาเป็นองศา ต่ำกว่าศูนย์สำหรับทางซ้าย <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'พิมพ์ทิศทางในแปลนเป็นองศาจาก X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'พิมพ์มุมที่แสงมาจากด้านบนเป็นองศา <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'พิมพ์ความสว่างเป็นเปอร์เซ็นต์ <$percent>';
  }

  @override
  String get noteLightNoView => 'หมุนแบบใน 3D ก่อน';

  @override
  String get noteLightBrightness =>
      'ความสว่างต้องอยู่ระหว่าง 20 ถึง 300 เปอร์เซ็นต์';

  @override
  String get keywordBrightness => 'ความสว่าง';

  @override
  String get keywordViewer => 'ผู้ดู';

  @override
  String get keywordModel => 'โมเดล';
}
