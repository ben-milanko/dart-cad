// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class DartCadViewerLocalizationsJa extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get cancel => 'キャンセル';

  @override
  String get create => '作成';

  @override
  String get clear => 'クリア';

  @override
  String get layersTitle => '画層';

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
  String get newLayer => '新規画層';

  @override
  String get layersShowAll => 'すべて';

  @override
  String get layersShowNone => 'なし';

  @override
  String get layersFilterHint => '画層をフィルタ';

  @override
  String get noLayers => '画層がありません';

  @override
  String get noLayersMatch => '一致する画層がありません';

  @override
  String get layerNameLabel => '名前';

  @override
  String get layerNameEmpty => '名前を入力してください';

  @override
  String get layerNameTaken => 'その名前の画層は既に存在します';

  @override
  String get currentLayerTooltip => '現在の画層: 新しいオブジェクトはここに作成されます';

  @override
  String get lockedLayerTooltip => 'ロック: 選択できません';

  @override
  String get showOnlyThisLayer => 'この画層のみ表示';

  @override
  String get makeLayerCurrent => '現在に設定';

  @override
  String get lockLayer => 'ロック';

  @override
  String get unlockLayer => 'ロック解除';

  @override
  String get layerColor => '色';

  @override
  String get layerOptions => '画層オプション';

  @override
  String get undoLayerColor => '画層の色';

  @override
  String get undoLockLayer => '画層をロック';

  @override
  String get undoUnlockLayer => '画層のロックを解除';

  @override
  String get freezeLayer => 'フリーズ';

  @override
  String get thawLayer => 'フリーズ解除';

  @override
  String get renameLayer => '名前変更';

  @override
  String get deleteLayer => '削除';

  @override
  String get deleteLayerBlocked => '画層 0、現在の画層、使用中の画層は削除できません';

  @override
  String get frozenLayerTooltip => 'フリーズ: 配置されたブロックごと非表示';

  @override
  String get undoFreezeLayer => '画層をフリーズ';

  @override
  String get undoThawLayer => '画層のフリーズを解除';

  @override
  String get undoRenameLayer => '画層の名前を変更';

  @override
  String get undoDeleteLayer => '画層を削除';

  @override
  String get undoLayerVisibility => '画層の表示';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => '赤';

  @override
  String get colorYellow => '黄';

  @override
  String get colorGreen => '緑';

  @override
  String get colorCyan => 'シアン';

  @override
  String get colorBlue => '青';

  @override
  String get colorMagenta => 'マゼンタ';

  @override
  String get colorWhite => '白';

  @override
  String get colorGray => 'グレー';

  @override
  String get colorLightGray => 'ライトグレー';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => '既定';

  @override
  String get modelSpace => 'モデル';

  @override
  String blockSpace(String name) {
    return 'ブロック: $name';
  }

  @override
  String get formatUnknown => '不明';

  @override
  String get osnapEndpoint => '端点';

  @override
  String get osnapMidpoint => '中点';

  @override
  String get osnapCenter => '中心';

  @override
  String get osnapQuadrant => '四半円点';

  @override
  String get osnapNode => '点';

  @override
  String get osnapInsertion => '挿入基点';

  @override
  String get osnapIntersection => '交点';

  @override
  String get osnapPerpendicular => '垂線';

  @override
  String get osnapNearest => '近接点';

  @override
  String polarReadout(String angle) {
    return '極 $angle°';
  }

  @override
  String get entityLine => '線分';

  @override
  String get entityPoint => '点';

  @override
  String get entityCircle => '円';

  @override
  String get entityArc => '円弧';

  @override
  String get entityEllipse => '楕円';

  @override
  String get entityPolyline => 'ポリライン';

  @override
  String get entity3dPolyline => '3D ポリライン';

  @override
  String get entitySolid => '2D 塗り潰し';

  @override
  String get entity3dFace => '3D 面';

  @override
  String get entitySpline => 'スプライン';

  @override
  String get entityText => '文字';

  @override
  String get entityMText => 'マルチ テキスト';

  @override
  String get entityDimension => '寸法';

  @override
  String get entityBlockReference => 'ブロック参照';

  @override
  String get entityViewport => 'ビューポート';

  @override
  String get entityHatch => 'ハッチング';

  @override
  String get entityLeader => '引出線';

  @override
  String get entityImage => 'イメージ';

  @override
  String get entityWipeout => 'ワイプアウト';

  @override
  String get entityMultiline => 'マルチライン';

  @override
  String get entityConstructionLine => '構築線';

  @override
  String get entityRay => '放射線';

  @override
  String get entityTolerance => '幾何公差';

  @override
  String get entityAttributeDefinition => '属性定義';

  @override
  String get commandLine => '線分';

  @override
  String get commandPolyline => 'ポリライン';

  @override
  String get commandCircle => '円';

  @override
  String get commandArc => '円弧';

  @override
  String get commandRectangle => '長方形';

  @override
  String get commandText => '文字';

  @override
  String get commandAttribute => '属性';

  @override
  String get commandBlock => 'ブロック';

  @override
  String get commandInsert => 'ブロックを挿入';

  @override
  String get commandEditBlock => 'ブロックを編集';

  @override
  String get commandUpdateAttributes => '属性を更新';

  @override
  String get commandPoint => '点';

  @override
  String get commandPolygon => 'ポリゴン';

  @override
  String get commandDimension => '寸法';

  @override
  String get commandHatch => 'ハッチング';

  @override
  String get commandMove => '移動';

  @override
  String get commandCut => '切り取り';

  @override
  String get commandCopyBase => '基点コピー';

  @override
  String get commandPaste => '貼り付け';

  @override
  String get commandPasteOriginal => '元の座標に貼り付け';

  @override
  String get keywordOriginal => '元の位置';

  @override
  String get noteClipboardEmpty => '何もコピーされていません';

  @override
  String get helpCopyclip => 'オブジェクトをクリップボードにコピー';

  @override
  String get helpCutclip => 'オブジェクトをクリップボードに移動';

  @override
  String get helpCopybase => '基点を指定してオブジェクトをクリップボードにコピー';

  @override
  String get helpPasteclip => 'コピーしたものをポインタの位置に貼り付け';

  @override
  String get helpPasteorig => 'コピーしたものを元の位置に貼り付け';

  @override
  String get commandCopy => '複写';

  @override
  String get commandRotate => '回転';

  @override
  String get commandScale => '尺度変更';

  @override
  String get commandMirror => '鏡像';

  @override
  String get commandOffset => 'オフセット';

  @override
  String get commandStretch => 'ストレッチ';

  @override
  String get commandTrim => 'トリム';

  @override
  String get commandExtend => '延長';

  @override
  String get commandFillet => 'フィレット';

  @override
  String get commandChamfer => '面取り';

  @override
  String get commandBreak => '部分削除';

  @override
  String get commandArray => '配列複写';

  @override
  String get commandJoin => '結合';

  @override
  String get commandExplode => '分解';

  @override
  String get commandMatchProperties => 'プロパティコピー';

  @override
  String get commandErase => '削除';

  @override
  String get helpLine => '線分を作図';

  @override
  String get helpPline => 'ポリラインを作図';

  @override
  String get helpCircle => '中心と半径で円を作図';

  @override
  String get helpArc => '3 点を通る円弧';

  @override
  String get helpRectang => '2 つのコーナーで長方形を作図';

  @override
  String get helpEllipse => '軸を指定して楕円を作成';

  @override
  String get helpPolygon => '中心またはエッジを指定して正多角形を作成';

  @override
  String get helpText => '1 行文字';

  @override
  String get helpMtext => '枠内で折り返す複数行の文字';

  @override
  String get helpPoint => '点';

  @override
  String get helpAttdef => 'ブロック参照ごとに異なる値を持つ文字';

  @override
  String get helpBlock => 'オブジェクトから繰り返し挿入できるブロックを作成';

  @override
  String get helpInsert => 'ブロックを挿入';

  @override
  String get helpBedit => '配置されているすべての場所でブロックを変更';

  @override
  String get helpBclose => '編集中のブロックを閉じる';

  @override
  String get helpAttsync => '配置済みのブロックにブロックの現在の属性を反映';

  @override
  String get helpDimlinear => '水平または垂直の寸法';

  @override
  String get helpDimaligned => '2 点に平行な寸法';

  @override
  String get helpHatch => '領域または閉じたオブジェクトを塗りつぶす';

  @override
  String get helpStretch => '交差窓内の点をストレッチ';

  @override
  String get helpMatchprop => 'あるオブジェクトのプロパティを他のオブジェクトにコピー';

  @override
  String get helpJoin => 'つながった線分、円弧、ポリラインを結合';

  @override
  String get helpMove => 'オブジェクトを移動';

  @override
  String get helpCopy => 'オブジェクトを複写';

  @override
  String get helpRotate => 'オブジェクトを回転';

  @override
  String get helpScale => 'オブジェクトの尺度を変更';

  @override
  String get helpMirror => 'オブジェクトを鏡像化';

  @override
  String get helpOffset => '線分、円、円弧、ポリラインをオフセット';

  @override
  String get helpTrim => '交点でオブジェクトをトリム';

  @override
  String get helpExtend => '最も近い境界まで線分、円弧、ポリラインを延長';

  @override
  String get helpFillet => '線分、円弧、円、ポリライン セグメントの角を丸めるか直角にする';

  @override
  String get helpChamfer => '2 本の線分の角を面取りする';

  @override
  String get helpBreak => 'オブジェクトの一部を削除または分割';

  @override
  String get helpExplode => 'ブロックやポリラインを構成要素に分解';

  @override
  String get helpArray => 'オブジェクトを行と列に配列複写';

  @override
  String get helpArraypolar => 'オブジェクトを中心の周りに配列複写';

  @override
  String get helpErase => 'オブジェクトを削除';

  @override
  String get helpUndo => '最後の変更を元に戻す';

  @override
  String get helpRedo => 'やり直し';

  @override
  String get helpZoom => 'オブジェクト範囲または窓でズーム';

  @override
  String get helpDist => '距離を計測';

  @override
  String get promptFirstPoint => '1 点目を指定';

  @override
  String get promptNextPoint => '次の点を指定';

  @override
  String get promptStartPoint => '始点を指定';

  @override
  String get promptCenterPoint => '中心点を指定';

  @override
  String get promptRadius => '半径を指定（値を入力するか点を指示）';

  @override
  String get promptArcStart => '円弧の始点を指定';

  @override
  String get promptArcSecond => '円弧の 2 点目を指定';

  @override
  String get promptArcEnd => '円弧の終点を指定';

  @override
  String get promptFirstCorner => '一方のコーナーを指定';

  @override
  String get promptOtherCorner => 'もう一方のコーナーを指定（または @幅,高さ）';

  @override
  String get promptEllipseAxisStart => '軸の端点を指定';

  @override
  String get promptEllipseAxisEnd => '軸のもう一方の端点を指定';

  @override
  String get promptEllipseCenter => '楕円の中心を指定';

  @override
  String get promptEllipseOther => 'もう一方の軸の距離を指定';

  @override
  String promptPolygonSides(String count) {
    return 'エッジの数を入力 <$count>';
  }

  @override
  String get promptPolygonCenter => 'ポリゴンの中心を指定';

  @override
  String get promptPolygonFit => '円に内接または外接？ <内接>';

  @override
  String get promptPolygonEdgeStart => 'エッジの 1 点目を指定';

  @override
  String get promptPolygonEdgeEnd => 'エッジの 2 点目を指定';

  @override
  String get promptPoint => '点を指定';

  @override
  String get promptTextStart => '文字列の始点を指定';

  @override
  String promptTextHeight(String height) {
    return '高さを指定 <$height>';
  }

  @override
  String get promptTextRotation => '文字列の角度を指定 <0>';

  @override
  String promptTextStyle(String name) {
    return '文字スタイル名を入力 <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '$name という文字スタイルはありません';
  }

  @override
  String get promptEnterText => '文字を入力';

  @override
  String get promptAttributeTag => '属性の名称を入力 (スペースなし)';

  @override
  String get promptAttributeQuestion => 'ブロック挿入時に表示する質問を入力、なしの場合は Enter';

  @override
  String get promptAttributeDefault => '既定値を入力、なしの場合は Enter';

  @override
  String get promptBlockName => 'ブロックの名前を入力';

  @override
  String promptRedefineBlock(String name) {
    return 'ブロック \"$name\" は既に存在します。すべて置き換えますか? <いいえ>';
  }

  @override
  String get promptInsertName => '挿入するブロックの名前を入力';

  @override
  String get promptEditBlock => '編集するブロックの名前を入力';

  @override
  String get promptSyncBlock => '参照を更新するブロックの名前を入力';

  @override
  String get promptInsertionPoint => '挿入点を指定';

  @override
  String get promptMtextCorner => 'もう一方のコーナーを指定（または幅を入力）';

  @override
  String get promptMtextNext => '次の行を入力（Enter で終了）';

  @override
  String get promptSelectObjects => 'オブジェクトを選択';

  @override
  String get promptBasePoint => '基点を指定';

  @override
  String get promptSecondPoint => '2 点目を指定';

  @override
  String get promptSecondPointOrEnter => '2 点目を指定（Enter で終了）';

  @override
  String get promptRotationAngle => '回転角度を指定';

  @override
  String get promptScaleFactor => '尺度を指定';

  @override
  String get promptMirrorFirst => '対称軸の 1 点目を指定';

  @override
  String get promptMirrorSecond => '対称軸の 2 点目を指定';

  @override
  String get promptEraseSource => '元のオブジェクトを消去しますか? <いいえ>';

  @override
  String get promptOffsetDistance => 'オフセット距離を指定';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return 'オフセット距離を指定 <$distance>';
  }

  @override
  String get promptOffsetSelect => 'オフセットするオブジェクトを選択（Enter で終了）';

  @override
  String get promptOffsetSide => 'オフセットする側の点を指定';

  @override
  String get promptTrimSelect => 'トリムするオブジェクトを選択（Enter で終了）';

  @override
  String get promptExtendSelect => '延長するオブジェクトを選択（Enter で終了）';

  @override
  String promptFilletRadius(String radius) {
    return 'フィレット半径を指定 <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return '1 つ目のオブジェクトを選択（半径 $radius）';
  }

  @override
  String get promptFilletSecond => '2 つ目のオブジェクトを選択';

  @override
  String get promptChamferSecond => '2 本目の線分を選択';

  @override
  String promptChamferDistance1(String distance) {
    return '1 本目の面取り距離を指定 <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return '2 本目の面取り距離を指定 <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return '1 本目の線分を選択（距離 $first、$second）';
  }

  @override
  String get promptBreakSelect => '部分削除するオブジェクトを選択';

  @override
  String get promptBreakFirst => '部分削除する 1 点目を指定';

  @override
  String get promptBreakSecond => '部分削除する 2 点目を指定（@ で隙間なく分割）';

  @override
  String get promptArrayRows => '行の数を入力 <1>';

  @override
  String get promptArrayColumns => '列の数を入力 <4>';

  @override
  String get promptArrayRowGap => '行の間隔を指定';

  @override
  String get promptArrayColumnGap => '列の間隔を指定';

  @override
  String get promptPolarCenter => '配列複写の中心点を指定';

  @override
  String get promptPolarCount => '項目数を入力 <6>';

  @override
  String get promptPolarAngle => '全体の角度を指定 <360>';

  @override
  String get promptDimFirst => '1 本目の寸法補助線の起点を指定';

  @override
  String get promptDimSecond => '2 本目の寸法補助線の起点を指定';

  @override
  String get promptDimLocation => '寸法線の位置を指定';

  @override
  String promptHatchPick(String pattern) {
    return 'ハッチングする領域の内側をクリック ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return '閉じた境界を選択、Enter でハッチング（$pattern）';
  }

  @override
  String get promptStretchFirst => '交差窓の一方のコーナーを指定';

  @override
  String get promptStretchOpposite => 'もう一方のコーナーを指定';

  @override
  String get promptMatchSource => 'コピー元オブジェクトを選択';

  @override
  String get promptMatchDestination => 'コピー先オブジェクトを選択（Enter で終了）';

  @override
  String get keywordClose => '閉じる';

  @override
  String get keywordUndo => '元に戻す';

  @override
  String get keywordYes => 'はい';

  @override
  String get keywordNo => 'いいえ';

  @override
  String get keywordRadius => '半径';

  @override
  String get keywordCenter => '中心';

  @override
  String get keywordEdge => 'エッジ';

  @override
  String get keywordInscribed => '内接';

  @override
  String get keywordCircumscribed => '外接';

  @override
  String get keywordHeight => '高さ';

  @override
  String get keywordDistance => '距離';

  @override
  String get keywordFirst => '1 点目';

  @override
  String get keywordSolid => '塗り潰し';

  @override
  String get keywordLines => '線';

  @override
  String get keywordCross => 'クロス';

  @override
  String get noteOffsetNothing => 'その距離ではオブジェクトが残りません。';

  @override
  String get noteNoBoundary => 'その方向に境界がありません。';

  @override
  String get noteNoCuttingEdge => 'オブジェクトが切り取りエッジと交差していません。';

  @override
  String get noteFilletUnsupported => 'FILLET は線分、円弧、円、2D ポリラインに使用できます。';

  @override
  String get noteFilletFailed => 'その半径のフィレットはそこに収まりません。';

  @override
  String get noteChamferFailed => '線分が平行か、その距離には短すぎます。';

  @override
  String get noteBreakUnsupported => 'BREAK は線分、円弧、円、楕円、ポリラインに使用できます。';

  @override
  String get noteBreakFailed => 'その 2 点間に削除できる部分がありません。';

  @override
  String get noteNothingExplodes => '選択セットに分解できるオブジェクトがありません。';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個のオブジェクトを分解できませんでした。',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => '選択したオブジェクトは閉じた領域を囲んでいません。';

  @override
  String get noteHatchNoArea => 'その点の周囲に閉じた領域がありません。';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '境界に隙間が $countString か所あります。最大は $point の $size です。',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => '選択セットに端点同士でつながるオブジェクトがありません。';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個のオブジェクトを 1 つのポリラインに結合しました。',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => 'ブロック名として使用できません。';

  @override
  String noteBlockInItself(String name) {
    return 'ブロック \"$name\" にそれ自身を含めることはできません。';
  }

  @override
  String get noteNoBlocks => 'この図面にはブロックがありません。BLOCK で作成してください。';

  @override
  String noteNoSuchBlock(String name) {
    return 'ブロック \"$name\" はありません。';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個のブロック参照を更新しました。',
      zero: '更新するものはありません。',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return 'コマンド: $name';
  }

  @override
  String get historyCancel => '*キャンセル*';

  @override
  String historyUndid(String label) {
    return '元に戻しました: $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return '不明なコマンド「$name」。';
  }

  @override
  String historyInvalidInput(String input) {
    return '無効な入力「$input」。';
  }

  @override
  String get undoEdit => '編集';

  @override
  String get undoAdd => '追加';

  @override
  String get undoProperties => 'プロパティ';

  @override
  String get undoGripEdit => 'グリップ編集';

  @override
  String get promptAreaObject => '閉じたオブジェクトを選択';

  @override
  String get keywordObject => 'オブジェクト';

  @override
  String noteArea(String area, String perimeter) {
    return '面積 $area、周長 $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return '合計面積 $area';
  }

  @override
  String get noteAreaNotClosed => 'このオブジェクトは閉じていないため、面積がありません。';

  @override
  String get helpArea => '面積と周長を計測';

  @override
  String get helpFind => '図面内の文字を検索';

  @override
  String get findHint => '文字を検索';

  @override
  String get findNoMatches => '一致なし';

  @override
  String get findPrevious => '前の一致 (Shift+Enter)';

  @override
  String get findNext => '次の一致 (Enter)';

  @override
  String get findClose => '閉じる (Esc)';

  @override
  String get keywordAngle => '角度';

  @override
  String get keywordDiameter => '直径';

  @override
  String get keywordDirection => '方向';

  @override
  String get keywordHalfwidth => '半幅';

  @override
  String get keywordLength => '長さ';

  @override
  String get keywordPoints => '2 点';

  @override
  String get keywordReference => '参照';

  @override
  String get keywordSecond => '2 点目';

  @override
  String get keywordWidth => '幅';

  @override
  String get promptCircleFirst => '円周上の 1 点目を指定';

  @override
  String get promptCircleSecond => '円周上の 2 点目を指定';

  @override
  String get promptCircleThird => '円周上の 3 点目を指定';

  @override
  String get promptDiameter => '直径を指定（値を入力するか点を指示）';

  @override
  String get promptDiameterFirst => '直径の一端を指定';

  @override
  String get promptDiameterSecond => '直径の他端を指定';

  @override
  String promptWidthStart(String width) {
    return '始点の幅を指定 <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return '終点の幅を指定 <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return '始点の半幅を指定 <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return '終点の半幅を指定 <$width>';
  }

  @override
  String get promptSegmentLength => '線分の長さを指定';

  @override
  String get promptArcAngle => '中心角を指定';

  @override
  String get promptArcRadius => '円弧の半径を指定';

  @override
  String get promptArcDirection => '円弧の始点の方向を指定';

  @override
  String get promptChordLength => '弦の長さを指定';

  @override
  String get promptChordDirection => '弦の方向を指定';

  @override
  String get promptReferenceAngle => '参照する角度を指定 <0>';

  @override
  String get promptReferenceLength => '参照する長さを指定 <1>';

  @override
  String get promptNewAngle => '新しい角度を指定';

  @override
  String get promptNewLength => '新しい長さを指定';

  @override
  String notePolylineWidth(String width) {
    return '現在の線幅は $width です';
  }

  @override
  String get keywordAll => 'すべて';

  @override
  String get keywordLast => '最後';

  @override
  String get keywordPrevious => '直前';

  @override
  String get keywordExtents => 'オブジェクト範囲';

  @override
  String get promptZoom => 'ドラッグで範囲を指定、または 2x のように倍率を入力';

  @override
  String get keywordFence => 'フェンス';

  @override
  String get keywordBase => '基点';

  @override
  String get keywordExit => '終了';

  @override
  String get promptStretchPoint => 'ストレッチ点を指定';

  @override
  String get promptRemoveObjects => '選択から除外するオブジェクトを選択';

  @override
  String get commandLengthen => '長さ変更';

  @override
  String get commandDivide => 'ディバイダ';

  @override
  String get commandMeasure => 'メジャー';

  @override
  String get commandAlign => '位置合わせ';

  @override
  String get helpLengthen => '線分、円弧、ポリラインの長さを変更';

  @override
  String get helpDivide => 'オブジェクトを等分する位置に点を配置';

  @override
  String get helpMeasure => 'オブジェクトに沿って等間隔に点を配置';

  @override
  String get helpAlign => 'オブジェクトを移動、回転して点に合わせる';

  @override
  String get keywordDelta => '増減';

  @override
  String get keywordDynamic => 'ダイナミック';

  @override
  String get keywordPercent => '比率';

  @override
  String get keywordTotal => '全体';

  @override
  String get promptLengthenFirst => '長さの変更方法を選ぶか、長さを調べるオブジェクトを選択';

  @override
  String get promptLengthenSelect => '変更するオブジェクトを選択（Enter で終了）';

  @override
  String get promptLengthenEnd => '新しい端点を指定';

  @override
  String get promptLengthenDelta => '長さの増減を入力';

  @override
  String get promptLengthenDeltaAngle => '角度の増減を入力';

  @override
  String get promptLengthenPercent => '現在の長さに対する比率 (%) を入力';

  @override
  String get promptLengthenTotal => '全体の長さを入力';

  @override
  String get promptLengthenTotalAngle => '全体の角度を入力';

  @override
  String noteLength(String length) {
    return '長さ $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return '長さ $length、中心角 $angle';
  }

  @override
  String get noteLengthenFailed => 'オブジェクトをその長さにはできません';

  @override
  String get noteLengthenUnsupported => '長さを変更できるのは線分、円弧、開いたポリラインだけです';

  @override
  String get noteLengthenArcsOnly => '角度で長さを変更できるのは円弧だけです';

  @override
  String get promptDivideSelect => '分割するオブジェクトを選択';

  @override
  String get promptDivideCount => '分割数を入力';

  @override
  String get promptMeasureSelect => '計測するオブジェクトを選択';

  @override
  String get promptMeasureStep => '間隔の長さを入力';

  @override
  String get noteDivideUnsupported => 'そのオブジェクトに沿って点を配置できません';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '追加した点: $countString';
  }

  @override
  String get promptAlignFrom1 => '1 つ目の元の点を指定';

  @override
  String get promptAlignTo1 => '1 つ目の目的点を指定';

  @override
  String get promptAlignFrom2 => '2 つ目の元の点を指定（Enter で移動のみ）';

  @override
  String get promptAlignTo2 => '2 つ目の目的点を指定';

  @override
  String get promptAlignFrom3 => '3 つ目の元の点を指定（Enter で続行）';

  @override
  String get promptAlignTo3 => '3 つ目の目的点を指定';

  @override
  String get promptAlignScale => '位置合わせ点に基づいて尺度を変更しますか? <いいえ>';

  @override
  String get helpMview => 'レイアウト上のビューポートにモデルを表示';

  @override
  String get keywordFit => 'フィット';

  @override
  String get noteViewportOnLayout => 'ビューポートはレイアウト上に作成します。先にレイアウトを開いてください。';

  @override
  String get commandSelectSimilar => '類似オブジェクトを選択';

  @override
  String get commandIsolateObjects => 'オブジェクトを選択表示';

  @override
  String get commandHideObjects => 'オブジェクトを非表示';

  @override
  String get commandShowHidden => '非表示オブジェクトを表示';

  @override
  String get helpSelectSimilar => '選択したものに似たオブジェクトを選択';

  @override
  String get helpIsolateObjects => '選択したオブジェクト以外を非表示';

  @override
  String get helpLayiso => '選択したオブジェクトの画層だけを表示';

  @override
  String get helpLayuniso => 'LAYISO で非表示またはロックした画層を元に戻す';

  @override
  String get helpLayoff => '選択したオブジェクトの画層を非表示';

  @override
  String get keywordSettings => '設定';

  @override
  String get keywordOff => 'オフ';

  @override
  String promptSimilarBy(String properties) {
    return '同じ種類かつ: $properties';
  }

  @override
  String get promptLayisoOthers => '他の画層';

  @override
  String get noteNothingHidden => '非表示のオブジェクトはありません';

  @override
  String get noteNoIsolatedLayers => '元に戻す画層はありません';

  @override
  String get keywordLayer => '画層';

  @override
  String get keywordColor => '色';

  @override
  String get keywordLinetype => '線種';

  @override
  String get keywordLineweight => '線の太さ';

  @override
  String get keywordName => '名前';

  @override
  String get keywordLock => 'ロック';

  @override
  String get commandDonut => 'ドーナツ';

  @override
  String get helpSpline => '点を通る滑らかな曲線';

  @override
  String get helpXline => '端のない構築線';

  @override
  String get helpRay => '点から始まり終わりのない線';

  @override
  String get helpDonut => '塗り潰したリングまたは円';

  @override
  String get helpList => 'オブジェクトの画層、位置、大きさを表示';

  @override
  String get helpId => '点の座標を表示';

  @override
  String get helpCal => '計算する';

  @override
  String get promptExpression => '計算式を入力';

  @override
  String get keywordHorizontal => '水平';

  @override
  String get keywordVertical => '垂直';

  @override
  String get keywordBisect => '二等分';

  @override
  String get keywordThrough => '通過点';

  @override
  String get keywordMethod => '方法';

  @override
  String get keywordFitPoints => 'フィット';

  @override
  String get keywordControl => '制御点';

  @override
  String get promptThroughPoint => '通過点を指定';

  @override
  String get promptXlineAngle => '線の角度を入力 <0>';

  @override
  String get promptSelectLine => '直線を選択';

  @override
  String get promptAngleVertex => '角の頂点を指定';

  @override
  String get promptAngleStart => '角の始点を指定';

  @override
  String get promptAngleEnd => '角の終点を指定';

  @override
  String get promptOffsetOrThrough => 'オフセット距離を指定 <通過点>';

  @override
  String get noteNotALine => 'そのオブジェクトは直線ではありません';

  @override
  String get promptSplineMethod => 'フィット点を通しますか、制御点で描きますか?';

  @override
  String get promptFirstControlPoint => '最初の制御点を指定';

  @override
  String get promptNextControlPoint => '次の制御点を指定';

  @override
  String get promptStartTangent => '始点の接線を指定（Enter で自然な端）';

  @override
  String get promptEndTangent => '終点の接線を指定（Enter で自然な端）';

  @override
  String promptDonutInner(String diameter) {
    return '内側の直径を指定 <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return '外側の直径を指定 <$diameter>';
  }

  @override
  String get promptDonutCenter => 'ドーナツの中心を指定（Enter で終了）';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'オブジェクト: $countString、全長 $length';
  }

  @override
  String get helpDimradius => '円または円弧の半径';

  @override
  String get helpDimdiameter => '円または円弧の直径';

  @override
  String get helpDimangular => '線分間、円弧、または頂点の角度';

  @override
  String get helpDimordinate => '点の X 座標または Y 座標';

  @override
  String get helpDimcontinue => '直前の寸法に続く直列寸法';

  @override
  String get helpDimbaseline => '直前の寸法と同じ起点からの並列寸法';

  @override
  String get keywordAligned => '平行';

  @override
  String get keywordAngular => '角度寸法';

  @override
  String get keywordOrdinate => '座標';

  @override
  String get keywordContinue => '直列';

  @override
  String get keywordBaseline => '並列';

  @override
  String get keywordSelect => '選択';

  @override
  String get keywordXdatum => 'X 座標';

  @override
  String get keywordYdatum => 'Y 座標';

  @override
  String get promptDimArc => '円弧または円を選択';

  @override
  String get promptDimAngle => '円弧、円、または線分を選択（Enter で頂点を指定）';

  @override
  String get promptDimSecondLine => '2 本目の線分を選択';

  @override
  String get promptDimVertex => '角度の頂点を指定';

  @override
  String get promptDimAngleFirst => '角度の 1 番目の端点を指定';

  @override
  String get promptDimAngleSecond => '角度の 2 番目の端点を指定';

  @override
  String get promptDimArcLocation => '円弧寸法線の位置を指定';

  @override
  String get promptDimFeature => '測定する点を指定';

  @override
  String get promptDimLeaderEnd => '引出線の端点を指定';

  @override
  String get promptDimSelect => '続ける寸法を、使う側の端の近くで選択';

  @override
  String get noteDimArc => '円弧または円を選択してください。';

  @override
  String get noteDimAngle => '円弧、円、または線分を選択してください。';

  @override
  String get noteDimLine => '線分を選択してください。';

  @override
  String get noteDimParallel => 'これらの線分は平行なので、角度がありません。';

  @override
  String get noteDimNone => '続けられる寸法がまだありません。';

  @override
  String get noteDimContinue => '半径寸法と直径寸法は続けられません。';

  @override
  String get commandPedit => 'ポリラインを編集';

  @override
  String get helpPedit => 'ポリラインを編集: 結合、幅、頂点、曲線';

  @override
  String get keywordOpen => '開く';

  @override
  String get keywordDecurve => '直線化';

  @override
  String get keywordReverse => '反転';

  @override
  String get keywordAddVertex => '頂点を追加';

  @override
  String get keywordRemoveVertex => '頂点を削除';

  @override
  String get keywordMultiple => '複数';

  @override
  String get promptPedit => 'ポリライン、線分、または円弧を選択';

  @override
  String get promptPeditOption => '変更内容を選択（Enter で終了）';

  @override
  String get promptPeditWidth => '全セグメントの新しい幅を指定';

  @override
  String get promptAddVertex => '頂点を追加する位置でポリラインをクリック（完了したら Enter）';

  @override
  String get promptPlaceVertex => '新しい頂点の位置を指定';

  @override
  String get promptRemoveVertex => '削除する頂点をクリック（完了したら Enter）';

  @override
  String get notePeditUnsupported => 'この方法で編集できるのはポリライン、線分、円弧だけです';

  @override
  String get notePeditNoCurve => '曲線には 3 点以上必要です';

  @override
  String get noteVertexNeeded => 'ポリラインには残りの頂点が必要です';

  @override
  String get osnapTangent => '接線';

  @override
  String get osnapNone => 'なし';

  @override
  String noteNoSnap(String snap) {
    return 'ここには見つかりません: $snap';
  }

  @override
  String get noteHeightIgnored => 'Z 値は無視されました';

  @override
  String get helpMspace => 'レイアウトのビューポート内でモデルを編集';

  @override
  String get helpPspace => 'ビューポートからレイアウトに戻る';

  @override
  String get noteNoViewport => 'このレイアウトには作業できるビューポートがありません。MVIEW で作成してください。';

  @override
  String get freezeInViewport => 'このビューポートでフリーズ';

  @override
  String get thawInViewport => 'このビューポートでフリーズ解除';

  @override
  String get keywordStyle => 'スタイル';

  @override
  String get newLayout => '新規レイアウト';

  @override
  String get copyLayout => 'レイアウトをコピー';

  @override
  String get renameLayout => 'レイアウト名を変更';

  @override
  String get deleteLayout => 'レイアウトを削除';

  @override
  String get pageSetup => 'ページ設定';

  @override
  String get layoutMenu => 'レイアウトのオプション';

  @override
  String get layoutNameTaken => '同じ名前のレイアウトがあります';

  @override
  String get layoutNameInvalid =>
      '名前は 255 文字以内で、次の文字は使えません: < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => '雲マーク';

  @override
  String get commandOverkill => '重複を削除';

  @override
  String get commandPurge => '名前削除';

  @override
  String get helpCloud => '変更箇所を囲む雲マーク';

  @override
  String get helpOverkill => '重複や重なりのあるオブジェクトを削除';

  @override
  String get helpPurge => '使われていないブロック、画層、スタイルを削除';

  @override
  String get keywordArcLength => '円弧の長さ';

  @override
  String get keywordRectangular => '矩形';

  @override
  String get keywordPolygonal => 'ポリゴン';

  @override
  String get keywordBlocks => 'ブロック';

  @override
  String get keywordLayers => '画層';

  @override
  String get keywordLinetypes => '線種';

  @override
  String get keywordTextStyles => '文字スタイル';

  @override
  String get keywordDimStyles => '寸法スタイル';

  @override
  String promptCloudArc(String length) {
    return '円弧の長さを指定 <$length>';
  }

  @override
  String get promptCloudObject => '雲マークにするオブジェクトを選択';

  @override
  String get promptPurge => '削除するものを選択（Enter で終了）';

  @override
  String get noteCloudUnsupported => 'そのオブジェクトは雲マークにできません';

  @override
  String get noteNoDuplicates => '重複や重なりのあるオブジェクトはありません';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return '削除した重複: $duplicatesString、他に結合: $joinedString';
  }

  @override
  String get noteNothingUnused => '未使用のものはありません';

  @override
  String noteUnused(String list) {
    return '未使用: $list';
  }

  @override
  String notePurged(String list) {
    return '削除: $list';
  }

  @override
  String get promptBlocksAlong => 'ブロックをオブジェクトに沿って回転しますか? <はい>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '追加したブロック: $countString';
  }

  @override
  String get commandClipViewport => 'ビューポートをクリップ';

  @override
  String get helpVpclip => 'ビューポートを別の形に切り抜く';

  @override
  String get promptViewport => 'ビューポートを選択';

  @override
  String get promptViewportShape => 'ビューポートの縁にする閉じたオブジェクトを選択';

  @override
  String get noteViewportShape =>
      'ビューポートは、シート上に平らに置かれた閉じたポリライン、円、楕円、閉じたスプラインの形に切り抜けます。';

  @override
  String get keywordDelete => '削除';

  @override
  String get promptLeaderStart => '矢印が指す点を指定';

  @override
  String get promptLeaderNext => '次の点を指定 (Enter で注記を入力)';

  @override
  String get promptLeaderText => '注記を入力 (なしの場合は Enter)';

  @override
  String get helpLeader => '注記付きの矢印';

  @override
  String get promptPolyline2d => '2D ポリラインを選択';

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

    return '変更した角: $doneString、そのままの角: $leftString';
  }

  @override
  String get noteChamferUnsupported =>
      'CHAMFER は線分と、1 本の 2D ポリラインの 2 つのセグメントに使用できます。';

  @override
  String get keywordArea => '面積';

  @override
  String get keywordDimensions => '寸法';

  @override
  String promptLineWidth(String width) {
    return '線の幅を指定 <$width>';
  }

  @override
  String get promptRectArea => '長方形の面積を入力';

  @override
  String get promptRectWidth => '長方形の幅を指定';

  @override
  String get promptRectHeight => '長方形の高さを指定';

  @override
  String get promptRectSide => 'コーナーから見て長方形を置く側をクリック';

  @override
  String get keywordTwoTangents => '2 接線、半径';

  @override
  String get keywordThreeTangents => '3 接線';

  @override
  String get promptTangentFirst => '円が接する 1 つ目のオブジェクトを選択';

  @override
  String get promptTangentSecond => '円が接する 2 つ目のオブジェクトを選択';

  @override
  String get promptTangentThird => '円が接する 3 つ目のオブジェクトを選択';

  @override
  String promptTangentRadius(String radius) {
    return '円の半径を指定 <$radius>';
  }

  @override
  String get noteTangentUnsupported => '円は線分、円弧、円、2D ポリラインに接することができます。';

  @override
  String get noteNoTangentCircle => 'これらのオブジェクトに接する円はありません。';

  @override
  String get commandExtrude => '押し出し';

  @override
  String get commandRevolve => '回転体';

  @override
  String get commandSweep => 'スイープ';

  @override
  String get commandLoft => 'ロフト';

  @override
  String get helpExtrude => '輪郭を持ち上げてソリッドを作成';

  @override
  String get helpRevolve => '輪郭を軸の周りに回転してソリッドを作成';

  @override
  String get helpSweep => '輪郭をパスに沿って動かしてソリッドを作成';

  @override
  String get helpLoft => '上下に重なる輪郭の間にソリッドを作成';

  @override
  String get keywordTaper => 'テーパ';

  @override
  String promptExtrudeHeight(String height) {
    return '押し出しの高さを指定 <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return 'テーパ角度を指定 <$angle>';
  }

  @override
  String get promptAxisStart => '軸の始点を指定';

  @override
  String get promptAxisEnd => '軸の終点を指定';

  @override
  String get promptAxisObject => '軸にする線分を選択';

  @override
  String promptRevolveAngle(String angle) {
    return '回転体の角度を指定 <$angle>';
  }

  @override
  String get promptSweepPath => 'スイープのパスを選択';

  @override
  String get notePathUnsupported =>
      'パスには線分、曲線、らせん、2D ポリラインを使用できます。3D ポリラインと傾いた線分はまだ使用できません。';

  @override
  String get promptLoftSection => '閉じた輪郭を下から順に選択（終わったら Enter）';

  @override
  String get promptLoftTip => 'ソリッドが終わる点を指定';

  @override
  String promptLoftHeight(String number, String distance) {
    return '前の輪郭から輪郭 $number までの高さを指定 <$distance>';
  }

  @override
  String get noteNeedsOutline =>
      '閉じた輪郭が必要です。円、閉じたポリライン、またはつながった線分と円弧を選択してください。';

  @override
  String noteSolidFailed(String reason) {
    return 'ソリッドを作成できません: $reason';
  }

  @override
  String get commandUnion => '和';

  @override
  String get commandSubtract => '差';

  @override
  String get commandIntersect => '交差';

  @override
  String get helpUnion => 'ソリッドを 1 つに結合';

  @override
  String get helpSubtract => 'ほかのソリッドからソリッドを取り除く';

  @override
  String get helpIntersect => 'ソリッドの共通部分だけを残す';

  @override
  String get promptSolidsToCombine => '組み合わせるソリッドを選択（終わったら Enter）';

  @override
  String get promptSolidsToCutAway => '取り除くソリッドを選択（終わったら Enter）';

  @override
  String get noteNeedsSolids => '選択されたソリッドが足りません。';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '除外: $countString。板金部品、鏡像化または引き伸ばされた部品、その他のオブジェクトは組み合わせられません。';
  }

  @override
  String get noteSeenFromEdge => 'ビューを少し回転してください。作図平面を真横から見ています';

  @override
  String get showAllLayers => 'すべての画層を表示';

  @override
  String get hideAllLayers => 'すべての画層を非表示';

  @override
  String get promptPartsToCutFrom => '切り取られる側のソリッドまたは板金部品 1 つを選択（終わったら Enter）';

  @override
  String get noteSheetAlone => '板金部品は 1 つずつ切り取ります。ほかの部品は除外されました。';

  @override
  String get commandScanAlign => 'スキャンを整列';

  @override
  String get helpScanAlign => '3Dスキャンを水平・直角にして原点に合わせる';

  @override
  String get promptScanLevel => '水平にする床などの面をクリック、またはEnterでスキップ';

  @override
  String get promptScanSquare => 'XとYに揃える壁や側面をクリック、またはEnterでスキップ';

  @override
  String get promptScanZero => 'X 0, Y 0に置く点をクリック、またはEnterで終了';

  @override
  String get promptScanLooking => '床と壁を探しています…';

  @override
  String get keywordAutomatic => '自動';

  @override
  String get noteNeedsScan => '3Dビューで3Dスキャンをクリックしてください';

  @override
  String get noteScanNotFlat => 'そこに平らな面は見つかりません';

  @override
  String get noteScanNotUpright => 'それは水平な面です。垂直なものをクリックしてください。';

  @override
  String measureGap(String length) {
    return '面の間隔 $length';
  }

  @override
  String get helpMove3d => 'オブジェクトを上下を含む任意の方向に移動';

  @override
  String get helpRotate3d => '点を通る軸を中心にオブジェクトを回転';

  @override
  String get helpRotateAxis => '空間内の任意の直線を中心にオブジェクトを回転';

  @override
  String get helpScale3d => '空間内の点を基準にオブジェクトを尺度変更';

  @override
  String get helpMirror3d => '任意の平面でオブジェクトを鏡像化';

  @override
  String get helpArray3d => 'オブジェクトを行・列・段、または軸のまわりに複写';

  @override
  String get promptAxisThrough => '軸上の点を指定';

  @override
  String get promptAxisCurve => '線分、円、または円弧を選択';

  @override
  String get promptAxisDirection => '軸の方向を指定';

  @override
  String get promptAngleOrStart => '回転角度または始点を指定';

  @override
  String get promptPlaneFirst => '鏡像面上の 1 点目を指定';

  @override
  String get promptPlaneSecond => '鏡像面上の 2 点目を指定';

  @override
  String get promptPlaneThird => '鏡像面上の 3 点目を指定';

  @override
  String get promptPlaneThrough => '平面上の点を指定';

  @override
  String get promptPlaneFacing => '平面が向く方向の点を指定';

  @override
  String get promptPlaneObject => '円、円弧、平面ポリライン、または面を選択';

  @override
  String get promptArrayType => '配列の種類を指定';

  @override
  String get promptArrayLevels => '段の数を入力 <1>';

  @override
  String get promptArrayLevelGap => '段の間隔を指定';

  @override
  String get promptArrayTurn => '複写も回転しますか?';

  @override
  String get noteNoAxis => 'そのオブジェクトには軸がありません';

  @override
  String get noteNoPlane => 'そのオブジェクトは平面ではありません';

  @override
  String get keywordXaxis => 'X 軸';

  @override
  String get keywordYaxis => 'Y 軸';

  @override
  String get keywordZaxis => 'Z 軸';

  @override
  String get keywordFree => '自由';

  @override
  String get keywordView => 'ビュー';

  @override
  String get keywordPolar => '円形状';

  @override
  String get commandScanSlice => 'スキャンを切断';

  @override
  String get helpScanSlice => '3Dスキャンを切断して線、円弧、円にする';

  @override
  String get promptScanSlice => '切断する高さでスキャンをクリック、または高さを入力';

  @override
  String get promptScanSliceFrom => '垂直な切断面が通る点をクリック';

  @override
  String get promptScanSliceTo => '垂直な切断面の2点目をクリック';

  @override
  String get promptScanThickness => '使う点の層の厚さを入力、またはEnterで自動';

  @override
  String get promptScanCutting => '線と円弧を探しています…';

  @override
  String get keywordUpright => '垂直';

  @override
  String get keywordLevel => '水平';

  @override
  String get keywordThickness => '厚さ';

  @override
  String get noteScanNothingCut => 'そこに線は見つかりません。別の高さか場所を試してください。';

  @override
  String noteScanCut(int count) {
    return '画層 Scan slice に輪郭を$count個作図しました';
  }

  @override
  String get noteSheetMetalSize => '板金部品は尺度変更されません: 代わりに寸法を変更してください';

  @override
  String get noteDimUnsure =>
      'このビューからはこれらの点の間の実寸がわからないため、寸法に赤い疑問符が表示されます。部品のエッジ上の点を選ぶか、部品を真正面から見たビューを使ってください。';

  @override
  String get noteDimAtAngle =>
      'このビューは斜めなので、寸法はシート上の長さです。実際の寸法にするには、両方の点をモデルのエッジ上で指定してください。';

  @override
  String get commandHelix => 'らせん';

  @override
  String get helpHelix => 'ばねやねじ山をスイープするためのらせんを作図します';

  @override
  String promptHelixTopRadius(String radius) {
    return '上端の半径を指定 <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return '上端の直径を指定 <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return 'らせんの高さを指定 <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return '巻き数を指定 <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return '1 巻きの高さを指定 <$pitch>';
  }

  @override
  String get noteHelixTurns => 'らせんは 500 巻きまでです。';

  @override
  String get keywordTurns => '巻き数';

  @override
  String get keywordPitch => 'ピッチ';

  @override
  String get keywordLeftHand => '左巻き';

  @override
  String get keywordRightHand => '右巻き';

  @override
  String get noteFitsRefuse => 'はめ合わせの条件によりできません。何も移動していません';

  @override
  String get noteFitsShort => 'はめ合わせの条件により、そこまでは移動できませんでした';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '一緒に移動したはめ合わせ部品: $countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'はめ合わせを失った部品: $countString';
  }

  @override
  String get commandViewportSettings => 'ビューポートの設定';

  @override
  String get helpVpset => 'ビューポートの名前、尺度、ビュー、ロック';

  @override
  String get promptViewportSetting => '変更する項目';

  @override
  String get promptViewportName => 'ビューポートの名前';

  @override
  String get promptViewportScale => '尺度（例: 1:50）';

  @override
  String get promptViewportView => '見る方向';

  @override
  String get noteViewportLocked => 'ビューポートはロックされています。尺度やビューを変えるにはロックを解除してください。';

  @override
  String get keywordOn => 'オン';

  @override
  String get keywordUnlock => 'ロック解除';

  @override
  String get viewCurrent => '現在の3Dビュー';

  @override
  String get viewTop => '上面';

  @override
  String get viewBottom => '底面';

  @override
  String get viewFront => '正面';

  @override
  String get viewBack => '背面';

  @override
  String get viewLeft => '左側面';

  @override
  String get viewRight => '右側面';

  @override
  String get viewSouthwest => '南西等角図';

  @override
  String get viewSoutheast => '南東等角図';

  @override
  String get viewNortheast => '北東等角図';

  @override
  String get viewNorthwest => '北西等角図';

  @override
  String get commandViewBase => '2D ビュー';

  @override
  String get commandViewProj => '投影ビュー';

  @override
  String get commandFlatshot => '平面の線';

  @override
  String get helpViewBase => '3D パーツを一方向から描き、続けて隣の面を描く';

  @override
  String get helpViewProj => '2D ビューの隣の面を描く';

  @override
  String get helpFlatshot => '3D パーツを今見えているとおりに単純な線で描く';

  @override
  String get promptSelectParts => '3D パーツを選択するか、Enter でモデル全体を選択';

  @override
  String get promptViewSide => '見る面を選択';

  @override
  String promptViewScale(String scale) {
    return 'ビューの尺度を指定（例 1:10）<$scale>';
  }

  @override
  String get promptSelectView => '2D ビューを選択';

  @override
  String get promptViewPosition => 'ビューの位置を指定';

  @override
  String get promptProjectedView => '投影ビューの位置を指定するか、Enter で終了';

  @override
  String get noteNoParts => '描ける 3D パーツがありません';

  @override
  String get noteHiddenLinesOn => '隠れ線を表示します';

  @override
  String get noteHiddenLinesOff => '隠れ線を表示しません';

  @override
  String get noteTangentLinesOn => '接線を表示します';

  @override
  String get noteTangentLinesOff => '接線を表示しません';

  @override
  String noteNotAScale(String text) {
    return '$text は尺度ではありません';
  }

  @override
  String get keywordOrientation => '方向';

  @override
  String get keywordHidden => '隠れ線';

  @override
  String get keywordTangent => '接線';

  @override
  String get keywordThirdAngle => '第三角法';

  @override
  String get keywordFirstAngle => '第一角法';

  @override
  String get keywordSwIso => '南西等角図';

  @override
  String get keywordSeIso => '南東等角図';

  @override
  String get keywordNeIso => '北東等角図';

  @override
  String get keywordNwIso => '北西等角図';

  @override
  String get promptExtrudeFrom => '点を指定し、次に反対側の端が横にどれだけずれるかを指定';

  @override
  String get promptExtrudeTo => 'その点から反対側の端がどこへ行くかを指定';

  @override
  String get promptExtrudePath => 'たどる傾いた線分または曲線を選択';

  @override
  String get keywordPath => 'パス';

  @override
  String get keywordSmooth => '滑らか';

  @override
  String get keywordStraight => '直線';

  @override
  String get keywordNormal => '端を直角に';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'レイアウトの寸法 $count 個がモデルと合わなくなりました。赤で示されています。端点を正しい位置にドラッグしてください。',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => '断面ビュー';

  @override
  String get helpViewSection => '2D ビュー上の線に沿ってパーツを切断';

  @override
  String get promptSectionStart => '切断線の始点を指定';

  @override
  String get promptSectionNext => '切断線の次の点を指定';

  @override
  String get promptSectionMiddle => '切断が終わる位置（パーツの中央）を指定';

  @override
  String get promptSectionPosition => '断面ビューの位置を指定';

  @override
  String get keywordFullSection => '全断面';

  @override
  String get keywordHalfSection => '片側断面';

  @override
  String get keywordSteppedSection => '階段断面';

  @override
  String get commandScanFit => '部品をスキャンに合わせる';

  @override
  String get helpScanFit => '編集できる板金部品をその3Dスキャンに合わせる';

  @override
  String get commandScanCompare => 'スキャンを部品と比較';

  @override
  String get helpScanCompare => '3Dスキャンが部品からどれだけ離れているかを色で表示';

  @override
  String get keywordRound => '丸め';

  @override
  String get keywordOtherside => '反対側';

  @override
  String promptScanFit(String size) {
    return 'Enterキーを押すと、寸法を$sizeに丸めて板金部品をスキャンに合わせます';
  }

  @override
  String promptScanFitPick(String size) {
    return '板金部品を合わせるスキャンをクリックしてください。寸法は$sizeに丸めます';
  }

  @override
  String get promptScanFitRound => '寸法を丸める単位を入力してください。0なら測定値のままにします';

  @override
  String get promptScanFitThickness => '板の厚さを入力するか、Enterキーを押して測定してください';

  @override
  String get promptScanFitting => '平らな面、曲げ、穴を探しています…';

  @override
  String get promptScanComparing => 'スキャンから部品までを測定しています…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return '板厚$thickness（測定値$measured）、曲げ：$bends、穴：$holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return '板厚$thickness、曲げ：$bends、穴：$holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return 'スキャンの半分は部品から$half以内、95%は$most以内です';
  }

  @override
  String get noteScanUnproven => '実際のスキャンではまだ実証されていません。何かを作る前に実物の寸法を確認してください。';

  @override
  String get noteScanSideUnknown =>
      'スキャンからは材料がどちら側にあるかわかりません。違う場合は元に戻して「反対側」を使ってください。';

  @override
  String get noteScanOtherSideOn => '材料をスキャンの反対側に置きます';

  @override
  String get noteScanOtherSideOff => '材料をスキャンの可能性の高い側に置きます';

  @override
  String noteScanLeftOut(int count) {
    return 'つながる曲げが見つからず除外した平らな部分：$count';
  }

  @override
  String noteScanGaps(int count) {
    return '埋めたスキャンの欠け：$count。穴が含まれていないか確認してください。';
  }

  @override
  String get noteScanFewEdges => '板の縁がスキャンにほとんどないため、輪郭の確かさは低くなります';

  @override
  String get noteScanOneSide => 'スキャンに板の片面しかないため、厚さを測定できません';

  @override
  String get noteScanNoSheet => 'スキャンに平らな板が見つかりません';

  @override
  String get noteScanNoFit => 'スキャンに合う板金部品がありません';

  @override
  String get noteScanNoPart => 'スキャンの近くに部品がありません';

  @override
  String get scanLegendInside => '内側';

  @override
  String get scanLegendOutside => '外側';

  @override
  String get scanLegendFar => '灰色は部品の近くにありません';

  @override
  String get commandViewEdit => 'ビューを編集';

  @override
  String get helpViewEdit => '2D ビューの線と尺度を変更';

  @override
  String get promptSelectViews => '2D ビューを選択';

  @override
  String get promptEditView => '変更する項目を選択するか、Enter キーで終了';

  @override
  String get noteNoViews => 'この中に 3D パーツの 2D ビューはありません';

  @override
  String get noteCenterLinesOn => '中心線を表示します';

  @override
  String get noteCenterLinesOff => '中心線を表示しません';

  @override
  String get keywordCenterLines => '中心線';

  @override
  String get commandFourViews => '4 つのビュー';

  @override
  String get helpVports => 'レイアウトにモデルの正面、上面、側面、斜めのビューを配置';

  @override
  String promptFourViews(String projection) {
    return '4 つのビューの最初のコーナー ($projection)';
  }

  @override
  String get noteNothingToShow => 'モデルに表示するものがないか、ビューを置く場所がありません。';

  @override
  String get commandAlignViewport => 'ビューポートの位置合わせ';

  @override
  String get helpVpalign => 'ビューポートの表示内容を別のビューポートにそろえる';

  @override
  String get promptAlignViewportTo => '位置合わせの基準にするビューポート';

  @override
  String get promptAlignViewport => '位置を合わせるビューポート';

  @override
  String get noteViewportsNotInLine => 'この 2 つのビューには、そろえられる共通の方向がありません。';

  @override
  String get selectLayerObjects => 'このレイヤーのオブジェクトを選択';

  @override
  String get zoomToLayer => 'レイヤーにズーム';

  @override
  String noteNothingOnLayer(String layer) {
    return 'レイヤー $layer には、ここで表示または選択できるものがありません。';
  }

  @override
  String get commandLayerCurrent => '画層を現在に設定';

  @override
  String get commandToCurrentLayer => '現在の画層に移動';

  @override
  String get commandThawLayers => 'すべての画層のフリーズを解除';

  @override
  String get commandTurnOnLayers => 'すべての画層を表示にする';

  @override
  String get promptLayerObject => '画層上のオブジェクトを選択';

  @override
  String noteCurrentLayer(String name) {
    return '現在の画層: $name';
  }

  @override
  String get noteCurrentLayerNotFrozen => '現在の画層はフリーズできません';

  @override
  String get commandViewportLayers => 'ビューポートの画層';

  @override
  String get helpVplayer => '1 つのビューポートだけで画層を非表示または色変更';

  @override
  String get promptViewportLayers => '画層上のオブジェクトをクリックするか、画層名を入力';

  @override
  String promptViewportLayer(String layers) {
    return 'このビューポートの $layers';
  }

  @override
  String get promptLayerColor => '色番号 (1～255) または 赤,緑,青';

  @override
  String noteNoSuchLayer(String name) {
    return '$name という画層はありません';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name は色ではありません';
  }

  @override
  String get keywordReset => 'リセット';

  @override
  String onlyInViewport(String viewport) {
    return '$viewport のみ';
  }

  @override
  String get colorInViewport => 'このビューポートでの色';

  @override
  String get colorAsLayer => '画層と同じ';

  @override
  String get undoRenameBlock => 'ブロック名を変更';

  @override
  String get undoDeleteBlock => 'ブロックを削除';

  @override
  String get selectBlockCopies => '配置されたコピーを選択';

  @override
  String get zoomToBlockCopies => '配置されたコピーにズーム';

  @override
  String noteBlockNotHere(String name) {
    return 'ここには表示または選択できるブロック「$name」のコピーがありません。';
  }

  @override
  String get commandViewDetail => '詳細ビュー';

  @override
  String get helpViewDetail => '2D ビューの一部を大きな尺度で作図';

  @override
  String get promptDetailCenter => '詳細の中心を指定';

  @override
  String get promptDetailRadius => '詳細の半径を指定';

  @override
  String get promptDetailPosition => '詳細ビューの位置を指定';

  @override
  String get commandViewBreak => 'ビューを破断';

  @override
  String get helpViewBreak => '長い 2D ビューの中央を省略';

  @override
  String get promptBreakStart => '省略の開始位置を指定';

  @override
  String get promptBreakEnd => '省略の終了位置を指定';

  @override
  String get noteBreakTooShort => '省略するには短すぎます';

  @override
  String get keywordRestoreView => '元に戻す';

  @override
  String get commandViewUpdate => 'ビューを更新';

  @override
  String get helpViewUpdate => 'パーツの変更後に 2D ビューを描き直す';

  @override
  String get promptUpdateViews => '2D ビューを選択するか、Enter キーですべてを選択';

  @override
  String get noteViewsUpdated => 'ビューは最新です';

  @override
  String get noteViewsKept => 'なくなったパーツのビューはそのまま残しました。ほかのビューは最新です。';

  @override
  String get commandRuledShell => 'ルールドシェル';

  @override
  String get helpRuledShell => 'ダクトのように、2 つの輪郭の間で板を曲げる';

  @override
  String get keywordInside => '内側';

  @override
  String get keywordOutside => '外側';

  @override
  String get promptRuledLower => '下の輪郭を選択（閉じたもの、または開いたもの）';

  @override
  String get promptRuledUpper => '上の輪郭を選択';

  @override
  String promptRuledHeight(String distance) {
    return '下の輪郭から上の輪郭までの高さを指定 <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return '板厚を指定 <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return '内側の曲げ半径を指定 <$distance>';
  }

  @override
  String get noteRuledOutline => '円、円弧、または自由曲線を含まないポリラインを選んでください。';

  @override
  String get noteRuledMixed => '輪郭は両方とも閉じているか、両方とも開いている必要があります。';

  @override
  String get commandXattach => '図面をアタッチ';

  @override
  String get commandXref => '外部参照';

  @override
  String get helpXref => '外部参照を再読み込み、アタッチ解除、またはバインド';

  @override
  String promptXrefPlace(String name) {
    return '$name の配置位置を指定';
  }

  @override
  String get promptXrefName => '参照の名前を入力';

  @override
  String promptXrefAction(String name) {
    return '$name をどうしますか?';
  }

  @override
  String get noteNoXrefs => 'この図面は他のファイルを参照していません。';

  @override
  String noteXrefNotRead(String name) {
    return '$name のファイルは読み込まれていません。';
  }

  @override
  String get keywordReload => '再読み込み';

  @override
  String get keywordDetach => 'アタッチ解除';

  @override
  String get keywordBind => 'バインド';

  @override
  String get noteSheetJoinAlone => 'ソリッドは一度に1つの板金部品にのみ結合できます。他の部品は除外されました。';

  @override
  String get commandPull => '押し出しと引き出し';

  @override
  String get helpPull => 'ソリッドの平らな面を引き出す、または押し込む';

  @override
  String get promptPullFace => 'ソリッドの平らな面を選択';

  @override
  String get promptPullDistance => '面を引き出す距離を指定(負の値で押し込み)';

  @override
  String get notePullFlat => '引き出せるのはソリッドの平らな面だけです。';

  @override
  String get notePullSheet => '板金部品の面は引き出せません。代わりにフランジの長さを変更してください。';

  @override
  String get notePullLinked => 'その部品は別のファイルのものです。そちらで変更してください。';

  @override
  String get notePullNone => 'その点にソリッドはありません。';

  @override
  String get commandCutView => '断面表示';

  @override
  String get helpCutView => '3Dビューを平面で切って内部を見る';

  @override
  String get promptCutFace => '切断する面をクリック、穴の内側をクリックするとその中心で切断';

  @override
  String get promptCutAt => '切断する位置をクリックまたは入力';

  @override
  String get noteCutNothing => '切断できる3Dのものがありません。';

  @override
  String get keywordFlip => '反転';

  @override
  String get commandShell => 'シェル';

  @override
  String get helpShell => '一部の面を開いたままソリッドを中空にする';

  @override
  String get promptShellFaces => '開いたままにするソリッドの面をクリック';

  @override
  String promptShellWall(String thickness) {
    return 'さらに開く面をクリックするか、壁の厚さを入力(負の値で外側に壁) <$thickness>';
  }

  @override
  String get noteShellOther => 'すべての面が同じソリッドのものである必要があります。';

  @override
  String get noteShellSheet => '板金部品は中空にできません。';

  @override
  String get keywordClosed => '閉じる';

  @override
  String get commandMaterial => '材料';

  @override
  String get helpMaterial => '部品の材料を指定し、見た目と重さに使う';

  @override
  String get promptMaterialParts => '部品を選択';

  @override
  String promptMaterialNow(String material) {
    return '材料を選択、現在は $material';
  }

  @override
  String get promptMaterial => '材料を選択';

  @override
  String get promptMaterialName => '材料の名前を入力';

  @override
  String promptMaterialDensity(String density) {
    return '密度を g/cm³ で入力 <$density>';
  }

  @override
  String get promptMaterialFinish => '表面のつやを選択';

  @override
  String get noteMaterialNone => '材料を指定できる部品がありません。';

  @override
  String get noteMaterialDensity => '密度は 0 より大きくしてください。';

  @override
  String noteMaterialMass(String mass) {
    return '重さ: $mass kg';
  }

  @override
  String get keywordOther => 'その他';

  @override
  String get keywordNone => 'なし';

  @override
  String get keywordFinish => '仕上げ';

  @override
  String get materialSteel => '鋼';

  @override
  String get materialStainless => 'ステンレス鋼';

  @override
  String get materialGalvanized => '亜鉛めっき鋼';

  @override
  String get materialPainted => '塗装鋼';

  @override
  String get materialAluminum => 'アルミニウム';

  @override
  String get materialBrass => '真鍮';

  @override
  String get materialCopper => '銅';

  @override
  String get materialPlastic => 'プラスチック';

  @override
  String get materialRubber => 'ゴム';

  @override
  String get materialWood => '木材';

  @override
  String get finishPlain => '標準';

  @override
  String get finishMatte => 'つや消し';

  @override
  String get finishGlossy => '光沢';

  @override
  String get finishBrushed => 'ヘアライン';

  @override
  String get finishPolished => '鏡面';

  @override
  String get commandLight => '光源';

  @override
  String get helpLight => '3D ビューの光の向きを選ぶ';

  @override
  String get promptLight => '光が来る方向をクリック';

  @override
  String promptLightSide(String angle) {
    return '右からの角度を度で入力、左は 0 未満 <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return '平面図での向きを X からの度で入力 <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return '上からの角度を度で入力 <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return '明るさをパーセントで入力 <$percent>';
  }

  @override
  String get noteLightNoView => '先に図面を 3D で回転してください。';

  @override
  String get noteLightBrightness => '明るさは 20 から 300 パーセントにしてください。';

  @override
  String get keywordBrightness => '明るさ';

  @override
  String get keywordViewer => '視点';

  @override
  String get keywordModel => 'モデル';
}
