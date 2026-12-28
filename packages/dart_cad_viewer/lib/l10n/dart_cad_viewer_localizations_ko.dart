// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class DartCadViewerLocalizationsKo extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get cancel => '취소';

  @override
  String get create => '만들기';

  @override
  String get clear => '지우기';

  @override
  String get layersTitle => '도면층';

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
  String get newLayer => '새 도면층';

  @override
  String get layersShowAll => '모두';

  @override
  String get layersShowNone => '없음';

  @override
  String get layersFilterHint => '도면층 필터';

  @override
  String get noLayers => '도면층 없음';

  @override
  String get noLayersMatch => '일치하는 도면층 없음';

  @override
  String get layerNameLabel => '이름';

  @override
  String get layerNameEmpty => '이름을 입력하십시오';

  @override
  String get layerNameTaken => '같은 이름의 도면층이 있습니다';

  @override
  String get currentLayerTooltip => '현재 도면층: 새 객체가 여기에 작성됩니다';

  @override
  String get lockedLayerTooltip => '잠김: 선택할 수 없음';

  @override
  String get showOnlyThisLayer => '이 도면층만 표시';

  @override
  String get makeLayerCurrent => '현재로 설정';

  @override
  String get lockLayer => '잠금';

  @override
  String get unlockLayer => '잠금 해제';

  @override
  String get layerColor => '색상';

  @override
  String get layerOptions => '도면층 옵션';

  @override
  String get undoLayerColor => '도면층 색상';

  @override
  String get undoLockLayer => '도면층 잠금';

  @override
  String get undoUnlockLayer => '도면층 잠금 해제';

  @override
  String get freezeLayer => '동결';

  @override
  String get thawLayer => '동결 해제';

  @override
  String get renameLayer => '이름 바꾸기';

  @override
  String get deleteLayer => '삭제';

  @override
  String get deleteLayerBlocked => '도면층 0, 현재 도면층 및 사용 중인 도면층은 삭제할 수 없습니다';

  @override
  String get frozenLayerTooltip => '동결됨: 배치된 블록과 함께 숨겨짐';

  @override
  String get undoFreezeLayer => '도면층 동결';

  @override
  String get undoThawLayer => '도면층 동결 해제';

  @override
  String get undoRenameLayer => '도면층 이름 바꾸기';

  @override
  String get undoDeleteLayer => '도면층 삭제';

  @override
  String get undoLayerVisibility => '도면층 가시성';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => '빨간색';

  @override
  String get colorYellow => '노란색';

  @override
  String get colorGreen => '초록색';

  @override
  String get colorCyan => '하늘색';

  @override
  String get colorBlue => '파란색';

  @override
  String get colorMagenta => '선홍색';

  @override
  String get colorWhite => '흰색';

  @override
  String get colorGray => '회색';

  @override
  String get colorLightGray => '밝은 회색';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => '기본값';

  @override
  String get modelSpace => '모형';

  @override
  String blockSpace(String name) {
    return '블록: $name';
  }

  @override
  String get formatUnknown => '알 수 없음';

  @override
  String get osnapEndpoint => '끝점';

  @override
  String get osnapMidpoint => '중간점';

  @override
  String get osnapCenter => '중심';

  @override
  String get osnapQuadrant => '사분점';

  @override
  String get osnapNode => '노드';

  @override
  String get osnapInsertion => '삽입';

  @override
  String get osnapIntersection => '교차점';

  @override
  String get osnapPerpendicular => '직교';

  @override
  String get osnapNearest => '근처점';

  @override
  String polarReadout(String angle) {
    return '극좌표 $angle°';
  }

  @override
  String get entityLine => '선';

  @override
  String get entityPoint => '점';

  @override
  String get entityCircle => '원';

  @override
  String get entityArc => '호';

  @override
  String get entityEllipse => '타원';

  @override
  String get entityPolyline => '폴리선';

  @override
  String get entity3dPolyline => '3D 폴리선';

  @override
  String get entitySolid => '솔리드';

  @override
  String get entity3dFace => '3D 면';

  @override
  String get entitySpline => '스플라인';

  @override
  String get entityText => '문자';

  @override
  String get entityMText => '여러 줄 문자';

  @override
  String get entityDimension => '치수';

  @override
  String get entityBlockReference => '블록 참조';

  @override
  String get entityViewport => '뷰포트';

  @override
  String get entityHatch => '해치';

  @override
  String get entityLeader => '지시선';

  @override
  String get entityImage => '이미지';

  @override
  String get entityWipeout => '객체 가리기';

  @override
  String get entityMultiline => '여러 줄';

  @override
  String get entityConstructionLine => '구성선';

  @override
  String get entityRay => '광선';

  @override
  String get entityTolerance => '공차';

  @override
  String get entityAttributeDefinition => '속성 정의';

  @override
  String get commandLine => '선';

  @override
  String get commandPolyline => '폴리선';

  @override
  String get commandCircle => '원';

  @override
  String get commandArc => '호';

  @override
  String get commandRectangle => '직사각형';

  @override
  String get commandText => '문자';

  @override
  String get commandAttribute => '속성';

  @override
  String get commandBlock => '블록';

  @override
  String get commandInsert => '블록 삽입';

  @override
  String get commandEditBlock => '블록 편집';

  @override
  String get commandUpdateAttributes => '속성 업데이트';

  @override
  String get commandPoint => '점';

  @override
  String get commandPolygon => '폴리곤';

  @override
  String get commandDimension => '치수';

  @override
  String get commandHatch => '해치';

  @override
  String get commandMove => '이동';

  @override
  String get commandCut => '잘라내기';

  @override
  String get commandCopyBase => '기준점을 사용하여 복사';

  @override
  String get commandPaste => '붙여넣기';

  @override
  String get commandPasteOriginal => '원래 좌표에 붙여넣기';

  @override
  String get keywordOriginal => '원래 위치';

  @override
  String get noteClipboardEmpty => '복사한 항목이 없습니다';

  @override
  String get helpCopyclip => '객체를 클립보드로 복사';

  @override
  String get helpCutclip => '객체를 클립보드로 이동';

  @override
  String get helpCopybase => '기준점을 지정하여 객체를 클립보드로 복사';

  @override
  String get helpPasteclip => '복사한 항목을 포인터 위치에 붙여넣기';

  @override
  String get helpPasteorig => '복사한 항목을 원래 위치에 붙여넣기';

  @override
  String get commandCopy => '복사';

  @override
  String get commandRotate => '회전';

  @override
  String get commandScale => '축척';

  @override
  String get commandMirror => '대칭';

  @override
  String get commandOffset => '간격띄우기';

  @override
  String get commandStretch => '신축';

  @override
  String get commandTrim => '자르기';

  @override
  String get commandExtend => '연장';

  @override
  String get commandFillet => '모깎기';

  @override
  String get commandChamfer => '모따기';

  @override
  String get commandBreak => '끊기';

  @override
  String get commandArray => '배열';

  @override
  String get commandJoin => '결합';

  @override
  String get commandExplode => '분해';

  @override
  String get commandMatchProperties => '특성 일치';

  @override
  String get commandErase => '지우기';

  @override
  String get helpLine => '선분 그리기';

  @override
  String get helpPline => '폴리선 그리기';

  @override
  String get helpCircle => '중심과 반지름으로 원 그리기';

  @override
  String get helpArc => '세 점을 지나는 호';

  @override
  String get helpRectang => '두 구석으로 직사각형 그리기';

  @override
  String get helpEllipse => '축을 지정하여 타원 그리기';

  @override
  String get helpPolygon => '중심 또는 모서리로 정다각형 그리기';

  @override
  String get helpText => '단일 행 문자';

  @override
  String get helpMtext => '상자 안에서 줄바꿈되는 여러 줄 문자';

  @override
  String get helpPoint => '점';

  @override
  String get helpAttdef => '블록 참조마다 고유한 값을 갖는 문자';

  @override
  String get helpBlock => '객체로 블록을 만들어 반복해서 삽입';

  @override
  String get helpInsert => '블록 삽입';

  @override
  String get helpBedit => '배치된 모든 곳에서 블록 변경';

  @override
  String get helpBclose => '편집 중인 블록에서 나가기';

  @override
  String get helpAttsync => '배치된 블록에 블록의 현재 속성 적용';

  @override
  String get helpDimlinear => '수평 또는 수직 치수';

  @override
  String get helpDimaligned => '두 점에 정렬된 치수';

  @override
  String get helpHatch => '영역 또는 닫힌 객체 채우기';

  @override
  String get helpStretch => '걸치기 윈도우 안의 점 신축';

  @override
  String get helpMatchprop => '한 객체의 특성을 다른 객체로 복사';

  @override
  String get helpJoin => '연결된 선, 호, 폴리선 결합';

  @override
  String get helpMove => '객체 이동';

  @override
  String get helpCopy => '객체 복사';

  @override
  String get helpRotate => '객체 회전';

  @override
  String get helpScale => '객체 축척';

  @override
  String get helpMirror => '객체 대칭';

  @override
  String get helpOffset => '선, 원, 호, 폴리선 간격띄우기';

  @override
  String get helpTrim => '교차점에서 객체 자르기';

  @override
  String get helpExtend => '가장 가까운 경계까지 선, 호, 폴리선 연장';

  @override
  String get helpFillet => '선, 호, 원 또는 폴리선 세그먼트 사이의 모서리를 둥글게 또는 직각으로';

  @override
  String get helpChamfer => '두 선 사이의 모서리를 비스듬히 자르기';

  @override
  String get helpBreak => '객체의 일부를 제거하거나 분할';

  @override
  String get helpExplode => '블록과 폴리선을 구성 요소로 분해';

  @override
  String get helpArray => '행과 열로 객체 복사';

  @override
  String get helpArraypolar => '중심 주위로 객체 복사';

  @override
  String get helpErase => '객체 지우기';

  @override
  String get helpUndo => '마지막 변경 명령 취소';

  @override
  String get helpRedo => '명령 복구';

  @override
  String get helpZoom => '범위 또는 윈도우 줌';

  @override
  String get helpDist => '거리 측정';

  @override
  String get promptFirstPoint => '첫 번째 점 지정';

  @override
  String get promptNextPoint => '다음 점 지정';

  @override
  String get promptStartPoint => '시작점 지정';

  @override
  String get promptCenterPoint => '중심점 지정';

  @override
  String get promptRadius => '반지름 지정 (값 입력 또는 점 선택)';

  @override
  String get promptArcStart => '호의 시작점 지정';

  @override
  String get promptArcSecond => '호의 두 번째 점 지정';

  @override
  String get promptArcEnd => '호의 끝점 지정';

  @override
  String get promptFirstCorner => '첫 번째 구석 지정';

  @override
  String get promptOtherCorner => '다른 구석 지정 (또는 @폭,높이)';

  @override
  String get promptEllipseAxisStart => '축의 끝점 지정';

  @override
  String get promptEllipseAxisEnd => '축의 다른 끝점 지정';

  @override
  String get promptEllipseCenter => '타원의 중심 지정';

  @override
  String get promptEllipseOther => '다른 축까지의 거리 지정';

  @override
  String promptPolygonSides(String count) {
    return '면의 수 입력 <$count>';
  }

  @override
  String get promptPolygonCenter => '폴리곤의 중심 지정';

  @override
  String get promptPolygonFit => '원에 내접 또는 외접? <내접>';

  @override
  String get promptPolygonEdgeStart => '모서리의 첫 번째 끝점 지정';

  @override
  String get promptPolygonEdgeEnd => '모서리의 두 번째 끝점 지정';

  @override
  String get promptPoint => '점 지정';

  @override
  String get promptTextStart => '문자의 시작점 지정';

  @override
  String promptTextHeight(String height) {
    return '높이 지정 <$height>';
  }

  @override
  String get promptTextRotation => '문자의 회전 각도 지정 <0>';

  @override
  String promptTextStyle(String name) {
    return '문자 스타일 이름 입력 <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '$name(이)라는 문자 스타일이 없습니다';
  }

  @override
  String get promptEnterText => '문자 입력';

  @override
  String get promptAttributeTag => '속성 태그 입력(공백 없는 이름)';

  @override
  String get promptAttributeQuestion => '블록을 삽입할 때 물을 질문을 입력하거나, 없으면 Enter';

  @override
  String get promptAttributeDefault => '기본값을 입력하거나, 없으면 Enter';

  @override
  String get promptBlockName => '블록 이름 입력';

  @override
  String promptRedefineBlock(String name) {
    return '\"$name\" 블록이 이미 있습니다. 모두 바꾸시겠습니까? <아니요>';
  }

  @override
  String get promptInsertName => '삽입할 블록의 이름 입력';

  @override
  String get promptEditBlock => '편집할 블록의 이름 입력';

  @override
  String get promptSyncBlock => '참조를 업데이트할 블록의 이름 입력';

  @override
  String get promptInsertionPoint => '삽입점 지정';

  @override
  String get promptMtextCorner => '반대 구석 지정 (또는 폭 입력)';

  @override
  String get promptMtextNext => '다음 행 입력 (Enter로 종료)';

  @override
  String get promptSelectObjects => '객체 선택';

  @override
  String get promptBasePoint => '기준점 지정';

  @override
  String get promptSecondPoint => '두 번째 점 지정';

  @override
  String get promptSecondPointOrEnter => '두 번째 점 지정 (Enter로 종료)';

  @override
  String get promptRotationAngle => '회전 각도 지정';

  @override
  String get promptScaleFactor => '축척 비율 지정';

  @override
  String get promptMirrorFirst => '대칭선의 첫 번째 점 지정';

  @override
  String get promptMirrorSecond => '대칭선의 두 번째 점 지정';

  @override
  String get promptEraseSource => '원본 객체를 지우시겠습니까? <아니오>';

  @override
  String get promptOffsetDistance => '간격띄우기 거리 지정';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return '간격띄우기 거리 지정 <$distance>';
  }

  @override
  String get promptOffsetSelect => '간격띄우기할 객체 선택 (Enter로 종료)';

  @override
  String get promptOffsetSide => '간격띄우기할 면의 점 지정';

  @override
  String get promptTrimSelect => '자를 객체 선택 (Enter로 종료)';

  @override
  String get promptExtendSelect => '연장할 객체 선택 (Enter로 종료)';

  @override
  String promptFilletRadius(String radius) {
    return '모깎기 반지름 지정 <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return '첫 번째 객체 선택 (반지름 $radius)';
  }

  @override
  String get promptFilletSecond => '두 번째 객체 선택';

  @override
  String get promptChamferSecond => '두 번째 선 선택';

  @override
  String promptChamferDistance1(String distance) {
    return '첫 번째 모따기 거리 지정 <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return '두 번째 모따기 거리 지정 <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return '첫 번째 선 선택 (거리 $first, $second)';
  }

  @override
  String get promptBreakSelect => '끊을 객체 선택';

  @override
  String get promptBreakFirst => '첫 번째 끊기점 지정';

  @override
  String get promptBreakSecond => '두 번째 끊기점 지정 (@: 간격 없이 분할)';

  @override
  String get promptArrayRows => '행 수 입력 <1>';

  @override
  String get promptArrayColumns => '열 수 입력 <4>';

  @override
  String get promptArrayRowGap => '행 사이의 거리 지정';

  @override
  String get promptArrayColumnGap => '열 사이의 거리 지정';

  @override
  String get promptPolarCenter => '배열의 중심점 지정';

  @override
  String get promptPolarCount => '항목 수 입력 <6>';

  @override
  String get promptPolarAngle => '채울 각도 지정 <360>';

  @override
  String get promptDimFirst => '첫 번째 치수보조선 원점 지정';

  @override
  String get promptDimSecond => '두 번째 치수보조선 원점 지정';

  @override
  String get promptDimLocation => '치수선의 위치 지정';

  @override
  String promptHatchPick(String pattern) {
    return '해치할 영역의 내부를 클릭하십시오 ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return '닫힌 경계 선택, Enter로 해치 ($pattern)';
  }

  @override
  String get promptStretchFirst => '걸치기 윈도우의 첫 번째 구석 지정';

  @override
  String get promptStretchOpposite => '반대 구석 지정';

  @override
  String get promptMatchSource => '원본 객체 선택';

  @override
  String get promptMatchDestination => '대상 객체 선택 (Enter로 종료)';

  @override
  String get keywordClose => '닫기';

  @override
  String get keywordUndo => '명령 취소';

  @override
  String get keywordYes => '예';

  @override
  String get keywordNo => '아니오';

  @override
  String get keywordRadius => '반지름';

  @override
  String get keywordCenter => '중심';

  @override
  String get keywordEdge => '모서리';

  @override
  String get keywordInscribed => '내접';

  @override
  String get keywordCircumscribed => '외접';

  @override
  String get keywordHeight => '높이';

  @override
  String get keywordDistance => '거리';

  @override
  String get keywordFirst => '첫 번째 점';

  @override
  String get keywordSolid => '솔리드';

  @override
  String get keywordLines => '선';

  @override
  String get keywordCross => '교차';

  @override
  String get noteOffsetNothing => '그 거리에서는 객체가 남지 않습니다.';

  @override
  String get noteNoBoundary => '그 방향에 경계가 없습니다.';

  @override
  String get noteNoCuttingEdge => '객체가 절단 모서리와 교차하지 않습니다.';

  @override
  String get noteFilletUnsupported => 'FILLET은 선, 호, 원, 2D 폴리선에 사용할 수 있습니다.';

  @override
  String get noteFilletFailed => '그 반지름의 모깎기는 그곳에 맞지 않습니다.';

  @override
  String get noteChamferFailed => '선이 평행하거나 해당 거리에 비해 너무 짧습니다.';

  @override
  String get noteBreakUnsupported => 'BREAK는 선, 호, 원, 타원, 폴리선에 사용할 수 있습니다.';

  @override
  String get noteBreakFailed => '해당 점 사이에 끊을 부분이 없습니다.';

  @override
  String get noteNothingExplodes => '선택 항목 중 분해할 수 있는 객체가 없습니다.';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '객체 $countString개를 분해할 수 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => '선택한 객체가 닫힌 영역을 둘러싸지 않습니다.';

  @override
  String get noteHatchNoArea => '해당 점 주위에 닫힌 영역이 없습니다.';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '경계에 틈이 $countString개 있습니다. 가장 넓은 틈은 $point의 $size입니다.',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => '선택 항목 중 끝점끼리 연결되는 객체가 없습니다.';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '객체 $countString개를 폴리선으로 결합했습니다.',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => '블록 이름으로 사용할 수 없습니다.';

  @override
  String noteBlockInItself(String name) {
    return '\"$name\" 블록은 자기 자신을 포함할 수 없습니다.';
  }

  @override
  String get noteNoBlocks => '이 도면에는 블록이 없습니다. BLOCK으로 만드세요.';

  @override
  String noteNoSuchBlock(String name) {
    return '\"$name\" 블록이 없습니다.';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '블록 참조 $countString개를 업데이트했습니다.',
      zero: '업데이트할 항목이 없습니다.',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return '명령: $name';
  }

  @override
  String get historyCancel => '*취소*';

  @override
  String historyUndid(String label) {
    return '명령 취소: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return '알 수 없는 명령 \"$name\".';
  }

  @override
  String historyInvalidInput(String input) {
    return '잘못된 입력 \"$input\".';
  }

  @override
  String get undoEdit => '편집';

  @override
  String get undoAdd => '추가';

  @override
  String get undoProperties => '특성';

  @override
  String get undoGripEdit => '그립 편집';

  @override
  String get promptAreaObject => '닫힌 객체 선택';

  @override
  String get keywordObject => '객체';

  @override
  String noteArea(String area, String perimeter) {
    return '면적 $area, 둘레 $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return '총 면적 $area';
  }

  @override
  String get noteAreaNotClosed => '이 객체는 닫혀 있지 않아 면적이 없습니다.';

  @override
  String get helpArea => '면적과 둘레 측정';

  @override
  String get helpFind => '도면에서 문자 찾기';

  @override
  String get findHint => '문자 찾기';

  @override
  String get findNoMatches => '일치 항목 없음';

  @override
  String get findPrevious => '이전 항목 (Shift+Enter)';

  @override
  String get findNext => '다음 항목 (Enter)';

  @override
  String get findClose => '닫기 (Esc)';

  @override
  String get keywordAngle => '각도';

  @override
  String get keywordDiameter => '지름';

  @override
  String get keywordDirection => '방향';

  @override
  String get keywordHalfwidth => '반폭';

  @override
  String get keywordLength => '길이';

  @override
  String get keywordPoints => '점';

  @override
  String get keywordReference => '참조';

  @override
  String get keywordSecond => '두 번째 점';

  @override
  String get keywordWidth => '폭';

  @override
  String get promptCircleFirst => '원의 첫 번째 점 지정';

  @override
  String get promptCircleSecond => '원의 두 번째 점 지정';

  @override
  String get promptCircleThird => '원의 세 번째 점 지정';

  @override
  String get promptDiameter => '지름 지정 (값 입력 또는 점 선택)';

  @override
  String get promptDiameterFirst => '지름의 첫 번째 끝점 지정';

  @override
  String get promptDiameterSecond => '지름의 두 번째 끝점 지정';

  @override
  String promptWidthStart(String width) {
    return '시작 폭 지정 <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return '끝 폭 지정 <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return '시작 반폭 지정 <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return '끝 반폭 지정 <$width>';
  }

  @override
  String get promptSegmentLength => '세그먼트 길이 지정';

  @override
  String get promptArcAngle => '사이각 지정';

  @override
  String get promptArcRadius => '호의 반지름 지정';

  @override
  String get promptArcDirection => '호의 시작 방향 지정';

  @override
  String get promptChordLength => '현의 길이 지정';

  @override
  String get promptChordDirection => '현의 방향 지정';

  @override
  String get promptReferenceAngle => '참조 각도 지정 <0>';

  @override
  String get promptReferenceLength => '참조 길이 지정 <1>';

  @override
  String get promptNewAngle => '새 각도 지정';

  @override
  String get promptNewLength => '새 길이 지정';

  @override
  String notePolylineWidth(String width) {
    return '현재 선 폭: $width';
  }

  @override
  String get keywordAll => '모두';

  @override
  String get keywordLast => '최종';

  @override
  String get keywordPrevious => '이전';

  @override
  String get keywordExtents => '범위';

  @override
  String get promptZoom => '상자를 끌거나 2x와 같은 축척을 입력';

  @override
  String get keywordFence => '울타리';

  @override
  String get keywordBase => '기준점';

  @override
  String get keywordExit => '종료';

  @override
  String get promptStretchPoint => '신축점 지정';

  @override
  String get promptRemoveObjects => '선택에서 제거할 객체 선택';

  @override
  String get commandLengthen => '길이 조정';

  @override
  String get commandDivide => '등분할';

  @override
  String get commandMeasure => '길이분할';

  @override
  String get commandAlign => '정렬';

  @override
  String get helpLengthen => '선, 호, 폴리선의 길이 변경';

  @override
  String get helpDivide => '객체를 등분하는 위치에 점 배치';

  @override
  String get helpMeasure => '객체를 따라 같은 간격으로 점 배치';

  @override
  String get helpAlign => '객체를 이동하고 회전하여 점에 맞춤';

  @override
  String get keywordDelta => '증분';

  @override
  String get keywordDynamic => '동적';

  @override
  String get keywordPercent => '퍼센트';

  @override
  String get keywordTotal => '합계';

  @override
  String get promptLengthenFirst => '길이 변경 방법을 고르거나 길이를 볼 객체 선택';

  @override
  String get promptLengthenSelect => '변경할 객체 선택 (Enter로 종료)';

  @override
  String get promptLengthenEnd => '새 끝점 지정';

  @override
  String get promptLengthenDelta => '길이 증분 입력';

  @override
  String get promptLengthenDeltaAngle => '각도 증분 입력';

  @override
  String get promptLengthenPercent => '현재 길이에 대한 퍼센트 입력';

  @override
  String get promptLengthenTotal => '전체 길이 입력';

  @override
  String get promptLengthenTotalAngle => '전체 각도 입력';

  @override
  String noteLength(String length) {
    return '길이 $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return '길이 $length, 사이각 $angle';
  }

  @override
  String get noteLengthenFailed => '객체를 그 길이로 만들 수 없습니다';

  @override
  String get noteLengthenUnsupported => '선, 호, 열린 폴리선만 길이를 조정할 수 있습니다';

  @override
  String get noteLengthenArcsOnly => '각도로는 호만 길이를 조정할 수 있습니다';

  @override
  String get promptDivideSelect => '등분할할 객체 선택';

  @override
  String get promptDivideCount => '세그먼트 수 입력';

  @override
  String get promptMeasureSelect => '길이분할할 객체 선택';

  @override
  String get promptMeasureStep => '세그먼트 길이 입력';

  @override
  String get noteDivideUnsupported => '그 객체를 따라 점을 배치할 수 없습니다';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '추가된 점: $countString';
  }

  @override
  String get promptAlignFrom1 => '첫 번째 원본 점 지정';

  @override
  String get promptAlignTo1 => '첫 번째 대상 점 지정';

  @override
  String get promptAlignFrom2 => '두 번째 원본 점 지정 (이동만 하려면 Enter)';

  @override
  String get promptAlignTo2 => '두 번째 대상 점 지정';

  @override
  String get promptAlignFrom3 => '세 번째 원본 점 지정 (계속하려면 Enter)';

  @override
  String get promptAlignTo3 => '세 번째 대상 점 지정';

  @override
  String get promptAlignScale => '정렬점을 기준으로 객체의 축척을 조정합니까? <아니요>';

  @override
  String get helpMview => '배치의 뷰포트에 모형 표시';

  @override
  String get keywordFit => '맞춤';

  @override
  String get noteViewportOnLayout => '뷰포트는 배치에 만듭니다. 먼저 배치를 여십시오.';

  @override
  String get commandSelectSimilar => '유사 항목 선택';

  @override
  String get commandIsolateObjects => '객체 분리';

  @override
  String get commandHideObjects => '객체 숨기기';

  @override
  String get commandShowHidden => '숨긴 객체 표시';

  @override
  String get helpSelectSimilar => '선택한 것과 유사한 객체 선택';

  @override
  String get helpIsolateObjects => '선택한 객체만 남기고 모두 숨기기';

  @override
  String get helpLayiso => '선택한 객체의 도면층만 표시';

  @override
  String get helpLayuniso => 'LAYISO로 숨기거나 잠근 도면층 되돌리기';

  @override
  String get helpLayoff => '선택한 객체의 도면층 끄기';

  @override
  String get keywordSettings => '설정';

  @override
  String get keywordOff => '끄기';

  @override
  String promptSimilarBy(String properties) {
    return '같은 유형 및: $properties';
  }

  @override
  String get promptLayisoOthers => '다른 도면층';

  @override
  String get noteNothingHidden => '숨긴 객체가 없습니다';

  @override
  String get noteNoIsolatedLayers => '되돌릴 도면층이 없습니다';

  @override
  String get keywordLayer => '도면층';

  @override
  String get keywordColor => '색상';

  @override
  String get keywordLinetype => '선종류';

  @override
  String get keywordLineweight => '선가중치';

  @override
  String get keywordName => '이름';

  @override
  String get keywordLock => '잠금';

  @override
  String get commandDonut => '도넛';

  @override
  String get helpSpline => '점을 지나는 부드러운 곡선';

  @override
  String get helpXline => '끝이 없는 구성선';

  @override
  String get helpRay => '한 점에서 시작해 끝나지 않는 선';

  @override
  String get helpDonut => '채워진 고리 또는 원판';

  @override
  String get helpList => '객체의 도면층, 위치, 크기 표시';

  @override
  String get helpId => '점의 좌표 표시';

  @override
  String get helpCal => '계산하기';

  @override
  String get promptExpression => '계산식 입력';

  @override
  String get keywordHorizontal => '수평';

  @override
  String get keywordVertical => '수직';

  @override
  String get keywordBisect => '이등분';

  @override
  String get keywordThrough => '통과점';

  @override
  String get keywordMethod => '방법';

  @override
  String get keywordFitPoints => '맞춤';

  @override
  String get keywordControl => '조정';

  @override
  String get promptThroughPoint => '통과점 지정';

  @override
  String get promptXlineAngle => '선의 각도 입력 <0>';

  @override
  String get promptSelectLine => '직선 선택';

  @override
  String get promptAngleVertex => '각도의 정점 지정';

  @override
  String get promptAngleStart => '각도의 시작점 지정';

  @override
  String get promptAngleEnd => '각도의 끝점 지정';

  @override
  String get promptOffsetOrThrough => '간격띄우기 거리 지정 <통과점>';

  @override
  String get noteNotALine => '그 객체는 직선이 아닙니다';

  @override
  String get promptSplineMethod => '맞춤점을 지나게 그릴까요, 조정점으로 그릴까요?';

  @override
  String get promptFirstControlPoint => '첫 번째 조정점 지정';

  @override
  String get promptNextControlPoint => '다음 조정점 지정';

  @override
  String get promptStartTangent => '시작 접선 지정 (자연스러운 끝은 Enter)';

  @override
  String get promptEndTangent => '끝 접선 지정 (자연스러운 끝은 Enter)';

  @override
  String promptDonutInner(String diameter) {
    return '내부 지름 지정 <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return '외부 지름 지정 <$diameter>';
  }

  @override
  String get promptDonutCenter => '도넛의 중심 지정 (Enter로 종료)';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '객체: $countString, 전체 길이 $length';
  }

  @override
  String get helpDimradius => '원 또는 호의 반지름';

  @override
  String get helpDimdiameter => '원 또는 호의 지름';

  @override
  String get helpDimangular => '선 사이, 호 또는 정점의 각도';

  @override
  String get helpDimordinate => '점의 X 또는 Y 좌표';

  @override
  String get helpDimcontinue => '마지막 치수에서 이어지는 연속 치수';

  @override
  String get helpDimbaseline => '마지막 치수와 같은 원점의 치수';

  @override
  String get keywordAligned => '정렬';

  @override
  String get keywordAngular => '각도 치수';

  @override
  String get keywordOrdinate => '세로좌표';

  @override
  String get keywordContinue => '연속';

  @override
  String get keywordBaseline => '기준선';

  @override
  String get keywordSelect => '선택';

  @override
  String get keywordXdatum => 'X 좌표';

  @override
  String get keywordYdatum => 'Y 좌표';

  @override
  String get promptDimArc => '호 또는 원 선택';

  @override
  String get promptDimAngle => '호, 원 또는 선 선택 (정점을 지정하려면 Enter)';

  @override
  String get promptDimSecondLine => '두 번째 선 선택';

  @override
  String get promptDimVertex => '각도 정점 지정';

  @override
  String get promptDimAngleFirst => '첫 번째 각도 끝점 지정';

  @override
  String get promptDimAngleSecond => '두 번째 각도 끝점 지정';

  @override
  String get promptDimArcLocation => '치수 호의 위치 지정';

  @override
  String get promptDimFeature => '측정할 점 지정';

  @override
  String get promptDimLeaderEnd => '지시선 끝점 지정';

  @override
  String get promptDimSelect => '이어 갈 치수를 사용할 끝 가까이에서 선택';

  @override
  String get noteDimArc => '호 또는 원을 선택하세요.';

  @override
  String get noteDimAngle => '호, 원 또는 선을 선택하세요.';

  @override
  String get noteDimLine => '선을 선택하세요.';

  @override
  String get noteDimParallel => '두 선이 평행하여 사이에 각도가 없습니다.';

  @override
  String get noteDimNone => '이어 갈 치수가 아직 없습니다.';

  @override
  String get noteDimContinue => '반지름 치수와 지름 치수는 이어 갈 수 없습니다.';

  @override
  String get commandPedit => '폴리선 편집';

  @override
  String get helpPedit => '폴리선 편집: 결합, 폭, 정점, 곡선';

  @override
  String get keywordOpen => '열기';

  @override
  String get keywordDecurve => '직선화';

  @override
  String get keywordReverse => '반전';

  @override
  String get keywordAddVertex => '정점 추가';

  @override
  String get keywordRemoveVertex => '정점 제거';

  @override
  String get keywordMultiple => '여러 개';

  @override
  String get promptPedit => '폴리선, 선 또는 호 선택';

  @override
  String get promptPeditOption => '변경할 내용 선택 (Enter로 종료)';

  @override
  String get promptPeditWidth => '모든 세그먼트의 새 폭 지정';

  @override
  String get promptAddVertex => '정점을 추가할 위치에서 폴리선 클릭 (완료되면 Enter)';

  @override
  String get promptPlaceVertex => '새 정점의 위치 지정';

  @override
  String get promptRemoveVertex => '제거할 정점 클릭 (완료되면 Enter)';

  @override
  String get notePeditUnsupported => '폴리선, 선, 호만 이렇게 편집할 수 있습니다';

  @override
  String get notePeditNoCurve => '곡선에는 점이 세 개 이상 필요합니다';

  @override
  String get noteVertexNeeded => '폴리선에는 남은 정점이 필요합니다';

  @override
  String get osnapTangent => '접점';

  @override
  String get osnapNone => '없음';

  @override
  String noteNoSnap(String snap) {
    return '여기에서 찾을 수 없음: $snap';
  }

  @override
  String get noteHeightIgnored => 'Z 값이 무시되었습니다';

  @override
  String get helpMspace => '배치의 뷰포트 안에서 모형 작업';

  @override
  String get helpPspace => '뷰포트에서 배치로 돌아가기';

  @override
  String get noteNoViewport => '이 배치에는 작업할 뷰포트가 없습니다. MVIEW로 그리십시오.';

  @override
  String get freezeInViewport => '이 뷰포트에서 동결';

  @override
  String get thawInViewport => '이 뷰포트에서 동결 해제';

  @override
  String get keywordStyle => '스타일';

  @override
  String get newLayout => '새 배치';

  @override
  String get copyLayout => '배치 복사';

  @override
  String get renameLayout => '배치 이름 바꾸기';

  @override
  String get deleteLayout => '배치 삭제';

  @override
  String get pageSetup => '페이지 설정';

  @override
  String get layoutMenu => '배치 옵션';

  @override
  String get layoutNameTaken => '같은 이름의 배치가 있습니다';

  @override
  String get layoutNameInvalid =>
      '이름은 255자를 넘을 수 없으며 다음 문자를 포함할 수 없습니다: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => '구름형 수정 기호';

  @override
  String get commandOverkill => '중복 제거';

  @override
  String get commandPurge => '소거';

  @override
  String get helpCloud => '변경 부분을 두르는 구름형 수정 기호';

  @override
  String get helpOverkill => '중복되거나 겹치는 객체 제거';

  @override
  String get helpPurge => '사용하지 않는 블록, 도면층, 스타일 제거';

  @override
  String get keywordArcLength => '호 길이';

  @override
  String get keywordRectangular => '직사각형';

  @override
  String get keywordPolygonal => '다각형';

  @override
  String get keywordBlocks => '블록';

  @override
  String get keywordLayers => '도면층';

  @override
  String get keywordLinetypes => '선종류';

  @override
  String get keywordTextStyles => '문자 스타일';

  @override
  String get keywordDimStyles => '치수 스타일';

  @override
  String promptCloudArc(String length) {
    return '호 길이 지정 <$length>';
  }

  @override
  String get promptCloudObject => '구름형으로 바꿀 객체 선택';

  @override
  String get promptPurge => '제거할 항목 선택 (Enter로 종료)';

  @override
  String get noteCloudUnsupported => '그 객체는 구름형으로 바꿀 수 없습니다';

  @override
  String get noteNoDuplicates => '중복되거나 겹치는 객체가 없습니다';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return '제거한 중복: $duplicatesString, 다른 객체에 결합: $joinedString';
  }

  @override
  String get noteNothingUnused => '제거할 미사용 항목이 없습니다';

  @override
  String noteUnused(String list) {
    return '미사용: $list';
  }

  @override
  String notePurged(String list) {
    return '제거됨: $list';
  }

  @override
  String get promptBlocksAlong => '블록을 객체를 따라 회전할까요? <예>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '추가한 블록: $countString';
  }

  @override
  String get commandClipViewport => '뷰포트 자르기';

  @override
  String get helpVpclip => '뷰포트를 다른 모양으로 자르기';

  @override
  String get promptViewport => '뷰포트 선택';

  @override
  String get promptViewportShape => '뷰포트 가장자리로 쓸 닫힌 객체 선택';

  @override
  String get noteViewportShape =>
      '뷰포트는 시트에 평평하게 놓인 닫힌 폴리선, 원, 타원 또는 닫힌 스플라인 모양으로 자를 수 있습니다.';

  @override
  String get keywordDelete => '삭제';

  @override
  String get promptLeaderStart => '화살표가 가리킬 점 지정';

  @override
  String get promptLeaderNext => '다음 점 지정 (Enter: 주석 입력)';

  @override
  String get promptLeaderText => '주석 입력 (없으면 Enter)';

  @override
  String get helpLeader => '주석이 있는 화살표';

  @override
  String get promptPolyline2d => '2D 폴리선 선택';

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

    return '변경된 모서리: $doneString, 그대로 둔 모서리: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER는 선과 한 2D 폴리선의 두 세그먼트에 사용할 수 있습니다.';

  @override
  String get keywordArea => '면적';

  @override
  String get keywordDimensions => '크기';

  @override
  String promptLineWidth(String width) {
    return '선 폭 지정 <$width>';
  }

  @override
  String get promptRectArea => '직사각형의 면적 입력';

  @override
  String get promptRectWidth => '직사각형의 폭 지정';

  @override
  String get promptRectHeight => '직사각형의 높이 지정';

  @override
  String get promptRectSide => '구석을 기준으로 직사각형을 놓을 쪽을 클릭';

  @override
  String get keywordTwoTangents => '접선 2개, 반지름';

  @override
  String get keywordThreeTangents => '접선 3개';

  @override
  String get promptTangentFirst => '원이 접할 첫 번째 객체 선택';

  @override
  String get promptTangentSecond => '원이 접할 두 번째 객체 선택';

  @override
  String get promptTangentThird => '원이 접할 세 번째 객체 선택';

  @override
  String promptTangentRadius(String radius) {
    return '원의 반지름 지정 <$radius>';
  }

  @override
  String get noteTangentUnsupported => '원은 선, 호, 원, 2D 폴리선에 접할 수 있습니다.';

  @override
  String get noteNoTangentCircle => '이 객체들에 접하는 그런 원이 없습니다.';

  @override
  String get commandExtrude => '돌출';

  @override
  String get commandRevolve => '회전체';

  @override
  String get commandSweep => '스윕';

  @override
  String get commandLoft => '로프트';

  @override
  String get helpExtrude => '윤곽을 들어 올려 솔리드 만들기';

  @override
  String get helpRevolve => '윤곽을 축 둘레로 돌려 솔리드 만들기';

  @override
  String get helpSweep => '윤곽을 경로를 따라 이동해 솔리드 만들기';

  @override
  String get helpLoft => '위아래로 놓인 윤곽 사이에 솔리드 만들기';

  @override
  String get keywordTaper => '테이퍼';

  @override
  String promptExtrudeHeight(String height) {
    return '돌출 높이 지정 <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return '테이퍼 각도 지정 <$angle>';
  }

  @override
  String get promptAxisStart => '축의 시작점 지정';

  @override
  String get promptAxisEnd => '축의 끝점 지정';

  @override
  String get promptAxisObject => '축으로 쓸 선 선택';

  @override
  String promptRevolveAngle(String angle) {
    return '회전체 각도 지정 <$angle>';
  }

  @override
  String get promptSweepPath => '스윕 경로 선택';

  @override
  String get notePathUnsupported =>
      '경로로 선, 곡선, 나선 또는 2D 폴리선을 쓸 수 있습니다. 3D 폴리선과 기울어진 선은 아직 쓸 수 없습니다.';

  @override
  String get promptLoftSection => '닫힌 윤곽을 아래에서 위로 선택 (끝나면 Enter)';

  @override
  String get promptLoftTip => '솔리드가 끝나는 점 지정';

  @override
  String promptLoftHeight(String number, String distance) {
    return '이전 윤곽 위로 윤곽 $number의 높이 지정 <$distance>';
  }

  @override
  String get noteNeedsOutline => '닫힌 윤곽이 필요합니다: 원, 닫힌 폴리선 또는 서로 이어진 선과 호.';

  @override
  String noteSolidFailed(String reason) {
    return '솔리드를 만들 수 없습니다: $reason';
  }

  @override
  String get commandUnion => '합집합';

  @override
  String get commandSubtract => '차집합';

  @override
  String get commandIntersect => '교집합';

  @override
  String get helpUnion => '솔리드를 하나로 합치기';

  @override
  String get helpSubtract => '다른 솔리드에서 솔리드 빼기';

  @override
  String get helpIntersect => '솔리드의 공통 부분만 남기기';

  @override
  String get promptSolidsToCombine => '결합할 솔리드 선택 (끝나면 Enter)';

  @override
  String get promptSolidsToCutAway => '빼낼 솔리드 선택 (끝나면 Enter)';

  @override
  String get noteNeedsSolids => '선택한 솔리드가 부족합니다.';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '제외됨: $countString. 판금 부품, 대칭되거나 늘어난 부품 및 다른 객체는 결합할 수 없습니다.';
  }

  @override
  String get noteSeenFromEdge => '뷰를 조금 회전하세요. 도면 평면이 옆에서 보입니다';

  @override
  String get showAllLayers => '모든 도면층 표시';

  @override
  String get hideAllLayers => '모든 도면층 숨기기';

  @override
  String get promptPartsToCutFrom => '잘라낼 대상 솔리드 또는 판금 부품 하나 선택 (끝나면 Enter)';

  @override
  String get noteSheetAlone => '판금은 한 번에 한 부품씩 잘라냅니다. 다른 부품은 제외되었습니다.';

  @override
  String get commandScanAlign => '스캔 정렬';

  @override
  String get helpScanAlign => '3D 스캔을 수평, 직각으로 맞추고 원점에 놓기';

  @override
  String get promptScanLevel => '수평으로 맞출 바닥이나 다른 면을 클릭하거나 Enter를 눌러 건너뛰기';

  @override
  String get promptScanSquare => 'X와 Y에 맞출 벽이나 옆면을 클릭하거나 Enter를 눌러 건너뛰기';

  @override
  String get promptScanZero => 'X 0, Y 0에 놓을 점을 클릭하거나 Enter를 눌러 마치기';

  @override
  String get promptScanLooking => '바닥과 벽을 찾는 중…';

  @override
  String get keywordAutomatic => '자동';

  @override
  String get noteNeedsScan => '3D 보기에서 3D 스캔을 클릭하세요';

  @override
  String get noteScanNotFlat => '그곳에서 평평한 면을 찾을 수 없습니다';

  @override
  String get noteScanNotUpright => '수평인 면입니다. 수직인 것을 클릭하세요.';

  @override
  String measureGap(String length) {
    return '면 사이 $length';
  }

  @override
  String get helpMove3d => '객체를 위아래를 포함한 모든 방향으로 이동';

  @override
  String get helpRotate3d => '점을 지나는 축을 중심으로 객체 회전';

  @override
  String get helpRotateAxis => '공간의 임의 직선을 중심으로 객체 회전';

  @override
  String get helpScale3d => '공간의 점을 기준으로 객체 축척';

  @override
  String get helpMirror3d => '임의의 평면에서 객체 대칭';

  @override
  String get helpArray3d => '객체를 행, 열, 레벨 또는 축 둘레로 복사';

  @override
  String get promptAxisThrough => '축 위의 점 지정';

  @override
  String get promptAxisCurve => '선, 원 또는 호 선택';

  @override
  String get promptAxisDirection => '축의 방향 지정';

  @override
  String get promptAngleOrStart => '회전 각도 또는 시작점 지정';

  @override
  String get promptPlaneFirst => '대칭 평면의 첫 번째 점 지정';

  @override
  String get promptPlaneSecond => '대칭 평면의 두 번째 점 지정';

  @override
  String get promptPlaneThird => '대칭 평면의 세 번째 점 지정';

  @override
  String get promptPlaneThrough => '평면 위의 점 지정';

  @override
  String get promptPlaneFacing => '평면이 향하는 점 지정';

  @override
  String get promptPlaneObject => '원, 호, 평면 폴리선 또는 면 선택';

  @override
  String get promptArrayType => '배열 유형 지정';

  @override
  String get promptArrayLevels => '레벨 수 입력 <1>';

  @override
  String get promptArrayLevelGap => '레벨 사이의 거리 지정';

  @override
  String get promptArrayTurn => '사본을 회전하시겠습니까?';

  @override
  String get noteNoAxis => '이 객체에는 축이 없습니다';

  @override
  String get noteNoPlane => '이 객체는 평평하지 않습니다';

  @override
  String get keywordXaxis => 'X축';

  @override
  String get keywordYaxis => 'Y축';

  @override
  String get keywordZaxis => 'Z축';

  @override
  String get keywordFree => '자유';

  @override
  String get keywordView => '뷰';

  @override
  String get keywordPolar => '원형';

  @override
  String get commandScanSlice => '스캔 자르기';

  @override
  String get helpScanSlice => '3D 스캔을 선, 호, 원으로 자르기';

  @override
  String get promptScanSlice => '자를 높이에서 스캔을 클릭하거나 높이를 입력하세요';

  @override
  String get promptScanSliceFrom => '수직 절단이 지나갈 점을 클릭하세요';

  @override
  String get promptScanSliceTo => '수직 절단의 두 번째 점을 클릭하세요';

  @override
  String get promptScanThickness => '사용할 점 층의 두께를 입력하거나 Enter를 눌러 자동으로 설정하세요';

  @override
  String get promptScanCutting => '선과 호를 찾는 중…';

  @override
  String get keywordUpright => '수직';

  @override
  String get keywordLevel => '수평';

  @override
  String get keywordThickness => '두께';

  @override
  String get noteScanNothingCut => '그곳에서 선을 찾을 수 없습니다. 다른 높이나 위치를 시도하세요.';

  @override
  String noteScanCut(int count) {
    return '도면층 Scan slice에 윤곽선 $count개를 그렸습니다';
  }

  @override
  String get noteSheetMetalSize => '판금 부품은 축척되지 않습니다. 대신 치수를 변경하십시오';

  @override
  String get noteDimUnsure =>
      '이 뷰에서는 이 점들 사이의 실제 크기를 알 수 없어 치수에 빨간 물음표가 표시됩니다. 부품의 모서리에 있는 점을 선택하거나 부품을 정면에서 보여 주는 뷰를 사용하세요.';

  @override
  String get noteDimAtAngle =>
      '이 뷰는 기울어져 있어 치수가 시트 위의 길이입니다. 실제 치수를 얻으려면 두 점을 모두 모델의 모서리에서 선택하세요.';

  @override
  String get commandHelix => '나선';

  @override
  String get helpHelix => '스프링이나 나사산을 스윕할 나선을 그립니다';

  @override
  String promptHelixTopRadius(String radius) {
    return '위쪽 반지름 지정 <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return '위쪽 지름 지정 <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return '나선 높이 지정 <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return '회전 수 지정 <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return '한 회전의 높이 지정 <$pitch>';
  }

  @override
  String get noteHelixTurns => '나선은 최대 500회전까지 가능합니다.';

  @override
  String get keywordTurns => '회전 수';

  @override
  String get keywordPitch => '피치';

  @override
  String get keywordLeftHand => '왼나사';

  @override
  String get keywordRightHand => '오른나사';

  @override
  String get noteFitsRefuse => '맞춤 조건이 허용하지 않아 아무것도 이동하지 않았습니다';

  @override
  String get noteFitsShort => '맞춤 조건 때문에 그곳까지 가지 못했습니다';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '함께 이동한 맞춤 부품: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '맞춤을 잃은 부품: $countString';
  }

  @override
  String get commandViewportSettings => '뷰포트 설정';

  @override
  String get helpVpset => '뷰포트의 이름, 축척, 뷰, 잠금';

  @override
  String get promptViewportSetting => '변경할 항목';

  @override
  String get promptViewportName => '뷰포트 이름';

  @override
  String get promptViewportScale => '축척(예: 1:50)';

  @override
  String get promptViewportView => '보는 방향';

  @override
  String get noteViewportLocked => '뷰포트가 잠겨 있습니다. 축척이나 뷰를 바꾸려면 잠금을 해제하세요.';

  @override
  String get keywordOn => '켜기';

  @override
  String get keywordUnlock => '잠금 해제';

  @override
  String get viewCurrent => '현재 3D 뷰';

  @override
  String get viewTop => '평면';

  @override
  String get viewBottom => '맨 아래';

  @override
  String get viewFront => '정면';

  @override
  String get viewBack => '뒤';

  @override
  String get viewLeft => '왼쪽';

  @override
  String get viewRight => '우측면';

  @override
  String get viewSouthwest => '남서 등각투영';

  @override
  String get viewSoutheast => '남동 등각투영';

  @override
  String get viewNortheast => '북동 등각투영';

  @override
  String get viewNorthwest => '북서 등각투영';

  @override
  String get commandViewBase => '2D 뷰';

  @override
  String get commandViewProj => '투영 뷰';

  @override
  String get commandFlatshot => '평면 선';

  @override
  String get helpViewBase => '3D 부품을 한쪽에서 그린 다음 옆면을 그리기';

  @override
  String get helpViewProj => '2D 뷰의 옆면 그리기';

  @override
  String get helpFlatshot => '3D 부품을 지금 보이는 대로 단순한 선으로 그리기';

  @override
  String get promptSelectParts => '3D 부품을 선택하거나 Enter를 눌러 전체 모델 선택';

  @override
  String get promptViewSide => '바라볼 면 선택';

  @override
  String promptViewScale(String scale) {
    return '뷰 축척 지정(예: 1:10) <$scale>';
  }

  @override
  String get promptSelectView => '2D 뷰 선택';

  @override
  String get promptViewPosition => '뷰 위치 지정';

  @override
  String get promptProjectedView => '투영 뷰 위치를 지정하거나 Enter를 눌러 마침';

  @override
  String get noteNoParts => '그릴 3D 부품이 없습니다';

  @override
  String get noteHiddenLinesOn => '숨은선을 표시합니다';

  @override
  String get noteHiddenLinesOff => '숨은선을 표시하지 않습니다';

  @override
  String get noteTangentLinesOn => '접선을 표시합니다';

  @override
  String get noteTangentLinesOff => '접선을 표시하지 않습니다';

  @override
  String noteNotAScale(String text) {
    return '$text은(는) 축척이 아닙니다';
  }

  @override
  String get keywordOrientation => '방향';

  @override
  String get keywordHidden => '숨은선';

  @override
  String get keywordTangent => '접선';

  @override
  String get keywordThirdAngle => '제3각법';

  @override
  String get keywordFirstAngle => '제1각법';

  @override
  String get keywordSwIso => '남서 등각투영';

  @override
  String get keywordSeIso => '남동 등각투영';

  @override
  String get keywordNeIso => '북동 등각투영';

  @override
  String get keywordNwIso => '북서 등각투영';

  @override
  String get promptExtrudeFrom => '점을 지정한 다음 반대쪽 끝이 옆으로 얼마나 가는지 지정';

  @override
  String get promptExtrudeTo => '그 점에서 반대쪽 끝이 어디로 가는지 지정';

  @override
  String get promptExtrudePath => '따라갈 기울어진 선 또는 곡선 선택';

  @override
  String get keywordPath => '경로';

  @override
  String get keywordSmooth => '부드럽게';

  @override
  String get keywordStraight => '직선';

  @override
  String get keywordNormal => '끝을 직각으로';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '레이아웃의 치수 $count개가 더 이상 모델과 맞지 않습니다. 빨간색으로 표시되어 있으니 끝점을 올바른 위치로 끌어 놓으세요.',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => '단면 뷰';

  @override
  String get helpViewSection => '2D 뷰의 선을 따라 부품 자르기';

  @override
  String get promptSectionStart => '절단선의 시작점 지정';

  @override
  String get promptSectionNext => '절단선의 다음 점 지정';

  @override
  String get promptSectionMiddle => '부품 가운데에서 절단이 끝나는 위치 지정';

  @override
  String get promptSectionPosition => '단면 뷰 위치 지정';

  @override
  String get keywordFullSection => '온단면';

  @override
  String get keywordHalfSection => '반단면';

  @override
  String get keywordSteppedSection => '계단 단면';

  @override
  String get commandScanFit => '부품을 스캔에 맞추기';

  @override
  String get helpScanFit => '편집할 수 있는 판금 부품을 3D 스캔에 맞추기';

  @override
  String get commandScanCompare => '스캔을 부품과 비교';

  @override
  String get helpScanCompare => '3D 스캔이 부품에서 얼마나 떨어져 있는지 색으로 표시';

  @override
  String get keywordRound => '반올림';

  @override
  String get keywordOtherside => '반대쪽';

  @override
  String promptScanFit(String size) {
    return 'Enter 키를 누르면 치수를 $size(으)로 반올림하여 판금 부품을 스캔에 맞춥니다';
  }

  @override
  String promptScanFitPick(String size) {
    return '판금 부품을 맞출 스캔을 클릭하세요. 치수는 $size(으)로 반올림됩니다';
  }

  @override
  String get promptScanFitRound => '치수를 반올림할 단위를 입력하거나, 측정한 대로 두려면 0을 입력하세요';

  @override
  String get promptScanFitThickness => '판의 두께를 입력하거나 Enter 키를 눌러 측정하세요';

  @override
  String get promptScanFitting => '평평한 면, 굽힘, 구멍을 찾는 중…';

  @override
  String get promptScanComparing => '스캔에서 부품까지 측정하는 중…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return '판 두께 $thickness(측정값 $measured), 굽힘: $bends, 구멍: $holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return '판 두께 $thickness, 굽힘: $bends, 구멍: $holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return '스캔의 절반은 부품에서 $half 이내, 95%는 $most 이내입니다';
  }

  @override
  String get noteScanUnproven =>
      '실제 스캔으로는 아직 검증되지 않았습니다. 무엇이든 만들기 전에 실제 부품의 치수를 확인하세요.';

  @override
  String get noteScanSideUnknown =>
      '스캔으로는 재료가 어느 쪽에 있는지 알 수 없습니다. 틀리면 실행 취소하고 ‘반대쪽’을 사용하세요.';

  @override
  String get noteScanOtherSideOn => '재료를 스캔의 반대쪽에 둡니다';

  @override
  String get noteScanOtherSideOff => '재료를 스캔의 가능성이 높은 쪽에 둡니다';

  @override
  String noteScanLeftOut(int count) {
    return '이어 주는 굽힘을 찾지 못해 제외한 평평한 조각: $count';
  }

  @override
  String noteScanGaps(int count) {
    return '채운 스캔의 빈 곳: $count. 구멍이 없는지 확인하세요.';
  }

  @override
  String get noteScanFewEdges => '판의 가장자리가 스캔에 거의 없어 윤곽이 덜 확실합니다';

  @override
  String get noteScanOneSide => '스캔에 판의 한쪽 면만 있어 두께를 측정할 수 없습니다';

  @override
  String get noteScanNoSheet => '스캔에서 평평한 판을 찾지 못했습니다';

  @override
  String get noteScanNoFit => '스캔에 맞는 판금 부품이 없습니다';

  @override
  String get noteScanNoPart => '스캔 가까이에 부품이 없습니다';

  @override
  String get scanLegendInside => '안쪽';

  @override
  String get scanLegendOutside => '바깥쪽';

  @override
  String get scanLegendFar => '회색은 부품 가까이에 있지 않습니다';

  @override
  String get commandViewEdit => '뷰 편집';

  @override
  String get helpViewEdit => '2D 뷰의 선과 축척 변경';

  @override
  String get promptSelectViews => '2D 뷰 선택';

  @override
  String get promptEditView => '변경할 항목을 선택하거나 Enter 키를 눌러 마침';

  @override
  String get noteNoViews => '이 중에 3D 부품의 2D 뷰가 없습니다';

  @override
  String get noteCenterLinesOn => '중심선이 표시됩니다';

  @override
  String get noteCenterLinesOff => '중심선이 표시되지 않습니다';

  @override
  String get keywordCenterLines => '중심선';

  @override
  String get commandFourViews => '뷰 4개';

  @override
  String get helpVports => '레이아웃에 모델의 정면, 평면, 측면, 모서리 뷰 배치';

  @override
  String promptFourViews(String projection) {
    return '뷰 4개의 첫 번째 구석 ($projection)';
  }

  @override
  String get noteNothingToShow => '모델에 표시할 것이 없거나 뷰를 놓을 자리가 없습니다.';

  @override
  String get commandAlignViewport => '뷰포트 정렬';

  @override
  String get helpVpalign => '뷰포트에 보이는 내용을 다른 뷰포트에 맞추기';

  @override
  String get promptAlignViewportTo => '기준이 될 뷰포트';

  @override
  String get promptAlignViewport => '정렬할 뷰포트';

  @override
  String get noteViewportsNotInLine => '이 두 뷰에는 맞출 수 있는 공통 방향이 없습니다.';

  @override
  String get selectLayerObjects => '이 레이어의 객체 선택';

  @override
  String get zoomToLayer => '레이어로 확대';

  @override
  String noteNothingOnLayer(String layer) {
    return '레이어 $layer에 여기서 표시하거나 선택할 것이 없습니다.';
  }

  @override
  String get commandLayerCurrent => '도면층을 현재로 설정';

  @override
  String get commandToCurrentLayer => '현재 도면층으로 이동';

  @override
  String get commandThawLayers => '모든 도면층 동결 해제';

  @override
  String get commandTurnOnLayers => '모든 도면층 켜기';

  @override
  String get promptLayerObject => '도면층에 있는 객체 선택';

  @override
  String noteCurrentLayer(String name) {
    return '현재 도면층: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => '현재 도면층은 동결할 수 없습니다';

  @override
  String get commandViewportLayers => '뷰포트 도면층';

  @override
  String get helpVplayer => '한 뷰포트에서만 도면층 숨기기 또는 색상 변경';

  @override
  String get promptViewportLayers => '도면층의 객체를 클릭하거나 도면층 이름 입력';

  @override
  String promptViewportLayer(String layers) {
    return '이 뷰포트의 $layers';
  }

  @override
  String get promptLayerColor => '색상 번호(1~255) 또는 빨강,초록,파랑';

  @override
  String noteNoSuchLayer(String name) {
    return '$name(이)라는 도면층이 없습니다';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name은(는) 색상이 아닙니다';
  }

  @override
  String get keywordReset => '재설정';

  @override
  String onlyInViewport(String viewport) {
    return '$viewport에서만';
  }

  @override
  String get colorInViewport => '이 뷰포트의 색상';

  @override
  String get colorAsLayer => '도면층과 동일';

  @override
  String get undoRenameBlock => '블록 이름 바꾸기';

  @override
  String get undoDeleteBlock => '블록 삭제';

  @override
  String get selectBlockCopies => '배치된 복사본 선택';

  @override
  String get zoomToBlockCopies => '배치된 복사본으로 확대';

  @override
  String noteBlockNotHere(String name) {
    return '여기에는 표시하거나 선택할 블록 \"$name\"의 복사본이 없습니다.';
  }

  @override
  String get commandViewDetail => '상세 뷰';

  @override
  String get helpViewDetail => '2D 뷰의 일부를 더 큰 축척으로 그리기';

  @override
  String get promptDetailCenter => '상세의 중심 지정';

  @override
  String get promptDetailRadius => '상세의 반지름 지정';

  @override
  String get promptDetailPosition => '상세 뷰 위치 지정';

  @override
  String get commandViewBreak => '뷰 파단';

  @override
  String get helpViewBreak => '긴 2D 뷰의 가운데 생략';

  @override
  String get promptBreakStart => '파단 시작 위치 지정';

  @override
  String get promptBreakEnd => '파단 끝 위치 지정';

  @override
  String get noteBreakTooShort => '파단이 너무 짧아 생략할 부분이 없습니다';

  @override
  String get keywordRestoreView => '복원';

  @override
  String get commandViewUpdate => '뷰 업데이트';

  @override
  String get helpViewUpdate => '부품 변경 후 2D 뷰 다시 그리기';

  @override
  String get promptUpdateViews => '2D 뷰를 선택하거나 Enter 키를 눌러 모두 선택';

  @override
  String get noteViewsUpdated => '뷰가 최신 상태입니다';

  @override
  String get noteViewsKept => '없어진 부품의 뷰는 그대로 두었습니다. 나머지는 최신 상태입니다.';

  @override
  String get commandRuledShell => '룰드 셸';

  @override
  String get helpRuledShell => '덕트처럼 두 윤곽 사이에서 판을 굽히기';

  @override
  String get keywordInside => '안쪽';

  @override
  String get keywordOutside => '바깥쪽';

  @override
  String get promptRuledLower => '아래 윤곽 선택(닫힌 윤곽 또는 열린 윤곽)';

  @override
  String get promptRuledUpper => '위 윤곽 선택';

  @override
  String promptRuledHeight(String distance) {
    return '아래 윤곽 위로 위 윤곽의 높이 지정 <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return '판 두께 지정 <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return '안쪽 굽힘 반지름 지정 <$distance>';
  }

  @override
  String get noteRuledOutline => '원, 호 또는 자유 곡선이 없는 폴리선을 선택하세요.';

  @override
  String get noteRuledMixed => '두 윤곽이 모두 닫혀 있거나 모두 열려 있어야 합니다.';

  @override
  String get commandXattach => '도면 부착';

  @override
  String get commandXref => '외부 참조';

  @override
  String get helpXref => '외부 참조 다시 로드, 분리 또는 결합';

  @override
  String promptXrefPlace(String name) {
    return '$name의 위치 지정';
  }

  @override
  String get promptXrefName => '참조 이름 입력';

  @override
  String promptXrefAction(String name) {
    return '$name을(를) 어떻게 할까요?';
  }

  @override
  String get noteNoXrefs => '이 도면에는 다른 파일이 표시되지 않습니다.';

  @override
  String noteXrefNotRead(String name) {
    return '$name 파일을 읽지 않았습니다.';
  }

  @override
  String get keywordReload => '다시 로드';

  @override
  String get keywordDetach => '분리';

  @override
  String get keywordBind => '결합';

  @override
  String get noteSheetJoinAlone =>
      '솔리드는 한 번에 하나의 판금 부품에만 결합됩니다. 다른 부품은 제외되었습니다.';

  @override
  String get commandPull => '밀고 당기기';

  @override
  String get helpPull => '솔리드의 평평한 면을 당겨 내거나 밀어 넣기';

  @override
  String get promptPullFace => '솔리드의 평평한 면 선택';

  @override
  String get promptPullDistance => '면을 당길 거리 지정, 밀어 넣으려면 0보다 작은 값';

  @override
  String get notePullFlat => '솔리드의 평평한 면만 당길 수 있습니다.';

  @override
  String get notePullSheet => '판금 부품의 면은 당길 수 없습니다. 대신 플랜지 길이를 변경하세요.';

  @override
  String get notePullLinked => '이 부품은 다른 파일에 있습니다. 그 파일에서 변경하세요.';

  @override
  String get notePullNone => '그 점에는 솔리드가 없습니다.';

  @override
  String get commandCutView => '단면 보기';

  @override
  String get helpCutView => '3D 뷰를 평면으로 잘라 내부 보기';

  @override
  String get promptCutFace => '자를 면을 클릭하거나, 구멍 안쪽을 클릭해 그 중심으로 자르기';

  @override
  String get promptCutAt => '자를 위치를 클릭하거나 입력';

  @override
  String get noteCutNothing => '3D에 자를 것이 없습니다.';

  @override
  String get keywordFlip => '뒤집기';

  @override
  String get commandShell => '쉘';

  @override
  String get helpShell => '일부 면을 열어 둔 채 솔리드 속을 비우기';

  @override
  String get promptShellFaces => '열어 둘 솔리드 면을 클릭';

  @override
  String promptShellWall(String thickness) {
    return '열어 둘 면을 더 클릭하거나 벽 두께를 입력(바깥쪽 벽은 0보다 작게) <$thickness>';
  }

  @override
  String get noteShellOther => '모든 면이 한 솔리드에 있어야 합니다.';

  @override
  String get noteShellSheet => '판금 부품은 속을 비울 수 없습니다.';

  @override
  String get keywordClosed => '닫힘';

  @override
  String get commandMaterial => '재질';

  @override
  String get helpMaterial => '부품의 재질을 지정해 모양과 무게에 사용';

  @override
  String get promptMaterialParts => '부품 선택';

  @override
  String promptMaterialNow(String material) {
    return '재질 선택, 현재 $material';
  }

  @override
  String get promptMaterial => '재질 선택';

  @override
  String get promptMaterialName => '재질 이름 입력';

  @override
  String promptMaterialDensity(String density) {
    return '밀도를 g/cm³로 입력 <$density>';
  }

  @override
  String get promptMaterialFinish => '표면 광택 선택';

  @override
  String get noteMaterialNone => '재질을 지정할 수 있는 부품이 없습니다.';

  @override
  String get noteMaterialDensity => '밀도는 0보다 커야 합니다.';

  @override
  String noteMaterialMass(String mass) {
    return '무게: $mass kg';
  }

  @override
  String get keywordOther => '기타';

  @override
  String get keywordNone => '없음';

  @override
  String get keywordFinish => '마감';

  @override
  String get materialSteel => '강철';

  @override
  String get materialStainless => '스테인리스강';

  @override
  String get materialGalvanized => '아연도금강';

  @override
  String get materialPainted => '도장 강철';

  @override
  String get materialAluminum => '알루미늄';

  @override
  String get materialBrass => '황동';

  @override
  String get materialCopper => '구리';

  @override
  String get materialPlastic => '플라스틱';

  @override
  String get materialRubber => '고무';

  @override
  String get materialWood => '목재';

  @override
  String get finishPlain => '기본';

  @override
  String get finishMatte => '무광';

  @override
  String get finishGlossy => '유광';

  @override
  String get finishBrushed => '브러시';

  @override
  String get finishPolished => '연마';

  @override
  String get commandLight => '조명';

  @override
  String get helpLight => '3D 뷰에서 빛이 오는 방향 선택';

  @override
  String get promptLight => '빛이 오는 곳을 클릭';

  @override
  String promptLightSide(String angle) {
    return '오른쪽에서 오는 각도를 도로 입력, 왼쪽은 0 미만 <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return '평면에서의 방향을 X 기준 도로 입력 <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return '위에서 오는 각도를 도로 입력 <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return '밝기를 퍼센트로 입력 <$percent>';
  }

  @override
  String get noteLightNoView => '먼저 도면을 3D로 돌리세요.';

  @override
  String get noteLightBrightness => '밝기는 20에서 300퍼센트 사이여야 합니다.';

  @override
  String get keywordBrightness => '밝기';

  @override
  String get keywordViewer => '보는 사람';

  @override
  String get keywordModel => '모델';
}
