// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'DWG、DXF、DGN 図面を表示・編集';

  @override
  String get openDrawing => '図面を開く';

  @override
  String get newDrawing => '新規図面';

  @override
  String get sampleModel => 'サンプルモデル';

  @override
  String dropHint(String shortcut) {
    return 'またはここにファイルをドロップ · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018、DXF、DGN V7 および V8、STEP、IGES、SAT、PDF';

  @override
  String get recentFiles => '最近使用したファイル';

  @override
  String get clearRecent => 'クリア';

  @override
  String get removeFromList => '一覧から削除';

  @override
  String get cancel => 'キャンセル';

  @override
  String get ok => 'OK';

  @override
  String get close => '閉じる';

  @override
  String get discardTitle => '変更を破棄しますか?';

  @override
  String discardBody(String name) {
    return '$name には保存されていない変更があります。';
  }

  @override
  String get discard => '破棄';

  @override
  String overwriteTitle(String name) {
    return '$name を上書きしますか?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'ファイルから削除されるもの: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return '簡略化して保存されるもの: $items';
  }

  @override
  String get overwriteUnreadable => 'このファイルには読み取れない部分があり、その部分は失われます。';

  @override
  String dgnUnsaved(String items) {
    return 'DGN として保存できない変更: $items';
  }

  @override
  String get dgnCheckFile =>
      'DGN での保存は新しい機能です。保存したファイルは、使用する前に MicroStation で確認してください。';

  @override
  String get saveCopy => 'コピーを保存…';

  @override
  String get overwrite => '上書き';

  @override
  String get untitled => '無題';

  @override
  String get drawing => '図面';

  @override
  String get dxfFileType => 'DXF 図面';

  @override
  String get dgnFileType => 'DGN 図面';

  @override
  String get drawingsFileType => '図面';

  @override
  String couldNotSave(String name, String error) {
    return '$name を保存できませんでした: $error';
  }

  @override
  String saved(String name) {
    return '$name を保存しました';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'ファイル選択を開けませんでした: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '$name を読み込めませんでした。移動または削除された可能性があります。';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この図面の一部を読み込めませんでした（エラー $countString 件）。図面情報を参照してください。',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing => 'DWG、DXF、DGN、STEP、IGES、SAT、PDF ファイルではありません';

  @override
  String couldNotRead(String name, String error) {
    return '$name を読み込めませんでした: $error';
  }

  @override
  String opening(String name) {
    return '$name を開いています…';
  }

  @override
  String get dropToOpen => 'DWG、DXF、DGN、STEP、IGES、SAT、PDF ファイルをドロップして開く';

  @override
  String get info => '情報';

  @override
  String get dismiss => '閉じる';

  @override
  String repeatCommand(String command) {
    return '$command を繰り返す';
  }

  @override
  String get undo => '元に戻す';

  @override
  String undoNamed(String label) {
    return '元に戻す: $label';
  }

  @override
  String get redo => 'やり直し';

  @override
  String redoNamed(String label) {
    return 'やり直し: $label';
  }

  @override
  String get deselectAll => 'すべて選択解除';

  @override
  String get selectAll => 'すべて選択';

  @override
  String get undoPaste => '貼り付け';

  @override
  String get propertiesTab => 'プロパティ';

  @override
  String get layersTab => '画層';

  @override
  String get zoomOut => '縮小（−）';

  @override
  String get zoomIn => '拡大（+）';

  @override
  String get zoomExtentsHome => 'オブジェクト範囲ズーム（Home）';

  @override
  String get zoomExtents => 'オブジェクト範囲ズーム';

  @override
  String get zoomSelection => '選択範囲にズーム';

  @override
  String get propertiesAndLayers => 'プロパティと画層';

  @override
  String get fileMenu => 'ファイル';

  @override
  String get openFile => '開く…';

  @override
  String get save => '保存';

  @override
  String get saveAsDxf => 'DXF として保存…';

  @override
  String get saveAsDgn => 'DGN として保存…';

  @override
  String get addShxFonts => 'フォントを追加…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個のフォントを追加しました',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => '選択したファイルにフォントはありません';

  @override
  String get language => '言語';

  @override
  String get languageSystem => 'システムの既定';

  @override
  String get toolSelect => '選択';

  @override
  String get toolPan => '画面移動';

  @override
  String get toolZoomWindow => '窓ズーム（Z）';

  @override
  String get toolMeasure => '計測（DI）';

  @override
  String get showLineweights => '線の太さを表示';

  @override
  String get darkBackground => '暗い背景';

  @override
  String get backgroundColors => '背景色';

  @override
  String get colorTypedHint =>
      '色を選ぶか、#F5F0E1 や 245,240,225 のように入力します。図面と印刷は変わりません。';

  @override
  String get colorBlack => '黒';

  @override
  String get colorCream => 'クリーム';

  @override
  String get displayMenu => '表示';

  @override
  String get drawingInfo => '図面情報';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '図面情報（読み込みメッセージ $countString 件）',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => '作成と修正';

  @override
  String get paletteDraw => '作成';

  @override
  String get paletteModify => '修正';

  @override
  String get hintDragZoomBox => 'ドラッグした範囲にズーム';

  @override
  String get hintMeasureFirstClick => '1 点目をクリック · 頂点にスナップ';

  @override
  String get hintMeasureFirstTap => '1 点目をタップ · 頂点にスナップ';

  @override
  String get hintMeasureSecondClick => '2 点目をクリック';

  @override
  String get hintMeasureSecondTap => '2 点目をタップ';

  @override
  String get doneEsc => '完了（Esc）';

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
      other: '$visibleString/$totalString 画層',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString 個選択';
  }

  @override
  String get statusGrid => 'グリッド';

  @override
  String get statusSnap => 'スナップ';

  @override
  String get statusPolar => '極トラッキング';

  @override
  String get statusOsnap => 'Oスナップ';

  @override
  String get statusOrtho => '直交';

  @override
  String get statusGridTooltip => 'グリッド表示（F7）';

  @override
  String get statusSnapTooltip => 'グリッドにスナップ（F9）';

  @override
  String statusPolarTooltip(String angle) {
    return '極トラッキング、$angle（F10）';
  }

  @override
  String get statusOsnapTooltip => 'オブジェクト スナップ（F3）';

  @override
  String get statusOrthoTooltip => '直交モード（F8）';

  @override
  String get typeACommand => 'コマンドを入力';

  @override
  String get typeAValue => '値を入力';

  @override
  String get valueHint => '値、x,y または @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => '形式';

  @override
  String get infoVersion => 'バージョン';

  @override
  String get infoUnits => '単位';

  @override
  String get infoModelEntities => 'モデルのオブジェクト';

  @override
  String get infoLayers => '画層';

  @override
  String get infoBlocks => 'ブロック';

  @override
  String get infoLayouts => 'レイアウト';

  @override
  String get infoNone => 'なし';

  @override
  String get unitsNotSet => '未設定';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'インチ',
      'feet': 'フィート',
      'miles': 'マイル',
      'millimeters': 'ミリメートル',
      'centimeters': 'センチメートル',
      'meters': 'メートル',
      'kilometers': 'キロメートル',
      'other': '単位なし',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => '問題なく読み込みました。';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '読み込みメッセージ（$countString）';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…ほか $countString 件';
  }

  @override
  String get noSelection => '選択なし';

  @override
  String get currentLayer => '現在の画層';

  @override
  String get selectionHelp =>
      'オブジェクトを選択すると、そのプロパティを表示・変更できます。クリックで選択、左から右へのドラッグで窓選択、右から左へのドラッグで交差選択になります。';

  @override
  String selectionOfType(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type（$countString）';
  }

  @override
  String selectionAll(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'すべて（$countString）';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => '一般';

  @override
  String get sectionGeometry => 'ジオメトリ';

  @override
  String get sectionAttributes => '属性';

  @override
  String get propLayer => '画層';

  @override
  String get propColor => '色';

  @override
  String get propLinetype => '線種';

  @override
  String get propLineweight => '線の太さ';

  @override
  String get varies => '*ばらばら*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => '始点 X';

  @override
  String get propStartY => '始点 Y';

  @override
  String get propEndX => '終点 X';

  @override
  String get propEndY => '終点 Y';

  @override
  String get propLength => '長さ';

  @override
  String get propAngle => '角度';

  @override
  String get propCenterX => '中心 X';

  @override
  String get propCenterY => '中心 Y';

  @override
  String get propRadius => '半径';

  @override
  String get propDiameter => '直径';

  @override
  String get propCircumference => '円周';

  @override
  String get propArea => '面積';

  @override
  String get propStartAngle => '開始角度';

  @override
  String get propEndAngle => '終了角度';

  @override
  String get propArcLength => '弧の長さ';

  @override
  String get propVertices => '頂点数';

  @override
  String get propClosed => '閉じる';

  @override
  String get propGlobalWidth => 'グローバル幅';

  @override
  String get propContents => '内容';

  @override
  String get propHeight => '高さ';

  @override
  String get propRotation => '回転';

  @override
  String get propPosition => '位置';

  @override
  String get propName => '名前';

  @override
  String get propScale => '尺度';

  @override
  String get propScaleX => '尺度 X';

  @override
  String get propScaleY => '尺度 Y';

  @override
  String get propAttribute => '属性';

  @override
  String get propTag => '名称';

  @override
  String get propPrompt => 'プロンプト';

  @override
  String get propDefault => '既定値';

  @override
  String get propInvisible => '非表示';

  @override
  String get propConstant => '一定';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => '範囲の最小';

  @override
  String get propExtentsMax => '範囲の最大';

  @override
  String get editText => '文字を編集';

  @override
  String get editAttributes => '属性を編集';

  @override
  String get editDefinition => '属性定義を編集';

  @override
  String hintEditingBlock(String name) {
    return 'ブロック $name を編集中。変更は配置されているすべての場所に反映されます。';
  }

  @override
  String get closeBlock => 'ブロックを閉じる';

  @override
  String get attributesNeedBlock => '先に属性のあるブロックを選択してください。';

  @override
  String get editNeedsText => '先に文字を選択してください。';

  @override
  String get cut => '切り取り';

  @override
  String get sheetMetal => '板金';

  @override
  String get sheetNeedsOutline => '先に閉じた輪郭を選択してください。内側の閉じた形状は穴になります。';

  @override
  String get sheetPart => '部品';

  @override
  String get sheetThickness => '板厚';

  @override
  String get sheetBendRadius => '曲げ半径';

  @override
  String get sheetKFactor => 'K 係数';

  @override
  String get sheetAddFlange => 'フランジを追加';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'フランジ $numberString';
  }

  @override
  String get sheetDirection => '方向';

  @override
  String get sheetUp => '上';

  @override
  String get sheetDown => '下';

  @override
  String get sheetBendOutside => '曲げを外側';

  @override
  String get sheetMaterialOutside => '材料を外側';

  @override
  String get sheetMaterialInside => '材料を内側';

  @override
  String get sheetStartInset => '始点のオフセット';

  @override
  String get sheetEndInset => '終点のオフセット';

  @override
  String get sheetRelief => '曲げ逃げ';

  @override
  String get sheetReliefNone => 'なし';

  @override
  String get sheetReliefRectangular => '矩形';

  @override
  String get sheetReliefRound => '丸形';

  @override
  String get sheetUnbend => '曲げ戻し';

  @override
  String get sheetFlat => '展開';

  @override
  String get sheetFolded => '曲げ';

  @override
  String get sheetFlatPattern => '展開図';

  @override
  String get sheetFlatSize => 'サイズ';

  @override
  String get sheetBendTable => '曲げテーブル';

  @override
  String get sheetAllowance => '曲げ代';

  @override
  String get sheetDeduction => '曲げ控除';

  @override
  String get sheetProblemOverlap => '展開図でフランジが重なっています。';

  @override
  String get sheetProblemHoleOutside => '穴が端からはみ出しています。';

  @override
  String get sheetProblemHoleNearBend => '穴が曲げに近すぎるため変形します。';

  @override
  String get sheetSquared =>
      'この部品の壁は、板厚方向に斜めに切られて角で接しています。ここでは内側の幅に合わせて直角に切ってあります。';

  @override
  String sheetCantMake(String reason) {
    return '作成できません: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => '上面';

  @override
  String get sheetViewFront => '正面';

  @override
  String get sheetViewRight => '右側面';

  @override
  String get sheetOpenPart => '部品を開く…';

  @override
  String get sheetPlaceFlat => '展開図を図面に配置';

  @override
  String get sheetExportStl => '曲げた部品を書き出し (STL)…';

  @override
  String get sheetPartFileType => '板金部品';

  @override
  String get exportPdf => 'PDF として書き出す…';

  @override
  String get print => '印刷…';

  @override
  String get exportPdfTitle => 'PDF として書き出す';

  @override
  String get printTitle => '印刷';

  @override
  String get exportButton => '書き出す';

  @override
  String get printPreview => 'プレビュー';

  @override
  String get pdfSheets => 'シート';

  @override
  String get pdfPaper => '用紙サイズ';

  @override
  String get pdfPaperFromDrawing => '図面の設定';

  @override
  String get pdfPaperFit => '図面は用紙に合わせて拡大縮小されます。';

  @override
  String get pdfColors => '色';

  @override
  String get pdfColorsDrawn => '図面のとおり';

  @override
  String get pdfColorsGray => 'グレースケール';

  @override
  String get pdfColorsBlack => 'すべて黒';

  @override
  String get pdfFileType => 'PDF 文書';

  @override
  String get preparingPdf => 'PDF を準備しています…';

  @override
  String pdfMissingCharacters(String characters) {
    return '次の文字は含められず、? と表示されます: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return '含まれなかった画像: $files';
  }

  @override
  String couldNotPrint(String error) {
    return '印刷できませんでした: $error';
  }

  @override
  String get sheetBase => 'ベース';

  @override
  String get sheetAddHem => 'ヘムを追加';

  @override
  String get sheetStartMiter => '始点の留め角';

  @override
  String get sheetEndMiter => '終点の留め角';

  @override
  String get sheetReliefWidth => '逃げの幅';

  @override
  String get sheetReliefDepth => '逃げの深さ';

  @override
  String get sheetMeasure => '長さの基準';

  @override
  String get sheetMeasureOutside => '外側の面';

  @override
  String get sheetMeasureTangent => '曲げの終わり';

  @override
  String get sheetMeasureInside => '内側の面';

  @override
  String get sheetBendOffset => 'オフセット';

  @override
  String get sheetEdgeOptions => 'エッジのオプション';

  @override
  String get sheetRadiusType => '半径の種類';

  @override
  String get sheetRadiusInside => '内側';

  @override
  String get sheetRadiusOutside => '外側';

  @override
  String get sheetAngleType => '角度の種類';

  @override
  String get sheetAngleBend => '曲げ角度';

  @override
  String get sheetAngleIncluded => '挟み角';

  @override
  String get sheetBendTangent => '曲げに接する';

  @override
  String get sheetStartExtension => '始点の延長';

  @override
  String get sheetEndExtension => '終点の延長';

  @override
  String get sheetAsPart => '部品と同じ';

  @override
  String get sheetAddEdge => '別のエッジも曲げる';

  @override
  String sheetHole(int number) {
    return '穴 $number';
  }

  @override
  String get sheetRoundHole => '丸穴';

  @override
  String get sheetRectangularHole => '角穴';

  @override
  String get sheetWidth => '幅';

  @override
  String get sheetStartCorner => '始点のコーナー';

  @override
  String get sheetEndCorner => '終点のコーナー';

  @override
  String get sheetCornerOpen => '開く';

  @override
  String get sheetCornerMeet => '端を突き合わせる';

  @override
  String get sheetCornerCovers => '相手を覆う';

  @override
  String get sheetCornerCovered => '相手に覆われる';

  @override
  String get sheetGap => 'すき間';

  @override
  String get sheetCloseCorners => 'コーナーを閉じる';

  @override
  String get propWidth => '幅';

  @override
  String get propViewLocked => 'ビューをロック';

  @override
  String get propViewOn => 'オン';

  @override
  String get propFrozenLayers => 'フリーズされた画層';

  @override
  String statusHidden(int count) {
    return '$count 個非表示';
  }

  @override
  String get solids => 'ソリッド';

  @override
  String get solidAdd => '追加';

  @override
  String get solidBox => '直方体';

  @override
  String get solidWedge => 'くさび';

  @override
  String get solidCylinder => '円柱';

  @override
  String get solidCone => '円錐';

  @override
  String get solidSphere => '球';

  @override
  String get solidTorus => 'トーラス';

  @override
  String get solidExtrusion => '押し出し';

  @override
  String get solidRevolution => '回転体';

  @override
  String get solidExtrude => '輪郭を押し出す';

  @override
  String get solidRevolve => '輪郭を回転';

  @override
  String get solidOutlineHint =>
      '押し出しや回転をするには、先に図面で閉じた輪郭を選択してください。一緒に選択した 1 本の線が回転軸になります。';

  @override
  String get solidTopRadius => '上部の半径';

  @override
  String get solidTubeRadius => 'チューブの半径';

  @override
  String get solidVolume => '体積';

  @override
  String get solidDelete => 'ソリッドを削除';

  @override
  String get solidOpen => 'ソリッドを開く…';

  @override
  String get solidExportStep => 'STEP を書き出し…';

  @override
  String get solidExportStl => 'STL を書き出し…';

  @override
  String get solidNeedsOutline => '先に閉じた輪郭を選択してください。';

  @override
  String get statusTrack => 'Oトラック';

  @override
  String get statusTrackTooltip => 'オブジェクト スナップ トラッキング（F11）';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode。右クリックで設定';
  }

  @override
  String get viewportLeave => 'シートに戻る';

  @override
  String get textStyles => '文字スタイル';

  @override
  String get textStyle => '文字スタイル';

  @override
  String get textStyleEdit => '文字スタイルを編集';

  @override
  String get propFont => 'フォント';

  @override
  String get fontDefault => '既定のフォント';

  @override
  String get fontsOfComputer => 'このコンピューターのフォントを使用…';

  @override
  String get fontBold => '太字';

  @override
  String get fontItalic => '斜体';

  @override
  String get textFixedHeight => '固定の高さ (0: 毎回入力)';

  @override
  String get textWidthFactor => '幅係数';

  @override
  String get textSlant => '傾斜角度 (°)';

  @override
  String get dimStyles => '寸法スタイル';

  @override
  String get dimStyle => '寸法スタイル';

  @override
  String get dimStyleAuto => '自動';

  @override
  String get dimStyleNew => '新しいスタイル';

  @override
  String get dimStyleTaken => 'その名前のスタイルは既にあります。';

  @override
  String get dimStyleEdit => '寸法スタイルを編集';

  @override
  String get dimTextHeight => '文字の高さ';

  @override
  String get dimArrowSize => '矢印のサイズ';

  @override
  String get dimDecimals => '小数点以下の桁数';

  @override
  String get dimTrailingZeros => '末尾のゼロを表示';

  @override
  String get dimScale => '全体の尺度';

  @override
  String get dimFactor => '計測値の係数';

  @override
  String get dimPrefix => '接頭辞';

  @override
  String get dimSuffix => '接尾辞';

  @override
  String get dimArrowheads => '矢印の種類';

  @override
  String get dimArrow => '矢印';

  @override
  String get dimTick => '斜線';

  @override
  String get dimTextPlace => '文字の位置';

  @override
  String get dimTextAbove => '線の上';

  @override
  String get dimTextInLine => '線の中';

  @override
  String get dimTextBelow => '線の下';

  @override
  String get dimTextTurn => '文字の向き';

  @override
  String get dimTextAlong => '線に沿う';

  @override
  String get dimTextLevel => '水平';

  @override
  String get dimLineGap => '図形との間隔';

  @override
  String get dimLinePast => '寸法線からの延長';

  @override
  String get sheetAddJog => '段曲げを追加';

  @override
  String sheetJog(int number) {
    return '段曲げ $number';
  }

  @override
  String get sheetJogKeeps => '部品の寸法を保つ';

  @override
  String get sheetJogAdds => '部品に追加する';

  @override
  String get sheetRoundStamp => '円形エンボス';

  @override
  String get sheetRectangularStamp => '長方形エンボス';

  @override
  String get sheetAddLouvre => 'ルーバー';

  @override
  String sheetStamp(int number) {
    return 'エンボス $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'ルーバー $number';
  }

  @override
  String get sheetDepth => '深さ';

  @override
  String get sheetCornerRadius => '角の半径';

  @override
  String get sheetOpenBottom => '底を開ける';

  @override
  String get sheetMakeStamp => 'エンボスに変換';

  @override
  String get sheetDeleteForm => '削除';

  @override
  String get sheetProblemFormNoRoom =>
      'エンボス、ルーバー、またはビードが、縁、曲げ、穴、または別の成形に近すぎます。';

  @override
  String get paperPortrait => '縦';

  @override
  String get paperLandscape => '横';

  @override
  String get solidUnion => '和';

  @override
  String get solidSubtraction => '差';

  @override
  String get solidIntersection => '交差';

  @override
  String get solidPickOther => '組み合わせるソリッドをクリックしてください。';

  @override
  String get solidPickTool => '取り除くソリッドをクリックしてください。';

  @override
  String get solidSeparate => '分離';

  @override
  String get solidPickEdges => '先にビューでエッジをクリックしてください。';

  @override
  String get solidRestoreEdges => 'エッジを元に戻す';

  @override
  String get view3d => '3D ビュー';

  @override
  String get backToPlan => '平面図に戻る';

  @override
  String get viewFrom => '視点';

  @override
  String get viewSouthwest => '南西等角図';

  @override
  String get viewSoutheast => '南東等角図';

  @override
  String get viewNortheast => '北東等角図';

  @override
  String get viewNorthwest => '北西等角図';

  @override
  String get viewBottom => '底面';

  @override
  String get viewBack => '背面';

  @override
  String get viewLeft => '左側面';

  @override
  String get styleWireframe => 'ワイヤフレーム';

  @override
  String get styleHidden => '隠線';

  @override
  String get styleShaded => 'シェーディング';

  @override
  String get styleShadedWithEdges => 'シェーディングとエッジ';

  @override
  String get importPdf => 'PDF を読み込む…';

  @override
  String get importPdfAsDrawing => '図面として読み込む…';

  @override
  String get importPdfTitle => 'PDF の読み込み';

  @override
  String get importButton => '読み込む';

  @override
  String get importPdfPages => 'ページ';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'このページ ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '全 $countString ページ';
  }

  @override
  String get importPdfScale => '尺度';

  @override
  String get importPdfScaleHelp => '用紙に記載された尺度です。長さが実寸になります。';

  @override
  String get importPdfScaleFound => 'PDF から取得しました。';

  @override
  String get importPdfInto => '読み込み先';

  @override
  String get importPdfInclude => '含めるもの';

  @override
  String get importPdfText => '文字';

  @override
  String get importPdfFills => '塗りつぶし';

  @override
  String get importPdfPictures => '画像';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name から $countString 個のオブジェクトを読み込みました',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures => 'スキャンまたは画像のため、線を個別に編集することはできません。';

  @override
  String importPdfLeftOut(String items) {
    return '含まれなかったもの: $items';
  }

  @override
  String importPdfNothing(String name) {
    return '$name に読み込めるものはありませんでした';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name はパスワードで保護されているため開けません';
  }

  @override
  String picturesNotSaved(String files) {
    return 'PDF のこれらの画像はファイルに含まれていません: $files';
  }

  @override
  String get sketch => 'スケッチ';

  @override
  String get sketchEdit => 'スケッチを編集';

  @override
  String get sketchFinish => '完了';

  @override
  String get sketchConflict => 'ほかの拘束や寸法と同時には成り立ちません。';

  @override
  String get sketchNeedless => 'スケッチですでに満たされているため不要です。';

  @override
  String get sketchHintSelect => '線や点をクリックして拘束するか、ドラッグして動かします。Shift で選択に追加します。';

  @override
  String get sketchHintLine => '各線の始点と終点をクリックします。Esc で終了します。';

  @override
  String get sketchHintRectangle => '向かい合う 2 つの角をクリックします。';

  @override
  String get sketchHintCircle => '中心をクリックし、次に円上の点をクリックします。';

  @override
  String get sketchHintArc => '円弧の両端をクリックし、次に円弧上の点をクリックします。';

  @override
  String get sketchHintFillet => '2 本の線の間の角をクリックして丸めます。';

  @override
  String get sketchHintDimension => '線、円、または 2 つの要素をクリックし、次に寸法の位置をクリックします。';

  @override
  String get sketchCoincident => '一致';

  @override
  String get sketchParallel => '平行';

  @override
  String get sketchCollinear => '同一直線上';

  @override
  String get sketchEqual => '等しい値';

  @override
  String get sketchSymmetric => '対称';

  @override
  String get sketchConcentric => '同心円';

  @override
  String get sketchFixed => '固定';

  @override
  String get sketchConstruction => '作図線';

  @override
  String get sketchConstraints => '拘束';

  @override
  String get sketchPickFirst => '線、円、点を選択して拘束します。';

  @override
  String get sketchDimensions => '寸法';

  @override
  String get sketchDefined => '完全に定義済み';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '未定のサイズまたは位置: $count',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => '用紙に合わせる';

  @override
  String get pdfScaleHelp => 'モデルに適用されます。レイアウトは独自の尺度のままです。';

  @override
  String get pdfCutOff => 'この尺度では図面が用紙より大きいため、端が切れています。';

  @override
  String get pdfArea => 'モデルの範囲';

  @override
  String get pdfAreaAll => 'すべて';

  @override
  String get pdfAreaView => '画面に表示中の範囲';

  @override
  String get workshopDrawing => '製作図';

  @override
  String get workshopDrawingMenu => '製作図を作成…';

  @override
  String get workshopTitle => '図名';

  @override
  String get workshopNumber => '図番';

  @override
  String get workshopRevision => '改訂';

  @override
  String get workshopMaterial => '材質';

  @override
  String get workshopFinish => '表面処理';

  @override
  String get workshopDrawnBy => '製図者';

  @override
  String get workshopDate => '日付';

  @override
  String get workshopHidden => '隠れ線';

  @override
  String get workshopTangent => '曲げ開始線';

  @override
  String get workshopSection => '断面図を追加';

  @override
  String workshopSectionName(String letters) {
    return '断面 $letters';
  }

  @override
  String get workshopIsometric => '等角図';

  @override
  String get workshopBend => '曲げ';

  @override
  String get workshopSheet => 'シート';

  @override
  String get sketchHintTrim => '線、円弧、または円の切り取る部分をクリックします。';

  @override
  String get viewPerspective => '透視投影';

  @override
  String get sketchHintNew => '板にする閉じた輪郭、または曲げて部品にする開いた側面形状を描きます。';

  @override
  String get sheetProfile => 'プロファイル';

  @override
  String get sheetEditProfile => 'プロファイルを編集';

  @override
  String get sheetProfileFlip => '板を線の反対側に置く';

  @override
  String get sheetProfileDrives => '長さと曲げはプロファイルで決まります。';

  @override
  String get assembly => 'アセンブリ';

  @override
  String assemblyPart(int number) {
    return '部品 $number';
  }

  @override
  String get assemblyNoParts => 'この図面に 3D 部品はありません。';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '部品 $count 個',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => '選択';

  @override
  String get assemblyDrag => 'ドラッグ';

  @override
  String get assemblyFit => 'はめ合わせ';

  @override
  String get assemblySelectHint =>
      '部品をクリックして選択します。Shift キーを押しながらクリックすると追加できます。';

  @override
  String get assemblyDragHint => '部品をドラッグすると、つかんだ面に沿って動きます。';

  @override
  String get assemblyFitFirst => '動かす部品の面、穴、またはエッジをクリックしてください。';

  @override
  String assemblyFitSecond(String part) {
    return '別の部品の合わせる場所をクリックしてください。$part が動きます。';
  }

  @override
  String get assemblyRefused => 'これまでのはめ合わせと両立しません。';

  @override
  String get assemblyDistance => '間の距離';

  @override
  String get assemblyFlip => '反転';

  @override
  String get assemblyNoneSelected => '部品が選択されていません';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の部品を選択中',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => '移動';

  @override
  String get assemblyAngle => '角度';

  @override
  String assemblyTurn(String axis) {
    return '$axis 軸まわりに回転';
  }

  @override
  String get assemblyTurned => '回転';

  @override
  String get assemblyCopies => '一列にコピー';

  @override
  String get assemblyCount => 'コピーの数';

  @override
  String get assemblySpacing => '間隔';

  @override
  String get assemblyCopy => 'コピー';

  @override
  String get assemblyCheck => 'チェック';

  @override
  String get assemblyClashes => '干渉をチェック';

  @override
  String get assemblyNoClash => '重なっている部品はありません。';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 組の部品が重なっています',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の部品は表面にすき間があるため、チェック結果は確実ではありません。',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return '深さ $depth 以上';
  }

  @override
  String get assemblyPartsList => '部品表';

  @override
  String get assemblyItem => '番号';

  @override
  String get assemblyName => '名前';

  @override
  String get assemblyQuantity => '数量';

  @override
  String get assemblySize => '外形寸法';

  @override
  String get assemblyCopyList => 'テキストとしてコピー';

  @override
  String get lasercutMenu => 'レーザー切断ファイルを作成…';

  @override
  String get lasercutFile => 'レーザー切断ファイル';

  @override
  String get lasercutQuantity => '数量';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個のソリッドは 1 枚の板を曲げたものではないため除外されます。',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone => 'ここには切断する板金部品がありません。部品を選択するか、3D 部品がある図面を開いてください。';

  @override
  String get visualStyle => '表示スタイル';

  @override
  String get styleRealistic => 'リアリスティック';

  @override
  String get styleConceptual => 'コンセプト';

  @override
  String get styleShadesOfGray => 'グレーシェード';

  @override
  String get styleXRay => 'X 線';

  @override
  String get styleSketchy => 'スケッチ';

  @override
  String get styleNeedsViewport => '先にビューポートを選択してください。';

  @override
  String get editPart => '部品を編集';

  @override
  String get turnOffLayer => '非表示';

  @override
  String get sheetNewPart => '新しい部品';

  @override
  String get sheetHistory => '履歴';

  @override
  String get sheetExport => '書き出す';

  @override
  String get sheetClickEdge => '部品のエッジをクリックしてください。';

  @override
  String get sheetRename => '名前を変更';

  @override
  String get sheetRollBack => 'ここまで戻す';

  @override
  String get sheetShowWhole => '部品全体を表示';

  @override
  String get sheetLeaveOut => '抑制';

  @override
  String get sheetPutBack => '抑制を解除';

  @override
  String get sheetFeatureMenu => 'オプション';

  @override
  String get sheetOtherStep => 'ここでは変更できません';

  @override
  String get snapNextPoint => '次の点のスナップ';

  @override
  String get copyHistory => '履歴をコピー';

  @override
  String get solidFaceAdd => '面に追加';

  @override
  String get solidFaceCut => '面から切り取り';

  @override
  String get solidPickFace => '平らな面をクリックすると、その上にスケッチできます。';

  @override
  String get solidFaceGone => 'スケッチした面がなくなったため、元の位置のままです。';

  @override
  String get solidSketchHint => '閉じた輪郭を 1 つ以上描いてください。';

  @override
  String get closeTab => 'タブを閉じる';

  @override
  String get closeOtherTabs => '他を閉じる';

  @override
  String get closeTabsToRight => '右側のタブを閉じる';

  @override
  String get closeAllTabs => 'すべて閉じる';

  @override
  String get sortTabsByName => 'タブを名前順に並べ替え';

  @override
  String get viewAllTabs => 'すべてのタブを表示';

  @override
  String get openTabs => '開いているタブ';

  @override
  String get tabs => 'タブ';

  @override
  String get selectTabs => 'タブを選択';

  @override
  String get searchTabs => 'タブを検索';

  @override
  String get clearTabSearch => '検索をクリア';

  @override
  String get noMatchingTabs => '一致するタブはありません';

  @override
  String get closeSelectedTabs => '選択したタブを閉じる';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString 件開いています';
  }

  @override
  String get saveCopies => 'コピーを保存';

  @override
  String get saveChangesTitle => '変更を保存しますか?';

  @override
  String get dontSave => '保存しない';

  @override
  String get saveAll => 'すべて保存';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 件のドキュメントに未保存の変更があります。',
      one: 'ドキュメントに未保存の変更があります。',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'フォルダーに表示';

  @override
  String get couldNotShowInFolder => 'ファイルをフォルダーに表示できませんでした。';

  @override
  String get sheetAddBend => '曲げを追加';

  @override
  String sheetBend(int number) {
    return '曲げ $number';
  }

  @override
  String get sheetFromEdge => 'エッジからの距離';

  @override
  String get partFinishTip => '部品を図面に入れて戻る';

  @override
  String get partSaveFile => '部品ファイルに保存…';

  @override
  String get dockLeft => '左にドッキング';

  @override
  String get dockRight => '右にドッキング';

  @override
  String get dockTop => '上にドッキング';

  @override
  String get dockBottom => '下にドッキング';

  @override
  String get dockFloat => 'フローティング';

  @override
  String get dockCollapse => '折りたたむ';

  @override
  String get dockExpand => '展開';

  @override
  String get dockReset => 'パネルの配置をリセット';

  @override
  String get panels => 'パネル';

  @override
  String get commandLinePanel => 'コマンド ライン';

  @override
  String get solidThroughAll => '全貫通';

  @override
  String get assemblyFits => 'はめ合わせ';

  @override
  String get assemblyRemoveFit => 'はめ合わせを解除';

  @override
  String get assemblyFixed => '位置を固定';

  @override
  String get photoTitle => '写真をトレース';

  @override
  String get photoSheet => 'マーカー シート';

  @override
  String get photoFile => '写真';

  @override
  String get photoStepPrint => 'マーカー シートを原寸で印刷します。';

  @override
  String get photoStepLay => '四角の内側に部品を平らに置き、全方向から柔らかい光を当てます。濃い影はエッジをずらします。';

  @override
  String get photoStepTake => 'すべての四角が入るように真上から撮影します。';

  @override
  String get photoRulerAcross => '定規、横';

  @override
  String get photoRulerDown => '定規、縦';

  @override
  String get photoRulerHelp =>
      'プリンターの寸法は正確でないことが多いです。印刷された 2 本の線を測り、定規の値を入力してください。';

  @override
  String get photoEdge => 'エッジの濃さ';

  @override
  String get photoRound => '寸法の丸め';

  @override
  String get photoLeaveOut => '穴をクリックすると除外します。';

  @override
  String get photoMakePart => '板金部品を作成';

  @override
  String get photoPlace => '図面に追加';

  @override
  String get photoUnreadable => 'この画像はここでは開けません。JPEG か PNG をお試しください。';

  @override
  String get photoNoSheet => 'マーカー シートが見つかりません。少なくとも 4 つの四角が鮮明に全部写っている必要があります。';

  @override
  String get photoNotFlat => '四角の位置が合いません。シートを平らに置いて撮り直してください。';

  @override
  String get photoNoPart => 'シート上に部品が見つかりません。エッジの濃さを変えてみてください。';

  @override
  String get photoCutOff => '部品が四角にかかっています。大きいシートを使うか、部品を中央に移してください。';

  @override
  String sheetCut(int number) {
    return '切り取り $number';
  }

  @override
  String get scanOpen => '開く';

  @override
  String get scanUnits => 'ファイルの単位';

  @override
  String get scanUp => '上方向';

  @override
  String scanSize(String size) {
    return 'サイズ: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 点',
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
      other: '$countString 個の三角形',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '点が多すぎるため、$countString 点につき 1 点を表示しています。';
  }

  @override
  String get scanCompressed => '圧縮された LAZ スキャンは開けません。LAS として書き出してください。';

  @override
  String get scanEmpty => '点が含まれていません。';

  @override
  String get scanUnreadable => 'ファイルが破損しているか、DartCAD が対応していない種類のスキャンです。';

  @override
  String scanKeepBeside(String files) {
    return 'このスキャンを図面と同じフォルダーに置いてください: $files';
  }

  @override
  String get ribbonHome => 'ホーム';

  @override
  String get ribbonInsert => '挿入';

  @override
  String get ribbonAnnotate => '注釈';

  @override
  String get ribbonView => '表示';

  @override
  String get ribbonOutput => '出力';

  @override
  String get ribbonLayout => 'レイアウト';

  @override
  String get ribbonBlock => 'ブロック エディタ';

  @override
  String get ribbonCollapse => 'リボンを折りたたむ';

  @override
  String get ribbonExpand => 'リボンを展開';

  @override
  String get ribbonSelection => '選択';

  @override
  String get ribbonUtilities => 'ユーティリティ';

  @override
  String get ribbonClipboard => 'クリップボード';

  @override
  String get ribbonMarkup => 'マークアップ';

  @override
  String get ribbonCombine => '結合';

  @override
  String get ribbonEdges => 'エッジ';

  @override
  String get ribbonNavigate => 'ナビゲーション';

  @override
  String get ribbonViews2d => '2D ビュー';

  @override
  String get ribbonViewports => 'ビューポート';

  @override
  String get toolPolarArray => '円形状配列複写';

  @override
  String get toolDimLinear => '長さ';

  @override
  String get toolDimAligned => '平行';

  @override
  String get toolDimOrdinate => '座標';

  @override
  String get toolDimContinue => '直列';

  @override
  String get toolDimBaseline => '並列';

  @override
  String get toolLayerIsolate => '画層を選択表示';

  @override
  String get toolLayerRestore => '画層を復元';

  @override
  String get toolLayerOff => '画層を非表示';

  @override
  String get toolCopyClip => 'クリップボードにコピー';

  @override
  String get toolList => 'リスト';

  @override
  String get toolCoordinates => '座標値';

  @override
  String get toolCalculator => '計算機';

  @override
  String get toolFind => '検索';

  @override
  String get toolNewLayout => '新規レイアウト';

  @override
  String get toolModelSpace => 'ビューポート内のモデル';

  @override
  String get toolFilletEdge => 'エッジをフィレット';

  @override
  String get toolChamferEdge => 'エッジを面取り';

  @override
  String get ribbonBends => '曲げ';

  @override
  String get ribbonCutouts => '穴とエンボス';

  @override
  String get ribbonCustomize => 'リボンをカスタマイズ';

  @override
  String get ribbonCustomizeHint =>
      'ツールやセクションを好きな場所にドラッグします。ツールはダブルクリックでも追加できます。';

  @override
  String get ribbonFindTool => 'ツールを検索';

  @override
  String get ribbonAdd => 'リボンに追加';

  @override
  String get ribbonRemove => 'リボンから削除';

  @override
  String get ribbonLarge => '大きいボタン';

  @override
  String get ribbonMoveUp => '上へ移動';

  @override
  String get ribbonMoveDown => '下へ移動';

  @override
  String get ribbonNewTab => '新しいタブ';

  @override
  String get ribbonNewGroup => '新しいセクション';

  @override
  String get ribbonShowTab => 'このタブを表示';

  @override
  String get ribbonHideTab => 'このタブを非表示';

  @override
  String get ribbonReset => '標準に戻す';

  @override
  String get theme => 'テーマ';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get sheetAddBead => 'ビード';

  @override
  String sheetBead(int number) {
    return 'ビード $number';
  }

  @override
  String get sheetSection => '断面形状';

  @override
  String get sheetSectionRound => '丸形';

  @override
  String get sheetSectionFlat => '平底';

  @override
  String get sheetSectionV => 'V 字形';

  @override
  String get moveToNewWindow => '新しいウィンドウに移動';

  @override
  String get newWindow => '新しいウィンドウ';

  @override
  String get newView => 'この図面の新しいビュー';

  @override
  String partEditing(String name) {
    return '$name を編集中';
  }

  @override
  String get paperTitle => '図面をトレース';

  @override
  String get paperStepTake => 'スキャン画像か、用紙の四隅がすべて入るように真上から撮った写真を開きます。';

  @override
  String get paperStepSize => '用紙サイズを選ぶか、1 本の線の実際の長さを入力します。';

  @override
  String get paperOther => 'その他';

  @override
  String get paperCorners => '角を移動';

  @override
  String get paperUseCorners => 'この角を使用';

  @override
  String get paperCornersHelp => '各ハンドルを用紙の角の近くにドラッグします。その後、用紙の端に合わせられます。';

  @override
  String get paperSmooth => '手ぶれした線を整える';

  @override
  String get paperLetters => '文字を残す';

  @override
  String get paperLength => '長さ';

  @override
  String get paperDiameter => '直径';

  @override
  String get paperRadius => '半径';

  @override
  String get paperSizeHelp => '線をクリックして実際の長さを入力すると、縮尺が決まります。';

  @override
  String get paperNoLines => '線が見つかりません。エッジの濃さを変えてみてください。';

  @override
  String get sheetAddStiffener => '補強リブ';

  @override
  String sheetStiffener(int number) {
    return '補強リブ $number';
  }

  @override
  String get sheetAlongBend => '曲げに沿った距離';

  @override
  String get sheetStiffenerLength => '各辺の長さ';

  @override
  String get ribbonModify3d => '3D で修正';

  @override
  String get ribbonRotateAxis => '直線を軸に回転';

  @override
  String get namedSizes => '名前付き寸法';

  @override
  String get namedSizesHint =>
      '寸法には数値、名前、または width / 2 - 1.5 のような式を使えます。ここで変更すると、使っている箇所すべてに反映されます。';

  @override
  String get namedSizesFormula => '寸法または式';

  @override
  String get namedSizesValue => '値';

  @override
  String get sheetBendRule => '展開の基準';

  @override
  String get sheetOtherBends => 'その他の曲げ';

  @override
  String sheetEditBendTable(int count) {
    return '曲げ表を編集 ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return '表にない曲げ: $count';
  }

  @override
  String get sheetBendTableHelp => '板厚、内側半径、角度ごとに測定した曲げです。その間の半径と角度は計算されます。';

  @override
  String get importCsv => 'CSV を読み込む…';

  @override
  String get exportCsv => 'CSV を書き出す…';

  @override
  String get sheetBendTableColumns =>
      '1 行目には列名が必要です: Thickness、Radius、Angle と、K-factor、Allowance、Deduction のいずれか。';

  @override
  String sheetBendTableLine(int line) {
    return '$line 行目は曲げではありません。';
  }

  @override
  String get history3d => '部品と履歴';

  @override
  String get historyFilterHint => '部品と手順を絞り込み';

  @override
  String get historyNone => 'この図面には3D部品がありません。';

  @override
  String get historyNoMatch => '一致する部品や手順はありません。';

  @override
  String get historyEditPart => '部品を編集';

  @override
  String get historyHide => '非表示';

  @override
  String get historyShow => '表示';

  @override
  String get scanAdd => '3Dスキャンを追加';

  @override
  String get scanFileType => '3Dスキャン';

  @override
  String get ribbonScans => '3Dスキャン';

  @override
  String get agents => 'AI エージェント (MCP)';

  @override
  String get agentsAllow => 'このコンピューターのエージェントに DartCAD の使用を許可';

  @override
  String get agentsAbout =>
      '接続できるのは、このコンピューター上のキーを持つプログラムだけです。エージェントがファイルを置き換える前に DartCAD が確認します。';

  @override
  String get agentsConnect => 'Claude Code を接続するには、ターミナルでこれを一度実行します:';

  @override
  String get agentsCopy => 'コマンドをコピー';

  @override
  String get agentsNewKey => '新しいキー';

  @override
  String agentsFailed(String error) {
    return 'エージェントが接続できません: $error';
  }

  @override
  String get agentsReplaceTitle => 'エージェントにこのファイルの置き換えを許可しますか?';

  @override
  String agentsReplaceBody(String path) {
    return 'エージェントが $path に上書き保存しようとしています。ファイルの現在の内容は失われます。';
  }

  @override
  String get viewportOtherView => 'その他のビュー';

  @override
  String get viewportCurrentView => '現在の3Dビュー';

  @override
  String get viewportsFilter => 'ビューポートを検索';

  @override
  String get viewportsNone => 'このレイアウトにはまだビューポートがありません。';

  @override
  String get viewportsNoMatch => '一致するビューポートはありません。';

  @override
  String get viewportsOnLayout => 'レイアウトを開くとビューポートが表示されます。';

  @override
  String get viewportShowAll => 'モデル全体を表示';

  @override
  String get viewportWorkInside => '中で作業';

  @override
  String get solidSlant => '傾斜';

  @override
  String get solidSlantDirection => '傾斜の方向';

  @override
  String get solidSmooth => '滑らかな側面';

  @override
  String get solidSquareStart => '下端を直角に';

  @override
  String get solidSquareEnd => '上端を直角に';

  @override
  String get stepAdd => 'STEP/IGES/SAT ファイルを追加';

  @override
  String get stepFileType => 'STEP/IGES/SAT ファイル';

  @override
  String get blockNameTaken => 'その名前のブロックは既にあります。';

  @override
  String get blocksFilter => 'ブロックを検索';

  @override
  String get blocksNoMatch => '一致するブロックはありません。';

  @override
  String get blockOptions => 'ブロックのオプション';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '図面に$countか所配置',
      zero: '図面で使われていません',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => '円弧部の 1 曲げの角度 (°)';

  @override
  String get sheetShellSeam => '継ぎ目の向き (°)';

  @override
  String get sheetShellOutside => '輪郭は板の外側';

  @override
  String get linksTitle => '外部参照';

  @override
  String get linksReload => 'すべて再読み込み';

  @override
  String get linkOpen => 'ファイルを開く';

  @override
  String get linkFind => 'ファイルを探す…';

  @override
  String get linkBind => 'この図面に取り込む';

  @override
  String get linkChanged => 'ファイルが変更されました';

  @override
  String get linkMissing => 'ファイルが見つかりません';

  @override
  String get linkOutside => 'まだ開いていないフォルダーにあります。「ファイルを探す」を使ってください';

  @override
  String get linkUnreadable => 'ファイルを読み込めません';

  @override
  String linksChanged(String names) {
    return '変更されたファイル: $names';
  }

  @override
  String linksReloaded(String names) {
    return '再読み込みしました: $names';
  }

  @override
  String linksNotFound(String names) {
    return '読み込めなかった参照ファイル: $names';
  }

  @override
  String get linksShow => '表示';

  @override
  String get linkSelf => '図面自身は参照できません。';

  @override
  String get chamferBy => 'サイズの指定';

  @override
  String get chamferEqual => '等距離';

  @override
  String get chamferTwo => '2 つの距離';

  @override
  String get chamferAngle => '距離と角度';

  @override
  String get chamferSwap => '側を入れ替え';

  @override
  String get chamferSecond => '2 番目の距離';

  @override
  String get toolThread => 'ねじ';

  @override
  String get threadSize => 'ねじサイズ';

  @override
  String get threadPitch => 'ピッチ';

  @override
  String get threadWhole => '全長';

  @override
  String get threadRemove => 'ねじを削除';

  @override
  String get devTools => '開発者ツール';

  @override
  String sheetBody(int number) {
    return '結合ソリッド $number';
  }

  @override
  String get threadNone => 'なし';

  @override
  String get solidPulled => '引き出した面';

  @override
  String get solidPushed => '押し込んだ面';

  @override
  String get cutViewOff => '断面表示を終了';

  @override
  String get shellRemove => '中空を元に戻す';

  @override
  String get propDensity => '密度 (g/cm³)';

  @override
  String get propWeight => '重さ (kg)';

  @override
  String get crashTitle => '前回、DartCAD がクラッシュしました';

  @override
  String get crashQuestion => '問題の解決に役立てるため、このレポートを送信しますか？送信されるのは以下の内容だけです。';

  @override
  String get crashSend => '送信';

  @override
  String get crashDecline => '送信しない';

  @override
  String get crashSent => 'クラッシュレポートを送信しました';

  @override
  String get crashFailure => 'レポートを送信できませんでした。接続を確認して、もう一度お試しください。';

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get crashWebTitle => '前回、DartCAD でエラーが発生しました';

  @override
  String get saveAsDwg => 'DWG として保存…';

  @override
  String get dwgCheckFile =>
      'DWG 形式での保存は新機能です。使用する前に、目的の CAD ソフトでコピーを確認してください。';

  @override
  String get dwgInUse => 'このファイルは開いています';

  @override
  String get dwgChooseAnother => '別の名前を選択';

  @override
  String get dwgTransparency => '透明度が失われるオブジェクトと画層';

  @override
  String get dwgClip => 'クリップ境界';

  @override
  String get dwgLinks => 'オブジェクト間のリンク';

  @override
  String get dwgPartEdits => '部品の変更の一部はコピーに含まれません。';

  @override
  String get dwgOtherData => '他のプログラムが保存したデータのうち DartCAD で表示されないもの';

  @override
  String get dwgCopyTitle => 'DWG のコピーを保存しますか？';

  @override
  String get dwgNearestColor => '標準の 255 色のうち最も近い色に変更される色';

  @override
  String get dwgRenamed => '名前が変わる項目';

  @override
  String get dwgViewportLayers => 'ビューポートの画層設定';

  @override
  String get dwgSolidEdges => 'エッジのみが保存される 3D ソリッド';

  @override
  String get dwgSolidFaces => '3D ソリッドの面';

  @override
  String dwgCheckLinks(String names) {
    return 'コピー内の次の参照パスを確認できませんでした\n$names';
  }
}
