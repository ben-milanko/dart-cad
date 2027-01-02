// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'Xem và chỉnh sửa bản vẽ DWG, DXF và DGN';

  @override
  String get openDrawing => 'Mở bản vẽ';

  @override
  String get newDrawing => 'Bản vẽ mới';

  @override
  String get sampleModel => 'Mô hình mẫu';

  @override
  String dropHint(String shortcut) {
    return 'hoặc thả tệp vào đây · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 và V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'Gần đây';

  @override
  String get clearRecent => 'Xóa';

  @override
  String get removeFromList => 'Xóa khỏi danh sách';

  @override
  String get cancel => 'Hủy';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Đóng';

  @override
  String get discardTitle => 'Bỏ các thay đổi?';

  @override
  String discardBody(String name) {
    return '$name có thay đổi chưa được lưu.';
  }

  @override
  String get discard => 'Bỏ';

  @override
  String overwriteTitle(String name) {
    return 'Ghi đè $name?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'Sẽ bị xóa khỏi tệp: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'Sẽ được lưu ở dạng đơn giản hóa: $items';
  }

  @override
  String get overwriteUnreadable =>
      'Một số phần của tệp này không đọc được và sẽ bị mất.';

  @override
  String dgnUnsaved(String items) {
    return 'Các thay đổi không thể lưu dưới dạng DGN: $items';
  }

  @override
  String get dgnCheckFile =>
      'Lưu dưới dạng DGN là tính năng mới. Hãy kiểm tra tệp đã lưu trong MicroStation trước khi sử dụng chính thức.';

  @override
  String get saveCopy => 'Lưu bản sao…';

  @override
  String get overwrite => 'Ghi đè';

  @override
  String get untitled => 'Chưa đặt tên';

  @override
  String get drawing => 'Bản vẽ';

  @override
  String get dxfFileType => 'Bản vẽ DXF';

  @override
  String get dgnFileType => 'Bản vẽ DGN';

  @override
  String get drawingsFileType => 'Bản vẽ';

  @override
  String couldNotSave(String name, String error) {
    return 'Không thể lưu $name: $error';
  }

  @override
  String saved(String name) {
    return 'Đã lưu $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'Không thể mở trình chọn tệp: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return 'Không thể đọc $name. Tệp có thể đã bị di chuyển hoặc xóa.';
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
          'Không đọc được một phần bản vẽ này ($countString lỗi). Xem thông tin bản vẽ.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'Không phải tệp DWG, DXF, DGN, STEP, IGES, SAT hoặc PDF';

  @override
  String couldNotRead(String name, String error) {
    return 'Không thể đọc $name: $error';
  }

  @override
  String opening(String name) {
    return 'Đang mở $name…';
  }

  @override
  String get dropToOpen =>
      'Thả tệp DWG, DXF, DGN, STEP, IGES, SAT hoặc PDF để mở';

  @override
  String get info => 'Thông tin';

  @override
  String get dismiss => 'Đóng';

  @override
  String repeatCommand(String command) {
    return 'Lặp lại $command';
  }

  @override
  String get undo => 'Hoàn tác';

  @override
  String undoNamed(String label) {
    return 'Hoàn tác $label';
  }

  @override
  String get redo => 'Làm lại';

  @override
  String redoNamed(String label) {
    return 'Làm lại $label';
  }

  @override
  String get deselectAll => 'Bỏ chọn tất cả';

  @override
  String get selectAll => 'Chọn tất cả';

  @override
  String get undoPaste => 'Dán';

  @override
  String get propertiesTab => 'Thuộc tính';

  @override
  String get layersTab => 'Lớp';

  @override
  String get zoomOut => 'Thu nhỏ (−)';

  @override
  String get zoomIn => 'Phóng to (+)';

  @override
  String get zoomExtentsHome => 'Thu phóng toàn bộ (Home)';

  @override
  String get zoomExtents => 'Thu phóng toàn bộ';

  @override
  String get zoomSelection => 'Thu phóng theo vùng chọn';

  @override
  String get propertiesAndLayers => 'Thuộc tính và lớp';

  @override
  String get fileMenu => 'Tệp';

  @override
  String get openFile => 'Mở…';

  @override
  String get save => 'Lưu';

  @override
  String get saveAsDxf => 'Lưu dưới dạng DXF…';

  @override
  String get saveAsDgn => 'Lưu dưới dạng DGN…';

  @override
  String get addShxFonts => 'Thêm phông chữ…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thêm $countString phông chữ',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'Không có tệp nào là phông chữ';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get languageSystem => 'Mặc định hệ thống';

  @override
  String get toolSelect => 'Chọn';

  @override
  String get toolPan => 'Di chuyển khung nhìn';

  @override
  String get toolZoomWindow => 'Thu phóng theo khung (Z)';

  @override
  String get toolMeasure => 'Đo (DI)';

  @override
  String get showLineweights => 'Hiện độ dày nét';

  @override
  String get darkBackground => 'Nền tối';

  @override
  String get backgroundColors => 'Màu nền';

  @override
  String get colorTypedHint =>
      'Chọn một màu hoặc nhập màu, như #F5F0E1 hoặc 245,240,225. Bản vẽ và bản in không đổi.';

  @override
  String get colorBlack => 'Đen';

  @override
  String get colorCream => 'Kem';

  @override
  String get displayMenu => 'Hiển thị';

  @override
  String get drawingInfo => 'Thông tin bản vẽ';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Thông tin bản vẽ ($countString thông báo từ trình đọc)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'Vẽ và hiệu chỉnh';

  @override
  String get paletteDraw => 'Vẽ';

  @override
  String get paletteModify => 'Hiệu chỉnh';

  @override
  String get hintDragZoomBox => 'Kéo một khung để phóng to vùng đó';

  @override
  String get hintMeasureFirstClick => 'Nhấp điểm đầu tiên · bắt vào đỉnh';

  @override
  String get hintMeasureFirstTap => 'Chạm điểm đầu tiên · bắt vào đỉnh';

  @override
  String get hintMeasureSecondClick => 'Nhấp điểm thứ hai';

  @override
  String get hintMeasureSecondTap => 'Chạm điểm thứ hai';

  @override
  String get doneEsc => 'Xong (Esc)';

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
      other: '$visibleString/$totalString lớp',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Đã chọn $countString';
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
  String get statusGridTooltip => 'Hiển thị lưới (F7)';

  @override
  String get statusSnapTooltip => 'Bắt điểm lưới (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'Truy bắt cực, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'Bắt điểm đối tượng (F3)';

  @override
  String get statusOrthoTooltip => 'Chế độ trực giao (F8)';

  @override
  String get typeACommand => 'Nhập lệnh';

  @override
  String get typeAValue => 'Nhập giá trị';

  @override
  String get valueHint => 'Giá trị, x,y hoặc @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'Định dạng';

  @override
  String get infoVersion => 'Phiên bản';

  @override
  String get infoUnits => 'Đơn vị';

  @override
  String get infoModelEntities => 'Đối tượng trong Model';

  @override
  String get infoLayers => 'Lớp';

  @override
  String get infoBlocks => 'Khối';

  @override
  String get infoLayouts => 'Layout';

  @override
  String get infoNone => 'Không có';

  @override
  String get unitsNotSet => 'Chưa đặt';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'Inch',
      'feet': 'Feet',
      'miles': 'Dặm',
      'millimeters': 'Milimét',
      'centimeters': 'Centimét',
      'meters': 'Mét',
      'kilometers': 'Kilômét',
      'other': 'Không đơn vị',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'Đọc không có lỗi.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Thông báo từ trình đọc ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…và $countString thông báo khác';
  }

  @override
  String get noSelection => 'Chưa chọn gì';

  @override
  String get currentLayer => 'Lớp hiện hành';

  @override
  String get selectionHelp =>
      'Chọn đối tượng để xem và thay đổi thuộc tính. Nhấp để chọn, kéo từ trái sang phải để chọn bằng cửa sổ hoặc từ phải sang trái để chọn cắt.';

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

    return 'Tất cả ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'Chung';

  @override
  String get sectionGeometry => 'Hình học';

  @override
  String get sectionAttributes => 'Thuộc tính khối';

  @override
  String get propLayer => 'Lớp';

  @override
  String get propColor => 'Màu';

  @override
  String get propLinetype => 'Kiểu đường';

  @override
  String get propLineweight => 'Độ dày nét';

  @override
  String get varies => '*KHÁC NHAU*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => 'X đầu';

  @override
  String get propStartY => 'Y đầu';

  @override
  String get propEndX => 'X cuối';

  @override
  String get propEndY => 'Y cuối';

  @override
  String get propLength => 'Chiều dài';

  @override
  String get propAngle => 'Góc';

  @override
  String get propCenterX => 'X tâm';

  @override
  String get propCenterY => 'Y tâm';

  @override
  String get propRadius => 'Bán kính';

  @override
  String get propDiameter => 'Đường kính';

  @override
  String get propCircumference => 'Chu vi';

  @override
  String get propArea => 'Diện tích';

  @override
  String get propStartAngle => 'Góc đầu';

  @override
  String get propEndAngle => 'Góc cuối';

  @override
  String get propArcLength => 'Chiều dài cung';

  @override
  String get propVertices => 'Số đỉnh';

  @override
  String get propClosed => 'Kín';

  @override
  String get propGlobalWidth => 'Độ rộng chung';

  @override
  String get propContents => 'Nội dung';

  @override
  String get propHeight => 'Chiều cao';

  @override
  String get propRotation => 'Góc xoay';

  @override
  String get propPosition => 'Vị trí';

  @override
  String get propName => 'Tên';

  @override
  String get propScale => 'Tỷ lệ';

  @override
  String get propScaleX => 'Tỷ lệ X';

  @override
  String get propScaleY => 'Tỷ lệ Y';

  @override
  String get propAttribute => 'Thuộc tính khối';

  @override
  String get propTag => 'Thẻ';

  @override
  String get propPrompt => 'Câu hỏi';

  @override
  String get propDefault => 'Mặc định';

  @override
  String get propInvisible => 'Ẩn';

  @override
  String get propConstant => 'Cố định';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'Giới hạn nhỏ nhất';

  @override
  String get propExtentsMax => 'Giới hạn lớn nhất';

  @override
  String get editText => 'Sửa văn bản';

  @override
  String get editAttributes => 'Sửa thuộc tính khối';

  @override
  String get editDefinition => 'Sửa định nghĩa thuộc tính khối';

  @override
  String hintEditingBlock(String name) {
    return 'Đang sửa khối $name. Thay đổi hiện ở mọi nơi khối được đặt.';
  }

  @override
  String get closeBlock => 'Đóng khối';

  @override
  String get attributesNeedBlock => 'Hãy chọn trước một khối có thuộc tính.';

  @override
  String get editNeedsText => 'Hãy chọn trước một văn bản.';

  @override
  String get cut => 'Cắt';

  @override
  String get sheetMetal => 'Kim loại tấm';

  @override
  String get sheetNeedsOutline =>
      'Trước tiên hãy chọn một đường bao kín. Các hình kín bên trong sẽ thành lỗ.';

  @override
  String get sheetPart => 'Chi tiết';

  @override
  String get sheetThickness => 'Độ dày';

  @override
  String get sheetBendRadius => 'Bán kính uốn';

  @override
  String get sheetKFactor => 'Hệ số K';

  @override
  String get sheetAddFlange => 'Thêm mép gấp';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Mép gấp $numberString';
  }

  @override
  String get sheetDirection => 'Hướng';

  @override
  String get sheetUp => 'Lên';

  @override
  String get sheetDown => 'Xuống';

  @override
  String get sheetBendOutside => 'Uốn bên ngoài';

  @override
  String get sheetMaterialOutside => 'Vật liệu bên ngoài';

  @override
  String get sheetMaterialInside => 'Vật liệu bên trong';

  @override
  String get sheetStartInset => 'Khoảng lùi đầu';

  @override
  String get sheetEndInset => 'Khoảng lùi cuối';

  @override
  String get sheetRelief => 'Rãnh thoát uốn';

  @override
  String get sheetReliefNone => 'Không';

  @override
  String get sheetReliefRectangular => 'Chữ nhật';

  @override
  String get sheetReliefRound => 'Bo tròn';

  @override
  String get sheetUnbend => 'Duỗi phẳng';

  @override
  String get sheetFlat => 'Phẳng';

  @override
  String get sheetFolded => 'Đã gấp';

  @override
  String get sheetFlatPattern => 'Hình trải phẳng';

  @override
  String get sheetFlatSize => 'Kích thước';

  @override
  String get sheetBendTable => 'Bảng uốn';

  @override
  String get sheetAllowance => 'Lượng dư uốn';

  @override
  String get sheetDeduction => 'Lượng trừ uốn';

  @override
  String get sheetProblemOverlap =>
      'Các mép gấp chồng lên nhau trên hình trải phẳng.';

  @override
  String get sheetProblemHoleOutside => 'Một lỗ vượt ra ngoài cạnh.';

  @override
  String get sheetProblemHoleNearBend =>
      'Một lỗ quá gần đường uốn nên sẽ bị biến dạng.';

  @override
  String get sheetSquared =>
      'Các thành của chi tiết này gặp nhau bằng vết cắt xiên qua chiều dày tấm. Ở đây chúng được cắt vuông góc, rộng bằng mặt trong.';

  @override
  String sheetCantMake(String reason) {
    return 'Không thể chế tạo: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'Trên';

  @override
  String get sheetViewFront => 'Trước';

  @override
  String get sheetViewRight => 'Phải';

  @override
  String get sheetOpenPart => 'Mở chi tiết…';

  @override
  String get sheetPlaceFlat => 'Đặt hình trải phẳng vào bản vẽ';

  @override
  String get sheetExportStl => 'Xuất chi tiết đã gấp (STL)…';

  @override
  String get sheetPartFileType => 'Chi tiết kim loại tấm';

  @override
  String get exportPdf => 'Xuất thành PDF…';

  @override
  String get print => 'In…';

  @override
  String get exportPdfTitle => 'Xuất thành PDF';

  @override
  String get printTitle => 'In';

  @override
  String get exportButton => 'Xuất';

  @override
  String get printPreview => 'Xem trước';

  @override
  String get pdfSheets => 'Trang bản vẽ';

  @override
  String get pdfPaper => 'Khổ giấy';

  @override
  String get pdfPaperFromDrawing => 'Theo bản vẽ';

  @override
  String get pdfPaperFit => 'Bản vẽ được chỉnh tỷ lệ cho vừa khổ giấy.';

  @override
  String get pdfColors => 'Màu';

  @override
  String get pdfColorsDrawn => 'Như trong bản vẽ';

  @override
  String get pdfColorsGray => 'Thang độ xám';

  @override
  String get pdfColorsBlack => 'Toàn màu đen';

  @override
  String get pdfFileType => 'Tài liệu PDF';

  @override
  String get preparingPdf => 'Đang chuẩn bị PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'Không thể đưa vào các ký tự này nên chúng hiện thành ?: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'Hình ảnh bị bỏ qua: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'Không thể in: $error';
  }

  @override
  String get sheetBase => 'Tấm đế';

  @override
  String get sheetAddHem => 'Thêm viền gấp';

  @override
  String get sheetStartMiter => 'Góc vát đầu';

  @override
  String get sheetEndMiter => 'Góc vát cuối';

  @override
  String get sheetReliefWidth => 'Chiều rộng rãnh';

  @override
  String get sheetReliefDepth => 'Chiều sâu rãnh';

  @override
  String get sheetMeasure => 'Chiều dài tính từ';

  @override
  String get sheetMeasureOutside => 'Mặt ngoài';

  @override
  String get sheetMeasureTangent => 'Cuối đoạn uốn';

  @override
  String get sheetMeasureInside => 'Mặt trong';

  @override
  String get sheetBendOffset => 'Độ dịch';

  @override
  String get sheetEdgeOptions => 'Tùy chọn cạnh';

  @override
  String get sheetRadiusType => 'Loại bán kính';

  @override
  String get sheetRadiusInside => 'Trong';

  @override
  String get sheetRadiusOutside => 'Ngoài';

  @override
  String get sheetAngleType => 'Loại góc';

  @override
  String get sheetAngleBend => 'Góc uốn';

  @override
  String get sheetAngleIncluded => 'Góc giữa hai mặt';

  @override
  String get sheetBendTangent => 'Tiếp tuyến với chỗ uốn';

  @override
  String get sheetStartExtension => 'Phần mở rộng đầu';

  @override
  String get sheetEndExtension => 'Phần mở rộng cuối';

  @override
  String get sheetAsPart => 'Như chi tiết';

  @override
  String get sheetAddEdge => 'Uốn thêm cạnh khác';

  @override
  String sheetHole(int number) {
    return 'Lỗ $number';
  }

  @override
  String get sheetRoundHole => 'Lỗ tròn';

  @override
  String get sheetRectangularHole => 'Lỗ chữ nhật';

  @override
  String get sheetWidth => 'Chiều rộng';

  @override
  String get sheetStartCorner => 'Góc đầu';

  @override
  String get sheetEndCorner => 'Góc cuối';

  @override
  String get sheetCornerOpen => 'Mở';

  @override
  String get sheetCornerMeet => 'Các cạnh gặp nhau';

  @override
  String get sheetCornerCovers => 'Che mép kia';

  @override
  String get sheetCornerCovered => 'Bị mép kia che';

  @override
  String get sheetGap => 'Khe hở';

  @override
  String get sheetCloseCorners => 'Khép góc';

  @override
  String get propWidth => 'Chiều rộng';

  @override
  String get propViewLocked => 'Khóa khung nhìn';

  @override
  String get propViewOn => 'Bật';

  @override
  String get propFrozenLayers => 'Lớp bị đóng băng';

  @override
  String statusHidden(int count) {
    return '$count bị ẩn';
  }

  @override
  String get solids => 'Khối đặc';

  @override
  String get solidAdd => 'Thêm';

  @override
  String get solidBox => 'Hộp';

  @override
  String get solidWedge => 'Nêm';

  @override
  String get solidCylinder => 'Hình trụ';

  @override
  String get solidCone => 'Hình nón';

  @override
  String get solidSphere => 'Hình cầu';

  @override
  String get solidTorus => 'Hình xuyến';

  @override
  String get solidExtrusion => 'Khối đùn';

  @override
  String get solidRevolution => 'Khối xoay';

  @override
  String get solidExtrude => 'Đùn đường bao';

  @override
  String get solidRevolve => 'Xoay đường bao';

  @override
  String get solidOutlineHint =>
      'Để đùn hoặc xoay, trước tiên hãy chọn các đường bao kín trong bản vẽ. Một đoạn thẳng riêng được chọn cùng sẽ là trục xoay.';

  @override
  String get solidTopRadius => 'Bán kính trên';

  @override
  String get solidTubeRadius => 'Bán kính ống';

  @override
  String get solidVolume => 'Thể tích';

  @override
  String get solidDelete => 'Xóa khối';

  @override
  String get solidOpen => 'Mở khối đặc…';

  @override
  String get solidExportStep => 'Xuất STEP…';

  @override
  String get solidExportStl => 'Xuất STL…';

  @override
  String get solidNeedsOutline => 'Trước tiên hãy chọn một đường bao kín.';

  @override
  String get statusTrack => 'TRACK';

  @override
  String get statusTrackTooltip => 'Truy bắt theo điểm bắt đối tượng (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. Nhấp chuột phải để cài đặt';
  }

  @override
  String get viewportLeave => 'Quay lại tờ giấy';

  @override
  String get textStyles => 'Kiểu chữ';

  @override
  String get textStyle => 'Kiểu chữ';

  @override
  String get textStyleEdit => 'Sửa kiểu chữ';

  @override
  String get propFont => 'Phông chữ';

  @override
  String get fontDefault => 'Phông chữ mặc định';

  @override
  String get fontsOfComputer => 'Dùng phông chữ của máy tính này…';

  @override
  String get fontBold => 'Đậm';

  @override
  String get fontItalic => 'Nghiêng';

  @override
  String get textFixedHeight => 'Chiều cao cố định (0: hỏi)';

  @override
  String get textWidthFactor => 'Hệ số chiều rộng';

  @override
  String get textSlant => 'Độ nghiêng (°)';

  @override
  String get dimStyles => 'Kiểu kích thước';

  @override
  String get dimStyle => 'Kiểu kích thước';

  @override
  String get dimStyleAuto => 'Tự động';

  @override
  String get dimStyleNew => 'Kiểu mới';

  @override
  String get dimStyleTaken => 'Đã có kiểu mang tên đó.';

  @override
  String get dimStyleEdit => 'Sửa kiểu kích thước';

  @override
  String get dimTextHeight => 'Chiều cao chữ';

  @override
  String get dimArrowSize => 'Cỡ mũi tên';

  @override
  String get dimDecimals => 'Số chữ số thập phân';

  @override
  String get dimTrailingZeros => 'Hiện số 0 ở cuối';

  @override
  String get dimScale => 'Tỷ lệ chung';

  @override
  String get dimFactor => 'Hệ số đo';

  @override
  String get dimPrefix => 'Tiền tố';

  @override
  String get dimSuffix => 'Hậu tố';

  @override
  String get dimArrowheads => 'Đầu mũi tên';

  @override
  String get dimArrow => 'Mũi tên';

  @override
  String get dimTick => 'Gạch chéo';

  @override
  String get dimTextPlace => 'Vị trí chữ';

  @override
  String get dimTextAbove => 'Trên đường';

  @override
  String get dimTextInLine => 'Trong đường';

  @override
  String get dimTextBelow => 'Dưới đường';

  @override
  String get dimTextTurn => 'Hướng chữ';

  @override
  String get dimTextAlong => 'Dọc theo đường';

  @override
  String get dimTextLevel => 'Nằm ngang';

  @override
  String get dimLineGap => 'Khoảng cách tới đối tượng';

  @override
  String get dimLinePast => 'Phần vượt quá đường';

  @override
  String get sheetAddJog => 'Thêm bậc gấp';

  @override
  String sheetJog(int number) {
    return 'Bậc gấp $number';
  }

  @override
  String get sheetJogKeeps => 'Chi tiết giữ nguyên kích thước';

  @override
  String get sheetJogAdds => 'Cộng thêm vào chi tiết';

  @override
  String get sheetRoundStamp => 'Dập tròn';

  @override
  String get sheetRectangularStamp => 'Dập chữ nhật';

  @override
  String get sheetAddLouvre => 'Khe chớp';

  @override
  String sheetStamp(int number) {
    return 'Dập $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'Khe chớp $number';
  }

  @override
  String get sheetDepth => 'Độ sâu';

  @override
  String get sheetCornerRadius => 'Bán kính góc';

  @override
  String get sheetOpenBottom => 'Đáy hở';

  @override
  String get sheetMakeStamp => 'Chuyển thành dập nổi';

  @override
  String get sheetDeleteForm => 'Xóa';

  @override
  String get sheetProblemFormNoRoom =>
      'Một hình dập, khe chớp hoặc gân dập quá gần cạnh, đường gấp, lỗ hoặc hình khác.';

  @override
  String get paperPortrait => 'Dọc';

  @override
  String get paperLandscape => 'Ngang';

  @override
  String get solidUnion => 'Hợp';

  @override
  String get solidSubtraction => 'Trừ';

  @override
  String get solidIntersection => 'Giao';

  @override
  String get solidPickOther => 'Nhấp vào khối cần kết hợp.';

  @override
  String get solidPickTool => 'Nhấp vào khối cần trừ đi.';

  @override
  String get solidSeparate => 'Tách rời';

  @override
  String get solidPickEdges =>
      'Trước tiên hãy nhấp vào các cạnh trong khung nhìn.';

  @override
  String get solidRestoreEdges => 'Khôi phục cạnh';

  @override
  String get view3d => 'Khung nhìn 3D';

  @override
  String get backToPlan => 'Về mặt bằng';

  @override
  String get viewFrom => 'Nhìn từ';

  @override
  String get viewSouthwest => 'Trục đo tây nam';

  @override
  String get viewSoutheast => 'Trục đo đông nam';

  @override
  String get viewNortheast => 'Trục đo đông bắc';

  @override
  String get viewNorthwest => 'Trục đo tây bắc';

  @override
  String get viewBottom => 'Dưới';

  @override
  String get viewBack => 'Sau';

  @override
  String get viewLeft => 'Trái';

  @override
  String get styleWireframe => 'Khung dây';

  @override
  String get styleHidden => 'Ẩn nét khuất';

  @override
  String get styleShaded => 'Tô bóng';

  @override
  String get styleShadedWithEdges => 'Tô bóng có cạnh';

  @override
  String get importPdf => 'Nhập PDF…';

  @override
  String get importPdfAsDrawing => 'Nhập thành bản vẽ…';

  @override
  String get importPdfTitle => 'Nhập PDF';

  @override
  String get importButton => 'Nhập';

  @override
  String get importPdfPages => 'Trang';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Trang này ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Tất cả $countString trang';
  }

  @override
  String get importPdfScale => 'Tỷ lệ';

  @override
  String get importPdfScaleHelp =>
      'Tỷ lệ ghi trên tờ bản vẽ, để chiều dài đúng kích thước thật.';

  @override
  String get importPdfScaleFound => 'Tìm thấy trong PDF.';

  @override
  String get importPdfInto => 'Nhập vào';

  @override
  String get importPdfInclude => 'Bao gồm';

  @override
  String get importPdfText => 'Văn bản';

  @override
  String get importPdfFills => 'Vùng tô';

  @override
  String get importPdfPictures => 'Hình ảnh';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã nhập $countString đối tượng từ $name',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'Đây là bản quét hoặc hình ảnh nên không thể chỉnh sửa từng đường.';

  @override
  String importPdfLeftOut(String items) {
    return 'Bị bỏ qua: $items';
  }

  @override
  String importPdfNothing(String name) {
    return 'Không tìm thấy gì để nhập trong $name';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name được bảo vệ bằng mật khẩu nên không thể mở';
  }

  @override
  String picturesNotSaved(String files) {
    return 'Các hình ảnh này từ PDF không có trong tệp: $files';
  }

  @override
  String get sketch => 'Phác thảo';

  @override
  String get sketchEdit => 'Sửa phác thảo';

  @override
  String get sketchFinish => 'Hoàn tất';

  @override
  String get sketchConflict =>
      'Điều đó không thể đúng cùng với các ràng buộc và kích thước khác.';

  @override
  String get sketchNeedless =>
      'Phác thảo đã đảm bảo điều đó nên không cần thêm.';

  @override
  String get sketchHintSelect =>
      'Nhấp vào đường và điểm để ràng buộc, hoặc kéo chúng. Shift để chọn thêm.';

  @override
  String get sketchHintLine =>
      'Nhấp vào điểm đầu và điểm cuối của mỗi đường. Esc để dừng.';

  @override
  String get sketchHintRectangle => 'Nhấp vào hai góc đối diện.';

  @override
  String get sketchHintCircle => 'Nhấp vào tâm, rồi một điểm trên đường tròn.';

  @override
  String get sketchHintArc => 'Nhấp vào hai đầu cung, rồi một điểm trên cung.';

  @override
  String get sketchHintFillet => 'Nhấp vào góc giữa hai đường để bo tròn.';

  @override
  String get sketchHintDimension =>
      'Nhấp vào một đường, một đường tròn hoặc hai đối tượng, rồi vị trí đặt kích thước.';

  @override
  String get sketchCoincident => 'Trùng nhau';

  @override
  String get sketchParallel => 'Song song';

  @override
  String get sketchCollinear => 'Thẳng hàng';

  @override
  String get sketchEqual => 'Bằng nhau';

  @override
  String get sketchSymmetric => 'Đối xứng';

  @override
  String get sketchConcentric => 'Đồng tâm';

  @override
  String get sketchFixed => 'Cố định';

  @override
  String get sketchConstruction => 'Đường dựng';

  @override
  String get sketchConstraints => 'Ràng buộc';

  @override
  String get sketchPickFirst =>
      'Chọn đường, đường tròn hoặc điểm để ràng buộc.';

  @override
  String get sketchDimensions => 'Kích thước';

  @override
  String get sketchDefined => 'Đã xác định đầy đủ';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Còn $count kích thước hoặc vị trí tự do',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'Vừa với giấy';

  @override
  String get pdfScaleHelp => 'Cho mô hình. Các layout giữ tỷ lệ riêng.';

  @override
  String get pdfCutOff => 'Ở tỷ lệ này bản vẽ lớn hơn giấy nên các mép bị cắt.';

  @override
  String get pdfArea => 'Phần của mô hình';

  @override
  String get pdfAreaAll => 'Toàn bộ';

  @override
  String get pdfAreaView => 'Phần cửa sổ đang hiển thị';

  @override
  String get workshopDrawing => 'Bản vẽ chế tạo';

  @override
  String get workshopDrawingMenu => 'Tạo bản vẽ chế tạo…';

  @override
  String get workshopTitle => 'Tiêu đề';

  @override
  String get workshopNumber => 'Số bản vẽ';

  @override
  String get workshopRevision => 'Bản sửa đổi';

  @override
  String get workshopMaterial => 'Vật liệu';

  @override
  String get workshopFinish => 'Hoàn thiện bề mặt';

  @override
  String get workshopDrawnBy => 'Người vẽ';

  @override
  String get workshopDate => 'Ngày';

  @override
  String get workshopHidden => 'Nét khuất';

  @override
  String get workshopTangent => 'Đường bắt đầu uốn';

  @override
  String get workshopSection => 'Hình cắt';

  @override
  String workshopSectionName(String letters) {
    return 'Mặt cắt $letters';
  }

  @override
  String get workshopIsometric => 'Trục đo';

  @override
  String get workshopBend => 'Uốn';

  @override
  String get workshopSheet => 'Tờ';

  @override
  String get sketchHintTrim =>
      'Nhấp vào phần của đường, cung hoặc đường tròn cần cắt bỏ.';

  @override
  String get viewPerspective => 'Phối cảnh';

  @override
  String get sketchHintNew =>
      'Vẽ đường bao kín cho tấm, hoặc hình chiếu cạnh hở của chi tiết để gấp.';

  @override
  String get sheetProfile => 'Biên dạng';

  @override
  String get sheetEditProfile => 'Sửa biên dạng';

  @override
  String get sheetProfileFlip => 'Tấm ở phía bên kia đường';

  @override
  String get sheetProfileDrives => 'Biên dạng quyết định chiều dài và góc gấp.';

  @override
  String get assembly => 'Lắp ráp';

  @override
  String assemblyPart(int number) {
    return 'Chi tiết $number';
  }

  @override
  String get assemblyNoParts => 'Bản vẽ này không có chi tiết 3D nào.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chi tiết',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'Chọn';

  @override
  String get assemblyDrag => 'Kéo';

  @override
  String get assemblyFit => 'Ghép';

  @override
  String get assemblySelectHint =>
      'Nhấp vào các chi tiết để chọn. Giữ Shift để chọn thêm.';

  @override
  String get assemblyDragHint =>
      'Kéo một chi tiết để trượt nó dọc theo mặt mà bạn nắm.';

  @override
  String get assemblyFitFirst =>
      'Nhấp vào một mặt, lỗ hoặc cạnh trên chi tiết cần di chuyển.';

  @override
  String assemblyFitSecond(String part) {
    return 'Nhấp vào vị trí đích trên một chi tiết khác. $part sẽ di chuyển.';
  }

  @override
  String get assemblyRefused =>
      'Không thể thực hiện cùng với các lần ghép trước.';

  @override
  String get assemblyDistance => 'Khoảng cách ở giữa';

  @override
  String get assemblyFlip => 'Lật';

  @override
  String get assemblyNoneSelected => 'Chưa chọn chi tiết nào';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count chi tiết',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'Di chuyển';

  @override
  String get assemblyAngle => 'Góc';

  @override
  String assemblyTurn(String axis) {
    return 'Xoay quanh $axis';
  }

  @override
  String get assemblyTurned => 'Xoay';

  @override
  String get assemblyCopies => 'Bản sao theo hàng';

  @override
  String get assemblyCount => 'Số bản sao';

  @override
  String get assemblySpacing => 'Khoảng cách';

  @override
  String get assemblyCopy => 'Sao chép';

  @override
  String get assemblyCheck => 'Kiểm tra';

  @override
  String get assemblyClashes => 'Kiểm tra va chạm';

  @override
  String get assemblyNoClash => 'Không có chi tiết nào chồng lấn.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cặp chi tiết chồng lấn',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count chi tiết có khe hở trên bề mặt nên kết quả kiểm tra không chắc chắn.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'Sâu ít nhất $depth';
  }

  @override
  String get assemblyPartsList => 'Danh sách chi tiết';

  @override
  String get assemblyItem => 'STT';

  @override
  String get assemblyName => 'Tên';

  @override
  String get assemblyQuantity => 'Số lượng';

  @override
  String get assemblySize => 'Kích thước tổng thể';

  @override
  String get assemblyCopyList => 'Sao chép dạng văn bản';

  @override
  String get lasercutMenu => 'Tạo tệp cắt laser…';

  @override
  String get lasercutFile => 'Tệp cắt laser';

  @override
  String get lasercutQuantity => 'Số lượng';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bỏ qua $countString khối đặc: không được gập từ một tấm.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'Không có chi tiết kim loại tấm nào để cắt ở đây. Hãy chọn một chi tiết hoặc mở bản vẽ có chi tiết 3D.';

  @override
  String get visualStyle => 'Kiểu hiển thị';

  @override
  String get styleRealistic => 'Chân thực';

  @override
  String get styleConceptual => 'Khái niệm';

  @override
  String get styleShadesOfGray => 'Sắc xám';

  @override
  String get styleXRay => 'Tia X';

  @override
  String get styleSketchy => 'Phác thảo';

  @override
  String get styleNeedsViewport => 'Hãy chọn một khung nhìn trước.';

  @override
  String get editPart => 'Sửa chi tiết';

  @override
  String get turnOffLayer => 'Tắt';

  @override
  String get sheetNewPart => 'Chi tiết mới';

  @override
  String get sheetHistory => 'Lịch sử';

  @override
  String get sheetExport => 'Xuất';

  @override
  String get sheetClickEdge => 'Nhấp vào một cạnh của chi tiết.';

  @override
  String get sheetRename => 'Đổi tên';

  @override
  String get sheetRollBack => 'Quay lại đến đây';

  @override
  String get sheetShowWhole => 'Hiện toàn bộ chi tiết';

  @override
  String get sheetLeaveOut => 'Tạm bỏ';

  @override
  String get sheetPutBack => 'Khôi phục';

  @override
  String get sheetFeatureMenu => 'Tùy chọn';

  @override
  String get sheetOtherStep => 'Không thể thay đổi ở đây';

  @override
  String get snapNextPoint => 'Bắt điểm cho điểm tiếp theo';

  @override
  String get copyHistory => 'Sao chép lịch sử';

  @override
  String get solidFaceAdd => 'Thêm trên mặt';

  @override
  String get solidFaceCut => 'Cắt từ mặt';

  @override
  String get solidPickFace => 'Nhấp vào một mặt phẳng để vẽ phác trên đó.';

  @override
  String get solidFaceGone =>
      'Mặt dùng để vẽ phác không còn nữa, nên phần này giữ nguyên vị trí.';

  @override
  String get solidSketchHint => 'Vẽ một hoặc nhiều đường bao kín.';

  @override
  String get closeTab => 'Đóng thẻ';

  @override
  String get closeOtherTabs => 'Đóng các thẻ khác';

  @override
  String get closeTabsToRight => 'Đóng các thẻ bên phải';

  @override
  String get closeAllTabs => 'Đóng tất cả';

  @override
  String get sortTabsByName => 'Sắp xếp tab theo tên';

  @override
  String get viewAllTabs => 'Xem tất cả các thẻ';

  @override
  String get openTabs => 'Các thẻ đang mở';

  @override
  String get tabs => 'Thẻ';

  @override
  String get selectTabs => 'Chọn thẻ';

  @override
  String get searchTabs => 'Tìm kiếm thẻ';

  @override
  String get clearTabSearch => 'Xóa tìm kiếm';

  @override
  String get noMatchingTabs => 'Không có thẻ phù hợp';

  @override
  String get closeSelectedTabs => 'Đóng mục đã chọn';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString đang mở';
  }

  @override
  String get saveCopies => 'Lưu bản sao';

  @override
  String get saveChangesTitle => 'Lưu thay đổi?';

  @override
  String get dontSave => 'Không lưu';

  @override
  String get saveAll => 'Lưu tất cả';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tài liệu có các thay đổi chưa lưu.',
      one: 'Một tài liệu có các thay đổi chưa lưu.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'Hiển thị trong thư mục';

  @override
  String get couldNotShowInFolder => 'Không thể hiển thị tệp trong thư mục.';

  @override
  String get sheetAddBend => 'Thêm nếp uốn';

  @override
  String sheetBend(int number) {
    return 'Nếp uốn $number';
  }

  @override
  String get sheetFromEdge => 'Khoảng cách từ cạnh';

  @override
  String get partFinishTip => 'Đưa chi tiết vào bản vẽ và quay lại';

  @override
  String get partSaveFile => 'Lưu vào tệp chi tiết…';

  @override
  String get dockLeft => 'Gắn bên trái';

  @override
  String get dockRight => 'Gắn bên phải';

  @override
  String get dockTop => 'Gắn phía trên';

  @override
  String get dockBottom => 'Gắn phía dưới';

  @override
  String get dockFloat => 'Để nổi';

  @override
  String get dockCollapse => 'Thu gọn';

  @override
  String get dockExpand => 'Mở rộng';

  @override
  String get dockReset => 'Đặt lại bố cục bảng';

  @override
  String get panels => 'Bảng';

  @override
  String get commandLinePanel => 'Dòng lệnh';

  @override
  String get solidThroughAll => 'Xuyên suốt';

  @override
  String get assemblyFits => 'Các mối ghép';

  @override
  String get assemblyRemoveFit => 'Bỏ mối ghép';

  @override
  String get assemblyFixed => 'Cố định tại chỗ';

  @override
  String get photoTitle => 'Vẽ theo ảnh';

  @override
  String get photoSheet => 'Tờ đánh dấu';

  @override
  String get photoFile => 'Ảnh';

  @override
  String get photoStepPrint => 'In tờ đánh dấu ở đúng kích thước.';

  @override
  String get photoStepLay =>
      'Đặt chi tiết nằm phẳng giữa các ô vuông, dưới ánh sáng dịu từ mọi phía. Bóng gắt làm lệch cạnh.';

  @override
  String get photoStepTake => 'Chụp từ trên xuống, thấy đủ mọi ô vuông.';

  @override
  String get photoRulerAcross => 'Thước, ngang';

  @override
  String get photoRulerDown => 'Thước, dọc';

  @override
  String get photoRulerHelp =>
      'Máy in hiếm khi giữ đúng kích thước. Đo hai đường đã in rồi nhập số trên thước.';

  @override
  String get photoEdge => 'Độ tối của cạnh';

  @override
  String get photoRound => 'Làm tròn kích thước đến';

  @override
  String get photoLeaveOut => 'Nhấp vào một lỗ để bỏ qua nó.';

  @override
  String get photoMakePart => 'Tạo chi tiết tấm kim loại';

  @override
  String get photoPlace => 'Thêm vào bản vẽ';

  @override
  String get photoUnreadable =>
      'Không mở được ảnh này ở đây. Hãy thử JPEG hoặc PNG.';

  @override
  String get photoNoSheet =>
      'Không tìm thấy tờ đánh dấu. Ít nhất bốn ô vuông phải rõ nét và thấy trọn vẹn.';

  @override
  String get photoNotFlat =>
      'Các ô vuông không khớp nhau. Trải phẳng tờ giấy rồi chụp lại.';

  @override
  String get photoNoPart =>
      'Không tìm thấy chi tiết trên tờ giấy. Hãy đổi độ tối của cạnh.';

  @override
  String get photoCutOff =>
      'Chi tiết đè lên các ô vuông. Dùng tờ lớn hơn hoặc dời chi tiết vào giữa.';

  @override
  String sheetCut(int number) {
    return 'Vết cắt $number';
  }

  @override
  String get scanOpen => 'Mở';

  @override
  String get scanUnits => 'Đơn vị trong tệp';

  @override
  String get scanUp => 'Hướng lên';

  @override
  String scanSize(String size) {
    return 'Kích thước: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString điểm',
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
      other: '$countString tam giác',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Có quá nhiều điểm nên chỉ hiển thị 1 trong $countString.';
  }

  @override
  String get scanCompressed =>
      'Không mở được bản quét LAZ nén. Hãy xuất bản quét dưới dạng LAS.';

  @override
  String get scanEmpty => 'Tệp không có điểm nào.';

  @override
  String get scanUnreadable =>
      'Tệp bị hỏng hoặc không phải loại bản quét mà DartCAD biết.';

  @override
  String scanKeepBeside(String files) {
    return 'Giữ bản quét này trong cùng thư mục với bản vẽ: $files';
  }

  @override
  String get ribbonHome => 'Trang chủ';

  @override
  String get ribbonInsert => 'Chèn';

  @override
  String get ribbonAnnotate => 'Chú thích';

  @override
  String get ribbonView => 'Xem';

  @override
  String get ribbonOutput => 'Xuất';

  @override
  String get ribbonLayout => 'Layout';

  @override
  String get ribbonBlock => 'Trình sửa khối';

  @override
  String get ribbonCollapse => 'Thu gọn ribbon';

  @override
  String get ribbonExpand => 'Mở rộng ribbon';

  @override
  String get ribbonSelection => 'Lựa chọn';

  @override
  String get ribbonUtilities => 'Tiện ích';

  @override
  String get ribbonClipboard => 'Bảng tạm';

  @override
  String get ribbonMarkup => 'Đánh dấu';

  @override
  String get ribbonCombine => 'Kết hợp';

  @override
  String get ribbonEdges => 'Cạnh';

  @override
  String get ribbonNavigate => 'Điều hướng';

  @override
  String get ribbonViews2d => 'Hình chiếu 2D';

  @override
  String get ribbonViewports => 'Khung nhìn';

  @override
  String get toolPolarArray => 'Mảng tròn';

  @override
  String get toolDimLinear => 'Thẳng';

  @override
  String get toolDimAligned => 'Căn theo điểm';

  @override
  String get toolDimOrdinate => 'Tọa độ điểm';

  @override
  String get toolDimContinue => 'Nối tiếp';

  @override
  String get toolDimBaseline => 'Đường gốc';

  @override
  String get toolLayerIsolate => 'Cô lập lớp';

  @override
  String get toolLayerRestore => 'Khôi phục lớp';

  @override
  String get toolLayerOff => 'Tắt lớp';

  @override
  String get toolCopyClip => 'Sao chép vào bảng tạm';

  @override
  String get toolList => 'Liệt kê';

  @override
  String get toolCoordinates => 'Tọa độ';

  @override
  String get toolCalculator => 'Máy tính';

  @override
  String get toolFind => 'Tìm';

  @override
  String get toolNewLayout => 'Layout mới';

  @override
  String get toolModelSpace => 'Mô hình trong khung nhìn';

  @override
  String get toolFilletEdge => 'Bo góc cạnh';

  @override
  String get toolChamferEdge => 'Vát góc cạnh';

  @override
  String get ribbonBends => 'Nếp gấp';

  @override
  String get ribbonCutouts => 'Lỗ và dập';

  @override
  String get ribbonCustomize => 'Tùy chỉnh ribbon';

  @override
  String get ribbonCustomizeHint =>
      'Kéo công cụ và nhóm đến nơi bạn muốn, hoặc nhấp đúp vào công cụ để thêm.';

  @override
  String get ribbonFindTool => 'Tìm công cụ';

  @override
  String get ribbonAdd => 'Thêm vào ribbon';

  @override
  String get ribbonRemove => 'Xóa khỏi ribbon';

  @override
  String get ribbonLarge => 'Nút lớn';

  @override
  String get ribbonMoveUp => 'Chuyển lên';

  @override
  String get ribbonMoveDown => 'Chuyển xuống';

  @override
  String get ribbonNewTab => 'Thẻ mới';

  @override
  String get ribbonNewGroup => 'Nhóm mới';

  @override
  String get ribbonShowTab => 'Hiện thẻ này';

  @override
  String get ribbonHideTab => 'Ẩn thẻ này';

  @override
  String get ribbonReset => 'Đặt lại mặc định';

  @override
  String get theme => 'Giao diện';

  @override
  String get themeLight => 'Sáng';

  @override
  String get themeDark => 'Tối';

  @override
  String get sheetAddBead => 'Gân dập';

  @override
  String sheetBead(int number) {
    return 'Gân dập $number';
  }

  @override
  String get sheetSection => 'Mặt cắt ngang';

  @override
  String get sheetSectionRound => 'Tròn';

  @override
  String get sheetSectionFlat => 'Đáy phẳng';

  @override
  String get sheetSectionV => 'Hình chữ V';

  @override
  String get moveToNewWindow => 'Chuyển sang cửa sổ mới';

  @override
  String get newWindow => 'Cửa sổ mới';

  @override
  String get newView => 'Khung nhìn mới của bản vẽ này';

  @override
  String partEditing(String name) {
    return 'Đang chỉnh sửa $name';
  }

  @override
  String get paperTitle => 'Vẽ theo bản giấy';

  @override
  String get paperStepTake =>
      'Mở một bản quét, hoặc ảnh chụp từ trên xuống thấy đủ bốn góc giấy.';

  @override
  String get paperStepSize =>
      'Chọn khổ giấy, hoặc nhập chiều dài thật của một đường.';

  @override
  String get paperOther => 'Khác';

  @override
  String get paperCorners => 'Di chuyển góc';

  @override
  String get paperUseCorners => 'Dùng các góc này';

  @override
  String get paperCornersHelp =>
      'Kéo mỗi núm đến gần một góc giấy. Sau đó nó khớp vào mép giấy.';

  @override
  String get paperSmooth => 'Làm mượt đường run';

  @override
  String get paperLetters => 'Giữ chữ';

  @override
  String get paperLength => 'Chiều dài';

  @override
  String get paperDiameter => 'Đường kính';

  @override
  String get paperRadius => 'Bán kính';

  @override
  String get paperSizeHelp =>
      'Nhấp vào một đường và nhập chiều dài thật để đặt tỷ lệ.';

  @override
  String get paperNoLines =>
      'Không tìm thấy đường nào. Hãy đổi độ tối của cạnh.';

  @override
  String get sheetAddStiffener => 'Gân tăng cứng';

  @override
  String sheetStiffener(int number) {
    return 'Gân tăng cứng $number';
  }

  @override
  String get sheetAlongBend => 'Khoảng cách dọc đường gấp';

  @override
  String get sheetStiffenerLength => 'Chiều dài mỗi cạnh';

  @override
  String get ribbonModify3d => 'Sửa đổi 3D';

  @override
  String get ribbonRotateAxis => 'Xoay quanh đường thẳng';

  @override
  String get namedSizes => 'Kích thước có tên';

  @override
  String get namedSizesHint =>
      'Kích thước có thể là số, tên hoặc công thức, chẳng hạn width / 2 - 1.5. Thay đổi ở đây và mọi thứ dùng nó sẽ thay đổi theo.';

  @override
  String get namedSizesFormula => 'Kích thước hoặc công thức';

  @override
  String get namedSizesValue => 'Giá trị';

  @override
  String get sheetBendRule => 'Trải phẳng theo';

  @override
  String get sheetOtherBends => 'Đường gấp khác';

  @override
  String sheetEditBendTable(int count) {
    return 'Sửa bảng gấp ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'Đường gấp không có trong bảng: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'Các đường gấp đã đo cho từng độ dày, bán kính trong và góc. Bán kính và góc ở giữa được tính ra.';

  @override
  String get importCsv => 'Nhập CSV…';

  @override
  String get exportCsv => 'Xuất CSV…';

  @override
  String get sheetBendTableColumns =>
      'Dòng đầu phải nêu tên các cột: Thickness, Radius, Angle và K-factor, Allowance hoặc Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return 'Dòng $line không phải là đường gấp.';
  }

  @override
  String get history3d => 'Chi tiết và lịch sử';

  @override
  String get historyFilterHint => 'Lọc chi tiết và bước';

  @override
  String get historyNone => 'Bản vẽ này không có chi tiết 3D.';

  @override
  String get historyNoMatch => 'Không có chi tiết hoặc bước nào khớp.';

  @override
  String get historyEditPart => 'Sửa chi tiết';

  @override
  String get historyHide => 'Ẩn';

  @override
  String get historyShow => 'Hiện';

  @override
  String get scanAdd => 'Thêm bản quét 3D';

  @override
  String get scanFileType => 'Bản quét 3D';

  @override
  String get ribbonScans => 'Bản quét 3D';

  @override
  String get agents => 'Tác nhân AI (MCP)';

  @override
  String get agentsAllow => 'Cho phép tác nhân trên máy tính này dùng DartCAD';

  @override
  String get agentsAbout =>
      'Chỉ các chương trình trên máy tính này có khóa mới kết nối được. DartCAD hỏi bạn trước khi tác nhân thay thế một tệp.';

  @override
  String get agentsConnect =>
      'Để kết nối Claude Code, hãy chạy lệnh này một lần trong terminal:';

  @override
  String get agentsCopy => 'Sao chép lệnh';

  @override
  String get agentsNewKey => 'Khóa mới';

  @override
  String agentsFailed(String error) {
    return 'Tác nhân không thể kết nối: $error';
  }

  @override
  String get agentsReplaceTitle => 'Cho phép tác nhân thay thế tệp này?';

  @override
  String agentsReplaceBody(String path) {
    return 'Một tác nhân muốn lưu đè lên $path. Nội dung hiện tại của tệp sẽ bị mất.';
  }

  @override
  String get viewportOtherView => 'Hướng nhìn khác';

  @override
  String get viewportCurrentView => 'Hướng nhìn 3D hiện tại';

  @override
  String get viewportsFilter => 'Tìm khung nhìn';

  @override
  String get viewportsNone => 'Bố cục này chưa có khung nhìn nào.';

  @override
  String get viewportsNoMatch => 'Không có khung nhìn nào khớp.';

  @override
  String get viewportsOnLayout => 'Mở một bố cục để xem các khung nhìn của nó.';

  @override
  String get viewportShowAll => 'Hiện toàn bộ mô hình';

  @override
  String get viewportWorkInside => 'Làm việc bên trong';

  @override
  String get solidSlant => 'Độ nghiêng';

  @override
  String get solidSlantDirection => 'Hướng nghiêng';

  @override
  String get solidSmooth => 'Mặt bên trơn';

  @override
  String get solidSquareStart => 'Vuông góc ở đáy';

  @override
  String get solidSquareEnd => 'Vuông góc ở đỉnh';

  @override
  String get stepAdd => 'Thêm tệp STEP/IGES/SAT';

  @override
  String get stepFileType => 'Tệp STEP/IGES/SAT';

  @override
  String get blockNameTaken => 'Đã có khối mang tên đó.';

  @override
  String get blocksFilter => 'Tìm khối';

  @override
  String get blocksNoMatch => 'Không có khối nào khớp.';

  @override
  String get blockOptions => 'Tùy chọn khối';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Được đặt $count lần trong bản vẽ',
      zero: 'Không dùng trong bản vẽ',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'Góc mỗi lần uốn ở cung tròn (°)';

  @override
  String get sheetShellSeam => 'Hướng của mối nối (°)';

  @override
  String get sheetShellOutside => 'Đường bao là mặt ngoài';

  @override
  String get linksTitle => 'Tham chiếu ngoài';

  @override
  String get linksReload => 'Tải lại tất cả';

  @override
  String get linkOpen => 'Mở tệp';

  @override
  String get linkFind => 'Tìm tệp…';

  @override
  String get linkBind => 'Đưa vào bản vẽ này';

  @override
  String get linkChanged => 'Tệp đã thay đổi';

  @override
  String get linkMissing => 'Không tìm thấy tệp';

  @override
  String get linkOutside => 'Trong thư mục chưa từng mở: hãy dùng Tìm tệp';

  @override
  String get linkUnreadable => 'Không đọc được tệp';

  @override
  String linksChanged(String names) {
    return 'Tệp đã thay đổi: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'Đã tải lại: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'Tệp tham chiếu chưa tải: $names';
  }

  @override
  String get linksShow => 'Hiện';

  @override
  String get linkSelf => 'Bản vẽ không thể hiển thị chính nó.';

  @override
  String get chamferBy => 'Kích thước theo';

  @override
  String get chamferEqual => 'Khoảng cách bằng nhau';

  @override
  String get chamferTwo => 'Hai khoảng cách';

  @override
  String get chamferAngle => 'Khoảng cách và góc';

  @override
  String get chamferSwap => 'Đổi bên';

  @override
  String get chamferSecond => 'Khoảng cách thứ hai';

  @override
  String get toolThread => 'Ren';

  @override
  String get threadSize => 'Cỡ ren';

  @override
  String get threadPitch => 'Bước ren';

  @override
  String get threadWhole => 'Toàn bộ chiều dài';

  @override
  String get threadRemove => 'Bỏ ren';

  @override
  String get devTools => 'Công cụ cho nhà phát triển';

  @override
  String sheetBody(int number) {
    return 'Khối ghép $number';
  }

  @override
  String get threadNone => 'Không có';

  @override
  String get solidPulled => 'Mặt kéo ra';

  @override
  String get solidPushed => 'Mặt đẩy vào';

  @override
  String get cutViewOff => 'Ngừng cắt mở';

  @override
  String get shellRemove => 'Lấp đầy lại';

  @override
  String get propDensity => 'KL riêng (g/cm³)';

  @override
  String get propWeight => 'Khối lượng (kg)';

  @override
  String get crashTitle => 'DartCAD đã dừng đột ngột lần trước';

  @override
  String get crashQuestion =>
      'Gửi báo cáo này để giúp khắc phục sự cố? Chỉ những thông tin dưới đây sẽ được gửi.';

  @override
  String get crashSend => 'Gửi';

  @override
  String get crashDecline => 'Không gửi';

  @override
  String get crashSent => 'Đã gửi báo cáo sự cố';

  @override
  String get crashFailure =>
      'Không gửi được báo cáo. Hãy kiểm tra kết nối rồi thử lại.';

  @override
  String get privacyPolicy => 'Chính sách quyền riêng tư';

  @override
  String get crashWebTitle => 'Đã xảy ra lỗi trong lần dùng DartCAD trước';

  @override
  String get saveAsDwg => 'Lưu dưới dạng DWG…';

  @override
  String get dwgCheckFile =>
      'Lưu dưới dạng DWG là tính năng mới. Hãy kiểm tra bản sao trong chương trình CAD đích trước khi sử dụng.';

  @override
  String get dwgInUse => 'Tệp này đang mở';

  @override
  String get dwgChooseAnother => 'Chọn tên khác';

  @override
  String get dwgTransparency => 'Đối tượng và lớp sẽ mất độ trong suốt';

  @override
  String get dwgClip => 'Đường bao cắt';

  @override
  String get dwgLinks => 'Liên kết giữa các đối tượng';

  @override
  String get dwgPartEdits =>
      'Bản sao sẽ không chứa tất cả thay đổi của chi tiết.';

  @override
  String get dwgOtherData =>
      'Dữ liệu do chương trình khác lưu mà DartCAD không hiển thị';

  @override
  String get dwgCopyTitle => 'Lưu bản sao DWG?';

  @override
  String get dwgNearestColor =>
      'Màu được đổi thành màu gần nhất trong 255 màu chuẩn';

  @override
  String get dwgRenamed => 'Mục được đổi tên';

  @override
  String get dwgViewportLayers => 'Thiết lập lớp của khung nhìn';

  @override
  String get dwgSolidEdges => 'Khối 3D chỉ giữ lại các cạnh';

  @override
  String get dwgSolidFaces => 'Các mặt của khối 3D';

  @override
  String dwgCheckLinks(String names) {
    return 'Không thể xác minh các đường dẫn tham chiếu này trong bản sao\n$names';
  }
}
