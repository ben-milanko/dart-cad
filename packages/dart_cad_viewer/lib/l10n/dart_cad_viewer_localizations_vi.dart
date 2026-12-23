// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class DartCadViewerLocalizationsVi extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get cancel => 'Hủy';

  @override
  String get create => 'Tạo';

  @override
  String get clear => 'Xóa';

  @override
  String get layersTitle => 'Lớp';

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
  String get newLayer => 'Lớp mới';

  @override
  String get layersShowAll => 'Tất cả';

  @override
  String get layersShowNone => 'Không';

  @override
  String get layersFilterHint => 'Lọc lớp';

  @override
  String get noLayers => 'Không có lớp';

  @override
  String get noLayersMatch => 'Không có lớp nào khớp';

  @override
  String get layerNameLabel => 'Tên';

  @override
  String get layerNameEmpty => 'Nhập tên';

  @override
  String get layerNameTaken => 'Đã có lớp mang tên này';

  @override
  String get currentLayerTooltip =>
      'Lớp hiện hành: đối tượng mới được đặt ở đây';

  @override
  String get lockedLayerTooltip => 'Đã khóa: không thể chọn';

  @override
  String get showOnlyThisLayer => 'Chỉ hiện lớp này';

  @override
  String get makeLayerCurrent => 'Đặt làm hiện hành';

  @override
  String get lockLayer => 'Khóa';

  @override
  String get unlockLayer => 'Mở khóa';

  @override
  String get layerColor => 'Màu';

  @override
  String get layerOptions => 'Tùy chọn lớp';

  @override
  String get undoLayerColor => 'Màu lớp';

  @override
  String get undoLockLayer => 'Khóa lớp';

  @override
  String get undoUnlockLayer => 'Mở khóa lớp';

  @override
  String get freezeLayer => 'Đóng băng';

  @override
  String get thawLayer => 'Bỏ đóng băng';

  @override
  String get renameLayer => 'Đổi tên';

  @override
  String get deleteLayer => 'Xóa';

  @override
  String get deleteLayerBlocked =>
      'Không thể xóa lớp 0, lớp hiện hành và các lớp đang dùng';

  @override
  String get frozenLayerTooltip =>
      'Đã đóng băng: bị ẩn cùng các khối đặt trên lớp';

  @override
  String get undoFreezeLayer => 'Đóng băng lớp';

  @override
  String get undoThawLayer => 'Bỏ đóng băng lớp';

  @override
  String get undoRenameLayer => 'Đổi tên lớp';

  @override
  String get undoDeleteLayer => 'Xóa lớp';

  @override
  String get undoLayerVisibility => 'Hiển thị lớp';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => 'Đỏ';

  @override
  String get colorYellow => 'Vàng';

  @override
  String get colorGreen => 'Xanh lá';

  @override
  String get colorCyan => 'Lục lam';

  @override
  String get colorBlue => 'Xanh dương';

  @override
  String get colorMagenta => 'Đỏ tươi';

  @override
  String get colorWhite => 'Trắng';

  @override
  String get colorGray => 'Xám';

  @override
  String get colorLightGray => 'Xám nhạt';

  @override
  String get linetypeContinuous => 'Liền';

  @override
  String get lineweightDefault => 'Mặc định';

  @override
  String get modelSpace => 'Model';

  @override
  String blockSpace(String name) {
    return 'Khối: $name';
  }

  @override
  String get formatUnknown => 'Không rõ';

  @override
  String get osnapEndpoint => 'Điểm cuối';

  @override
  String get osnapMidpoint => 'Trung điểm';

  @override
  String get osnapCenter => 'Tâm';

  @override
  String get osnapQuadrant => 'Góc phần tư';

  @override
  String get osnapNode => 'Nút';

  @override
  String get osnapInsertion => 'Điểm chèn';

  @override
  String get osnapIntersection => 'Giao điểm';

  @override
  String get osnapPerpendicular => 'Vuông góc';

  @override
  String get osnapNearest => 'Gần nhất';

  @override
  String polarReadout(String angle) {
    return 'Cực $angle°';
  }

  @override
  String get entityLine => 'Đường thẳng';

  @override
  String get entityPoint => 'Điểm';

  @override
  String get entityCircle => 'Đường tròn';

  @override
  String get entityArc => 'Cung tròn';

  @override
  String get entityEllipse => 'Elip';

  @override
  String get entityPolyline => 'Đa tuyến';

  @override
  String get entity3dPolyline => 'Đa tuyến 3D';

  @override
  String get entitySolid => 'Solid';

  @override
  String get entity3dFace => 'Mặt 3D';

  @override
  String get entitySpline => 'Spline';

  @override
  String get entityText => 'Văn bản';

  @override
  String get entityMText => 'MText';

  @override
  String get entityDimension => 'Kích thước';

  @override
  String get entityBlockReference => 'Tham chiếu khối';

  @override
  String get entityViewport => 'Khung nhìn';

  @override
  String get entityHatch => 'Mặt cắt';

  @override
  String get entityLeader => 'Đường dẫn chú thích';

  @override
  String get entityImage => 'Hình ảnh';

  @override
  String get entityWipeout => 'Vùng che';

  @override
  String get entityMultiline => 'Đa tuyến song song';

  @override
  String get entityConstructionLine => 'Đường dựng hình';

  @override
  String get entityRay => 'Tia';

  @override
  String get entityTolerance => 'Dung sai';

  @override
  String get entityAttributeDefinition => 'Định nghĩa thuộc tính khối';

  @override
  String get commandLine => 'Đường thẳng';

  @override
  String get commandPolyline => 'Đa tuyến';

  @override
  String get commandCircle => 'Đường tròn';

  @override
  String get commandArc => 'Cung tròn';

  @override
  String get commandRectangle => 'Hình chữ nhật';

  @override
  String get commandText => 'Văn bản';

  @override
  String get commandAttribute => 'Thuộc tính khối';

  @override
  String get commandBlock => 'Khối';

  @override
  String get commandInsert => 'Chèn khối';

  @override
  String get commandEditBlock => 'Sửa khối';

  @override
  String get commandUpdateAttributes => 'Cập nhật thuộc tính khối';

  @override
  String get commandPoint => 'Điểm';

  @override
  String get commandPolygon => 'Đa giác';

  @override
  String get commandDimension => 'Kích thước';

  @override
  String get commandHatch => 'Tô mặt cắt';

  @override
  String get commandMove => 'Di chuyển';

  @override
  String get commandCut => 'Cắt';

  @override
  String get commandCopyBase => 'Sao chép với điểm gốc';

  @override
  String get commandPaste => 'Dán';

  @override
  String get commandPasteOriginal => 'Dán vào tọa độ ban đầu';

  @override
  String get keywordOriginal => 'Vị trí gốc';

  @override
  String get noteClipboardEmpty => 'Chưa sao chép gì';

  @override
  String get helpCopyclip => 'Sao chép đối tượng vào bảng nhớ tạm';

  @override
  String get helpCutclip => 'Chuyển đối tượng vào bảng nhớ tạm';

  @override
  String get helpCopybase => 'Sao chép đối tượng vào bảng nhớ tạm với điểm gốc';

  @override
  String get helpPasteclip => 'Dán nội dung đã sao chép tại con trỏ';

  @override
  String get helpPasteorig => 'Dán nội dung đã sao chép vào vị trí ban đầu';

  @override
  String get commandCopy => 'Sao chép';

  @override
  String get commandRotate => 'Xoay';

  @override
  String get commandScale => 'Tỷ lệ';

  @override
  String get commandMirror => 'Đối xứng';

  @override
  String get commandOffset => 'Offset';

  @override
  String get commandStretch => 'Kéo giãn';

  @override
  String get commandTrim => 'Cắt';

  @override
  String get commandExtend => 'Kéo dài';

  @override
  String get commandFillet => 'Bo góc';

  @override
  String get commandChamfer => 'Vát góc';

  @override
  String get commandBreak => 'Ngắt';

  @override
  String get commandArray => 'Mảng';

  @override
  String get commandJoin => 'Nối';

  @override
  String get commandExplode => 'Phá khối';

  @override
  String get commandMatchProperties => 'Sao chép thuộc tính';

  @override
  String get commandErase => 'Xóa';

  @override
  String get helpLine => 'Vẽ các đoạn thẳng';

  @override
  String get helpPline => 'Vẽ đa tuyến';

  @override
  String get helpCircle => 'Đường tròn theo tâm và bán kính';

  @override
  String get helpArc => 'Cung qua ba điểm';

  @override
  String get helpRectang => 'Hình chữ nhật theo hai góc';

  @override
  String get helpEllipse => 'Elip theo các trục';

  @override
  String get helpPolygon => 'Đa giác đều theo tâm hoặc cạnh';

  @override
  String get helpText => 'Văn bản một dòng';

  @override
  String get helpMtext => 'Văn bản nhiều dòng, xuống dòng trong khung';

  @override
  String get helpPoint => 'Điểm';

  @override
  String get helpAttdef => 'Văn bản có giá trị riêng trong mỗi tham chiếu khối';

  @override
  String get helpBlock => 'Tạo khối từ các đối tượng để chèn nhiều lần';

  @override
  String get helpInsert => 'Chèn một khối';

  @override
  String get helpBedit => 'Thay đổi khối ở mọi nơi nó được đặt';

  @override
  String get helpBclose => 'Rời khỏi khối đang sửa';

  @override
  String get helpAttsync =>
      'Gán cho các khối đã đặt những thuộc tính hiện tại của khối gốc';

  @override
  String get helpDimlinear => 'Kích thước ngang hoặc đứng';

  @override
  String get helpDimaligned => 'Kích thước thẳng hàng theo hai điểm';

  @override
  String get helpHatch => 'Tô một vùng hoặc các đối tượng kín';

  @override
  String get helpStretch => 'Kéo giãn các điểm trong cửa sổ cắt';

  @override
  String get helpMatchprop =>
      'Sao chép thuộc tính từ một đối tượng sang đối tượng khác';

  @override
  String get helpJoin => 'Nối các đường thẳng, cung và đa tuyến liền nhau';

  @override
  String get helpMove => 'Di chuyển đối tượng';

  @override
  String get helpCopy => 'Sao chép đối tượng';

  @override
  String get helpRotate => 'Xoay đối tượng';

  @override
  String get helpScale => 'Thay đổi tỷ lệ đối tượng';

  @override
  String get helpMirror => 'Lấy đối xứng đối tượng';

  @override
  String get helpOffset => 'Offset đường thẳng, đường tròn, cung và đa tuyến';

  @override
  String get helpTrim => 'Cắt đối tượng tại giao điểm';

  @override
  String get helpExtend =>
      'Kéo dài đường thẳng, cung và đa tuyến tới biên gần nhất';

  @override
  String get helpFillet =>
      'Bo tròn hoặc làm nhọn góc giữa các đường thẳng, cung, đường tròn hoặc đoạn đa tuyến';

  @override
  String get helpChamfer => 'Vát góc giữa hai đường thẳng';

  @override
  String get helpBreak => 'Xóa một phần đối tượng hoặc tách đôi';

  @override
  String get helpExplode => 'Phá khối và đa tuyến thành các phần';

  @override
  String get helpArray => 'Sao chép đối tượng theo hàng và cột';

  @override
  String get helpArraypolar => 'Sao chép đối tượng quanh một tâm';

  @override
  String get helpErase => 'Xóa đối tượng';

  @override
  String get helpUndo => 'Hoàn tác thay đổi cuối';

  @override
  String get helpRedo => 'Làm lại';

  @override
  String get helpZoom => 'Thu phóng toàn bộ hoặc theo cửa sổ';

  @override
  String get helpDist => 'Đo khoảng cách';

  @override
  String get promptFirstPoint => 'Chỉ định điểm đầu tiên';

  @override
  String get promptNextPoint => 'Chỉ định điểm tiếp theo';

  @override
  String get promptStartPoint => 'Chỉ định điểm bắt đầu';

  @override
  String get promptCenterPoint => 'Chỉ định tâm';

  @override
  String get promptRadius => 'Chỉ định bán kính (nhập giá trị hoặc chọn điểm)';

  @override
  String get promptArcStart => 'Chỉ định điểm đầu của cung';

  @override
  String get promptArcSecond => 'Chỉ định điểm thứ hai của cung';

  @override
  String get promptArcEnd => 'Chỉ định điểm cuối của cung';

  @override
  String get promptFirstCorner => 'Chỉ định góc thứ nhất';

  @override
  String get promptOtherCorner => 'Chỉ định góc còn lại (hoặc @rộng,cao)';

  @override
  String get promptEllipseAxisStart => 'Chỉ định điểm cuối của trục';

  @override
  String get promptEllipseAxisEnd => 'Chỉ định điểm cuối còn lại của trục';

  @override
  String get promptEllipseCenter => 'Chỉ định tâm elip';

  @override
  String get promptEllipseOther => 'Chỉ định khoảng cách đến trục còn lại';

  @override
  String promptPolygonSides(String count) {
    return 'Nhập số cạnh <$count>';
  }

  @override
  String get promptPolygonCenter => 'Chỉ định tâm đa giác';

  @override
  String get promptPolygonFit =>
      'Nội tiếp hay ngoại tiếp đường tròn? <Nội tiếp>';

  @override
  String get promptPolygonEdgeStart => 'Chỉ định điểm cuối thứ nhất của cạnh';

  @override
  String get promptPolygonEdgeEnd => 'Chỉ định điểm cuối thứ hai của cạnh';

  @override
  String get promptPoint => 'Chỉ định một điểm';

  @override
  String get promptTextStart => 'Chỉ định điểm bắt đầu văn bản';

  @override
  String promptTextHeight(String height) {
    return 'Chỉ định chiều cao <$height>';
  }

  @override
  String get promptTextRotation => 'Chỉ định góc xoay văn bản <0>';

  @override
  String promptTextStyle(String name) {
    return 'Nhập tên kiểu chữ <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return 'Không có kiểu chữ nào tên là $name';
  }

  @override
  String get promptEnterText => 'Nhập văn bản';

  @override
  String get promptAttributeTag =>
      'Nhập thẻ của thuộc tính (tên, không có dấu cách)';

  @override
  String get promptAttributeQuestion =>
      'Nhập câu hỏi khi chèn khối, hoặc nhấn Enter nếu không có';

  @override
  String get promptAttributeDefault =>
      'Nhập giá trị mặc định, hoặc nhấn Enter nếu không có';

  @override
  String get promptBlockName => 'Nhập tên cho khối';

  @override
  String promptRedefineBlock(String name) {
    return 'Khối \"$name\" đã tồn tại. Thay thế ở mọi nơi? <Không>';
  }

  @override
  String get promptInsertName => 'Nhập tên khối cần chèn';

  @override
  String get promptEditBlock => 'Nhập tên khối cần sửa';

  @override
  String get promptSyncBlock => 'Nhập tên khối có các tham chiếu cần cập nhật';

  @override
  String get promptInsertionPoint => 'Chỉ định điểm chèn';

  @override
  String get promptMtextCorner =>
      'Chỉ định góc đối diện (hoặc nhập chiều rộng)';

  @override
  String get promptMtextNext => 'Nhập dòng tiếp theo (Enter để kết thúc)';

  @override
  String get promptSelectObjects => 'Chọn đối tượng';

  @override
  String get promptBasePoint => 'Chỉ định điểm cơ sở';

  @override
  String get promptSecondPoint => 'Chỉ định điểm thứ hai';

  @override
  String get promptSecondPointOrEnter =>
      'Chỉ định điểm thứ hai (Enter để kết thúc)';

  @override
  String get promptRotationAngle => 'Chỉ định góc xoay';

  @override
  String get promptScaleFactor => 'Chỉ định hệ số tỷ lệ';

  @override
  String get promptMirrorFirst => 'Chỉ định điểm đầu của trục đối xứng';

  @override
  String get promptMirrorSecond => 'Chỉ định điểm thứ hai của trục đối xứng';

  @override
  String get promptEraseSource => 'Xóa đối tượng gốc? <Không>';

  @override
  String get promptOffsetDistance => 'Chỉ định khoảng cách offset';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'Chỉ định khoảng cách offset <$distance>';
  }

  @override
  String get promptOffsetSelect =>
      'Chọn đối tượng để offset (Enter để kết thúc)';

  @override
  String get promptOffsetSide => 'Chỉ định điểm ở phía cần offset';

  @override
  String get promptTrimSelect => 'Chọn đối tượng để cắt (Enter để kết thúc)';

  @override
  String get promptExtendSelect =>
      'Chọn đối tượng để kéo dài (Enter để kết thúc)';

  @override
  String promptFilletRadius(String radius) {
    return 'Chỉ định bán kính bo góc <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return 'Chọn đối tượng thứ nhất (bán kính $radius)';
  }

  @override
  String get promptFilletSecond => 'Chọn đối tượng thứ hai';

  @override
  String get promptChamferSecond => 'Chọn đường thẳng thứ hai';

  @override
  String promptChamferDistance1(String distance) {
    return 'Chỉ định khoảng cách vát thứ nhất <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return 'Chỉ định khoảng cách vát thứ hai <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return 'Chọn đường thẳng thứ nhất (khoảng cách $first, $second)';
  }

  @override
  String get promptBreakSelect => 'Chọn đối tượng để ngắt';

  @override
  String get promptBreakFirst => 'Chỉ định điểm ngắt thứ nhất';

  @override
  String get promptBreakSecond =>
      'Chỉ định điểm ngắt thứ hai (@ tách không để khe hở)';

  @override
  String get promptArrayRows => 'Nhập số hàng <1>';

  @override
  String get promptArrayColumns => 'Nhập số cột <4>';

  @override
  String get promptArrayRowGap => 'Chỉ định khoảng cách giữa các hàng';

  @override
  String get promptArrayColumnGap => 'Chỉ định khoảng cách giữa các cột';

  @override
  String get promptPolarCenter => 'Chỉ định tâm của mảng';

  @override
  String get promptPolarCount => 'Nhập số phần tử <6>';

  @override
  String get promptPolarAngle => 'Chỉ định góc để điền <360>';

  @override
  String get promptDimFirst => 'Chỉ định gốc đường gióng thứ nhất';

  @override
  String get promptDimSecond => 'Chỉ định gốc đường gióng thứ hai';

  @override
  String get promptDimLocation => 'Chỉ định vị trí đường kích thước';

  @override
  String promptHatchPick(String pattern) {
    return 'Nhấp vào bên trong vùng cần tô mặt cắt ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return 'Chọn biên kín, Enter để tô ($pattern)';
  }

  @override
  String get promptStretchFirst => 'Chỉ định góc đầu của cửa sổ cắt';

  @override
  String get promptStretchOpposite => 'Chỉ định góc đối diện';

  @override
  String get promptMatchSource => 'Chọn đối tượng nguồn';

  @override
  String get promptMatchDestination =>
      'Chọn (các) đối tượng đích (Enter để kết thúc)';

  @override
  String get keywordClose => 'Đóng';

  @override
  String get keywordUndo => 'Hoàn tác';

  @override
  String get keywordYes => 'Có';

  @override
  String get keywordNo => 'Không';

  @override
  String get keywordRadius => 'Bán kính';

  @override
  String get keywordCenter => 'Tâm';

  @override
  String get keywordEdge => 'Cạnh';

  @override
  String get keywordInscribed => 'Nội tiếp';

  @override
  String get keywordCircumscribed => 'Ngoại tiếp';

  @override
  String get keywordHeight => 'Chiều cao';

  @override
  String get keywordDistance => 'Khoảng cách';

  @override
  String get keywordFirst => 'Điểm thứ nhất';

  @override
  String get keywordSolid => 'Đặc';

  @override
  String get keywordLines => 'Đường';

  @override
  String get keywordCross => 'Lưới chéo';

  @override
  String get noteOffsetNothing =>
      'Không còn gì của đối tượng ở khoảng cách đó.';

  @override
  String get noteNoBoundary => 'Không có biên theo hướng đó.';

  @override
  String get noteNoCuttingEdge => 'Đối tượng không cắt qua cạnh cắt nào.';

  @override
  String get noteFilletUnsupported =>
      'FILLET dùng cho đường thẳng, cung, đường tròn và đa tuyến 2D.';

  @override
  String get noteFilletFailed => 'Không thể bo tròn với bán kính đó tại đây.';

  @override
  String get noteChamferFailed =>
      'Các đường song song hoặc quá ngắn so với các khoảng cách đó.';

  @override
  String get noteBreakUnsupported =>
      'BREAK dùng cho đường thẳng, cung, đường tròn, elip và đa tuyến.';

  @override
  String get noteBreakFailed => 'Không có gì để ngắt giữa hai điểm đó.';

  @override
  String get noteNothingExplodes =>
      'Không có gì trong lựa chọn có thể phá được.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Không thể phá $countString đối tượng.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed =>
      'Các đối tượng đã chọn không bao quanh vùng kín nào.';

  @override
  String get noteHatchNoArea => 'Không có vùng kín quanh điểm đó.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đường biên có $countString khe hở, rộng nhất $size tại $point.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins =>
      'Không có gì trong lựa chọn nối liền đầu với đầu.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã nối $countString đối tượng thành một đa tuyến.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'Không thể dùng tên đó cho khối.';

  @override
  String noteBlockInItself(String name) {
    return 'Khối \"$name\" không thể chứa chính nó.';
  }

  @override
  String get noteNoBlocks => 'Bản vẽ này không có khối. Tạo khối bằng BLOCK.';

  @override
  String noteNoSuchBlock(String name) {
    return 'Không có khối \"$name\".';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã cập nhật $countString tham chiếu khối.',
      zero: 'Không có gì để cập nhật.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'Lệnh: $name';
  }

  @override
  String get historyCancel => '*Hủy*';

  @override
  String historyUndid(String label) {
    return 'Đã hoàn tác $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return 'Lệnh không xác định \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return 'Dữ liệu nhập không hợp lệ \"$input\".';
  }

  @override
  String get undoEdit => 'Chỉnh sửa';

  @override
  String get undoAdd => 'Thêm';

  @override
  String get undoProperties => 'Thuộc tính';

  @override
  String get undoGripEdit => 'Sửa bằng grip';

  @override
  String get promptAreaObject => 'Chọn một đối tượng khép kín';

  @override
  String get keywordObject => 'Đối tượng';

  @override
  String noteArea(String area, String perimeter) {
    return 'Diện tích $area, chu vi $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return 'Tổng diện tích $area';
  }

  @override
  String get noteAreaNotClosed =>
      'Đối tượng này không khép kín nên không có diện tích.';

  @override
  String get helpArea => 'Đo diện tích và chu vi';

  @override
  String get helpFind => 'Tìm văn bản trong bản vẽ';

  @override
  String get findHint => 'Tìm văn bản';

  @override
  String get findNoMatches => 'Không có kết quả';

  @override
  String get findPrevious => 'Kết quả trước (Shift+Enter)';

  @override
  String get findNext => 'Kết quả tiếp theo (Enter)';

  @override
  String get findClose => 'Đóng (Esc)';

  @override
  String get keywordAngle => 'Góc';

  @override
  String get keywordDiameter => 'Đường kính';

  @override
  String get keywordDirection => 'Hướng';

  @override
  String get keywordHalfwidth => 'Nửa chiều rộng';

  @override
  String get keywordLength => 'Chiều dài';

  @override
  String get keywordPoints => 'Các điểm';

  @override
  String get keywordReference => 'Tham chiếu';

  @override
  String get keywordSecond => 'Điểm thứ hai';

  @override
  String get keywordWidth => 'Chiều rộng';

  @override
  String get promptCircleFirst => 'Chỉ định điểm thứ nhất trên đường tròn';

  @override
  String get promptCircleSecond => 'Chỉ định điểm thứ hai trên đường tròn';

  @override
  String get promptCircleThird => 'Chỉ định điểm thứ ba trên đường tròn';

  @override
  String get promptDiameter =>
      'Chỉ định đường kính (nhập giá trị hoặc chọn điểm)';

  @override
  String get promptDiameterFirst =>
      'Chỉ định điểm cuối thứ nhất của đường kính';

  @override
  String get promptDiameterSecond =>
      'Chỉ định điểm cuối thứ hai của đường kính';

  @override
  String promptWidthStart(String width) {
    return 'Chỉ định chiều rộng đầu <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return 'Chỉ định chiều rộng cuối <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return 'Chỉ định nửa chiều rộng đầu <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return 'Chỉ định nửa chiều rộng cuối <$width>';
  }

  @override
  String get promptSegmentLength => 'Chỉ định chiều dài đoạn';

  @override
  String get promptArcAngle => 'Chỉ định góc ở tâm';

  @override
  String get promptArcRadius => 'Chỉ định bán kính cung';

  @override
  String get promptArcDirection => 'Chỉ định hướng bắt đầu của cung';

  @override
  String get promptChordLength => 'Chỉ định chiều dài dây cung';

  @override
  String get promptChordDirection => 'Chỉ định hướng dây cung';

  @override
  String get promptReferenceAngle => 'Chỉ định góc tham chiếu <0>';

  @override
  String get promptReferenceLength => 'Chỉ định chiều dài tham chiếu <1>';

  @override
  String get promptNewAngle => 'Chỉ định góc mới';

  @override
  String get promptNewLength => 'Chỉ định chiều dài mới';

  @override
  String notePolylineWidth(String width) {
    return 'Chiều rộng đường hiện tại là $width';
  }

  @override
  String get keywordAll => 'Tất cả';

  @override
  String get keywordLast => 'Cuối cùng';

  @override
  String get keywordPrevious => 'Trước đó';

  @override
  String get keywordExtents => 'Toàn bộ';

  @override
  String get promptZoom => 'Kéo một khung, hoặc nhập tỷ lệ như 2x';

  @override
  String get keywordFence => 'Hàng rào';

  @override
  String get keywordBase => 'Cơ sở';

  @override
  String get keywordExit => 'Thoát';

  @override
  String get promptStretchPoint => 'Chỉ định điểm kéo giãn';

  @override
  String get promptRemoveObjects => 'Chọn đối tượng cần bỏ khỏi vùng chọn';

  @override
  String get commandLengthen => 'Kéo dài';

  @override
  String get commandDivide => 'Chia đều';

  @override
  String get commandMeasure => 'Chia khoảng';

  @override
  String get commandAlign => 'Căn chỉnh';

  @override
  String get helpLengthen =>
      'Thay đổi chiều dài của đường thẳng, cung và đa tuyến';

  @override
  String get helpDivide => 'Đặt điểm giữa các phần bằng nhau của đối tượng';

  @override
  String get helpMeasure => 'Đặt điểm cách đều dọc theo đối tượng';

  @override
  String get helpAlign => 'Di chuyển và xoay đối tượng cho khớp với các điểm';

  @override
  String get keywordDelta => 'Chênh lệch';

  @override
  String get keywordDynamic => 'Động';

  @override
  String get keywordPercent => 'Phần trăm';

  @override
  String get keywordTotal => 'Tổng';

  @override
  String get promptLengthenFirst =>
      'Chọn cách thay đổi chiều dài, hoặc chọn đối tượng để xem';

  @override
  String get promptLengthenSelect =>
      'Chọn đối tượng cần thay đổi (Enter để kết thúc)';

  @override
  String get promptLengthenEnd => 'Chỉ định điểm cuối mới';

  @override
  String get promptLengthenDelta => 'Nhập mức thay đổi chiều dài';

  @override
  String get promptLengthenDeltaAngle => 'Nhập mức thay đổi góc';

  @override
  String get promptLengthenPercent => 'Nhập phần trăm của chiều dài hiện tại';

  @override
  String get promptLengthenTotal => 'Nhập tổng chiều dài';

  @override
  String get promptLengthenTotalAngle => 'Nhập tổng góc';

  @override
  String noteLength(String length) {
    return 'Chiều dài $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return 'Chiều dài $length, góc ở tâm $angle';
  }

  @override
  String get noteLengthenFailed => 'Đối tượng không thể có chiều dài đó';

  @override
  String get noteLengthenUnsupported =>
      'Chỉ có thể kéo dài đường thẳng, cung và đa tuyến hở';

  @override
  String get noteLengthenArcsOnly => 'Chỉ có thể kéo dài cung theo góc';

  @override
  String get promptDivideSelect => 'Chọn đối tượng cần chia';

  @override
  String get promptDivideCount => 'Nhập số đoạn';

  @override
  String get promptMeasureSelect => 'Chọn đối tượng cần chia khoảng';

  @override
  String get promptMeasureStep => 'Nhập chiều dài đoạn';

  @override
  String get noteDivideUnsupported =>
      'Không thể đặt điểm dọc theo đối tượng đó';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Số điểm đã thêm: $countString';
  }

  @override
  String get promptAlignFrom1 => 'Chỉ định điểm nguồn thứ nhất';

  @override
  String get promptAlignTo1 => 'Chỉ định điểm đích thứ nhất';

  @override
  String get promptAlignFrom2 =>
      'Chỉ định điểm nguồn thứ hai (Enter để chỉ di chuyển)';

  @override
  String get promptAlignTo2 => 'Chỉ định điểm đích thứ hai';

  @override
  String get promptAlignFrom3 =>
      'Chỉ định điểm nguồn thứ ba (Enter để tiếp tục)';

  @override
  String get promptAlignTo3 => 'Chỉ định điểm đích thứ ba';

  @override
  String get promptAlignScale =>
      'Đổi tỷ lệ đối tượng theo các điểm căn chỉnh? <Không>';

  @override
  String get helpMview => 'Hiển thị mô hình trên layout, trong khung nhìn';

  @override
  String get keywordFit => 'Vừa khít';

  @override
  String get noteViewportOnLayout =>
      'Khung nhìn nằm trên layout. Hãy mở một layout trước.';

  @override
  String get commandSelectSimilar => 'Chọn đối tượng tương tự';

  @override
  String get commandIsolateObjects => 'Cô lập đối tượng';

  @override
  String get commandHideObjects => 'Ẩn đối tượng';

  @override
  String get commandShowHidden => 'Hiện đối tượng bị ẩn';

  @override
  String get helpSelectSimilar => 'Chọn các đối tượng giống đối tượng đã chọn';

  @override
  String get helpIsolateObjects => 'Ẩn mọi thứ trừ các đối tượng đã chọn';

  @override
  String get helpLayiso => 'Chỉ hiện lớp của các đối tượng đã chọn';

  @override
  String get helpLayuniso => 'Khôi phục các lớp LAYISO đã ẩn hoặc khóa';

  @override
  String get helpLayoff => 'Tắt lớp của các đối tượng đã chọn';

  @override
  String get keywordSettings => 'Cài đặt';

  @override
  String get keywordOff => 'Tắt';

  @override
  String promptSimilarBy(String properties) {
    return 'Cùng loại và: $properties';
  }

  @override
  String get promptLayisoOthers => 'Các lớp khác';

  @override
  String get noteNothingHidden => 'Không có đối tượng nào bị ẩn';

  @override
  String get noteNoIsolatedLayers => 'Không có lớp nào để khôi phục';

  @override
  String get keywordLayer => 'Lớp';

  @override
  String get keywordColor => 'Màu';

  @override
  String get keywordLinetype => 'Kiểu đường';

  @override
  String get keywordLineweight => 'Độ dày nét';

  @override
  String get keywordName => 'Tên';

  @override
  String get keywordLock => 'Khóa';

  @override
  String get commandDonut => 'Vành khuyên';

  @override
  String get helpSpline => 'Đường cong trơn qua các điểm';

  @override
  String get helpXline => 'Đường dựng hình không có đầu mút';

  @override
  String get helpRay => 'Đường bắt đầu từ một điểm và không kết thúc';

  @override
  String get helpDonut => 'Vành hoặc đĩa tô kín';

  @override
  String get helpList => 'Hiện lớp, vị trí và kích thước của đối tượng';

  @override
  String get helpId => 'Hiện tọa độ của một điểm';

  @override
  String get helpCal => 'Thực hiện phép tính';

  @override
  String get promptExpression => 'Nhập phép tính';

  @override
  String get keywordHorizontal => 'Ngang';

  @override
  String get keywordVertical => 'Dọc';

  @override
  String get keywordBisect => 'Phân giác';

  @override
  String get keywordThrough => 'Qua điểm';

  @override
  String get keywordMethod => 'Phương pháp';

  @override
  String get keywordFitPoints => 'Khớp điểm';

  @override
  String get keywordControl => 'Điều khiển';

  @override
  String get promptThroughPoint => 'Chỉ định điểm đi qua';

  @override
  String get promptXlineAngle => 'Nhập góc của đường <0>';

  @override
  String get promptSelectLine => 'Chọn một đường thẳng';

  @override
  String get promptAngleVertex => 'Chỉ định đỉnh góc';

  @override
  String get promptAngleStart => 'Chỉ định điểm đầu của góc';

  @override
  String get promptAngleEnd => 'Chỉ định điểm cuối của góc';

  @override
  String get promptOffsetOrThrough => 'Chỉ định khoảng cách offset <Qua điểm>';

  @override
  String get noteNotALine => 'Đối tượng đó không phải đường thẳng';

  @override
  String get promptSplineMethod => 'Vẽ qua điểm khớp hay bằng điểm điều khiển?';

  @override
  String get promptFirstControlPoint => 'Chỉ định điểm điều khiển đầu tiên';

  @override
  String get promptNextControlPoint => 'Chỉ định điểm điều khiển tiếp theo';

  @override
  String get promptStartTangent =>
      'Chỉ định tiếp tuyến đầu (Enter để kết thúc tự nhiên)';

  @override
  String get promptEndTangent =>
      'Chỉ định tiếp tuyến cuối (Enter để kết thúc tự nhiên)';

  @override
  String promptDonutInner(String diameter) {
    return 'Chỉ định đường kính trong <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return 'Chỉ định đường kính ngoài <$diameter>';
  }

  @override
  String get promptDonutCenter =>
      'Chỉ định tâm vành khuyên (Enter để kết thúc)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Đối tượng: $countString, tổng chiều dài $length';
  }

  @override
  String get helpDimradius => 'Bán kính của đường tròn hoặc cung';

  @override
  String get helpDimdiameter => 'Đường kính của đường tròn hoặc cung';

  @override
  String get helpDimangular =>
      'Góc giữa các đường thẳng, của cung hoặc tại đỉnh';

  @override
  String get helpDimordinate => 'Tọa độ X hoặc Y của một điểm';

  @override
  String get helpDimcontinue => 'Các kích thước nối tiếp từ kích thước cuối';

  @override
  String get helpDimbaseline => 'Các kích thước cùng gốc với kích thước cuối';

  @override
  String get keywordAligned => 'Thẳng hàng';

  @override
  String get keywordAngular => 'Góc';

  @override
  String get keywordOrdinate => 'Tọa độ';

  @override
  String get keywordContinue => 'Nối tiếp';

  @override
  String get keywordBaseline => 'Đường chuẩn';

  @override
  String get keywordSelect => 'Chọn';

  @override
  String get keywordXdatum => 'Tọa độ X';

  @override
  String get keywordYdatum => 'Tọa độ Y';

  @override
  String get promptDimArc => 'Chọn cung hoặc đường tròn';

  @override
  String get promptDimAngle =>
      'Chọn cung, đường tròn hoặc đường thẳng (Enter để chỉ định đỉnh)';

  @override
  String get promptDimSecondLine => 'Chọn đường thẳng thứ hai';

  @override
  String get promptDimVertex => 'Chỉ định đỉnh của góc';

  @override
  String get promptDimAngleFirst => 'Chỉ định điểm cuối thứ nhất của góc';

  @override
  String get promptDimAngleSecond => 'Chỉ định điểm cuối thứ hai của góc';

  @override
  String get promptDimArcLocation => 'Chỉ định vị trí cung kích thước';

  @override
  String get promptDimFeature => 'Chỉ định điểm cần đo';

  @override
  String get promptDimLeaderEnd => 'Chỉ định điểm cuối của đường dẫn';

  @override
  String get promptDimSelect => 'Chọn kích thước để nối tiếp, gần đầu cần dùng';

  @override
  String get noteDimArc => 'Hãy chọn một cung hoặc đường tròn.';

  @override
  String get noteDimAngle => 'Hãy chọn một cung, đường tròn hoặc đường thẳng.';

  @override
  String get noteDimLine => 'Hãy chọn một đường thẳng.';

  @override
  String get noteDimParallel =>
      'Các đường thẳng đó song song nên không có góc giữa chúng.';

  @override
  String get noteDimNone => 'Chưa có kích thước nào để nối tiếp.';

  @override
  String get noteDimContinue =>
      'Không thể nối tiếp kích thước bán kính và đường kính.';

  @override
  String get commandPedit => 'Sửa đa tuyến';

  @override
  String get helpPedit => 'Sửa đa tuyến: nối, độ rộng, đỉnh, đường cong';

  @override
  String get keywordOpen => 'Mở';

  @override
  String get keywordDecurve => 'Làm thẳng';

  @override
  String get keywordReverse => 'Đảo chiều';

  @override
  String get keywordAddVertex => 'Thêm đỉnh';

  @override
  String get keywordRemoveVertex => 'Xóa đỉnh';

  @override
  String get keywordMultiple => 'Nhiều';

  @override
  String get promptPedit => 'Chọn một đa tuyến, đường thẳng hoặc cung';

  @override
  String get promptPeditOption => 'Chọn nội dung cần đổi (Enter để kết thúc)';

  @override
  String get promptPeditWidth => 'Chỉ định độ rộng mới cho mọi đoạn';

  @override
  String get promptAddVertex =>
      'Bấm vào đa tuyến tại chỗ cần thêm đỉnh (Enter khi xong)';

  @override
  String get promptPlaceVertex => 'Chỉ định vị trí của đỉnh mới';

  @override
  String get promptRemoveVertex => 'Bấm vào đỉnh cần xóa (Enter khi xong)';

  @override
  String get notePeditUnsupported =>
      'Chỉ có thể sửa đa tuyến, đường thẳng và cung theo cách này';

  @override
  String get notePeditNoCurve => 'Đường cong cần ít nhất ba điểm';

  @override
  String get noteVertexNeeded => 'Đa tuyến cần các đỉnh còn lại';

  @override
  String get osnapTangent => 'Tiếp tuyến';

  @override
  String get osnapNone => 'Không';

  @override
  String noteNoSnap(String snap) {
    return 'Không tìm thấy ở đây: $snap';
  }

  @override
  String get noteHeightIgnored => 'Giá trị Z đã bị bỏ qua';

  @override
  String get helpMspace => 'Làm việc với mô hình trong khung nhìn của layout';

  @override
  String get helpPspace => 'Quay lại layout từ khung nhìn';

  @override
  String get noteNoViewport =>
      'Layout này không có khung nhìn để làm việc. Hãy vẽ một khung bằng MVIEW.';

  @override
  String get freezeInViewport => 'Đóng băng trong khung nhìn này';

  @override
  String get thawInViewport => 'Bỏ đóng băng trong khung nhìn này';

  @override
  String get keywordStyle => 'Kiểu';

  @override
  String get newLayout => 'Layout mới';

  @override
  String get copyLayout => 'Sao chép layout';

  @override
  String get renameLayout => 'Đổi tên layout';

  @override
  String get deleteLayout => 'Xóa layout';

  @override
  String get pageSetup => 'Thiết lập trang';

  @override
  String get layoutMenu => 'Tùy chọn layout';

  @override
  String get layoutNameTaken => 'Đã có layout mang tên đó';

  @override
  String get layoutNameInvalid =>
      'Tên không được dài quá 255 ký tự hoặc chứa < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => 'Mây hiệu chỉnh';

  @override
  String get commandOverkill => 'Xóa trùng lặp';

  @override
  String get commandPurge => 'Dọn dẹp';

  @override
  String get helpCloud => 'Mây hiệu chỉnh quanh một thay đổi';

  @override
  String get helpOverkill => 'Xóa các đối tượng trùng lặp và chồng lên nhau';

  @override
  String get helpPurge => 'Xóa các khối, lớp và kiểu không được dùng';

  @override
  String get keywordArcLength => 'Chiều dài cung';

  @override
  String get keywordRectangular => 'Hình chữ nhật';

  @override
  String get keywordPolygonal => 'Đa giác';

  @override
  String get keywordBlocks => 'Khối';

  @override
  String get keywordLayers => 'Lớp';

  @override
  String get keywordLinetypes => 'Kiểu đường';

  @override
  String get keywordTextStyles => 'Kiểu chữ';

  @override
  String get keywordDimStyles => 'Kiểu kích thước';

  @override
  String promptCloudArc(String length) {
    return 'Chỉ định chiều dài cung <$length>';
  }

  @override
  String get promptCloudObject => 'Chọn đối tượng để biến thành mây';

  @override
  String get promptPurge => 'Chọn nội dung cần xóa (Enter để kết thúc)';

  @override
  String get noteCloudUnsupported => 'Không thể biến đối tượng đó thành mây';

  @override
  String get noteNoDuplicates =>
      'Không tìm thấy đối tượng trùng lặp hoặc chồng nhau';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return 'Đã xóa bản trùng: $duplicatesString, đã nối vào đối tượng khác: $joinedString';
  }

  @override
  String get noteNothingUnused => 'Không có gì không dùng để xóa';

  @override
  String noteUnused(String list) {
    return 'Không dùng: $list';
  }

  @override
  String notePurged(String list) {
    return 'Đã xóa: $list';
  }

  @override
  String get promptBlocksAlong => 'Xoay các khối theo đối tượng? <Có>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Số khối đã thêm: $countString';
  }

  @override
  String get commandClipViewport => 'Cắt khung nhìn';

  @override
  String get helpVpclip => 'Cắt khung nhìn theo hình khác';

  @override
  String get promptViewport => 'Chọn một khung nhìn';

  @override
  String get promptViewportShape =>
      'Chọn một đối tượng khép kín làm cạnh khung nhìn';

  @override
  String get noteViewportShape =>
      'Khung nhìn có thể được cắt theo đa tuyến khép kín, đường tròn, elip hoặc spline khép kín nằm phẳng trên trang giấy.';

  @override
  String get keywordDelete => 'Xóa';

  @override
  String get promptLeaderStart => 'Chỉ định điểm mũi tên chỉ vào';

  @override
  String get promptLeaderNext =>
      'Chỉ định điểm tiếp theo (Enter để nhập ghi chú)';

  @override
  String get promptLeaderText => 'Nhập ghi chú (Enter nếu không có)';

  @override
  String get helpLeader => 'Mũi tên kèm ghi chú';

  @override
  String get promptPolyline2d => 'Chọn một đa tuyến 2D';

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

    return 'Số góc đã đổi: $doneString, giữ nguyên: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER dùng cho đường thẳng và cho hai đoạn của cùng một đa tuyến 2D.';

  @override
  String get keywordArea => 'Diện tích';

  @override
  String get keywordDimensions => 'Kích thước';

  @override
  String promptLineWidth(String width) {
    return 'Chỉ định độ rộng nét <$width>';
  }

  @override
  String get promptRectArea => 'Nhập diện tích hình chữ nhật';

  @override
  String get promptRectWidth => 'Chỉ định chiều rộng hình chữ nhật';

  @override
  String get promptRectHeight => 'Chỉ định chiều cao hình chữ nhật';

  @override
  String get promptRectSide => 'Nhấp vào phía của góc nơi đặt hình chữ nhật';

  @override
  String get keywordTwoTangents => '2 tiếp tuyến, bán kính';

  @override
  String get keywordThreeTangents => '3 tiếp tuyến';

  @override
  String get promptTangentFirst =>
      'Chọn đối tượng thứ nhất mà đường tròn tiếp xúc';

  @override
  String get promptTangentSecond =>
      'Chọn đối tượng thứ hai mà đường tròn tiếp xúc';

  @override
  String get promptTangentThird =>
      'Chọn đối tượng thứ ba mà đường tròn tiếp xúc';

  @override
  String promptTangentRadius(String radius) {
    return 'Chỉ định bán kính đường tròn <$radius>';
  }

  @override
  String get noteTangentUnsupported =>
      'Đường tròn có thể tiếp xúc với đường thẳng, cung, đường tròn và đa tuyến 2D.';

  @override
  String get noteNoTangentCircle =>
      'Không có đường tròn nào như vậy tiếp xúc với các đối tượng này.';

  @override
  String get commandExtrude => 'Đùn';

  @override
  String get commandRevolve => 'Xoay tròn';

  @override
  String get commandSweep => 'Quét';

  @override
  String get commandLoft => 'Loft';

  @override
  String get helpExtrude => 'Tạo khối đặc bằng cách nâng đường bao lên';

  @override
  String get helpRevolve => 'Tạo khối đặc bằng cách xoay đường bao quanh trục';

  @override
  String get helpSweep =>
      'Tạo khối đặc bằng cách đưa đường bao dọc theo đường dẫn';

  @override
  String get helpLoft => 'Tạo khối đặc giữa các đường bao nằm chồng lên nhau';

  @override
  String get keywordTaper => 'Độ côn';

  @override
  String promptExtrudeHeight(String height) {
    return 'Chỉ định chiều cao đùn <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'Chỉ định góc côn <$angle>';
  }

  @override
  String get promptAxisStart => 'Chỉ định điểm đầu của trục';

  @override
  String get promptAxisEnd => 'Chỉ định điểm cuối của trục';

  @override
  String get promptAxisObject => 'Chọn một đường thẳng làm trục';

  @override
  String promptRevolveAngle(String angle) {
    return 'Chỉ định góc xoay tròn <$angle>';
  }

  @override
  String get promptSweepPath => 'Chọn đường dẫn để quét';

  @override
  String get notePathUnsupported =>
      'Đường dẫn có thể là đường thẳng, đường cong, đường xoắn ốc hoặc đa tuyến 2D. Đa tuyến 3D và đường thẳng nghiêng chưa dùng được.';

  @override
  String get promptLoftSection =>
      'Chọn các đường bao kín từ dưới lên (Enter khi xong)';

  @override
  String get promptLoftTip => 'Chỉ định điểm kết thúc của khối';

  @override
  String promptLoftHeight(String number, String distance) {
    return 'Chỉ định chiều cao của đường bao $number so với đường trước <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      'Cần một đường bao kín: đường tròn, đa tuyến khép kín, hoặc các đường thẳng và cung nối nhau.';

  @override
  String noteSolidFailed(String reason) {
    return 'Không thể tạo khối đặc: $reason';
  }

  @override
  String get commandUnion => 'Hợp';

  @override
  String get commandSubtract => 'Trừ';

  @override
  String get commandIntersect => 'Giao';

  @override
  String get helpUnion => 'Nối các khối thành một';

  @override
  String get helpSubtract => 'Trừ các khối khỏi khối khác';

  @override
  String get helpIntersect => 'Chỉ giữ phần chung của các khối';

  @override
  String get promptSolidsToCombine =>
      'Chọn các khối cần kết hợp (Enter khi xong)';

  @override
  String get promptSolidsToCutAway =>
      'Chọn các khối cần trừ đi (Enter khi xong)';

  @override
  String get noteNeedsSolids => 'Chưa chọn đủ khối.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Đã bỏ qua: $countString. Không thể kết hợp chi tiết kim loại tấm, chi tiết bị lật gương hoặc kéo giãn và các đối tượng khác.';
  }

  @override
  String get noteSeenFromEdge =>
      'Hãy xoay khung nhìn một chút: mặt phẳng vẽ đang được nhìn từ cạnh';

  @override
  String get showAllLayers => 'Hiện tất cả lớp';

  @override
  String get hideAllLayers => 'Ẩn tất cả lớp';

  @override
  String get promptPartsToCutFrom =>
      'Chọn các khối đặc hoặc một chi tiết kim loại tấm để cắt (nhấn Enter khi xong)';

  @override
  String get noteSheetAlone =>
      'Kim loại tấm được cắt từng chi tiết một. Các chi tiết khác đã bị bỏ qua.';

  @override
  String get commandScanAlign => 'Căn chỉnh bản quét';

  @override
  String get helpScanAlign =>
      'Đặt bản quét 3D nằm ngang, vuông góc và tại gốc 0';

  @override
  String get promptScanLevel =>
      'Nhấp vào sàn hoặc mặt khác để đặt nằm ngang, hoặc nhấn Enter để bỏ qua';

  @override
  String get promptScanSquare =>
      'Nhấp vào tường hoặc cạnh bên để đặt vuông góc với X và Y, hoặc nhấn Enter để bỏ qua';

  @override
  String get promptScanZero =>
      'Nhấp vào điểm sẽ đặt tại X 0, Y 0, hoặc nhấn Enter để kết thúc';

  @override
  String get promptScanLooking => 'Đang tìm sàn và tường…';

  @override
  String get keywordAutomatic => 'Tự động';

  @override
  String get noteNeedsScan => 'Nhấp vào bản quét 3D, trong khung nhìn 3D';

  @override
  String get noteScanNotFlat => 'Không tìm thấy mặt phẳng ở đó';

  @override
  String get noteScanNotUpright =>
      'Mặt đó nằm ngang. Hãy nhấp vào thứ gì đó thẳng đứng.';

  @override
  String measureGap(String length) {
    return 'Giữa hai mặt $length';
  }

  @override
  String get helpMove3d =>
      'Di chuyển đối tượng theo mọi hướng, cả lên và xuống';

  @override
  String get helpRotate3d => 'Xoay đối tượng quanh trục đi qua một điểm';

  @override
  String get helpRotateAxis =>
      'Xoay đối tượng quanh đường thẳng bất kỳ trong không gian';

  @override
  String get helpScale3d =>
      'Thay đổi tỷ lệ đối tượng quanh một điểm trong không gian';

  @override
  String get helpMirror3d => 'Đối xứng đối tượng qua mặt phẳng bất kỳ';

  @override
  String get helpArray3d =>
      'Sao chép đối tượng theo hàng, cột và tầng, hoặc quanh một trục';

  @override
  String get promptAxisThrough => 'Chỉ định một điểm trên trục';

  @override
  String get promptAxisCurve => 'Chọn đường thẳng, đường tròn hoặc cung';

  @override
  String get promptAxisDirection => 'Chỉ định hướng của trục';

  @override
  String get promptAngleOrStart => 'Chỉ định góc xoay hoặc điểm bắt đầu';

  @override
  String get promptPlaneFirst =>
      'Chỉ định điểm thứ nhất trên mặt phẳng đối xứng';

  @override
  String get promptPlaneSecond =>
      'Chỉ định điểm thứ hai trên mặt phẳng đối xứng';

  @override
  String get promptPlaneThird => 'Chỉ định điểm thứ ba trên mặt phẳng đối xứng';

  @override
  String get promptPlaneThrough => 'Chỉ định một điểm trên mặt phẳng';

  @override
  String get promptPlaneFacing => 'Chỉ định điểm mà mặt phẳng hướng tới';

  @override
  String get promptPlaneObject =>
      'Chọn đường tròn, cung, đa tuyến phẳng hoặc mặt';

  @override
  String get promptArrayType => 'Chỉ định kiểu mảng';

  @override
  String get promptArrayLevels => 'Nhập số tầng <1>';

  @override
  String get promptArrayLevelGap => 'Chỉ định khoảng cách giữa các tầng';

  @override
  String get promptArrayTurn => 'Xoay các bản sao?';

  @override
  String get noteNoAxis => 'Đối tượng đó không có trục';

  @override
  String get noteNoPlane => 'Đối tượng đó không phẳng';

  @override
  String get keywordXaxis => 'Trục X';

  @override
  String get keywordYaxis => 'Trục Y';

  @override
  String get keywordZaxis => 'Trục Z';

  @override
  String get keywordFree => 'Tự do';

  @override
  String get keywordView => 'Khung nhìn';

  @override
  String get keywordPolar => 'Cực';

  @override
  String get commandScanSlice => 'Cắt bản quét';

  @override
  String get helpScanSlice =>
      'Cắt bản quét 3D thành đường thẳng, cung và đường tròn';

  @override
  String get promptScanSlice =>
      'Nhấp vào bản quét tại độ cao cần cắt, hoặc nhập độ cao';

  @override
  String get promptScanSliceFrom => 'Nhấp vào điểm mà mặt cắt đứng đi qua';

  @override
  String get promptScanSliceTo => 'Nhấp vào điểm thứ hai của mặt cắt đứng';

  @override
  String get promptScanThickness =>
      'Nhập độ dày của lớp điểm, hoặc nhấn Enter để tự động';

  @override
  String get promptScanCutting => 'Đang tìm đường thẳng và cung…';

  @override
  String get keywordUpright => 'Đứng';

  @override
  String get keywordLevel => 'Ngang';

  @override
  String get keywordThickness => 'Độ dày';

  @override
  String get noteScanNothingCut =>
      'Không tìm thấy đường nào ở đó. Hãy thử độ cao hoặc chỗ khác.';

  @override
  String noteScanCut(int count) {
    return 'Đã vẽ $count đường bao trên lớp Scan slice';
  }

  @override
  String get noteSheetMetalSize =>
      'Chi tiết kim loại tấm không được thay đổi tỷ lệ: hãy sửa kích thước của chúng';

  @override
  String get noteDimUnsure =>
      'Không thể biết kích thước thật giữa các điểm này từ hình chiếu này, nên kích thước hiển thị dấu hỏi màu đỏ. Hãy chọn các điểm trên cạnh của chi tiết, hoặc một hình chiếu thể hiện chi tiết nhìn thẳng.';

  @override
  String get noteDimAtAngle =>
      'Khung nhìn này nghiêng nên kích thước là kích thước trên trang giấy. Hãy chọn cả hai điểm trên cạnh của mô hình để có kích thước thật.';

  @override
  String get commandHelix => 'Đường xoắn ốc';

  @override
  String get helpHelix => 'Vẽ đường xoắn ốc để quét lò xo hoặc ren dọc theo';

  @override
  String promptHelixTopRadius(String radius) {
    return 'Chỉ định bán kính trên <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return 'Chỉ định đường kính trên <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'Chỉ định chiều cao đường xoắn ốc <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return 'Chỉ định số vòng <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return 'Chỉ định chiều cao mỗi vòng <$pitch>';
  }

  @override
  String get noteHelixTurns => 'Đường xoắn ốc có thể có tối đa 500 vòng.';

  @override
  String get keywordTurns => 'Số vòng';

  @override
  String get keywordPitch => 'Bước xoắn';

  @override
  String get keywordLeftHand => 'Trái';

  @override
  String get keywordRightHand => 'Phải';

  @override
  String get noteFitsRefuse =>
      'Các mối ghép không cho phép, không có gì được di chuyển';

  @override
  String get noteFitsShort => 'Các mối ghép không cho nó đến hẳn vị trí đó';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Số chi tiết ghép di chuyển theo: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Số chi tiết mất mối ghép: $countString';
  }

  @override
  String get commandViewportSettings => 'Cài đặt khung nhìn';

  @override
  String get helpVpset => 'Tên, tỉ lệ, hướng nhìn và khóa của khung nhìn';

  @override
  String get promptViewportSetting => 'Thay đổi gì';

  @override
  String get promptViewportName => 'Tên khung nhìn';

  @override
  String get promptViewportScale => 'Tỉ lệ, ví dụ 1:50';

  @override
  String get promptViewportView => 'Nhìn từ hướng nào';

  @override
  String get noteViewportLocked =>
      'Khung nhìn đang bị khóa. Hãy mở khóa để đổi tỉ lệ hoặc hướng nhìn.';

  @override
  String get keywordOn => 'Bật';

  @override
  String get keywordUnlock => 'Mở khóa';

  @override
  String get viewCurrent => 'Hướng nhìn 3D hiện tại';

  @override
  String get viewTop => 'Trên';

  @override
  String get viewBottom => 'Dưới';

  @override
  String get viewFront => 'Trước';

  @override
  String get viewBack => 'Sau';

  @override
  String get viewLeft => 'Trái';

  @override
  String get viewRight => 'Phải';

  @override
  String get viewSouthwest => 'Trục đo tây nam';

  @override
  String get viewSoutheast => 'Trục đo đông nam';

  @override
  String get viewNortheast => 'Trục đo đông bắc';

  @override
  String get viewNorthwest => 'Trục đo tây bắc';

  @override
  String get commandViewBase => 'Hình chiếu 2D';

  @override
  String get commandViewProj => 'Hình chiếu cạnh';

  @override
  String get commandFlatshot => 'Đường phẳng';

  @override
  String get helpViewBase =>
      'Vẽ chi tiết 3D từ một phía, rồi các phía bên cạnh';

  @override
  String get helpViewProj => 'Vẽ các phía bên cạnh một hình chiếu 2D';

  @override
  String get helpFlatshot =>
      'Vẽ chi tiết 3D như đang nhìn thấy bằng đường nét đơn';

  @override
  String get promptSelectParts =>
      'Chọn chi tiết 3D, hoặc nhấn Enter để lấy cả mô hình';

  @override
  String get promptViewSide => 'Chọn phía để nhìn';

  @override
  String promptViewScale(String scale) {
    return 'Nhập tỷ lệ của hình chiếu, ví dụ 1:10 <$scale>';
  }

  @override
  String get promptSelectView => 'Chọn một hình chiếu 2D';

  @override
  String get promptViewPosition => 'Chỉ định vị trí của hình chiếu';

  @override
  String get promptProjectedView =>
      'Chỉ định vị trí hình chiếu cạnh, hoặc nhấn Enter để kết thúc';

  @override
  String get noteNoParts => 'Không có chi tiết 3D nào để vẽ';

  @override
  String get noteHiddenLinesOn => 'Nét khuất sẽ hiện';

  @override
  String get noteHiddenLinesOff => 'Nét khuất sẽ không hiện';

  @override
  String get noteTangentLinesOn => 'Đường tiếp tuyến sẽ hiện';

  @override
  String get noteTangentLinesOff => 'Đường tiếp tuyến sẽ không hiện';

  @override
  String noteNotAScale(String text) {
    return '$text không phải là tỷ lệ';
  }

  @override
  String get keywordOrientation => 'Hướng';

  @override
  String get keywordHidden => 'Nét khuất';

  @override
  String get keywordTangent => 'Đường tiếp tuyến';

  @override
  String get keywordThirdAngle => 'Góc thứ ba';

  @override
  String get keywordFirstAngle => 'Góc thứ nhất';

  @override
  String get keywordSwIso => 'Trục đo tây nam';

  @override
  String get keywordSeIso => 'Trục đo đông nam';

  @override
  String get keywordNeIso => 'Trục đo đông bắc';

  @override
  String get keywordNwIso => 'Trục đo tây bắc';

  @override
  String get promptExtrudeFrom =>
      'Chỉ định một điểm, rồi đầu kia lệch sang bên bao xa';

  @override
  String get promptExtrudeTo => 'Chỉ định đầu kia đi tới đâu từ điểm đó';

  @override
  String get promptExtrudePath =>
      'Chọn đường thẳng nghiêng hoặc đường cong để đi theo';

  @override
  String get keywordPath => 'Đường dẫn';

  @override
  String get keywordSmooth => 'Trơn';

  @override
  String get keywordStraight => 'Thẳng';

  @override
  String get keywordNormal => 'Hai đầu vuông góc';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count kích thước trên bố cục không còn khớp với mô hình. Chúng được đánh dấu đỏ: hãy kéo các đầu đến đúng vị trí.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => 'Hình cắt';

  @override
  String get helpViewSection =>
      'Cắt chi tiết theo một đường trên hình chiếu 2D';

  @override
  String get promptSectionStart => 'Chỉ định điểm đầu của đường cắt';

  @override
  String get promptSectionNext => 'Chỉ định điểm tiếp theo của đường cắt';

  @override
  String get promptSectionMiddle =>
      'Chỉ định nơi kết thúc vết cắt, ở giữa chi tiết';

  @override
  String get promptSectionPosition => 'Chỉ định vị trí của hình cắt';

  @override
  String get keywordFullSection => 'Cắt toàn bộ';

  @override
  String get keywordHalfSection => 'Cắt một nửa';

  @override
  String get keywordSteppedSection => 'Cắt bậc';

  @override
  String get commandScanFit => 'Khớp chi tiết với bản quét';

  @override
  String get helpScanFit =>
      'Khớp một chi tiết kim loại tấm chỉnh sửa được với bản quét 3D của nó';

  @override
  String get commandScanCompare => 'So sánh bản quét với chi tiết';

  @override
  String get helpScanCompare =>
      'Hiển thị bằng màu bản quét 3D cách các chi tiết bao xa';

  @override
  String get keywordRound => 'Làm tròn';

  @override
  String get keywordOtherside => 'Mặt kia';

  @override
  String promptScanFit(String size) {
    return 'Nhấn Enter để khớp chi tiết kim loại tấm với bản quét, kích thước làm tròn đến $size';
  }

  @override
  String promptScanFitPick(String size) {
    return 'Nhấp vào bản quét cần khớp chi tiết kim loại tấm, kích thước làm tròn đến $size';
  }

  @override
  String get promptScanFitRound =>
      'Nhập mức làm tròn kích thước, hoặc 0 để giữ nguyên như đã đo';

  @override
  String get promptScanFitThickness =>
      'Nhập độ dày của tấm, hoặc nhấn Enter để đo';

  @override
  String get promptScanFitting => 'Đang tìm các mặt phẳng, chỗ uốn và lỗ…';

  @override
  String get promptScanComparing => 'Đang đo từ bản quét đến các chi tiết…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return 'Tấm dày $thickness (đo được $measured), chỗ uốn: $bends, lỗ: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return 'Tấm dày $thickness, chỗ uốn: $bends, lỗ: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'Một nửa bản quét cách chi tiết không quá $half, 95% không quá $most';
  }

  @override
  String get noteScanUnproven =>
      'Chưa được kiểm chứng trên bản quét thật. Hãy kiểm tra kích thước trên chi tiết thật trước khi chế tạo.';

  @override
  String get noteScanSideUnknown =>
      'Bản quét không cho biết vật liệu nằm ở phía nào. Nếu sai, hãy hoàn tác và dùng “Mặt kia”.';

  @override
  String get noteScanOtherSideOn => 'Vật liệu nằm ở phía bên kia của bản quét';

  @override
  String get noteScanOtherSideOff =>
      'Vật liệu nằm ở phía có khả năng nhất của bản quét';

  @override
  String noteScanLeftOut(int count) {
    return 'Số mảnh phẳng bị bỏ qua vì không tìm thấy chỗ uốn nối chúng: $count';
  }

  @override
  String noteScanGaps(int count) {
    return 'Số chỗ thiếu trong bản quét đã được lấp: $count. Hãy kiểm tra không có chỗ nào là lỗ.';
  }

  @override
  String get noteScanFewEdges =>
      'Các cạnh của tấm hầu như không có trong bản quét, nên đường bao kém chắc chắn hơn';

  @override
  String get noteScanOneSide =>
      'Chỉ một mặt của tấm có trong bản quét, nên không đo được độ dày';

  @override
  String get noteScanNoSheet => 'Không tìm thấy tấm phẳng nào trong bản quét';

  @override
  String get noteScanNoFit =>
      'Không có chi tiết kim loại tấm nào khớp với bản quét';

  @override
  String get noteScanNoPart => 'Không có chi tiết nào gần bản quét';

  @override
  String get scanLegendInside => 'Bên trong';

  @override
  String get scanLegendOutside => 'Bên ngoài';

  @override
  String get scanLegendFar => 'Màu xám là không gần chi tiết nào';

  @override
  String get commandViewEdit => 'Sửa hình chiếu';

  @override
  String get helpViewEdit => 'Thay đổi các đường và tỷ lệ của hình chiếu 2D';

  @override
  String get promptSelectViews => 'Chọn các hình chiếu 2D';

  @override
  String get promptEditView =>
      'Chọn nội dung cần thay đổi hoặc nhấn Enter để kết thúc';

  @override
  String get noteNoViews =>
      'Không có hình chiếu 2D nào của chi tiết 3D trong số này';

  @override
  String get noteCenterLinesOn => 'Sẽ hiển thị đường tâm';

  @override
  String get noteCenterLinesOff => 'Sẽ không hiển thị đường tâm';

  @override
  String get keywordCenterLines => 'Đường tâm';

  @override
  String get commandFourViews => 'Bốn hình chiếu';

  @override
  String get helpVports =>
      'Hình chiếu trước, trên, cạnh và góc của mô hình trên bố cục';

  @override
  String promptFourViews(String projection) {
    return 'Góc đầu tiên cho bốn hình chiếu ($projection)';
  }

  @override
  String get noteNothingToShow =>
      'Không có gì trong mô hình để hiển thị, hoặc không đủ chỗ cho các hình chiếu.';

  @override
  String get commandAlignViewport => 'Căn chỉnh khung nhìn';

  @override
  String get helpVpalign => 'Căn nội dung của khung nhìn theo khung nhìn khác';

  @override
  String get promptAlignViewportTo => 'Khung nhìn dùng làm chuẩn';

  @override
  String get promptAlignViewport => 'Khung nhìn cần căn chỉnh';

  @override
  String get noteViewportsNotInLine =>
      'Hai hình chiếu này không có hướng chung để căn chỉnh.';

  @override
  String get selectLayerObjects => 'Chọn các đối tượng của lớp';

  @override
  String get zoomToLayer => 'Thu phóng đến lớp';

  @override
  String noteNothingOnLayer(String layer) {
    return 'Không có gì trên lớp $layer để hiển thị hoặc chọn ở đây.';
  }

  @override
  String get commandLayerCurrent => 'Đặt lớp làm hiện hành';

  @override
  String get commandToCurrentLayer => 'Chuyển sang lớp hiện hành';

  @override
  String get commandThawLayers => 'Bỏ đóng băng tất cả lớp';

  @override
  String get commandTurnOnLayers => 'Bật tất cả lớp';

  @override
  String get promptLayerObject => 'Chọn một đối tượng trên lớp';

  @override
  String noteCurrentLayer(String name) {
    return 'Lớp hiện hành: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => 'Không thể đóng băng lớp hiện hành';

  @override
  String get commandViewportLayers => 'Lớp của khung nhìn';

  @override
  String get helpVplayer => 'Ẩn hoặc đổi màu lớp chỉ trong một khung nhìn';

  @override
  String get promptViewportLayers =>
      'Bấm vào một đối tượng trên lớp hoặc nhập tên lớp';

  @override
  String promptViewportLayer(String layers) {
    return '$layers trong khung nhìn này';
  }

  @override
  String get promptLayerColor => 'Số màu (1 đến 255) hoặc đỏ,lục,lam';

  @override
  String noteNoSuchLayer(String name) {
    return 'Không có lớp nào tên là $name';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name không phải là màu';
  }

  @override
  String get keywordReset => 'Đặt lại';

  @override
  String onlyInViewport(String viewport) {
    return 'Chỉ trong $viewport';
  }

  @override
  String get colorInViewport => 'Màu trong khung nhìn này';

  @override
  String get colorAsLayer => 'Giống như lớp';

  @override
  String get undoRenameBlock => 'Đổi tên khối';

  @override
  String get undoDeleteBlock => 'Xóa khối';

  @override
  String get selectBlockCopies => 'Chọn các bản sao của khối';

  @override
  String get zoomToBlockCopies => 'Thu phóng tới các bản sao của khối';

  @override
  String noteBlockNotHere(String name) {
    return 'Khối \"$name\" không có bản sao nào ở đây để hiển thị hoặc chọn.';
  }

  @override
  String get commandViewDetail => 'Hình trích';

  @override
  String get helpViewDetail => 'Vẽ một phần của hình chiếu 2D ở tỷ lệ lớn hơn';

  @override
  String get promptDetailCenter => 'Chỉ định tâm của hình trích';

  @override
  String get promptDetailRadius => 'Chỉ định bán kính của hình trích';

  @override
  String get promptDetailPosition => 'Chỉ định vị trí của hình trích';

  @override
  String get commandViewBreak => 'Cắt lìa hình chiếu';

  @override
  String get helpViewBreak => 'Bỏ phần giữa của hình chiếu 2D dài';

  @override
  String get promptBreakStart => 'Chỉ định nơi bắt đầu cắt lìa';

  @override
  String get promptBreakEnd => 'Chỉ định nơi kết thúc cắt lìa';

  @override
  String get noteBreakTooShort => 'Đoạn cắt lìa quá ngắn để bỏ bớt';

  @override
  String get keywordRestoreView => 'Khôi phục';

  @override
  String get commandViewUpdate => 'Cập nhật hình chiếu';

  @override
  String get helpViewUpdate =>
      'Vẽ lại các hình chiếu 2D sau khi chi tiết thay đổi';

  @override
  String get promptUpdateViews =>
      'Chọn các hình chiếu 2D hoặc nhấn Enter để chọn tất cả';

  @override
  String get noteViewsUpdated => 'Các hình chiếu đã được cập nhật';

  @override
  String get noteViewsKept =>
      'Hình chiếu của các chi tiết không còn nữa được giữ nguyên. Các hình khác đã được cập nhật.';

  @override
  String get commandRuledShell => 'Vỏ kẻ';

  @override
  String get helpRuledShell => 'Uốn tấm giữa hai đường bao, như làm ống gió';

  @override
  String get keywordInside => 'Bên trong';

  @override
  String get keywordOutside => 'Bên ngoài';

  @override
  String get promptRuledLower => 'Chọn đường bao dưới, kín hoặc hở';

  @override
  String get promptRuledUpper => 'Chọn đường bao trên';

  @override
  String promptRuledHeight(String distance) {
    return 'Chỉ định chiều cao của đường bao trên so với đường dưới <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return 'Chỉ định độ dày tấm <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return 'Chỉ định bán kính uốn trong <$distance>';
  }

  @override
  String get noteRuledOutline =>
      'Hãy chọn đường tròn, cung tròn hoặc đa tuyến không có đường cong tự do.';

  @override
  String get noteRuledMixed => 'Cả hai đường bao phải cùng kín hoặc cùng hở.';

  @override
  String get commandXattach => 'Đính kèm bản vẽ';

  @override
  String get commandXref => 'Tham chiếu ngoài';

  @override
  String get helpXref => 'Tải lại, tháo hoặc nhập tham chiếu ngoài';

  @override
  String promptXrefPlace(String name) {
    return 'Chỉ định vị trí của $name';
  }

  @override
  String get promptXrefName => 'Nhập tên tham chiếu';

  @override
  String promptXrefAction(String name) {
    return 'Làm gì với $name?';
  }

  @override
  String get noteNoXrefs => 'Bản vẽ này không hiển thị tệp nào khác.';

  @override
  String noteXrefNotRead(String name) {
    return 'Chưa đọc tệp của $name.';
  }

  @override
  String get keywordReload => 'Tải lại';

  @override
  String get keywordDetach => 'Tháo';

  @override
  String get keywordBind => 'Nhập';

  @override
  String get noteSheetJoinAlone =>
      'Mỗi lần chỉ ghép khối đặc vào một chi tiết kim loại tấm. Các chi tiết khác đã được bỏ qua.';

  @override
  String get commandPull => 'Đẩy và kéo';

  @override
  String get helpPull => 'Kéo một mặt phẳng của khối đặc ra hoặc đẩy vào';

  @override
  String get promptPullFace => 'Chọn một mặt phẳng của khối đặc';

  @override
  String get promptPullDistance =>
      'Chỉ định khoảng kéo mặt ra, nhỏ hơn 0 để đẩy vào';

  @override
  String get notePullFlat => 'Chỉ có thể kéo các mặt phẳng của khối đặc.';

  @override
  String get notePullSheet =>
      'Không thể kéo mặt của chi tiết kim loại tấm. Hãy thay đổi chiều dài các mép gập.';

  @override
  String get notePullLinked => 'Chi tiết đó thuộc tệp khác. Hãy thay đổi ở đó.';

  @override
  String get notePullNone => 'Không có khối đặc nào tại điểm đó.';

  @override
  String get commandCutView => 'Cắt mở';

  @override
  String get helpCutView =>
      'Cắt khung nhìn 3D bằng một mặt phẳng để nhìn vào trong';

  @override
  String get promptCutFace =>
      'Nhấp vào một mặt để cắt dọc theo nó, hoặc bên trong lỗ để cắt qua giữa lỗ';

  @override
  String get promptCutAt => 'Nhấp hoặc nhập vị trí cắt';

  @override
  String get noteCutNothing => 'Không có gì trong 3D để cắt.';

  @override
  String get keywordFlip => 'Lật';

  @override
  String get commandShell => 'Khoét rỗng';

  @override
  String get helpShell => 'Khoét rỗng khối đặc, để hở một số mặt';

  @override
  String get promptShellFaces => 'Nhấp vào các mặt của khối đặc sẽ để hở';

  @override
  String promptShellWall(String thickness) {
    return 'Nhấp thêm mặt để hở, hoặc nhập độ dày thành, nhỏ hơn 0 để thành ở bên ngoài <$thickness>';
  }

  @override
  String get noteShellOther => 'Mọi mặt phải thuộc cùng một khối đặc.';

  @override
  String get noteShellSheet => 'Không thể khoét rỗng chi tiết kim loại tấm.';

  @override
  String get keywordClosed => 'Kín';

  @override
  String get commandMaterial => 'Vật liệu';

  @override
  String get helpMaterial =>
      'Cho biết chi tiết làm bằng gì, để hiển thị và tính khối lượng';

  @override
  String get promptMaterialParts => 'Chọn chi tiết';

  @override
  String promptMaterialNow(String material) {
    return 'Chọn vật liệu, hiện tại $material';
  }

  @override
  String get promptMaterial => 'Chọn vật liệu';

  @override
  String get promptMaterialName => 'Nhập tên vật liệu';

  @override
  String promptMaterialDensity(String density) {
    return 'Nhập khối lượng riêng theo g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => 'Chọn độ bóng của bề mặt';

  @override
  String get noteMaterialNone =>
      'Không có đối tượng nào là chi tiết có thể gán vật liệu.';

  @override
  String get noteMaterialDensity => 'Khối lượng riêng phải lớn hơn không.';

  @override
  String noteMaterialMass(String mass) {
    return 'Khối lượng: $mass kg';
  }

  @override
  String get keywordOther => 'Khác';

  @override
  String get keywordNone => 'Không có';

  @override
  String get keywordFinish => 'Bề mặt';

  @override
  String get materialSteel => 'Thép';

  @override
  String get materialStainless => 'Thép không gỉ';

  @override
  String get materialGalvanized => 'Thép mạ kẽm';

  @override
  String get materialPainted => 'Thép sơn';

  @override
  String get materialAluminum => 'Nhôm';

  @override
  String get materialBrass => 'Đồng thau';

  @override
  String get materialCopper => 'Đồng';

  @override
  String get materialPlastic => 'Nhựa';

  @override
  String get materialRubber => 'Cao su';

  @override
  String get materialWood => 'Gỗ';

  @override
  String get finishPlain => 'Thường';

  @override
  String get finishMatte => 'Mờ';

  @override
  String get finishGlossy => 'Bóng';

  @override
  String get finishBrushed => 'Chải xước';

  @override
  String get finishPolished => 'Đánh bóng';

  @override
  String get commandLight => 'Ánh sáng';

  @override
  String get helpLight => 'Chọn hướng ánh sáng trong khung nhìn 3D';

  @override
  String get promptLight => 'Nhấp vào nơi ánh sáng chiếu tới';

  @override
  String promptLightSide(String angle) {
    return 'Nhập góc từ bên phải, theo độ, âm cho bên trái <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return 'Nhập hướng trên mặt bằng, theo độ tính từ X <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return 'Nhập góc từ phía trên, theo độ <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return 'Nhập độ sáng theo phần trăm <$percent>';
  }

  @override
  String get noteLightNoView => 'Hãy xoay bản vẽ trong 3D trước.';

  @override
  String get noteLightBrightness => 'Độ sáng phải từ 20 đến 300 phần trăm.';

  @override
  String get keywordBrightness => 'Độ sáng';

  @override
  String get keywordViewer => 'Người xem';

  @override
  String get keywordModel => 'Mô hình';
}
