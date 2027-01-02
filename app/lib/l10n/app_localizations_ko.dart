// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'DWG, DXF, DGN 도면 보기 및 편집';

  @override
  String get openDrawing => '도면 열기';

  @override
  String get newDrawing => '새 도면';

  @override
  String get sampleModel => '샘플 모델';

  @override
  String dropHint(String shortcut) {
    return '또는 여기에 파일을 놓기 · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 및 V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => '최근 파일';

  @override
  String get clearRecent => '지우기';

  @override
  String get removeFromList => '목록에서 제거';

  @override
  String get cancel => '취소';

  @override
  String get ok => '확인';

  @override
  String get close => '닫기';

  @override
  String get discardTitle => '변경 내용을 취소하시겠습니까?';

  @override
  String discardBody(String name) {
    return '$name에 저장하지 않은 변경 내용이 있습니다.';
  }

  @override
  String get discard => '버리기';

  @override
  String overwriteTitle(String name) {
    return '$name을(를) 덮어쓰시겠습니까?';
  }

  @override
  String overwriteOmitted(String items) {
    return '파일에서 제거됨: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return '단순화되어 저장됨: $items';
  }

  @override
  String get overwriteUnreadable => '이 파일의 일부를 읽을 수 없었으며 해당 부분은 손실됩니다.';

  @override
  String dgnUnsaved(String items) {
    return 'DGN으로 저장할 수 없는 변경 사항: $items';
  }

  @override
  String get dgnCheckFile =>
      'DGN 저장은 새로운 기능입니다. 저장한 파일을 사용하기 전에 MicroStation에서 확인하세요.';

  @override
  String get saveCopy => '사본 저장…';

  @override
  String get overwrite => '덮어쓰기';

  @override
  String get untitled => '제목 없음';

  @override
  String get drawing => '도면';

  @override
  String get dxfFileType => 'DXF 도면';

  @override
  String get dgnFileType => 'DGN 도면';

  @override
  String get drawingsFileType => '도면';

  @override
  String couldNotSave(String name, String error) {
    return '$name을(를) 저장할 수 없습니다: $error';
  }

  @override
  String saved(String name) {
    return '$name 저장됨';
  }

  @override
  String couldNotOpenPicker(String error) {
    return '파일 선택기를 열 수 없습니다: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '$name을(를) 읽을 수 없습니다. 이동되었거나 삭제되었을 수 있습니다.';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 도면의 일부를 읽을 수 없습니다(오류 $countString개). 도면 정보를 확인하십시오.',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'DWG, DXF, DGN, STEP, IGES, SAT 또는 PDF 파일이 아닙니다';

  @override
  String couldNotRead(String name, String error) {
    return '$name을(를) 읽을 수 없습니다: $error';
  }

  @override
  String opening(String name) {
    return '$name 여는 중…';
  }

  @override
  String get dropToOpen => 'DWG, DXF, DGN, STEP, IGES, SAT 또는 PDF 파일을 놓아서 열기';

  @override
  String get info => '정보';

  @override
  String get dismiss => '닫기';

  @override
  String repeatCommand(String command) {
    return '$command 반복';
  }

  @override
  String get undo => '명령 취소';

  @override
  String undoNamed(String label) {
    return '명령 취소: $label';
  }

  @override
  String get redo => '명령 복구';

  @override
  String redoNamed(String label) {
    return '명령 복구: $label';
  }

  @override
  String get deselectAll => '모두 선택 해제';

  @override
  String get selectAll => '모두 선택';

  @override
  String get undoPaste => '붙여넣기';

  @override
  String get propertiesTab => '특성';

  @override
  String get layersTab => '도면층';

  @override
  String get zoomOut => '축소 (−)';

  @override
  String get zoomIn => '확대 (+)';

  @override
  String get zoomExtentsHome => '범위 줌 (Home)';

  @override
  String get zoomExtents => '범위 줌';

  @override
  String get zoomSelection => '선택 항목으로 줌';

  @override
  String get propertiesAndLayers => '특성 및 도면층';

  @override
  String get fileMenu => '파일';

  @override
  String get openFile => '열기…';

  @override
  String get save => '저장';

  @override
  String get saveAsDxf => 'DXF로 저장…';

  @override
  String get saveAsDgn => 'DGN으로 저장…';

  @override
  String get addShxFonts => '글꼴 추가…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '글꼴 $countString개를 추가했습니다',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => '선택한 파일 중 글꼴이 없습니다';

  @override
  String get language => '언어';

  @override
  String get languageSystem => '시스템 기본값';

  @override
  String get toolSelect => '선택';

  @override
  String get toolPan => '초점이동';

  @override
  String get toolZoomWindow => '윈도우 줌 (Z)';

  @override
  String get toolMeasure => '측정 (DI)';

  @override
  String get showLineweights => '선가중치 표시';

  @override
  String get darkBackground => '어두운 배경';

  @override
  String get backgroundColors => '배경색';

  @override
  String get colorTypedHint =>
      '색을 고르거나 #F5F0E1 또는 245,240,225처럼 입력하세요. 도면과 인쇄물은 바뀌지 않습니다.';

  @override
  String get colorBlack => '검은색';

  @override
  String get colorCream => '크림색';

  @override
  String get displayMenu => '표시';

  @override
  String get drawingInfo => '도면 정보';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도면 정보 (판독 메시지 $countString개)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => '그리기 및 수정';

  @override
  String get paletteDraw => '그리기';

  @override
  String get paletteModify => '수정';

  @override
  String get hintDragZoomBox => '상자를 끌어서 해당 영역으로 줌';

  @override
  String get hintMeasureFirstClick => '첫 번째 점 클릭 · 정점에 스냅';

  @override
  String get hintMeasureFirstTap => '첫 번째 점 탭 · 정점에 스냅';

  @override
  String get hintMeasureSecondClick => '두 번째 점 클릭';

  @override
  String get hintMeasureSecondTap => '두 번째 점 탭';

  @override
  String get doneEsc => '완료 (Esc)';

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
      other: '도면층 $visibleString/$totalString',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString개 선택됨';
  }

  @override
  String get statusGrid => '그리드';

  @override
  String get statusSnap => '스냅';

  @override
  String get statusPolar => '극좌표';

  @override
  String get statusOsnap => '객체 스냅';

  @override
  String get statusOrtho => '직교';

  @override
  String get statusGridTooltip => '그리드 표시 (F7)';

  @override
  String get statusSnapTooltip => '그리드에 스냅 (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return '극좌표 추적, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => '객체 스냅 (F3)';

  @override
  String get statusOrthoTooltip => '직교 모드 (F8)';

  @override
  String get typeACommand => '명령 입력';

  @override
  String get typeAValue => '값 입력';

  @override
  String get valueHint => '값, x,y 또는 @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => '형식';

  @override
  String get infoVersion => '버전';

  @override
  String get infoUnits => '단위';

  @override
  String get infoModelEntities => '모형 객체';

  @override
  String get infoLayers => '도면층';

  @override
  String get infoBlocks => '블록';

  @override
  String get infoLayouts => '배치';

  @override
  String get infoNone => '없음';

  @override
  String get unitsNotSet => '설정 안 됨';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': '인치',
      'feet': '피트',
      'miles': '마일',
      'millimeters': '밀리미터',
      'centimeters': '센티미터',
      'meters': '미터',
      'kilometers': '킬로미터',
      'other': '단위 없음',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => '문제 없이 읽었습니다.';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '판독 메시지 ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…외 $countString개';
  }

  @override
  String get noSelection => '선택 없음';

  @override
  String get currentLayer => '현재 도면층';

  @override
  String get selectionHelp =>
      '객체를 선택하면 특성을 보고 변경할 수 있습니다. 클릭하여 선택하고, 왼쪽에서 오른쪽으로 끌면 윈도우 선택, 오른쪽에서 왼쪽으로 끌면 걸치기 선택입니다.';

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

    return '모두 ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => '일반';

  @override
  String get sectionGeometry => '형상';

  @override
  String get sectionAttributes => '속성';

  @override
  String get propLayer => '도면층';

  @override
  String get propColor => '색상';

  @override
  String get propLinetype => '선종류';

  @override
  String get propLineweight => '선가중치';

  @override
  String get varies => '*다양함*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => '시작 X';

  @override
  String get propStartY => '시작 Y';

  @override
  String get propEndX => '끝 X';

  @override
  String get propEndY => '끝 Y';

  @override
  String get propLength => '길이';

  @override
  String get propAngle => '각도';

  @override
  String get propCenterX => '중심 X';

  @override
  String get propCenterY => '중심 Y';

  @override
  String get propRadius => '반지름';

  @override
  String get propDiameter => '지름';

  @override
  String get propCircumference => '원주';

  @override
  String get propArea => '면적';

  @override
  String get propStartAngle => '시작 각도';

  @override
  String get propEndAngle => '끝 각도';

  @override
  String get propArcLength => '호 길이';

  @override
  String get propVertices => '정점';

  @override
  String get propClosed => '닫힘';

  @override
  String get propGlobalWidth => '전역 폭';

  @override
  String get propContents => '내용';

  @override
  String get propHeight => '높이';

  @override
  String get propRotation => '회전';

  @override
  String get propPosition => '위치';

  @override
  String get propName => '이름';

  @override
  String get propScale => '축척';

  @override
  String get propScaleX => '축척 X';

  @override
  String get propScaleY => '축척 Y';

  @override
  String get propAttribute => '속성';

  @override
  String get propTag => '태그';

  @override
  String get propPrompt => '프롬프트';

  @override
  String get propDefault => '기본값';

  @override
  String get propInvisible => '숨김';

  @override
  String get propConstant => '상수';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => '범위 최소';

  @override
  String get propExtentsMax => '범위 최대';

  @override
  String get editText => '문자 편집';

  @override
  String get editAttributes => '속성 편집';

  @override
  String get editDefinition => '속성 정의 편집';

  @override
  String hintEditingBlock(String name) {
    return '$name 블록 편집 중. 변경 내용은 배치된 모든 곳에 표시됩니다.';
  }

  @override
  String get closeBlock => '블록 닫기';

  @override
  String get attributesNeedBlock => '먼저 속성이 있는 블록을 선택하세요.';

  @override
  String get editNeedsText => '먼저 문자를 선택하세요.';

  @override
  String get cut => '잘라내기';

  @override
  String get sheetMetal => '판금';

  @override
  String get sheetNeedsOutline => '먼저 닫힌 윤곽을 선택하세요. 안쪽의 닫힌 도형은 구멍이 됩니다.';

  @override
  String get sheetPart => '부품';

  @override
  String get sheetThickness => '두께';

  @override
  String get sheetBendRadius => '굽힘 반지름';

  @override
  String get sheetKFactor => 'K 계수';

  @override
  String get sheetAddFlange => '플랜지 추가';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '플랜지 $numberString';
  }

  @override
  String get sheetDirection => '방향';

  @override
  String get sheetUp => '위로';

  @override
  String get sheetDown => '아래로';

  @override
  String get sheetBendOutside => '굽힘 바깥쪽';

  @override
  String get sheetMaterialOutside => '재료 바깥쪽';

  @override
  String get sheetMaterialInside => '재료 안쪽';

  @override
  String get sheetStartInset => '시작 간격';

  @override
  String get sheetEndInset => '끝 간격';

  @override
  String get sheetRelief => '굽힘 릴리프';

  @override
  String get sheetReliefNone => '없음';

  @override
  String get sheetReliefRectangular => '직사각형';

  @override
  String get sheetReliefRound => '둥근형';

  @override
  String get sheetUnbend => '굽힘 펴기';

  @override
  String get sheetFlat => '펼침';

  @override
  String get sheetFolded => '접힘';

  @override
  String get sheetFlatPattern => '전개도';

  @override
  String get sheetFlatSize => '크기';

  @override
  String get sheetBendTable => '굽힘 테이블';

  @override
  String get sheetAllowance => '굽힘 여유';

  @override
  String get sheetDeduction => '굽힘 공제';

  @override
  String get sheetProblemOverlap => '전개도에서 플랜지가 겹칩니다.';

  @override
  String get sheetProblemHoleOutside => '구멍이 가장자리를 벗어납니다.';

  @override
  String get sheetProblemHoleNearBend => '구멍이 굽힘에 너무 가까워 변형됩니다.';

  @override
  String get sheetSquared =>
      '이 부품의 벽은 판 두께 방향으로 비스듬히 잘려 모서리에서 만납니다. 여기서는 안쪽 너비에 맞춰 직각으로 잘랐습니다.';

  @override
  String sheetCantMake(String reason) {
    return '만들 수 없습니다: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => '평면';

  @override
  String get sheetViewFront => '정면';

  @override
  String get sheetViewRight => '우측면';

  @override
  String get sheetOpenPart => '부품 열기…';

  @override
  String get sheetPlaceFlat => '도면에 전개도 배치';

  @override
  String get sheetExportStl => '접힌 부품 내보내기(STL)…';

  @override
  String get sheetPartFileType => '판금 부품';

  @override
  String get exportPdf => 'PDF로 내보내기…';

  @override
  String get print => '인쇄…';

  @override
  String get exportPdfTitle => 'PDF로 내보내기';

  @override
  String get printTitle => '인쇄';

  @override
  String get exportButton => '내보내기';

  @override
  String get printPreview => '미리보기';

  @override
  String get pdfSheets => '시트';

  @override
  String get pdfPaper => '용지 크기';

  @override
  String get pdfPaperFromDrawing => '도면 설정대로';

  @override
  String get pdfPaperFit => '도면을 용지에 맞게 축척합니다.';

  @override
  String get pdfColors => '색상';

  @override
  String get pdfColorsDrawn => '도면과 같이';

  @override
  String get pdfColorsGray => '회색조';

  @override
  String get pdfColorsBlack => '모두 검은색';

  @override
  String get pdfFileType => 'PDF 문서';

  @override
  String get preparingPdf => 'PDF 준비 중…';

  @override
  String pdfMissingCharacters(String characters) {
    return '다음 문자는 포함할 수 없어 ?로 표시됩니다: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return '제외된 이미지: $files';
  }

  @override
  String couldNotPrint(String error) {
    return '인쇄할 수 없음: $error';
  }

  @override
  String get sheetBase => '베이스';

  @override
  String get sheetAddHem => '헴 추가';

  @override
  String get sheetStartMiter => '시작 마이터';

  @override
  String get sheetEndMiter => '끝 마이터';

  @override
  String get sheetReliefWidth => '릴리프 너비';

  @override
  String get sheetReliefDepth => '릴리프 깊이';

  @override
  String get sheetMeasure => '길이 기준';

  @override
  String get sheetMeasureOutside => '바깥 면';

  @override
  String get sheetMeasureTangent => '굽힘 끝';

  @override
  String get sheetMeasureInside => '안쪽 면';

  @override
  String get sheetBendOffset => '간격띄우기';

  @override
  String get sheetEdgeOptions => '모서리 옵션';

  @override
  String get sheetRadiusType => '반지름 유형';

  @override
  String get sheetRadiusInside => '안쪽';

  @override
  String get sheetRadiusOutside => '바깥쪽';

  @override
  String get sheetAngleType => '각도 유형';

  @override
  String get sheetAngleBend => '굽힘 각도';

  @override
  String get sheetAngleIncluded => '사잇각';

  @override
  String get sheetBendTangent => '굽힘에 접함';

  @override
  String get sheetStartExtension => '시작 연장';

  @override
  String get sheetEndExtension => '끝 연장';

  @override
  String get sheetAsPart => '부품과 동일';

  @override
  String get sheetAddEdge => '다른 모서리도 굽히기';

  @override
  String sheetHole(int number) {
    return '구멍 $number';
  }

  @override
  String get sheetRoundHole => '둥근 구멍';

  @override
  String get sheetRectangularHole => '직사각형 구멍';

  @override
  String get sheetWidth => '너비';

  @override
  String get sheetStartCorner => '시작 코너';

  @override
  String get sheetEndCorner => '끝 코너';

  @override
  String get sheetCornerOpen => '열림';

  @override
  String get sheetCornerMeet => '가장자리 맞닿음';

  @override
  String get sheetCornerCovers => '상대를 덮음';

  @override
  String get sheetCornerCovered => '상대에 덮임';

  @override
  String get sheetGap => '간격';

  @override
  String get sheetCloseCorners => '코너 닫기';

  @override
  String get propWidth => '폭';

  @override
  String get propViewLocked => '뷰 잠금';

  @override
  String get propViewOn => '켜기';

  @override
  String get propFrozenLayers => '동결된 도면층';

  @override
  String statusHidden(int count) {
    return '$count개 숨김';
  }

  @override
  String get solids => '솔리드';

  @override
  String get solidAdd => '추가';

  @override
  String get solidBox => '상자';

  @override
  String get solidWedge => '쐐기';

  @override
  String get solidCylinder => '원기둥';

  @override
  String get solidCone => '원뿔';

  @override
  String get solidSphere => '구';

  @override
  String get solidTorus => '토러스';

  @override
  String get solidExtrusion => '돌출';

  @override
  String get solidRevolution => '회전체';

  @override
  String get solidExtrude => '윤곽 돌출';

  @override
  String get solidRevolve => '윤곽 회전';

  @override
  String get solidOutlineHint =>
      '돌출하거나 회전하려면 먼저 도면에서 닫힌 윤곽을 선택하세요. 함께 선택한 선 하나가 회전축이 됩니다.';

  @override
  String get solidTopRadius => '윗면 반지름';

  @override
  String get solidTubeRadius => '튜브 반지름';

  @override
  String get solidVolume => '부피';

  @override
  String get solidDelete => '솔리드 삭제';

  @override
  String get solidOpen => '솔리드 열기…';

  @override
  String get solidExportStep => 'STEP 내보내기…';

  @override
  String get solidExportStl => 'STL 내보내기…';

  @override
  String get solidNeedsOutline => '먼저 닫힌 윤곽을 선택하세요.';

  @override
  String get statusTrack => '추적';

  @override
  String get statusTrackTooltip => '객체 스냅 추적 (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode. 설정하려면 마우스 오른쪽 버튼을 클릭하세요';
  }

  @override
  String get viewportLeave => '시트로 돌아가기';

  @override
  String get textStyles => '문자 스타일';

  @override
  String get textStyle => '문자 스타일';

  @override
  String get textStyleEdit => '문자 스타일 편집';

  @override
  String get propFont => '글꼴';

  @override
  String get fontDefault => '기본 글꼴';

  @override
  String get fontsOfComputer => '이 컴퓨터의 글꼴 사용…';

  @override
  String get fontBold => '굵게';

  @override
  String get fontItalic => '기울임꼴';

  @override
  String get textFixedHeight => '고정 높이(0: 묻기)';

  @override
  String get textWidthFactor => '폭 비율';

  @override
  String get textSlant => '기울기(°)';

  @override
  String get dimStyles => '치수 스타일';

  @override
  String get dimStyle => '치수 스타일';

  @override
  String get dimStyleAuto => '자동';

  @override
  String get dimStyleNew => '새 스타일';

  @override
  String get dimStyleTaken => '같은 이름의 스타일이 이미 있습니다.';

  @override
  String get dimStyleEdit => '치수 스타일 편집';

  @override
  String get dimTextHeight => '문자 높이';

  @override
  String get dimArrowSize => '화살표 크기';

  @override
  String get dimDecimals => '소수 자릿수';

  @override
  String get dimTrailingZeros => '뒤에 오는 0 표시';

  @override
  String get dimScale => '전체 축척';

  @override
  String get dimFactor => '측정 배율';

  @override
  String get dimPrefix => '접두사';

  @override
  String get dimSuffix => '접미사';

  @override
  String get dimArrowheads => '화살촉';

  @override
  String get dimArrow => '화살표';

  @override
  String get dimTick => '사선';

  @override
  String get dimTextPlace => '문자 위치';

  @override
  String get dimTextAbove => '선 위';

  @override
  String get dimTextInLine => '선 안';

  @override
  String get dimTextBelow => '선 아래';

  @override
  String get dimTextTurn => '문자 방향';

  @override
  String get dimTextAlong => '선을 따라';

  @override
  String get dimTextLevel => '수평';

  @override
  String get dimLineGap => '객체와의 간격';

  @override
  String get dimLinePast => '치수선 너머 연장';

  @override
  String get sheetAddJog => '단차 추가';

  @override
  String sheetJog(int number) {
    return '단차 $number';
  }

  @override
  String get sheetJogKeeps => '부품 크기 유지';

  @override
  String get sheetJogAdds => '부품에 더하기';

  @override
  String get sheetRoundStamp => '원형 스탬프';

  @override
  String get sheetRectangularStamp => '직사각형 스탬프';

  @override
  String get sheetAddLouvre => '루버';

  @override
  String sheetStamp(int number) {
    return '스탬프 $number';
  }

  @override
  String sheetLouvre(int number) {
    return '루버 $number';
  }

  @override
  String get sheetDepth => '깊이';

  @override
  String get sheetCornerRadius => '모서리 반지름';

  @override
  String get sheetOpenBottom => '바닥 열림';

  @override
  String get sheetMakeStamp => '스탬프로 바꾸기';

  @override
  String get sheetDeleteForm => '삭제';

  @override
  String get sheetProblemFormNoRoom =>
      '스탬프, 루버 또는 비드가 가장자리, 굽힘, 구멍 또는 다른 형상에 너무 가깝습니다.';

  @override
  String get paperPortrait => '세로';

  @override
  String get paperLandscape => '가로';

  @override
  String get solidUnion => '합집합';

  @override
  String get solidSubtraction => '차집합';

  @override
  String get solidIntersection => '교집합';

  @override
  String get solidPickOther => '결합할 솔리드를 클릭하세요.';

  @override
  String get solidPickTool => '빼낼 솔리드를 클릭하세요.';

  @override
  String get solidSeparate => '분리';

  @override
  String get solidPickEdges => '먼저 뷰에서 모서리를 클릭하세요.';

  @override
  String get solidRestoreEdges => '모서리 복원';

  @override
  String get view3d => '3D 뷰';

  @override
  String get backToPlan => '평면도로 돌아가기';

  @override
  String get viewFrom => '보는 방향';

  @override
  String get viewSouthwest => '남서 등각투영';

  @override
  String get viewSoutheast => '남동 등각투영';

  @override
  String get viewNortheast => '북동 등각투영';

  @override
  String get viewNorthwest => '북서 등각투영';

  @override
  String get viewBottom => '맨 아래';

  @override
  String get viewBack => '뒤';

  @override
  String get viewLeft => '왼쪽';

  @override
  String get styleWireframe => '와이어프레임';

  @override
  String get styleHidden => '숨은선';

  @override
  String get styleShaded => '음영처리';

  @override
  String get styleShadedWithEdges => '모서리 포함 음영처리';

  @override
  String get importPdf => 'PDF 가져오기…';

  @override
  String get importPdfAsDrawing => '도면으로 가져오기…';

  @override
  String get importPdfTitle => 'PDF 가져오기';

  @override
  String get importButton => '가져오기';

  @override
  String get importPdfPages => '페이지';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return '이 페이지($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '전체 $countString페이지';
  }

  @override
  String get importPdfScale => '축척';

  @override
  String get importPdfScaleHelp => '시트에 표시된 축척입니다. 길이가 실제 크기로 나옵니다.';

  @override
  String get importPdfScaleFound => 'PDF에서 찾았습니다.';

  @override
  String get importPdfInto => '가져올 위치';

  @override
  String get importPdfInclude => '포함';

  @override
  String get importPdfText => '문자';

  @override
  String get importPdfFills => '채워진 영역';

  @override
  String get importPdfPictures => '이미지';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name에서 객체 $countString개를 가져왔습니다',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures => '스캔 또는 이미지이므로 선을 하나씩 편집할 수 없습니다.';

  @override
  String importPdfLeftOut(String items) {
    return '제외됨: $items';
  }

  @override
  String importPdfNothing(String name) {
    return '$name에서 가져올 내용을 찾지 못했습니다';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name 파일은 암호로 보호되어 열 수 없습니다';
  }

  @override
  String picturesNotSaved(String files) {
    return 'PDF의 다음 이미지는 파일에 없습니다: $files';
  }

  @override
  String get sketch => '스케치';

  @override
  String get sketchEdit => '스케치 편집';

  @override
  String get sketchFinish => '완료';

  @override
  String get sketchConflict => '다른 구속조건 및 치수와 함께 성립할 수 없습니다.';

  @override
  String get sketchNeedless => '스케치에서 이미 만족하므로 필요하지 않습니다.';

  @override
  String get sketchHintSelect =>
      '선과 점을 클릭하여 구속하거나 끌어서 옮기세요. Shift를 누르면 선택에 추가됩니다.';

  @override
  String get sketchHintLine => '각 선의 시작점과 끝점을 클릭하세요. Esc를 누르면 끝납니다.';

  @override
  String get sketchHintRectangle => '마주 보는 두 모서리를 클릭하세요.';

  @override
  String get sketchHintCircle => '중심을 클릭한 다음 원 위의 점을 클릭하세요.';

  @override
  String get sketchHintArc => '호의 양 끝을 클릭한 다음 호 위의 점을 클릭하세요.';

  @override
  String get sketchHintFillet => '두 선 사이의 모서리를 클릭하여 둥글게 하세요.';

  @override
  String get sketchHintDimension => '선, 원 또는 두 객체를 클릭한 다음 치수 위치를 클릭하세요.';

  @override
  String get sketchCoincident => '일치';

  @override
  String get sketchParallel => '평행';

  @override
  String get sketchCollinear => '동일선상';

  @override
  String get sketchEqual => '같음';

  @override
  String get sketchSymmetric => '대칭';

  @override
  String get sketchConcentric => '동심';

  @override
  String get sketchFixed => '고정';

  @override
  String get sketchConstruction => '보조선';

  @override
  String get sketchConstraints => '구속조건';

  @override
  String get sketchPickFirst => '선, 원 또는 점을 선택하여 구속하세요.';

  @override
  String get sketchDimensions => '치수';

  @override
  String get sketchDefined => '완전히 정의됨';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '정해지지 않은 크기 또는 위치 $count개',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => '용지에 맞춤';

  @override
  String get pdfScaleHelp => '모형에 적용됩니다. 배치는 자체 축척을 유지합니다.';

  @override
  String get pdfCutOff => '이 축척에서는 도면이 용지보다 커서 가장자리가 잘립니다.';

  @override
  String get pdfArea => '모형 범위';

  @override
  String get pdfAreaAll => '전체';

  @override
  String get pdfAreaView => '창에 보이는 부분';

  @override
  String get workshopDrawing => '제작 도면';

  @override
  String get workshopDrawingMenu => '제작 도면 만들기…';

  @override
  String get workshopTitle => '제목';

  @override
  String get workshopNumber => '도면 번호';

  @override
  String get workshopRevision => '개정';

  @override
  String get workshopMaterial => '재질';

  @override
  String get workshopFinish => '표면 처리';

  @override
  String get workshopDrawnBy => '작성자';

  @override
  String get workshopDate => '날짜';

  @override
  String get workshopHidden => '숨은선';

  @override
  String get workshopTangent => '절곡 시작선';

  @override
  String get workshopSection => '단면도';

  @override
  String workshopSectionName(String letters) {
    return '단면 $letters';
  }

  @override
  String get workshopIsometric => '등각도';

  @override
  String get workshopBend => '절곡';

  @override
  String get workshopSheet => '시트';

  @override
  String get sketchHintTrim => '선, 호 또는 원에서 잘라낼 부분을 클릭하세요.';

  @override
  String get viewPerspective => '원근 투영';

  @override
  String get sketchHintNew => '판을 만들 닫힌 윤곽선이나, 접어서 부품을 만들 열린 측면 모양을 그리세요.';

  @override
  String get sheetProfile => '프로파일';

  @override
  String get sheetEditProfile => '프로파일 편집';

  @override
  String get sheetProfileFlip => '판재를 선의 반대쪽에 배치';

  @override
  String get sheetProfileDrives => '길이와 굽힘은 프로파일이 정합니다.';

  @override
  String get assembly => '조립';

  @override
  String assemblyPart(int number) {
    return '부품 $number';
  }

  @override
  String get assemblyNoParts => '이 도면에는 3D 부품이 없습니다.';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '부품 $count개',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => '선택';

  @override
  String get assemblyDrag => '끌기';

  @override
  String get assemblyFit => '맞추기';

  @override
  String get assemblySelectHint => '부품을 클릭하여 선택합니다. 더 추가하려면 Shift 키를 누르고 있으세요.';

  @override
  String get assemblyDragHint => '부품을 끌면 잡은 면을 따라 미끄러집니다.';

  @override
  String get assemblyFitFirst => '움직일 부품의 면, 구멍 또는 모서리를 클릭하세요.';

  @override
  String assemblyFitSecond(String part) {
    return '다른 부품에서 맞출 위치를 클릭하세요. $part이(가) 움직입니다.';
  }

  @override
  String get assemblyRefused => '이전에 맞춘 것과 함께 할 수 없습니다.';

  @override
  String get assemblyDistance => '사이 거리';

  @override
  String get assemblyFlip => '뒤집기';

  @override
  String get assemblyNoneSelected => '선택한 부품 없음';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '부품 $count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => '이동';

  @override
  String get assemblyAngle => '각도';

  @override
  String assemblyTurn(String axis) {
    return '$axis축으로 회전';
  }

  @override
  String get assemblyTurned => '회전';

  @override
  String get assemblyCopies => '한 줄로 복사';

  @override
  String get assemblyCount => '사본 수';

  @override
  String get assemblySpacing => '간격';

  @override
  String get assemblyCopy => '복사';

  @override
  String get assemblyCheck => '검사';

  @override
  String get assemblyClashes => '간섭 검사';

  @override
  String get assemblyNoClash => '겹치는 부품이 없습니다.';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '부품 $count쌍이 겹칩니다',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '부품 $count개는 표면에 틈이 있어 검사 결과가 확실하지 않습니다.',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return '깊이 $depth 이상';
  }

  @override
  String get assemblyPartsList => '부품 목록';

  @override
  String get assemblyItem => '번호';

  @override
  String get assemblyName => '이름';

  @override
  String get assemblyQuantity => '수량';

  @override
  String get assemblySize => '전체 크기';

  @override
  String get assemblyCopyList => '텍스트로 복사';

  @override
  String get lasercutMenu => '레이저 절단 파일 만들기…';

  @override
  String get lasercutFile => '레이저 절단 파일';

  @override
  String get lasercutQuantity => '수량';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '솔리드 $countString개는 판 하나를 굽힌 것이 아니어서 제외됩니다.',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      '여기에는 절단할 판금 부품이 없습니다. 부품을 선택하거나 3D 부품이 있는 도면을 여세요.';

  @override
  String get visualStyle => '비주얼 스타일';

  @override
  String get styleRealistic => '사실적';

  @override
  String get styleConceptual => '개념';

  @override
  String get styleShadesOfGray => '회색 음영';

  @override
  String get styleXRay => 'X-레이';

  @override
  String get styleSketchy => '스케치';

  @override
  String get styleNeedsViewport => '먼저 뷰포트를 선택하세요.';

  @override
  String get editPart => '부품 편집';

  @override
  String get turnOffLayer => '끄기';

  @override
  String get sheetNewPart => '새 부품';

  @override
  String get sheetHistory => '기록';

  @override
  String get sheetExport => '내보내기';

  @override
  String get sheetClickEdge => '부품의 모서리를 클릭하세요.';

  @override
  String get sheetRename => '이름 바꾸기';

  @override
  String get sheetRollBack => '여기까지 되돌리기';

  @override
  String get sheetShowWhole => '전체 부품 표시';

  @override
  String get sheetLeaveOut => '억제';

  @override
  String get sheetPutBack => '억제 해제';

  @override
  String get sheetFeatureMenu => '옵션';

  @override
  String get sheetOtherStep => '여기서 변경할 수 없음';

  @override
  String get snapNextPoint => '다음 점의 스냅';

  @override
  String get copyHistory => '기록 복사';

  @override
  String get solidFaceAdd => '면에 추가';

  @override
  String get solidFaceCut => '면에서 잘라내기';

  @override
  String get solidPickFace => '평평한 면을 클릭하면 그 위에 스케치할 수 있습니다.';

  @override
  String get solidFaceGone => '스케치한 면이 없어져서 원래 위치에 그대로 있습니다.';

  @override
  String get solidSketchHint => '닫힌 윤곽선을 하나 이상 그리세요.';

  @override
  String get closeTab => '탭 닫기';

  @override
  String get closeOtherTabs => '다른 탭 닫기';

  @override
  String get closeTabsToRight => '오른쪽 탭 닫기';

  @override
  String get closeAllTabs => '모두 닫기';

  @override
  String get sortTabsByName => '이름순으로 탭 정렬';

  @override
  String get viewAllTabs => '모든 탭 보기';

  @override
  String get openTabs => '열린 탭';

  @override
  String get tabs => '탭';

  @override
  String get selectTabs => '탭 선택';

  @override
  String get searchTabs => '탭 검색';

  @override
  String get clearTabSearch => '검색어 지우기';

  @override
  String get noMatchingTabs => '일치하는 탭이 없습니다';

  @override
  String get closeSelectedTabs => '선택한 탭 닫기';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString개 열림';
  }

  @override
  String get saveCopies => '사본 저장';

  @override
  String get saveChangesTitle => '변경 내용을 저장하시겠습니까?';

  @override
  String get dontSave => '저장 안 함';

  @override
  String get saveAll => '모두 저장';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString개 문서에 저장되지 않은 변경 사항이 있습니다.',
      one: '한 문서에 저장되지 않은 변경 사항이 있습니다.',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => '폴더에서 보기';

  @override
  String get couldNotShowInFolder => '폴더에서 파일을 표시할 수 없습니다.';

  @override
  String get sheetAddBend => '굽힘 추가';

  @override
  String sheetBend(int number) {
    return '굽힘 $number';
  }

  @override
  String get sheetFromEdge => '모서리로부터의 거리';

  @override
  String get partFinishTip => '부품을 도면에 넣고 돌아가기';

  @override
  String get partSaveFile => '부품 파일로 저장…';

  @override
  String get dockLeft => '왼쪽에 고정';

  @override
  String get dockRight => '오른쪽에 고정';

  @override
  String get dockTop => '위쪽에 고정';

  @override
  String get dockBottom => '아래쪽에 고정';

  @override
  String get dockFloat => '부동';

  @override
  String get dockCollapse => '접기';

  @override
  String get dockExpand => '펼치기';

  @override
  String get dockReset => '패널 배치 재설정';

  @override
  String get panels => '패널';

  @override
  String get commandLinePanel => '명령행';

  @override
  String get solidThroughAll => '전체 관통';

  @override
  String get assemblyFits => '맞춤';

  @override
  String get assemblyRemoveFit => '맞춤 제거';

  @override
  String get assemblyFixed => '제자리에 고정';

  @override
  String get photoTitle => '사진 따라 그리기';

  @override
  String get photoSheet => '마커 시트';

  @override
  String get photoFile => '사진';

  @override
  String get photoStepPrint => '마커 시트를 실제 크기로 인쇄합니다.';

  @override
  String get photoStepLay =>
      '부품을 사각형 안쪽에 평평하게 놓고 사방에서 부드러운 빛을 비춥니다. 짙은 그림자는 가장자리를 어긋나게 합니다.';

  @override
  String get photoStepTake => '모든 사각형이 보이도록 위에서 촬영합니다.';

  @override
  String get photoRulerAcross => '자, 가로';

  @override
  String get photoRulerDown => '자, 세로';

  @override
  String get photoRulerHelp =>
      '프린터는 크기를 정확히 지키지 못할 때가 많습니다. 인쇄된 두 선을 재고 자의 값을 입력하세요.';

  @override
  String get photoEdge => '가장자리 어둡기';

  @override
  String get photoRound => '치수 반올림 단위';

  @override
  String get photoLeaveOut => '구멍을 클릭하면 제외됩니다.';

  @override
  String get photoMakePart => '판금 부품 만들기';

  @override
  String get photoPlace => '도면에 추가';

  @override
  String get photoUnreadable => '이 그림은 여기서 열 수 없습니다. JPEG나 PNG를 사용해 보세요.';

  @override
  String get photoNoSheet => '마커 시트를 찾지 못했습니다. 사각형이 네 개 이상 선명하고 온전히 보여야 합니다.';

  @override
  String get photoNotFlat => '사각형이 맞지 않습니다. 시트를 평평하게 놓고 다시 촬영하세요.';

  @override
  String get photoNoPart => '시트에서 부품을 찾지 못했습니다. 가장자리 어둡기를 바꿔 보세요.';

  @override
  String get photoCutOff => '부품이 사각형을 덮고 있습니다. 더 큰 시트를 쓰거나 부품을 가운데로 옮기세요.';

  @override
  String sheetCut(int number) {
    return '잘라내기 $number';
  }

  @override
  String get scanOpen => '열기';

  @override
  String get scanUnits => '파일의 단위';

  @override
  String get scanUp => '위쪽';

  @override
  String scanSize(String size) {
    return '크기: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '점 $countString개',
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
      other: '삼각형 $countString개',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '점이 너무 많아 $countString개 중 1개만 표시합니다.';
  }

  @override
  String get scanCompressed => '압축된 LAZ 스캔은 열 수 없습니다. LAS로 내보내세요.';

  @override
  String get scanEmpty => '파일에 점이 없습니다.';

  @override
  String get scanUnreadable => '파일이 손상되었거나 DartCAD가 모르는 종류의 스캔입니다.';

  @override
  String scanKeepBeside(String files) {
    return '이 스캔을 도면과 같은 폴더에 보관하세요: $files';
  }

  @override
  String get ribbonHome => '홈';

  @override
  String get ribbonInsert => '삽입';

  @override
  String get ribbonAnnotate => '주석';

  @override
  String get ribbonView => '뷰';

  @override
  String get ribbonOutput => '출력';

  @override
  String get ribbonLayout => '배치';

  @override
  String get ribbonBlock => '블록 편집기';

  @override
  String get ribbonCollapse => '리본 접기';

  @override
  String get ribbonExpand => '리본 펼치기';

  @override
  String get ribbonSelection => '선택';

  @override
  String get ribbonUtilities => '유틸리티';

  @override
  String get ribbonClipboard => '클립보드';

  @override
  String get ribbonMarkup => '표식';

  @override
  String get ribbonCombine => '결합';

  @override
  String get ribbonEdges => '모서리';

  @override
  String get ribbonNavigate => '탐색';

  @override
  String get ribbonViews2d => '2D 뷰';

  @override
  String get ribbonViewports => '뷰포트';

  @override
  String get toolPolarArray => '원형 배열';

  @override
  String get toolDimLinear => '선형';

  @override
  String get toolDimAligned => '정렬';

  @override
  String get toolDimOrdinate => '세로좌표';

  @override
  String get toolDimContinue => '연속';

  @override
  String get toolDimBaseline => '기준선';

  @override
  String get toolLayerIsolate => '도면층 분리';

  @override
  String get toolLayerRestore => '도면층 복원';

  @override
  String get toolLayerOff => '도면층 끄기';

  @override
  String get toolCopyClip => '클립보드에 복사';

  @override
  String get toolList => '리스트';

  @override
  String get toolCoordinates => '좌표';

  @override
  String get toolCalculator => '계산기';

  @override
  String get toolFind => '찾기';

  @override
  String get toolNewLayout => '새 배치';

  @override
  String get toolModelSpace => '뷰포트의 모형';

  @override
  String get toolFilletEdge => '모서리 모깎기';

  @override
  String get toolChamferEdge => '모서리 모따기';

  @override
  String get ribbonBends => '굽힘';

  @override
  String get ribbonCutouts => '구멍 및 스탬프';

  @override
  String get ribbonCustomize => '리본 사용자 지정';

  @override
  String get ribbonCustomizeHint => '도구와 섹션을 원하는 위치로 끌거나 도구를 두 번 클릭하여 추가하세요.';

  @override
  String get ribbonFindTool => '도구 찾기';

  @override
  String get ribbonAdd => '리본에 추가';

  @override
  String get ribbonRemove => '리본에서 제거';

  @override
  String get ribbonLarge => '큰 버튼';

  @override
  String get ribbonMoveUp => '위로 이동';

  @override
  String get ribbonMoveDown => '아래로 이동';

  @override
  String get ribbonNewTab => '새 탭';

  @override
  String get ribbonNewGroup => '새 섹션';

  @override
  String get ribbonShowTab => '이 탭 표시';

  @override
  String get ribbonHideTab => '이 탭 숨기기';

  @override
  String get ribbonReset => '기본값으로 되돌리기';

  @override
  String get theme => '테마';

  @override
  String get themeLight => '밝게';

  @override
  String get themeDark => '어둡게';

  @override
  String get sheetAddBead => '비드';

  @override
  String sheetBead(int number) {
    return '비드 $number';
  }

  @override
  String get sheetSection => '단면';

  @override
  String get sheetSectionRound => '둥근형';

  @override
  String get sheetSectionFlat => '평평한 바닥';

  @override
  String get sheetSectionV => 'V자형';

  @override
  String get moveToNewWindow => '새 창으로 이동';

  @override
  String get newWindow => '새 창';

  @override
  String get newView => '이 도면의 새 보기';

  @override
  String partEditing(String name) {
    return '$name 편집 중';
  }

  @override
  String get paperTitle => '도면 따라 그리기';

  @override
  String get paperStepTake => '스캔한 그림이나 용지의 네 모서리가 모두 보이도록 위에서 찍은 사진을 엽니다.';

  @override
  String get paperStepSize => '용지 크기를 고르거나 선 하나의 실제 길이를 입력합니다.';

  @override
  String get paperOther => '기타';

  @override
  String get paperCorners => '모서리 옮기기';

  @override
  String get paperUseCorners => '이 모서리 사용';

  @override
  String get paperCornersHelp => '각 핸들을 용지 모서리 가까이로 끄세요. 그러면 용지 가장자리에 맞춰집니다.';

  @override
  String get paperSmooth => '떨린 선 다듬기';

  @override
  String get paperLetters => '글자 유지';

  @override
  String get paperLength => '길이';

  @override
  String get paperDiameter => '지름';

  @override
  String get paperRadius => '반지름';

  @override
  String get paperSizeHelp => '선을 클릭하고 실제 길이를 입력하면 축척이 정해집니다.';

  @override
  String get paperNoLines => '선을 찾지 못했습니다. 가장자리 어둡기를 바꿔 보세요.';

  @override
  String get sheetAddStiffener => '보강 리브';

  @override
  String sheetStiffener(int number) {
    return '보강 리브 $number';
  }

  @override
  String get sheetAlongBend => '굽힘을 따른 거리';

  @override
  String get sheetStiffenerLength => '각 변의 길이';

  @override
  String get ribbonModify3d => '3D 수정';

  @override
  String get ribbonRotateAxis => '선을 축으로 회전';

  @override
  String get namedSizes => '이름 있는 치수';

  @override
  String get namedSizesHint =>
      '치수는 숫자, 이름 또는 width / 2 - 1.5 같은 수식일 수 있습니다. 여기서 바꾸면 이를 사용하는 모든 곳이 함께 바뀝니다.';

  @override
  String get namedSizesFormula => '치수 또는 수식';

  @override
  String get namedSizesValue => '값';

  @override
  String get sheetBendRule => '전개 기준';

  @override
  String get sheetOtherBends => '기타 굽힘';

  @override
  String sheetEditBendTable(int count) {
    return '굽힘 표 편집 ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return '표에 없는 굽힘: $count';
  }

  @override
  String get sheetBendTableHelp =>
      '두께, 안쪽 반지름, 각도별로 측정한 굽힘입니다. 그 사이의 반지름과 각도는 계산됩니다.';

  @override
  String get importCsv => 'CSV 가져오기…';

  @override
  String get exportCsv => 'CSV 내보내기…';

  @override
  String get sheetBendTableColumns =>
      '첫 줄에 열 이름이 있어야 합니다: Thickness, Radius, Angle 및 K-factor, Allowance 또는 Deduction.';

  @override
  String sheetBendTableLine(int line) {
    return '$line번째 줄은 굽힘이 아닙니다.';
  }

  @override
  String get history3d => '부품 및 기록';

  @override
  String get historyFilterHint => '부품 및 단계 필터';

  @override
  String get historyNone => '이 도면에는 3D 부품이 없습니다.';

  @override
  String get historyNoMatch => '일치하는 부품이나 단계가 없습니다.';

  @override
  String get historyEditPart => '부품 편집';

  @override
  String get historyHide => '숨기기';

  @override
  String get historyShow => '표시';

  @override
  String get scanAdd => '3D 스캔 추가';

  @override
  String get scanFileType => '3D 스캔';

  @override
  String get ribbonScans => '3D 스캔';

  @override
  String get agents => 'AI 에이전트(MCP)';

  @override
  String get agentsAllow => '이 컴퓨터의 에이전트가 DartCAD를 사용하도록 허용';

  @override
  String get agentsAbout =>
      '키가 있는 이 컴퓨터의 프로그램만 연결할 수 있습니다. 에이전트가 파일을 바꾸기 전에 DartCAD가 묻습니다.';

  @override
  String get agentsConnect => 'Claude Code를 연결하려면 터미널에서 한 번 실행하세요:';

  @override
  String get agentsCopy => '명령 복사';

  @override
  String get agentsNewKey => '새 키';

  @override
  String agentsFailed(String error) {
    return '에이전트가 연결할 수 없음: $error';
  }

  @override
  String get agentsReplaceTitle => '에이전트가 이 파일을 바꾸도록 허용할까요?';

  @override
  String agentsReplaceBody(String path) {
    return '에이전트가 $path에 덮어쓰려고 합니다. 파일의 현재 내용은 사라집니다.';
  }

  @override
  String get viewportOtherView => '기타 뷰';

  @override
  String get viewportCurrentView => '현재 3D 뷰';

  @override
  String get viewportsFilter => '뷰포트 찾기';

  @override
  String get viewportsNone => '이 배치에는 아직 뷰포트가 없습니다.';

  @override
  String get viewportsNoMatch => '일치하는 뷰포트가 없습니다.';

  @override
  String get viewportsOnLayout => '배치를 열면 뷰포트가 표시됩니다.';

  @override
  String get viewportShowAll => '모델 전체 표시';

  @override
  String get viewportWorkInside => '안에서 작업';

  @override
  String get solidSlant => '경사';

  @override
  String get solidSlantDirection => '경사 방향';

  @override
  String get solidSmooth => '부드러운 옆면';

  @override
  String get solidSquareStart => '아래쪽 직각';

  @override
  String get solidSquareEnd => '위쪽 직각';

  @override
  String get stepAdd => 'STEP/IGES/SAT 파일 추가';

  @override
  String get stepFileType => 'STEP/IGES/SAT 파일';

  @override
  String get blockNameTaken => '그 이름의 블록이 이미 있습니다.';

  @override
  String get blocksFilter => '블록 찾기';

  @override
  String get blocksNoMatch => '일치하는 블록이 없습니다.';

  @override
  String get blockOptions => '블록 옵션';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '도면에 $count번 배치됨',
      zero: '도면에서 사용되지 않음',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => '호에서 굽힘당 각도 (°)';

  @override
  String get sheetShellSeam => '이음매 방향 (°)';

  @override
  String get sheetShellOutside => '윤곽이 판의 바깥쪽';

  @override
  String get linksTitle => '외부 참조';

  @override
  String get linksReload => '모두 다시 로드';

  @override
  String get linkOpen => '파일 열기';

  @override
  String get linkFind => '파일 찾기…';

  @override
  String get linkBind => '이 도면에 포함';

  @override
  String get linkChanged => '파일이 변경됨';

  @override
  String get linkMissing => '파일을 찾을 수 없음';

  @override
  String get linkOutside => '아직 열지 않은 폴더에 있음: 파일 찾기를 사용하세요';

  @override
  String get linkUnreadable => '파일을 읽을 수 없음';

  @override
  String linksChanged(String names) {
    return '변경된 파일: $names';
  }

  @override
  String linksReloaded(String names) {
    return '다시 로드됨: $names';
  }

  @override
  String linksNotFound(String names) {
    return '로드되지 않은 참조 파일: $names';
  }

  @override
  String get linksShow => '표시';

  @override
  String get linkSelf => '도면은 자기 자신을 참조할 수 없습니다.';

  @override
  String get chamferBy => '크기 지정 방식';

  @override
  String get chamferEqual => '같은 거리';

  @override
  String get chamferTwo => '두 거리';

  @override
  String get chamferAngle => '거리와 각도';

  @override
  String get chamferSwap => '면 바꾸기';

  @override
  String get chamferSecond => '두 번째 거리';

  @override
  String get toolThread => '나사산';

  @override
  String get threadSize => '나사 크기';

  @override
  String get threadPitch => '피치';

  @override
  String get threadWhole => '전체 길이';

  @override
  String get threadRemove => '나사산 제거';

  @override
  String get devTools => '개발자 도구';

  @override
  String sheetBody(int number) {
    return '결합된 솔리드 $number';
  }

  @override
  String get threadNone => '없음';

  @override
  String get solidPulled => '당긴 면';

  @override
  String get solidPushed => '민 면';

  @override
  String get cutViewOff => '단면 보기 끄기';

  @override
  String get shellRemove => '다시 채우기';

  @override
  String get propDensity => '밀도 (g/cm³)';

  @override
  String get propWeight => '무게 (kg)';

  @override
  String get crashTitle => '지난번에 DartCAD가 비정상적으로 종료되었습니다';

  @override
  String get crashQuestion => '문제 해결에 도움이 되도록 이 보고서를 보내시겠어요? 아래 내용만 전송됩니다.';

  @override
  String get crashSend => '보내기';

  @override
  String get crashDecline => '보내지 않음';

  @override
  String get crashSent => '비정상 종료 보고서를 보냈습니다';

  @override
  String get crashFailure => '보고서를 보내지 못했습니다. 연결을 확인하고 다시 시도하세요.';

  @override
  String get privacyPolicy => '개인정보 처리방침';

  @override
  String get crashWebTitle => '지난번에 DartCAD에서 오류가 발생했습니다';

  @override
  String get saveAsDwg => 'DWG로 저장…';

  @override
  String get dwgCheckFile =>
      'DWG로 저장은 새 기능입니다. 사본을 사용하기 전에 사용할 CAD 프로그램에서 확인하세요.';

  @override
  String get dwgInUse => '이 파일은 열려 있습니다';

  @override
  String get dwgChooseAnother => '다른 이름 선택';

  @override
  String get dwgTransparency => '투명도가 사라지는 객체 및 도면층';

  @override
  String get dwgClip => '자르기 경계';

  @override
  String get dwgLinks => '객체 간 연결';

  @override
  String get dwgPartEdits => '부품 변경 사항 중 일부는 사본에 포함되지 않습니다.';

  @override
  String get dwgOtherData => '다른 프로그램에서 저장했지만 DartCAD에 표시되지 않는 데이터';

  @override
  String get dwgCopyTitle => 'DWG 사본을 저장할까요?';

  @override
  String get dwgNearestColor => '표준 255색 중 가장 가까운 색으로 바뀌는 색상';

  @override
  String get dwgRenamed => '이름이 바뀌는 항목';

  @override
  String get dwgViewportLayers => '뷰포트 도면층 설정';

  @override
  String get dwgSolidEdges => '모서리만 저장되는 3D 솔리드';

  @override
  String get dwgSolidFaces => '3D 솔리드의 면';

  @override
  String dwgCheckLinks(String names) {
    return '사본에서 다음 참조 경로를 확인할 수 없습니다\n$names';
  }
}
