// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'dart_cad_viewer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class DartCadViewerLocalizationsZh extends DartCadViewerLocalizations {
  DartCadViewerLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get cancel => '取消';

  @override
  String get create => '创建';

  @override
  String get clear => '清除';

  @override
  String get layersTitle => '图层';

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
  String get newLayer => '新建图层';

  @override
  String get layersShowAll => '全部';

  @override
  String get layersShowNone => '无';

  @override
  String get layersFilterHint => '过滤图层';

  @override
  String get noLayers => '没有图层';

  @override
  String get noLayersMatch => '没有匹配的图层';

  @override
  String get layerNameLabel => '名称';

  @override
  String get layerNameEmpty => '请输入名称';

  @override
  String get layerNameTaken => '已存在同名图层';

  @override
  String get currentLayerTooltip => '当前图层：新对象将放在此图层上';

  @override
  String get lockedLayerTooltip => '已锁定：无法选择';

  @override
  String get showOnlyThisLayer => '仅显示此图层';

  @override
  String get makeLayerCurrent => '置为当前';

  @override
  String get lockLayer => '锁定';

  @override
  String get unlockLayer => '解锁';

  @override
  String get layerColor => '颜色';

  @override
  String get layerOptions => '图层选项';

  @override
  String get undoLayerColor => '图层颜色';

  @override
  String get undoLockLayer => '锁定图层';

  @override
  String get undoUnlockLayer => '解锁图层';

  @override
  String get freezeLayer => '冻结';

  @override
  String get thawLayer => '解冻';

  @override
  String get renameLayer => '重命名';

  @override
  String get deleteLayer => '删除';

  @override
  String get deleteLayerBlocked => '无法删除图层 0、当前图层和正在使用的图层';

  @override
  String get frozenLayerTooltip => '已冻结：连同放置在其上的块一起隐藏';

  @override
  String get undoFreezeLayer => '冻结图层';

  @override
  String get undoThawLayer => '解冻图层';

  @override
  String get undoRenameLayer => '重命名图层';

  @override
  String get undoDeleteLayer => '删除图层';

  @override
  String get undoLayerVisibility => '图层可见性';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => '红';

  @override
  String get colorYellow => '黄';

  @override
  String get colorGreen => '绿';

  @override
  String get colorCyan => '青';

  @override
  String get colorBlue => '蓝';

  @override
  String get colorMagenta => '洋红';

  @override
  String get colorWhite => '白';

  @override
  String get colorGray => '灰';

  @override
  String get colorLightGray => '浅灰';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => '默认';

  @override
  String get modelSpace => '模型';

  @override
  String blockSpace(String name) {
    return '块：$name';
  }

  @override
  String get formatUnknown => '未知';

  @override
  String get osnapEndpoint => '端点';

  @override
  String get osnapMidpoint => '中点';

  @override
  String get osnapCenter => '圆心';

  @override
  String get osnapQuadrant => '象限点';

  @override
  String get osnapNode => '节点';

  @override
  String get osnapInsertion => '插入点';

  @override
  String get osnapIntersection => '交点';

  @override
  String get osnapPerpendicular => '垂足';

  @override
  String get osnapNearest => '最近点';

  @override
  String polarReadout(String angle) {
    return '极轴 $angle°';
  }

  @override
  String get entityLine => '直线';

  @override
  String get entityPoint => '点';

  @override
  String get entityCircle => '圆';

  @override
  String get entityArc => '圆弧';

  @override
  String get entityEllipse => '椭圆';

  @override
  String get entityPolyline => '多段线';

  @override
  String get entity3dPolyline => '三维多段线';

  @override
  String get entitySolid => '二维填充';

  @override
  String get entity3dFace => '三维面';

  @override
  String get entitySpline => '样条曲线';

  @override
  String get entityText => '文字';

  @override
  String get entityMText => '多行文字';

  @override
  String get entityDimension => '标注';

  @override
  String get entityBlockReference => '块参照';

  @override
  String get entityViewport => '视口';

  @override
  String get entityHatch => '图案填充';

  @override
  String get entityLeader => '引线';

  @override
  String get entityImage => '图像';

  @override
  String get entityWipeout => '区域覆盖';

  @override
  String get entityMultiline => '多线';

  @override
  String get entityConstructionLine => '构造线';

  @override
  String get entityRay => '射线';

  @override
  String get entityTolerance => '公差';

  @override
  String get entityAttributeDefinition => '属性定义';

  @override
  String get commandLine => '直线';

  @override
  String get commandPolyline => '多段线';

  @override
  String get commandCircle => '圆';

  @override
  String get commandArc => '圆弧';

  @override
  String get commandRectangle => '矩形';

  @override
  String get commandText => '文字';

  @override
  String get commandAttribute => '属性';

  @override
  String get commandBlock => '块';

  @override
  String get commandInsert => '插入块';

  @override
  String get commandEditBlock => '编辑块';

  @override
  String get commandUpdateAttributes => '更新属性';

  @override
  String get commandPoint => '点';

  @override
  String get commandPolygon => '多边形';

  @override
  String get commandDimension => '标注';

  @override
  String get commandHatch => '图案填充';

  @override
  String get commandMove => '移动';

  @override
  String get commandCut => '剪切';

  @override
  String get commandCopyBase => '带基点复制';

  @override
  String get commandPaste => '粘贴';

  @override
  String get commandPasteOriginal => '粘贴到原坐标';

  @override
  String get keywordOriginal => '原位置';

  @override
  String get noteClipboardEmpty => '尚未复制任何内容';

  @override
  String get helpCopyclip => '将对象复制到剪贴板';

  @override
  String get helpCutclip => '将对象移到剪贴板';

  @override
  String get helpCopybase => '带基点将对象复制到剪贴板';

  @override
  String get helpPasteclip => '在指针处粘贴复制的内容';

  @override
  String get helpPasteorig => '在原位置粘贴复制的内容';

  @override
  String get commandCopy => '复制';

  @override
  String get commandRotate => '旋转';

  @override
  String get commandScale => '缩放';

  @override
  String get commandMirror => '镜像';

  @override
  String get commandOffset => '偏移';

  @override
  String get commandStretch => '拉伸';

  @override
  String get commandTrim => '修剪';

  @override
  String get commandExtend => '延伸';

  @override
  String get commandFillet => '圆角';

  @override
  String get commandChamfer => '倒角';

  @override
  String get commandBreak => '打断';

  @override
  String get commandArray => '阵列';

  @override
  String get commandJoin => '合并';

  @override
  String get commandExplode => '分解';

  @override
  String get commandMatchProperties => '特性匹配';

  @override
  String get commandErase => '删除';

  @override
  String get helpLine => '绘制直线段';

  @override
  String get helpPline => '绘制多段线';

  @override
  String get helpCircle => '按圆心和半径画圆';

  @override
  String get helpArc => '通过三点画圆弧';

  @override
  String get helpRectang => '按两个角点画矩形';

  @override
  String get helpEllipse => '通过轴绘制椭圆';

  @override
  String get helpPolygon => '通过中心或边绘制正多边形';

  @override
  String get helpText => '单行文字';

  @override
  String get helpMtext => '在框内自动换行的多行文字';

  @override
  String get helpPoint => '点';

  @override
  String get helpAttdef => '在每个块参照中都有各自值的文字';

  @override
  String get helpBlock => '将对象制作成可反复插入的块';

  @override
  String get helpInsert => '插入块';

  @override
  String get helpBedit => '在所有放置处更改块';

  @override
  String get helpBclose => '离开正在编辑的块';

  @override
  String get helpAttsync => '使已放置的块具有其块当前的属性';

  @override
  String get helpDimlinear => '水平或垂直标注';

  @override
  String get helpDimaligned => '与两点对齐的标注';

  @override
  String get helpHatch => '填充区域或闭合对象';

  @override
  String get helpStretch => '拉伸窗交窗口内的点';

  @override
  String get helpMatchprop => '将一个对象的特性复制到其他对象';

  @override
  String get helpJoin => '合并首尾相连的直线、圆弧和多段线';

  @override
  String get helpMove => '移动对象';

  @override
  String get helpCopy => '复制对象';

  @override
  String get helpRotate => '旋转对象';

  @override
  String get helpScale => '缩放对象';

  @override
  String get helpMirror => '镜像对象';

  @override
  String get helpOffset => '偏移直线、圆、圆弧和多段线';

  @override
  String get helpTrim => '在交点处修剪对象';

  @override
  String get helpExtend => '将直线、圆弧和多段线延伸到最近的边界';

  @override
  String get helpFillet => '将直线、圆弧、圆或多段线线段之间的角倒圆或修成尖角';

  @override
  String get helpChamfer => '将两条直线之间的角倒成斜角';

  @override
  String get helpBreak => '删除对象的一部分或将其分割';

  @override
  String get helpExplode => '将块和多段线分解为组成部分';

  @override
  String get helpArray => '按行和列复制对象';

  @override
  String get helpArraypolar => '围绕中心复制对象';

  @override
  String get helpErase => '删除对象';

  @override
  String get helpUndo => '放弃上一次更改';

  @override
  String get helpRedo => '重做';

  @override
  String get helpZoom => '范围缩放或窗口缩放';

  @override
  String get helpDist => '测量距离';

  @override
  String get promptFirstPoint => '指定第一个点';

  @override
  String get promptNextPoint => '指定下一点';

  @override
  String get promptStartPoint => '指定起点';

  @override
  String get promptCenterPoint => '指定圆心';

  @override
  String get promptRadius => '指定半径（输入值或拾取点）';

  @override
  String get promptArcStart => '指定圆弧的起点';

  @override
  String get promptArcSecond => '指定圆弧的第二个点';

  @override
  String get promptArcEnd => '指定圆弧的端点';

  @override
  String get promptFirstCorner => '指定第一个角点';

  @override
  String get promptOtherCorner => '指定另一个角点（或 @宽度,高度）';

  @override
  String get promptEllipseAxisStart => '指定轴的端点';

  @override
  String get promptEllipseAxisEnd => '指定轴的另一个端点';

  @override
  String get promptEllipseCenter => '指定椭圆的中心';

  @override
  String get promptEllipseOther => '指定到另一条轴的距离';

  @override
  String promptPolygonSides(String count) {
    return '输入边数 <$count>';
  }

  @override
  String get promptPolygonCenter => '指定多边形的中心';

  @override
  String get promptPolygonFit => '内接于圆还是外切于圆？<内接于圆>';

  @override
  String get promptPolygonEdgeStart => '指定边的第一个端点';

  @override
  String get promptPolygonEdgeEnd => '指定边的第二个端点';

  @override
  String get promptPoint => '指定点';

  @override
  String get promptTextStart => '指定文字的起点';

  @override
  String promptTextHeight(String height) {
    return '指定高度 <$height>';
  }

  @override
  String get promptTextRotation => '指定文字的旋转角度 <0>';

  @override
  String promptTextStyle(String name) {
    return '输入文字样式名 <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '没有名为 $name 的文字样式';
  }

  @override
  String get promptEnterText => '输入文字';

  @override
  String get promptAttributeTag => '输入属性标记（名称，不含空格）';

  @override
  String get promptAttributeQuestion => '输入插入块时的提问，无提问则按 Enter';

  @override
  String get promptAttributeDefault => '输入默认值，无默认值则按 Enter';

  @override
  String get promptBlockName => '输入块的名称';

  @override
  String promptRedefineBlock(String name) {
    return '块“$name”已存在。是否全部替换？<否>';
  }

  @override
  String get promptInsertName => '输入要插入的块的名称';

  @override
  String get promptEditBlock => '输入要编辑的块的名称';

  @override
  String get promptSyncBlock => '输入要更新其参照的块的名称';

  @override
  String get promptInsertionPoint => '指定插入点';

  @override
  String get promptMtextCorner => '指定对角点（或输入宽度）';

  @override
  String get promptMtextNext => '输入下一行（按 Enter 结束）';

  @override
  String get promptSelectObjects => '选择对象';

  @override
  String get promptBasePoint => '指定基点';

  @override
  String get promptSecondPoint => '指定第二个点';

  @override
  String get promptSecondPointOrEnter => '指定第二个点（按 Enter 结束）';

  @override
  String get promptRotationAngle => '指定旋转角度';

  @override
  String get promptScaleFactor => '指定比例因子';

  @override
  String get promptMirrorFirst => '指定镜像线的第一点';

  @override
  String get promptMirrorSecond => '指定镜像线的第二点';

  @override
  String get promptEraseSource => '要删除源对象吗？<否>';

  @override
  String get promptOffsetDistance => '指定偏移距离';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return '指定偏移距离 <$distance>';
  }

  @override
  String get promptOffsetSelect => '选择要偏移的对象（按 Enter 结束）';

  @override
  String get promptOffsetSide => '指定要偏移的那一侧上的点';

  @override
  String get promptTrimSelect => '选择要修剪的对象（按 Enter 结束）';

  @override
  String get promptExtendSelect => '选择要延伸的对象（按 Enter 结束）';

  @override
  String promptFilletRadius(String radius) {
    return '指定圆角半径 <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return '选择第一个对象（半径 $radius）';
  }

  @override
  String get promptFilletSecond => '选择第二个对象';

  @override
  String get promptChamferSecond => '选择第二条直线';

  @override
  String promptChamferDistance1(String distance) {
    return '指定第一个倒角距离 <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return '指定第二个倒角距离 <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return '选择第一条直线（距离 $first、$second）';
  }

  @override
  String get promptBreakSelect => '选择要打断的对象';

  @override
  String get promptBreakFirst => '指定第一个打断点';

  @override
  String get promptBreakSecond => '指定第二个打断点（@ 表示无间隙分割）';

  @override
  String get promptArrayRows => '输入行数 <1>';

  @override
  String get promptArrayColumns => '输入列数 <4>';

  @override
  String get promptArrayRowGap => '指定行间距';

  @override
  String get promptArrayColumnGap => '指定列间距';

  @override
  String get promptPolarCenter => '指定阵列的中心点';

  @override
  String get promptPolarCount => '输入项目数 <6>';

  @override
  String get promptPolarAngle => '指定填充角度 <360>';

  @override
  String get promptDimFirst => '指定第一条尺寸界线原点';

  @override
  String get promptDimSecond => '指定第二条尺寸界线原点';

  @override
  String get promptDimLocation => '指定尺寸线位置';

  @override
  String promptHatchPick(String pattern) {
    return '在要填充的区域内单击 ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return '选择闭合边界，按 Enter 填充（$pattern）';
  }

  @override
  String get promptStretchFirst => '指定窗交窗口的第一个角点';

  @override
  String get promptStretchOpposite => '指定对角点';

  @override
  String get promptMatchSource => '选择源对象';

  @override
  String get promptMatchDestination => '选择目标对象（按 Enter 结束）';

  @override
  String get keywordClose => '闭合';

  @override
  String get keywordUndo => '放弃';

  @override
  String get keywordYes => '是';

  @override
  String get keywordNo => '否';

  @override
  String get keywordRadius => '半径';

  @override
  String get keywordCenter => '中心';

  @override
  String get keywordEdge => '边';

  @override
  String get keywordInscribed => '内接于圆';

  @override
  String get keywordCircumscribed => '外切于圆';

  @override
  String get keywordHeight => '高度';

  @override
  String get keywordDistance => '距离';

  @override
  String get keywordFirst => '第一点';

  @override
  String get keywordSolid => '实体';

  @override
  String get keywordLines => '直线';

  @override
  String get keywordCross => '交叉';

  @override
  String get noteOffsetNothing => '偏移该距离后对象已不存在。';

  @override
  String get noteNoBoundary => '该方向上没有边界。';

  @override
  String get noteNoCuttingEdge => '对象未与剪切边相交。';

  @override
  String get noteFilletUnsupported => 'FILLET 适用于直线、圆弧、圆和二维多段线。';

  @override
  String get noteFilletFailed => '该半径的圆角在此处放不下。';

  @override
  String get noteChamferFailed => '直线平行，或对这些距离而言太短。';

  @override
  String get noteBreakUnsupported => 'BREAK 适用于直线、圆弧、圆、椭圆和多段线。';

  @override
  String get noteBreakFailed => '这两点之间没有可打断的部分。';

  @override
  String get noteNothingExplodes => '选择集中没有可分解的对象。';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $countString 个对象无法分解。',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => '所选对象未围成闭合区域。';

  @override
  String get noteHatchNoArea => '该点周围没有闭合区域。';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '边界有 $countString 处缺口，最宽 $size，位于 $point。',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => '选择集中没有首尾相连的对象。';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已将 $countString 个对象合并为一条多段线。',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => '该名称不能用作块名。';

  @override
  String noteBlockInItself(String name) {
    return '块“$name”不能包含自身。';
  }

  @override
  String get noteNoBlocks => '此图形中没有块。请用 BLOCK 创建。';

  @override
  String noteNoSuchBlock(String name) {
    return '没有名为“$name”的块。';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $countString 个块参照。',
      zero: '没有可更新的内容。',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return '命令: $name';
  }

  @override
  String get historyCancel => '*取消*';

  @override
  String historyUndid(String label) {
    return '已放弃 $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return '未知命令“$name”。';
  }

  @override
  String historyInvalidInput(String input) {
    return '无效输入“$input”。';
  }

  @override
  String get undoEdit => '编辑';

  @override
  String get undoAdd => '添加';

  @override
  String get undoProperties => '特性';

  @override
  String get undoGripEdit => '夹点编辑';

  @override
  String get promptAreaObject => '选择闭合对象';

  @override
  String get keywordObject => '对象';

  @override
  String noteArea(String area, String perimeter) {
    return '面积 $area，周长 $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return '总面积 $area';
  }

  @override
  String get noteAreaNotClosed => '该对象未闭合，因此没有面积。';

  @override
  String get helpArea => '测量面积和周长';

  @override
  String get helpFind => '在图形中查找文字';

  @override
  String get findHint => '查找文字';

  @override
  String get findNoMatches => '无匹配项';

  @override
  String get findPrevious => '上一个匹配项 (Shift+Enter)';

  @override
  String get findNext => '下一个匹配项 (Enter)';

  @override
  String get findClose => '关闭 (Esc)';

  @override
  String get keywordAngle => '角度';

  @override
  String get keywordDiameter => '直径';

  @override
  String get keywordDirection => '方向';

  @override
  String get keywordHalfwidth => '半宽';

  @override
  String get keywordLength => '长度';

  @override
  String get keywordPoints => '点';

  @override
  String get keywordReference => '参照';

  @override
  String get keywordSecond => '第二点';

  @override
  String get keywordWidth => '宽度';

  @override
  String get promptCircleFirst => '指定圆上的第一个点';

  @override
  String get promptCircleSecond => '指定圆上的第二个点';

  @override
  String get promptCircleThird => '指定圆上的第三个点';

  @override
  String get promptDiameter => '指定直径（输入值或拾取点）';

  @override
  String get promptDiameterFirst => '指定直径的第一个端点';

  @override
  String get promptDiameterSecond => '指定直径的第二个端点';

  @override
  String promptWidthStart(String width) {
    return '指定起点宽度 <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return '指定端点宽度 <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return '指定起点半宽 <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return '指定端点半宽 <$width>';
  }

  @override
  String get promptSegmentLength => '指定线段长度';

  @override
  String get promptArcAngle => '指定夹角';

  @override
  String get promptArcRadius => '指定圆弧的半径';

  @override
  String get promptArcDirection => '指定圆弧的起点方向';

  @override
  String get promptChordLength => '指定弦长';

  @override
  String get promptChordDirection => '指定弦方向';

  @override
  String get promptReferenceAngle => '指定参照角 <0>';

  @override
  String get promptReferenceLength => '指定参照长度 <1>';

  @override
  String get promptNewAngle => '指定新角度';

  @override
  String get promptNewLength => '指定新长度';

  @override
  String notePolylineWidth(String width) {
    return '当前线宽为 $width';
  }

  @override
  String get keywordAll => '全部';

  @override
  String get keywordLast => '最后';

  @override
  String get keywordPrevious => '上一个';

  @override
  String get keywordExtents => '范围';

  @override
  String get promptZoom => '拖出一个框，或输入比例，例如 2x';

  @override
  String get keywordFence => '栏选';

  @override
  String get keywordBase => '基点';

  @override
  String get keywordExit => '退出';

  @override
  String get promptStretchPoint => '指定拉伸点';

  @override
  String get promptRemoveObjects => '选择要从选择集中删除的对象';

  @override
  String get commandLengthen => '拉长';

  @override
  String get commandDivide => '定数等分';

  @override
  String get commandMeasure => '定距等分';

  @override
  String get commandAlign => '对齐';

  @override
  String get helpLengthen => '更改直线、圆弧和多段线的长度';

  @override
  String get helpDivide => '在对象的等分处放置点';

  @override
  String get helpMeasure => '沿对象按相等距离放置点';

  @override
  String get helpAlign => '移动和旋转对象使其与点对齐';

  @override
  String get keywordDelta => '增量';

  @override
  String get keywordDynamic => '动态';

  @override
  String get keywordPercent => '百分比';

  @override
  String get keywordTotal => '总计';

  @override
  String get promptLengthenFirst => '选择更改长度的方式，或选择对象查看长度';

  @override
  String get promptLengthenSelect => '选择要修改的对象（按 Enter 结束）';

  @override
  String get promptLengthenEnd => '指定新端点';

  @override
  String get promptLengthenDelta => '输入长度增量';

  @override
  String get promptLengthenDeltaAngle => '输入角度增量';

  @override
  String get promptLengthenPercent => '输入当前长度的百分比';

  @override
  String get promptLengthenTotal => '输入总长度';

  @override
  String get promptLengthenTotalAngle => '输入总角度';

  @override
  String noteLength(String length) {
    return '长度 $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return '长度 $length，夹角 $angle';
  }

  @override
  String get noteLengthenFailed => '对象无法达到该长度';

  @override
  String get noteLengthenUnsupported => '只能拉长直线、圆弧和开放的多段线';

  @override
  String get noteLengthenArcsOnly => '只有圆弧可以按角度拉长';

  @override
  String get promptDivideSelect => '选择要定数等分的对象';

  @override
  String get promptDivideCount => '输入线段数目';

  @override
  String get promptMeasureSelect => '选择要定距等分的对象';

  @override
  String get promptMeasureStep => '输入线段长度';

  @override
  String get noteDivideUnsupported => '无法沿该对象放置点';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已添加点：$countString';
  }

  @override
  String get promptAlignFrom1 => '指定第一个源点';

  @override
  String get promptAlignTo1 => '指定第一个目标点';

  @override
  String get promptAlignFrom2 => '指定第二个源点（按 Enter 仅移动）';

  @override
  String get promptAlignTo2 => '指定第二个目标点';

  @override
  String get promptAlignFrom3 => '指定第三个源点（按 Enter 继续）';

  @override
  String get promptAlignTo3 => '指定第三个目标点';

  @override
  String get promptAlignScale => '是否基于对齐点缩放对象？<否>';

  @override
  String get helpMview => '在布局的视口中显示模型';

  @override
  String get keywordFit => '布满';

  @override
  String get noteViewportOnLayout => '视口只能放在布局上。请先打开一个布局。';

  @override
  String get commandSelectSimilar => '选择类似对象';

  @override
  String get commandIsolateObjects => '隔离对象';

  @override
  String get commandHideObjects => '隐藏对象';

  @override
  String get commandShowHidden => '显示隐藏的对象';

  @override
  String get helpSelectSimilar => '选择与所选对象类似的对象';

  @override
  String get helpIsolateObjects => '隐藏所选对象以外的所有对象';

  @override
  String get helpLayiso => '仅显示所选对象的图层';

  @override
  String get helpLayuniso => '恢复被 LAYISO 隐藏或锁定的图层';

  @override
  String get helpLayoff => '关闭所选对象的图层';

  @override
  String get keywordSettings => '设置';

  @override
  String get keywordOff => '关闭';

  @override
  String promptSimilarBy(String properties) {
    return '类型相同且：$properties';
  }

  @override
  String get promptLayisoOthers => '其他图层';

  @override
  String get noteNothingHidden => '没有隐藏的对象';

  @override
  String get noteNoIsolatedLayers => '没有可恢复的图层';

  @override
  String get keywordLayer => '图层';

  @override
  String get keywordColor => '颜色';

  @override
  String get keywordLinetype => '线型';

  @override
  String get keywordLineweight => '线宽';

  @override
  String get keywordName => '名称';

  @override
  String get keywordLock => '锁定';

  @override
  String get commandDonut => '圆环';

  @override
  String get helpSpline => '通过点的平滑曲线';

  @override
  String get helpXline => '没有端点的构造线';

  @override
  String get helpRay => '从一点开始且没有终点的线';

  @override
  String get helpDonut => '填充的圆环或圆盘';

  @override
  String get helpList => '显示对象的图层、位置和大小';

  @override
  String get helpId => '显示点的坐标';

  @override
  String get helpCal => '计算算式';

  @override
  String get promptExpression => '输入算式';

  @override
  String get keywordHorizontal => '水平';

  @override
  String get keywordVertical => '垂直';

  @override
  String get keywordBisect => '二等分';

  @override
  String get keywordThrough => '通过';

  @override
  String get keywordMethod => '方法';

  @override
  String get keywordFitPoints => '拟合';

  @override
  String get keywordControl => '控制点';

  @override
  String get promptThroughPoint => '指定通过点';

  @override
  String get promptXlineAngle => '输入直线的角度 <0>';

  @override
  String get promptSelectLine => '选择一条直线';

  @override
  String get promptAngleVertex => '指定角的顶点';

  @override
  String get promptAngleStart => '指定角的起点';

  @override
  String get promptAngleEnd => '指定角的端点';

  @override
  String get promptOffsetOrThrough => '指定偏移距离 <通过>';

  @override
  String get noteNotALine => '该对象不是直线';

  @override
  String get promptSplineMethod => '通过拟合点绘制还是用控制点绘制？';

  @override
  String get promptFirstControlPoint => '指定第一个控制点';

  @override
  String get promptNextControlPoint => '指定下一个控制点';

  @override
  String get promptStartTangent => '指定起点切向（按 Enter 使用自然端点）';

  @override
  String get promptEndTangent => '指定端点切向（按 Enter 使用自然端点）';

  @override
  String promptDonutInner(String diameter) {
    return '指定圆环的内径 <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return '指定圆环的外径 <$diameter>';
  }

  @override
  String get promptDonutCenter => '指定圆环的中心点（按 Enter 结束）';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '对象：$countString，总长度 $length';
  }

  @override
  String get helpDimradius => '圆或圆弧的半径';

  @override
  String get helpDimdiameter => '圆或圆弧的直径';

  @override
  String get helpDimangular => '直线之间、圆弧或顶点处的角度';

  @override
  String get helpDimordinate => '点的 X 或 Y 坐标';

  @override
  String get helpDimcontinue => '从上一个标注开始的连续标注';

  @override
  String get helpDimbaseline => '与上一个标注同起点的标注';

  @override
  String get keywordAligned => '对齐';

  @override
  String get keywordAngular => '角度标注';

  @override
  String get keywordOrdinate => '坐标';

  @override
  String get keywordContinue => '连续';

  @override
  String get keywordBaseline => '基线';

  @override
  String get keywordSelect => '选择';

  @override
  String get keywordXdatum => 'X 坐标';

  @override
  String get keywordYdatum => 'Y 坐标';

  @override
  String get promptDimArc => '选择圆弧或圆';

  @override
  String get promptDimAngle => '选择圆弧、圆或直线（按 Enter 指定顶点）';

  @override
  String get promptDimSecondLine => '选择第二条直线';

  @override
  String get promptDimVertex => '指定角的顶点';

  @override
  String get promptDimAngleFirst => '指定角的第一个端点';

  @override
  String get promptDimAngleSecond => '指定角的第二个端点';

  @override
  String get promptDimArcLocation => '指定标注弧线位置';

  @override
  String get promptDimFeature => '指定要测量的点';

  @override
  String get promptDimLeaderEnd => '指定引线端点';

  @override
  String get promptDimSelect => '在要使用的一端附近选择要继续的标注';

  @override
  String get noteDimArc => '请选择圆弧或圆。';

  @override
  String get noteDimAngle => '请选择圆弧、圆或直线。';

  @override
  String get noteDimLine => '请选择直线。';

  @override
  String get noteDimParallel => '这些直线平行，之间没有角度。';

  @override
  String get noteDimNone => '还没有可以继续的标注。';

  @override
  String get noteDimContinue => '半径标注和直径标注无法继续。';

  @override
  String get commandPedit => '编辑多段线';

  @override
  String get helpPedit => '编辑多段线：合并、宽度、顶点、曲线';

  @override
  String get keywordOpen => '打开';

  @override
  String get keywordDecurve => '拉直';

  @override
  String get keywordReverse => '反转';

  @override
  String get keywordAddVertex => '添加顶点';

  @override
  String get keywordRemoveVertex => '删除顶点';

  @override
  String get keywordMultiple => '多条';

  @override
  String get promptPedit => '选择多段线、直线或圆弧';

  @override
  String get promptPeditOption => '选择要更改的内容（按 Enter 结束）';

  @override
  String get promptPeditWidth => '指定所有线段的新宽度';

  @override
  String get promptAddVertex => '在多段线上单击要添加顶点的位置（完成后按 Enter）';

  @override
  String get promptPlaceVertex => '指定新顶点的位置';

  @override
  String get promptRemoveVertex => '单击要删除的顶点（完成后按 Enter）';

  @override
  String get notePeditUnsupported => '只有多段线、直线和圆弧可以这样编辑';

  @override
  String get notePeditNoCurve => '曲线至少需要三个点';

  @override
  String get noteVertexNeeded => '多段线需要保留其余顶点';

  @override
  String get osnapTangent => '切点';

  @override
  String get osnapNone => '无';

  @override
  String noteNoSnap(String snap) {
    return '此处未找到：$snap';
  }

  @override
  String get noteHeightIgnored => '已忽略 Z 值';

  @override
  String get helpMspace => '在布局的视口中编辑模型';

  @override
  String get helpPspace => '从视口返回布局';

  @override
  String get noteNoViewport => '此布局没有可编辑的视口。请用 MVIEW 绘制一个。';

  @override
  String get freezeInViewport => '在此视口中冻结';

  @override
  String get thawInViewport => '在此视口中解冻';

  @override
  String get keywordStyle => '样式';

  @override
  String get newLayout => '新建布局';

  @override
  String get copyLayout => '复制布局';

  @override
  String get renameLayout => '重命名布局';

  @override
  String get deleteLayout => '删除布局';

  @override
  String get pageSetup => '页面设置';

  @override
  String get layoutMenu => '布局选项';

  @override
  String get layoutNameTaken => '已存在同名布局';

  @override
  String get layoutNameInvalid =>
      '名称不能超过 255 个字符，也不能包含 < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => '修订云线';

  @override
  String get commandOverkill => '删除重复对象';

  @override
  String get commandPurge => '清理';

  @override
  String get helpCloud => '围绕更改处绘制修订云线';

  @override
  String get helpOverkill => '删除重复和重叠的对象';

  @override
  String get helpPurge => '删除未使用的块、图层和样式';

  @override
  String get keywordArcLength => '弧长';

  @override
  String get keywordRectangular => '矩形';

  @override
  String get keywordPolygonal => '多边形';

  @override
  String get keywordBlocks => '块';

  @override
  String get keywordLayers => '图层';

  @override
  String get keywordLinetypes => '线型';

  @override
  String get keywordTextStyles => '文字样式';

  @override
  String get keywordDimStyles => '标注样式';

  @override
  String promptCloudArc(String length) {
    return '指定弧长 <$length>';
  }

  @override
  String get promptCloudObject => '选择要转换为云线的对象';

  @override
  String get promptPurge => '选择要删除的内容（按 Enter 结束）';

  @override
  String get noteCloudUnsupported => '该对象无法转换为云线';

  @override
  String get noteNoDuplicates => '未找到重复或重叠的对象';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return '已删除重复项：$duplicatesString，已合并到其他对象：$joinedString';
  }

  @override
  String get noteNothingUnused => '没有可删除的未使用项';

  @override
  String noteUnused(String list) {
    return '未使用：$list';
  }

  @override
  String notePurged(String list) {
    return '已删除：$list';
  }

  @override
  String get promptBlocksAlong => '是否使块沿对象旋转？<是>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已添加块：$countString';
  }

  @override
  String get commandClipViewport => '裁剪视口';

  @override
  String get helpVpclip => '将视口裁剪为其他形状';

  @override
  String get promptViewport => '选择视口';

  @override
  String get promptViewportShape => '选择闭合对象作为视口边界';

  @override
  String get noteViewportShape => '视口可以裁剪为平放在图纸上的闭合多段线、圆、椭圆或闭合样条曲线。';

  @override
  String get keywordDelete => '删除';

  @override
  String get promptLeaderStart => '指定箭头所指的点';

  @override
  String get promptLeaderNext => '指定下一点（按 Enter 输入注释）';

  @override
  String get promptLeaderText => '输入注释（按 Enter 表示无）';

  @override
  String get helpLeader => '带注释的箭头';

  @override
  String get promptPolyline2d => '选择二维多段线';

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

    return '已更改的角：$doneString，保持不变：$leftString';
  }

  @override
  String get noteChamferUnsupported => 'CHAMFER 适用于直线，以及同一条二维多段线的两个线段。';

  @override
  String get keywordArea => '面积';

  @override
  String get keywordDimensions => '尺寸';

  @override
  String promptLineWidth(String width) {
    return '指定线宽度 <$width>';
  }

  @override
  String get promptRectArea => '输入矩形的面积';

  @override
  String get promptRectWidth => '指定矩形的宽度';

  @override
  String get promptRectHeight => '指定矩形的高度';

  @override
  String get promptRectSide => '在角点的一侧单击以放置矩形';

  @override
  String get keywordTwoTangents => '两个切点和半径';

  @override
  String get keywordThreeTangents => '三个切点';

  @override
  String get promptTangentFirst => '选择与圆相切的第一个对象';

  @override
  String get promptTangentSecond => '选择与圆相切的第二个对象';

  @override
  String get promptTangentThird => '选择与圆相切的第三个对象';

  @override
  String promptTangentRadius(String radius) {
    return '指定圆的半径 <$radius>';
  }

  @override
  String get noteTangentUnsupported => '圆可以与直线、圆弧、圆和二维多段线相切。';

  @override
  String get noteNoTangentCircle => '没有这样的圆与这些对象相切。';

  @override
  String get commandExtrude => '拉伸';

  @override
  String get commandRevolve => '旋转成体';

  @override
  String get commandSweep => '扫掠';

  @override
  String get commandLoft => '放样';

  @override
  String get helpExtrude => '将轮廓向上拉伸成实体';

  @override
  String get helpRevolve => '将轮廓绕轴旋转成实体';

  @override
  String get helpSweep => '将轮廓沿路径移动成实体';

  @override
  String get helpLoft => '在上下排列的轮廓之间创建实体';

  @override
  String get keywordTaper => '锥度';

  @override
  String promptExtrudeHeight(String height) {
    return '指定拉伸高度 <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return '指定锥度角 <$angle>';
  }

  @override
  String get promptAxisStart => '指定轴的起点';

  @override
  String get promptAxisEnd => '指定轴的端点';

  @override
  String get promptAxisObject => '选择一条直线作为轴';

  @override
  String promptRevolveAngle(String angle) {
    return '指定绕轴旋转的角度 <$angle>';
  }

  @override
  String get promptSweepPath => '选择扫掠路径';

  @override
  String get notePathUnsupported => '路径可以是直线、曲线、螺旋或二维多段线。三维多段线和倾斜的直线暂不支持。';

  @override
  String get promptLoftSection => '从下到上选择闭合轮廓（完成后按 Enter）';

  @override
  String get promptLoftTip => '指定实体收尾的点';

  @override
  String promptLoftHeight(String number, String distance) {
    return '指定轮廓 $number 高出前一个轮廓的距离 <$distance>';
  }

  @override
  String get noteNeedsOutline => '需要闭合轮廓：圆、闭合多段线，或首尾相接的直线和圆弧。';

  @override
  String noteSolidFailed(String reason) {
    return '无法创建实体：$reason';
  }

  @override
  String get commandUnion => '并集';

  @override
  String get commandSubtract => '差集';

  @override
  String get commandIntersect => '交集';

  @override
  String get helpUnion => '将实体合并为一个';

  @override
  String get helpSubtract => '从其他实体中减去实体';

  @override
  String get helpIntersect => '只保留实体的公共部分';

  @override
  String get promptSolidsToCombine => '选择要组合的实体（完成后按 Enter）';

  @override
  String get promptSolidsToCutAway => '选择要减去的实体（完成后按 Enter）';

  @override
  String get noteNeedsSolids => '选择的实体不够。';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已略过：$countString。钣金件、镜像或拉伸变形的零件以及其他对象无法组合。';
  }

  @override
  String get noteSeenFromEdge => '请稍微旋转视图：当前从侧边看绘图平面';

  @override
  String get showAllLayers => '显示所有图层';

  @override
  String get hideAllLayers => '隐藏所有图层';

  @override
  String get promptPartsToCutFrom => '选择要从中减去的实体或一个钣金件（完成后按 Enter）';

  @override
  String get noteSheetAlone => '钣金件一次只能切割一个。其他零件已略过。';

  @override
  String get commandScanAlign => '对齐扫描';

  @override
  String get helpScanAlign => '将三维扫描调平、摆正并归零';

  @override
  String get promptScanLevel => '单击要调平的地面或其他表面，或按 Enter 跳过';

  @override
  String get promptScanSquare => '单击要与 X、Y 对正的墙或侧面，或按 Enter 跳过';

  @override
  String get promptScanZero => '单击要放在 X 0, Y 0 的点，或按 Enter 结束';

  @override
  String get promptScanLooking => '正在查找地面和墙…';

  @override
  String get keywordAutomatic => '自动';

  @override
  String get noteNeedsScan => '请在三维视图中单击三维扫描';

  @override
  String get noteScanNotFlat => '那里没有找到平面';

  @override
  String get noteScanNotUpright => '那是水平面。请单击直立的物体。';

  @override
  String measureGap(String length) {
    return '表面间距 $length';
  }

  @override
  String get helpMove3d => '向任意方向移动对象，包括上下';

  @override
  String get helpRotate3d => '绕通过一点的轴旋转对象';

  @override
  String get helpRotateAxis => '绕空间中的任意直线旋转对象';

  @override
  String get helpScale3d => '以空间中的一点为基准缩放对象';

  @override
  String get helpMirror3d => '以任意平面镜像对象';

  @override
  String get helpArray3d => '按行、列和层，或绕轴复制对象';

  @override
  String get promptAxisThrough => '指定轴上的一点';

  @override
  String get promptAxisCurve => '选择直线、圆或圆弧';

  @override
  String get promptAxisDirection => '指定轴的方向';

  @override
  String get promptAngleOrStart => '指定旋转角度或起点';

  @override
  String get promptPlaneFirst => '指定镜像平面上的第一点';

  @override
  String get promptPlaneSecond => '指定镜像平面上的第二点';

  @override
  String get promptPlaneThird => '指定镜像平面上的第三点';

  @override
  String get promptPlaneThrough => '指定平面上的一点';

  @override
  String get promptPlaneFacing => '指定平面所朝向的点';

  @override
  String get promptPlaneObject => '选择圆、圆弧、平面多段线或面';

  @override
  String get promptArrayType => '指定阵列类型';

  @override
  String get promptArrayLevels => '输入层数 <1>';

  @override
  String get promptArrayLevelGap => '指定层间距';

  @override
  String get promptArrayTurn => '是否旋转副本？';

  @override
  String get noteNoAxis => '该对象没有轴';

  @override
  String get noteNoPlane => '该对象不是平面的';

  @override
  String get keywordXaxis => 'X 轴';

  @override
  String get keywordYaxis => 'Y 轴';

  @override
  String get keywordZaxis => 'Z 轴';

  @override
  String get keywordFree => '自由';

  @override
  String get keywordView => '视图';

  @override
  String get keywordPolar => '环形';

  @override
  String get commandScanSlice => '剖切扫描';

  @override
  String get helpScanSlice => '将三维扫描剖切成直线、圆弧和圆';

  @override
  String get promptScanSlice => '在要剖切的高度单击扫描，或输入高度';

  @override
  String get promptScanSliceFrom => '单击竖直剖切面经过的点';

  @override
  String get promptScanSliceTo => '单击竖直剖切面的第二点';

  @override
  String get promptScanThickness => '输入所用点层的厚度，或按 Enter 自动选择';

  @override
  String get promptScanCutting => '正在查找直线和圆弧…';

  @override
  String get keywordUpright => '竖直';

  @override
  String get keywordLevel => '水平';

  @override
  String get keywordThickness => '厚度';

  @override
  String get noteScanNothingCut => '那里没有找到线条。请尝试其他高度或位置。';

  @override
  String noteScanCut(int count) {
    return '已在图层 Scan slice 上绘制 $count 个轮廓';
  }

  @override
  String get noteSheetMetalSize => '钣金零件不会缩放：请改为修改其尺寸';

  @override
  String get noteDimUnsure =>
      '无法从此视图得知这些点之间的真实尺寸，因此标注显示红色问号。请选取零件边上的点，或使用正对零件的视图。';

  @override
  String get noteDimAtAngle => '此视图是倾斜的，因此尺寸为图纸上的长度。请在模型的边上选取两个点以获得真实尺寸。';

  @override
  String get commandHelix => '螺旋';

  @override
  String get helpHelix => '绘制螺旋线,以便沿其扫掠弹簧或螺纹';

  @override
  String promptHelixTopRadius(String radius) {
    return '指定顶部半径 <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return '指定顶部直径 <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return '指定螺旋高度 <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return '指定圈数 <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return '指定每圈高度 <$pitch>';
  }

  @override
  String get noteHelixTurns => '螺旋最多可有 500 圈。';

  @override
  String get keywordTurns => '圈数';

  @override
  String get keywordPitch => '螺距';

  @override
  String get keywordLeftHand => '左旋';

  @override
  String get keywordRightHand => '右旋';

  @override
  String get noteFitsRefuse => '配合关系不允许，未移动任何对象';

  @override
  String get noteFitsShort => '配合关系使其无法完全到达该处';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '一起移动的配合零件：$countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '失去配合关系的零件：$countString';
  }

  @override
  String get commandViewportSettings => '视口设置';

  @override
  String get helpVpset => '视口的名称、比例、视图和锁定';

  @override
  String get promptViewportSetting => '要更改的内容';

  @override
  String get promptViewportName => '视口名称';

  @override
  String get promptViewportScale => '比例，例如 1:50';

  @override
  String get promptViewportView => '从哪个方向查看';

  @override
  String get noteViewportLocked => '视口已锁定。请解锁后再更改比例或视图。';

  @override
  String get keywordOn => '开';

  @override
  String get keywordUnlock => '解锁';

  @override
  String get viewCurrent => '当前三维视图';

  @override
  String get viewTop => '俯视';

  @override
  String get viewBottom => '仰视';

  @override
  String get viewFront => '主视';

  @override
  String get viewBack => '后视';

  @override
  String get viewLeft => '左视';

  @override
  String get viewRight => '右视';

  @override
  String get viewSouthwest => '西南等轴测';

  @override
  String get viewSoutheast => '东南等轴测';

  @override
  String get viewNortheast => '东北等轴测';

  @override
  String get viewNorthwest => '西北等轴测';

  @override
  String get commandViewBase => '二维视图';

  @override
  String get commandViewProj => '投影视图';

  @override
  String get commandFlatshot => '平面线条';

  @override
  String get helpViewBase => '从一侧绘制三维零件，再绘制相邻各侧';

  @override
  String get helpViewProj => '绘制二维视图的相邻各侧';

  @override
  String get helpFlatshot => '按当前所见将三维零件绘制为普通线条';

  @override
  String get promptSelectParts => '选择三维零件，或按 Enter 选择整个模型';

  @override
  String get promptViewSide => '选择观察的一侧';

  @override
  String promptViewScale(String scale) {
    return '指定视图比例，例如 1:10 <$scale>';
  }

  @override
  String get promptSelectView => '选择二维视图';

  @override
  String get promptViewPosition => '指定视图位置';

  @override
  String get promptProjectedView => '指定投影视图的位置，或按 Enter 结束';

  @override
  String get noteNoParts => '没有可绘制的三维零件';

  @override
  String get noteHiddenLinesOn => '将显示隐藏线';

  @override
  String get noteHiddenLinesOff => '不显示隐藏线';

  @override
  String get noteTangentLinesOn => '将显示相切线';

  @override
  String get noteTangentLinesOff => '不显示相切线';

  @override
  String noteNotAScale(String text) {
    return '$text 不是比例';
  }

  @override
  String get keywordOrientation => '方向';

  @override
  String get keywordHidden => '隐藏线';

  @override
  String get keywordTangent => '相切线';

  @override
  String get keywordThirdAngle => '第三角';

  @override
  String get keywordFirstAngle => '第一角';

  @override
  String get keywordSwIso => '西南等轴测';

  @override
  String get keywordSeIso => '东南等轴测';

  @override
  String get keywordNeIso => '东北等轴测';

  @override
  String get keywordNwIso => '西北等轴测';

  @override
  String get promptExtrudeFrom => '指定一点,然后指定另一端向侧面偏移多远';

  @override
  String get promptExtrudeTo => '指定另一端从该点到哪里';

  @override
  String get promptExtrudePath => '选择要沿其拉伸的倾斜直线或曲线';

  @override
  String get keywordPath => '路径';

  @override
  String get keywordSmooth => '平滑';

  @override
  String get keywordStraight => '直纹';

  @override
  String get keywordNormal => '端部垂直';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '布局中有 $count 个标注不再与模型相符，已用红色标出：请将其端点拖到正确位置。',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => '剖视图';

  @override
  String get helpViewSection => '沿二维视图上的线剖切零件';

  @override
  String get promptSectionStart => '指定剖切线的起点';

  @override
  String get promptSectionNext => '指定剖切线的下一点';

  @override
  String get promptSectionMiddle => '指定剖切在零件中部的终点';

  @override
  String get promptSectionPosition => '指定剖视图的位置';

  @override
  String get keywordFullSection => '全剖';

  @override
  String get keywordHalfSection => '半剖';

  @override
  String get keywordSteppedSection => '阶梯剖';

  @override
  String get commandScanFit => '将零件拟合到扫描';

  @override
  String get helpScanFit => '将可编辑的钣金零件拟合到其三维扫描';

  @override
  String get commandScanCompare => '将扫描与零件比较';

  @override
  String get helpScanCompare => '用颜色显示三维扫描与零件的距离';

  @override
  String get keywordRound => '取整';

  @override
  String get keywordOtherside => '另一侧';

  @override
  String promptScanFit(String size) {
    return '按 Enter 键将钣金零件拟合到扫描，尺寸取整到 $size';
  }

  @override
  String promptScanFitPick(String size) {
    return '单击要拟合钣金零件的扫描，尺寸取整到 $size';
  }

  @override
  String get promptScanFitRound => '键入尺寸取整的单位，或键入 0 保留测量值';

  @override
  String get promptScanFitThickness => '键入板厚，或按 Enter 键进行测量';

  @override
  String get promptScanFitting => '正在查找平面、折弯和孔…';

  @override
  String get promptScanComparing => '正在测量扫描到零件的距离…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return '钣金厚 $thickness（测得 $measured），折弯：$bends，孔：$holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return '钣金厚 $thickness，折弯：$bends，孔：$holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return '扫描的一半距零件不超过 $half，95% 不超过 $most';
  }

  @override
  String get noteScanUnproven => '尚未在真实扫描上得到验证。制作任何东西之前，请在实物上核对尺寸。';

  @override
  String get noteScanSideUnknown => '扫描无法显示材料在哪一侧。如果不对，请撤销并使用“另一侧”。';

  @override
  String get noteScanOtherSideOn => '材料放在扫描的另一侧';

  @override
  String get noteScanOtherSideOff => '材料放在扫描的可能一侧';

  @override
  String noteScanLeftOut(int count) {
    return '因未找到相连折弯而略去的平面块：$count';
  }

  @override
  String noteScanGaps(int count) {
    return '已填补的扫描缺口：$count。请确认其中没有孔。';
  }

  @override
  String get noteScanFewEdges => '扫描中几乎没有板的边缘，因此轮廓不太确定';

  @override
  String get noteScanOneSide => '扫描中只有板的一面，因此无法测量厚度';

  @override
  String get noteScanNoSheet => '扫描中未找到平板';

  @override
  String get noteScanNoFit => '没有与扫描相符的钣金零件';

  @override
  String get noteScanNoPart => '扫描附近没有零件';

  @override
  String get scanLegendInside => '内侧';

  @override
  String get scanLegendOutside => '外侧';

  @override
  String get scanLegendFar => '灰色表示不在零件附近';

  @override
  String get commandViewEdit => '编辑视图';

  @override
  String get helpViewEdit => '更改二维视图的线和比例';

  @override
  String get promptSelectViews => '选择二维视图';

  @override
  String get promptEditView => '选择要更改的内容，或按 Enter 键结束';

  @override
  String get noteNoViews => '这些对象中没有三维零件的二维视图';

  @override
  String get noteCenterLinesOn => '将显示中心线';

  @override
  String get noteCenterLinesOff => '将不显示中心线';

  @override
  String get keywordCenterLines => '中心线';

  @override
  String get commandFourViews => '四个视图';

  @override
  String get helpVports => '在布局上显示模型的前视、俯视、侧视和角视图';

  @override
  String promptFourViews(String projection) {
    return '四个视图的第一个角点（$projection）';
  }

  @override
  String get noteNothingToShow => '模型中没有可显示的内容，或没有放置视图的空间。';

  @override
  String get commandAlignViewport => '对齐视口';

  @override
  String get helpVpalign => '将视口显示的内容与另一视口对齐';

  @override
  String get promptAlignViewportTo => '作为对齐基准的视口';

  @override
  String get promptAlignViewport => '要对齐的视口';

  @override
  String get noteViewportsNotInLine => '这两个视图没有可对齐的共同方向。';

  @override
  String get selectLayerObjects => '选择其中的对象';

  @override
  String get zoomToLayer => '缩放到图层';

  @override
  String noteNothingOnLayer(String layer) {
    return '图层 $layer 上没有可在此显示或选择的内容。';
  }

  @override
  String get commandLayerCurrent => '将图层置为当前';

  @override
  String get commandToCurrentLayer => '移到当前图层';

  @override
  String get commandThawLayers => '解冻所有图层';

  @override
  String get commandTurnOnLayers => '打开所有图层';

  @override
  String get promptLayerObject => '选择该图层上的对象';

  @override
  String noteCurrentLayer(String name) {
    return '当前图层：$name';
  }

  @override
  String get noteCurrentLayerNotFrozen => '无法冻结当前图层';

  @override
  String get commandViewportLayers => '视口图层';

  @override
  String get helpVplayer => '仅在一个视口中隐藏图层或更改颜色';

  @override
  String get promptViewportLayers => '单击图层上的对象，或输入图层名称';

  @override
  String promptViewportLayer(String layers) {
    return '此视口中的 $layers';
  }

  @override
  String get promptLayerColor => '颜色编号（1 到 255）或 红,绿,蓝';

  @override
  String noteNoSuchLayer(String name) {
    return '没有名为 $name 的图层';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name 不是颜色';
  }

  @override
  String get keywordReset => '重置';

  @override
  String onlyInViewport(String viewport) {
    return '仅 $viewport';
  }

  @override
  String get colorInViewport => '此视口中的颜色';

  @override
  String get colorAsLayer => '与图层相同';

  @override
  String get undoRenameBlock => '重命名块';

  @override
  String get undoDeleteBlock => '删除块';

  @override
  String get selectBlockCopies => '选择其副本';

  @override
  String get zoomToBlockCopies => '缩放到其副本';

  @override
  String noteBlockNotHere(String name) {
    return '此处没有可显示或选择的块\"$name\"的副本。';
  }

  @override
  String get commandViewDetail => '局部放大图';

  @override
  String get helpViewDetail => '以更大比例绘制二维视图的一部分';

  @override
  String get promptDetailCenter => '指定局部放大区域的中心';

  @override
  String get promptDetailRadius => '指定局部放大区域的半径';

  @override
  String get promptDetailPosition => '指定局部放大图的位置';

  @override
  String get commandViewBreak => '断开视图';

  @override
  String get helpViewBreak => '省略长二维视图的中间部分';

  @override
  String get promptBreakStart => '指定断开的起点';

  @override
  String get promptBreakEnd => '指定断开的终点';

  @override
  String get noteBreakTooShort => '断开长度太短，无法省略任何内容';

  @override
  String get keywordRestoreView => '恢复';

  @override
  String get commandViewUpdate => '更新视图';

  @override
  String get helpViewUpdate => '零件更改后重新绘制二维视图';

  @override
  String get promptUpdateViews => '选择二维视图，或按 Enter 键选择全部';

  @override
  String get noteViewsUpdated => '视图已是最新';

  @override
  String get noteViewsKept => '已不存在的零件的视图保持原样，其他视图已是最新。';

  @override
  String get commandRuledShell => '直纹壳';

  @override
  String get helpRuledShell => '在两个轮廓之间折弯板材，例如风管';

  @override
  String get keywordInside => '内侧';

  @override
  String get keywordOutside => '外侧';

  @override
  String get promptRuledLower => '选择下部轮廓（闭合或开放）';

  @override
  String get promptRuledUpper => '选择上部轮廓';

  @override
  String promptRuledHeight(String distance) {
    return '指定上部轮廓高出下部轮廓的距离 <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return '指定板厚 <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return '指定内折弯半径 <$distance>';
  }

  @override
  String get noteRuledOutline => '请选择圆、圆弧或不含自由曲线的多段线。';

  @override
  String get noteRuledMixed => '两个轮廓必须都闭合或都开放。';

  @override
  String get commandXattach => '附着图形';

  @override
  String get commandXref => '外部参照';

  @override
  String get helpXref => '重新加载、拆离或绑定外部参照';

  @override
  String promptXrefPlace(String name) {
    return '指定 $name 的位置';
  }

  @override
  String get promptXrefName => '输入参照名称';

  @override
  String promptXrefAction(String name) {
    return '如何处理 $name？';
  }

  @override
  String get noteNoXrefs => '此图形未显示其他文件。';

  @override
  String noteXrefNotRead(String name) {
    return '尚未读取 $name 的文件。';
  }

  @override
  String get keywordReload => '重新加载';

  @override
  String get keywordDetach => '拆离';

  @override
  String get keywordBind => '绑定';

  @override
  String get noteSheetJoinAlone => '实体一次只能与一个钣金件合并。其他零件已忽略。';

  @override
  String get commandPull => '推拉';

  @override
  String get helpPull => '将实体的平面拉出或推入';

  @override
  String get promptPullFace => '选择实体的一个平面';

  @override
  String get promptPullDistance => '指定拉出的距离,小于零则推入';

  @override
  String get notePullFlat => '只能推拉实体的平面。';

  @override
  String get notePullSheet => '钣金件的面不能推拉。请改为修改其折边的长度。';

  @override
  String get notePullLinked => '该零件属于另一个文件。请在那里修改。';

  @override
  String get notePullNone => '该点处没有实体。';

  @override
  String get commandCutView => '剖开视图';

  @override
  String get helpCutView => '用平面剖开三维视图以查看内部';

  @override
  String get promptCutFace => '单击一个面以沿其剖开,或单击孔的内壁以从其中心剖开';

  @override
  String get promptCutAt => '单击或输入剖切位置';

  @override
  String get noteCutNothing => '三维中没有可剖开的内容。';

  @override
  String get keywordFlip => '翻转';

  @override
  String get commandShell => '抽壳';

  @override
  String get helpShell => '将实体抽空,并保留某些面敞开';

  @override
  String get promptShellFaces => '单击实体上要敞开的面';

  @override
  String promptShellWall(String thickness) {
    return '单击更多要敞开的面,或输入壁厚,小于零则壁在外侧 <$thickness>';
  }

  @override
  String get noteShellOther => '所有面必须属于同一个实体。';

  @override
  String get noteShellSheet => '钣金零件不能抽壳。';

  @override
  String get keywordClosed => '封闭';

  @override
  String get commandMaterial => '材料';

  @override
  String get helpMaterial => '指定零件的材料，用于外观和重量';

  @override
  String get promptMaterialParts => '选择零件';

  @override
  String promptMaterialNow(String material) {
    return '选择材料，当前为 $material';
  }

  @override
  String get promptMaterial => '选择材料';

  @override
  String get promptMaterialName => '输入材料名称';

  @override
  String promptMaterialDensity(String density) {
    return '输入密度，单位 g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => '选择表面光泽';

  @override
  String get noteMaterialNone => '其中没有可以指定材料的零件。';

  @override
  String get noteMaterialDensity => '密度必须大于零。';

  @override
  String noteMaterialMass(String mass) {
    return '重量：$mass kg';
  }

  @override
  String get keywordOther => '其他';

  @override
  String get keywordNone => '无';

  @override
  String get keywordFinish => '表面';

  @override
  String get materialSteel => '钢';

  @override
  String get materialStainless => '不锈钢';

  @override
  String get materialGalvanized => '镀锌钢';

  @override
  String get materialPainted => '喷漆钢';

  @override
  String get materialAluminum => '铝';

  @override
  String get materialBrass => '黄铜';

  @override
  String get materialCopper => '铜';

  @override
  String get materialPlastic => '塑料';

  @override
  String get materialRubber => '橡胶';

  @override
  String get materialWood => '木材';

  @override
  String get finishPlain => '普通';

  @override
  String get finishMatte => '哑光';

  @override
  String get finishGlossy => '光亮';

  @override
  String get finishBrushed => '拉丝';

  @override
  String get finishPolished => '抛光';

  @override
  String get commandLight => '光照';

  @override
  String get helpLight => '选择三维视图中光线的来向';

  @override
  String get promptLight => '单击光线的来向';

  @override
  String promptLightSide(String angle) {
    return '输入光线从右侧来的角度（度），左侧小于零 <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return '输入光线在平面图中的方向，从 X 轴起的度数 <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return '输入光线从上方来的角度（度） <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return '输入亮度百分比 <$percent>';
  }

  @override
  String get noteLightNoView => '请先在三维中旋转图形。';

  @override
  String get noteLightBrightness => '亮度必须在 20% 到 300% 之间。';

  @override
  String get keywordBrightness => '亮度';

  @override
  String get keywordViewer => '观察者';

  @override
  String get keywordModel => '模型';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class DartCadViewerLocalizationsZhHant extends DartCadViewerLocalizationsZh {
  DartCadViewerLocalizationsZhHant() : super('zh_Hant');

  @override
  String get cancel => '取消';

  @override
  String get create => '建立';

  @override
  String get clear => '清除';

  @override
  String get layersTitle => '圖層';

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
  String get newLayer => '新圖層';

  @override
  String get layersShowAll => '全部';

  @override
  String get layersShowNone => '無';

  @override
  String get layersFilterHint => '篩選圖層';

  @override
  String get noLayers => '沒有圖層';

  @override
  String get noLayersMatch => '沒有符合的圖層';

  @override
  String get layerNameLabel => '名稱';

  @override
  String get layerNameEmpty => '請輸入名稱';

  @override
  String get layerNameTaken => '已有同名的圖層';

  @override
  String get currentLayerTooltip => '目前圖層：新物件會放在此圖層';

  @override
  String get lockedLayerTooltip => '已鎖住：無法選取';

  @override
  String get showOnlyThisLayer => '僅顯示此圖層';

  @override
  String get makeLayerCurrent => '設為目前';

  @override
  String get lockLayer => '鎖住';

  @override
  String get unlockLayer => '解鎖';

  @override
  String get layerColor => '顏色';

  @override
  String get layerOptions => '圖層選項';

  @override
  String get undoLayerColor => '圖層顏色';

  @override
  String get undoLockLayer => '鎖住圖層';

  @override
  String get undoUnlockLayer => '解鎖圖層';

  @override
  String get freezeLayer => '凍結';

  @override
  String get thawLayer => '解凍';

  @override
  String get renameLayer => '更名';

  @override
  String get deleteLayer => '刪除';

  @override
  String get deleteLayerBlocked => '無法刪除圖層 0、目前圖層和使用中的圖層';

  @override
  String get frozenLayerTooltip => '已凍結：連同放置其上的圖塊一起隱藏';

  @override
  String get undoFreezeLayer => '凍結圖層';

  @override
  String get undoThawLayer => '解凍圖層';

  @override
  String get undoRenameLayer => '更名圖層';

  @override
  String get undoDeleteLayer => '刪除圖層';

  @override
  String get undoLayerVisibility => '圖層可見性';

  @override
  String get colorByLayer => 'ByLayer';

  @override
  String get colorByBlock => 'ByBlock';

  @override
  String get colorRed => '紅';

  @override
  String get colorYellow => '黃';

  @override
  String get colorGreen => '綠';

  @override
  String get colorCyan => '青';

  @override
  String get colorBlue => '藍';

  @override
  String get colorMagenta => '洋紅';

  @override
  String get colorWhite => '白';

  @override
  String get colorGray => '灰';

  @override
  String get colorLightGray => '淺灰';

  @override
  String get linetypeContinuous => 'Continuous';

  @override
  String get lineweightDefault => '預設';

  @override
  String get modelSpace => '模型';

  @override
  String blockSpace(String name) {
    return '圖塊：$name';
  }

  @override
  String get formatUnknown => '未知';

  @override
  String get osnapEndpoint => '端點';

  @override
  String get osnapMidpoint => '中點';

  @override
  String get osnapCenter => '中心點';

  @override
  String get osnapQuadrant => '四分點';

  @override
  String get osnapNode => '節點';

  @override
  String get osnapInsertion => '插入點';

  @override
  String get osnapIntersection => '交點';

  @override
  String get osnapPerpendicular => '垂直點';

  @override
  String get osnapNearest => '最近點';

  @override
  String polarReadout(String angle) {
    return '極座標 $angle°';
  }

  @override
  String get entityLine => '線';

  @override
  String get entityPoint => '點';

  @override
  String get entityCircle => '圓';

  @override
  String get entityArc => '弧';

  @override
  String get entityEllipse => '橢圓';

  @override
  String get entityPolyline => '聚合線';

  @override
  String get entity3dPolyline => '3D 聚合線';

  @override
  String get entitySolid => '2D 實面';

  @override
  String get entity3dFace => '3D 面';

  @override
  String get entitySpline => '雲形線';

  @override
  String get entityText => '文字';

  @override
  String get entityMText => '多行文字';

  @override
  String get entityDimension => '標註';

  @override
  String get entityBlockReference => '圖塊參考';

  @override
  String get entityViewport => '視埠';

  @override
  String get entityHatch => '填充線';

  @override
  String get entityLeader => '引線';

  @override
  String get entityImage => '影像';

  @override
  String get entityWipeout => '遮蔽';

  @override
  String get entityMultiline => '複線';

  @override
  String get entityConstructionLine => '建構線';

  @override
  String get entityRay => '射線';

  @override
  String get entityTolerance => '公差';

  @override
  String get entityAttributeDefinition => '屬性定義';

  @override
  String get commandLine => '線';

  @override
  String get commandPolyline => '聚合線';

  @override
  String get commandCircle => '圓';

  @override
  String get commandArc => '弧';

  @override
  String get commandRectangle => '矩形';

  @override
  String get commandText => '文字';

  @override
  String get commandAttribute => '屬性';

  @override
  String get commandBlock => '圖塊';

  @override
  String get commandInsert => '插入圖塊';

  @override
  String get commandEditBlock => '編輯圖塊';

  @override
  String get commandUpdateAttributes => '更新屬性';

  @override
  String get commandPoint => '點';

  @override
  String get commandPolygon => '多邊形';

  @override
  String get commandDimension => '標註';

  @override
  String get commandHatch => '填充線';

  @override
  String get commandMove => '移動';

  @override
  String get commandCut => '剪下';

  @override
  String get commandCopyBase => '與基準點一起複製';

  @override
  String get commandPaste => '貼上';

  @override
  String get commandPasteOriginal => '貼到原始座標';

  @override
  String get keywordOriginal => '原始位置';

  @override
  String get noteClipboardEmpty => '尚未複製任何內容';

  @override
  String get helpCopyclip => '將物件複製到剪貼簿';

  @override
  String get helpCutclip => '將物件移到剪貼簿';

  @override
  String get helpCopybase => '以基準點將物件複製到剪貼簿';

  @override
  String get helpPasteclip => '在指標處貼上複製的內容';

  @override
  String get helpPasteorig => '在原始位置貼上複製的內容';

  @override
  String get commandCopy => '複製';

  @override
  String get commandRotate => '旋轉';

  @override
  String get commandScale => '比例';

  @override
  String get commandMirror => '鏡射';

  @override
  String get commandOffset => '偏移';

  @override
  String get commandStretch => '拉伸';

  @override
  String get commandTrim => '修剪';

  @override
  String get commandExtend => '延伸';

  @override
  String get commandFillet => '圓角';

  @override
  String get commandChamfer => '倒角';

  @override
  String get commandBreak => '切斷';

  @override
  String get commandArray => '陣列';

  @override
  String get commandJoin => '接合';

  @override
  String get commandExplode => '分解';

  @override
  String get commandMatchProperties => '複製性質';

  @override
  String get commandErase => '刪除';

  @override
  String get helpLine => '繪製線段';

  @override
  String get helpPline => '繪製聚合線';

  @override
  String get helpCircle => '以中心點和半徑畫圓';

  @override
  String get helpArc => '通過三點的弧';

  @override
  String get helpRectang => '以兩個角點畫矩形';

  @override
  String get helpEllipse => '透過軸繪製橢圓';

  @override
  String get helpPolygon => '透過中心或邊繪製正多邊形';

  @override
  String get helpText => '單行文字';

  @override
  String get helpMtext => '在框內自動換行的多行文字';

  @override
  String get helpPoint => '點';

  @override
  String get helpAttdef => '在每個圖塊參考中都有各自值的文字';

  @override
  String get helpBlock => '將物件製作成可重複插入的圖塊';

  @override
  String get helpInsert => '插入圖塊';

  @override
  String get helpBedit => '在所有放置處變更圖塊';

  @override
  String get helpBclose => '離開正在編輯的圖塊';

  @override
  String get helpAttsync => '使已放置的圖塊具有其圖塊目前的屬性';

  @override
  String get helpDimlinear => '水平或垂直標註';

  @override
  String get helpDimaligned => '對齊兩點的標註';

  @override
  String get helpHatch => '填滿區域或封閉物件';

  @override
  String get helpStretch => '拉伸框選窗內的點';

  @override
  String get helpMatchprop => '將一個物件的性質複製到其他物件';

  @override
  String get helpJoin => '接合相連的線、弧和聚合線';

  @override
  String get helpMove => '移動物件';

  @override
  String get helpCopy => '複製物件';

  @override
  String get helpRotate => '旋轉物件';

  @override
  String get helpScale => '調整物件比例';

  @override
  String get helpMirror => '鏡射物件';

  @override
  String get helpOffset => '偏移線、圓、弧和聚合線';

  @override
  String get helpTrim => '在交點處修剪物件';

  @override
  String get helpExtend => '將線、弧和聚合線延伸到最近的邊界';

  @override
  String get helpFillet => '將線、弧、圓或聚合線線段之間的角變為圓角或尖角';

  @override
  String get helpChamfer => '將兩條線之間的角變為斜角';

  @override
  String get helpBreak => '移除物件的一部分或將其分割';

  @override
  String get helpExplode => '將圖塊和聚合線分解成組成部分';

  @override
  String get helpArray => '以列和欄複製物件';

  @override
  String get helpArraypolar => '繞中心複製物件';

  @override
  String get helpErase => '刪除物件';

  @override
  String get helpUndo => '復原上次變更';

  @override
  String get helpRedo => '重做';

  @override
  String get helpZoom => '實際範圍或視窗縮放';

  @override
  String get helpDist => '量測距離';

  @override
  String get promptFirstPoint => '指定第一點';

  @override
  String get promptNextPoint => '指定下一點';

  @override
  String get promptStartPoint => '指定起點';

  @override
  String get promptCenterPoint => '指定中心點';

  @override
  String get promptRadius => '指定半徑（輸入值或點選一點）';

  @override
  String get promptArcStart => '指定弧的起點';

  @override
  String get promptArcSecond => '指定弧的第二點';

  @override
  String get promptArcEnd => '指定弧的終點';

  @override
  String get promptFirstCorner => '指定第一角點';

  @override
  String get promptOtherCorner => '指定另一角點（或 @寬度,高度）';

  @override
  String get promptEllipseAxisStart => '指定軸的端點';

  @override
  String get promptEllipseAxisEnd => '指定軸的另一端點';

  @override
  String get promptEllipseCenter => '指定橢圓的中心';

  @override
  String get promptEllipseOther => '指定到另一軸的距離';

  @override
  String promptPolygonSides(String count) {
    return '輸入邊數 <$count>';
  }

  @override
  String get promptPolygonCenter => '指定多邊形的中心';

  @override
  String get promptPolygonFit => '內接於圓還是外切於圓？<內接於圓>';

  @override
  String get promptPolygonEdgeStart => '指定邊的第一個端點';

  @override
  String get promptPolygonEdgeEnd => '指定邊的第二個端點';

  @override
  String get promptPoint => '指定點';

  @override
  String get promptTextStart => '指定文字的起點';

  @override
  String promptTextHeight(String height) {
    return '指定高度 <$height>';
  }

  @override
  String get promptTextRotation => '指定文字的旋轉角度 <0>';

  @override
  String promptTextStyle(String name) {
    return '輸入文字型式名稱 <$name>';
  }

  @override
  String noteNoTextStyle(String name) {
    return '沒有名為 $name 的文字型式';
  }

  @override
  String get promptEnterText => '輸入文字';

  @override
  String get promptAttributeTag => '輸入屬性標籤（名稱，不含空格）';

  @override
  String get promptAttributeQuestion => '輸入插入圖塊時的提問，無提問則按 Enter';

  @override
  String get promptAttributeDefault => '輸入預設值，無預設值則按 Enter';

  @override
  String get promptBlockName => '輸入圖塊的名稱';

  @override
  String promptRedefineBlock(String name) {
    return '圖塊「$name」已存在。是否全部取代？<否>';
  }

  @override
  String get promptInsertName => '輸入要插入的圖塊名稱';

  @override
  String get promptEditBlock => '輸入要編輯的圖塊名稱';

  @override
  String get promptSyncBlock => '輸入要更新其參考的圖塊名稱';

  @override
  String get promptInsertionPoint => '指定插入點';

  @override
  String get promptMtextCorner => '指定對角點（或輸入寬度）';

  @override
  String get promptMtextNext => '輸入下一行（按 Enter 結束）';

  @override
  String get promptSelectObjects => '選取物件';

  @override
  String get promptBasePoint => '指定基準點';

  @override
  String get promptSecondPoint => '指定第二點';

  @override
  String get promptSecondPointOrEnter => '指定第二點（按 Enter 結束）';

  @override
  String get promptRotationAngle => '指定旋轉角度';

  @override
  String get promptScaleFactor => '指定比例係數';

  @override
  String get promptMirrorFirst => '指定鏡射線的第一點';

  @override
  String get promptMirrorSecond => '指定鏡射線的第二點';

  @override
  String get promptEraseSource => '是否刪除來源物件？<否>';

  @override
  String get promptOffsetDistance => '指定偏移距離';

  @override
  String promptOffsetDistanceDefault(String distance) {
    return '指定偏移距離 <$distance>';
  }

  @override
  String get promptOffsetSelect => '選取要偏移的物件（按 Enter 結束）';

  @override
  String get promptOffsetSide => '指定要偏移那一側上的點';

  @override
  String get promptTrimSelect => '選取要修剪的物件（按 Enter 結束）';

  @override
  String get promptExtendSelect => '選取要延伸的物件（按 Enter 結束）';

  @override
  String promptFilletRadius(String radius) {
    return '指定圓角半徑 <$radius>';
  }

  @override
  String promptFilletFirst(String radius) {
    return '選取第一個物件（半徑 $radius）';
  }

  @override
  String get promptFilletSecond => '選取第二個物件';

  @override
  String get promptChamferSecond => '選取第二條線';

  @override
  String promptChamferDistance1(String distance) {
    return '指定第一個倒角距離 <$distance>';
  }

  @override
  String promptChamferDistance2(String distance) {
    return '指定第二個倒角距離 <$distance>';
  }

  @override
  String promptChamferFirst(String first, String second) {
    return '選取第一條線（距離 $first、$second）';
  }

  @override
  String get promptBreakSelect => '選取要切斷的物件';

  @override
  String get promptBreakFirst => '指定第一個切斷點';

  @override
  String get promptBreakSecond => '指定第二個切斷點（@ 表示無間隙分割）';

  @override
  String get promptArrayRows => '輸入列數 <1>';

  @override
  String get promptArrayColumns => '輸入欄數 <4>';

  @override
  String get promptArrayRowGap => '指定列之間的距離';

  @override
  String get promptArrayColumnGap => '指定欄之間的距離';

  @override
  String get promptPolarCenter => '指定陣列的中心點';

  @override
  String get promptPolarCount => '輸入項目數 <6>';

  @override
  String get promptPolarAngle => '指定要填滿的角度 <360>';

  @override
  String get promptDimFirst => '指定第一條延伸線原點';

  @override
  String get promptDimSecond => '指定第二條延伸線原點';

  @override
  String get promptDimLocation => '指定標註線位置';

  @override
  String promptHatchPick(String pattern) {
    return '在要填滿的區域內按一下 ($pattern)';
  }

  @override
  String promptHatchSelect(String pattern) {
    return '選取封閉邊界，按 Enter 填充（$pattern）';
  }

  @override
  String get promptStretchFirst => '指定框選窗的第一角點';

  @override
  String get promptStretchOpposite => '指定對角點';

  @override
  String get promptMatchSource => '選取來源物件';

  @override
  String get promptMatchDestination => '選取目標物件（按 Enter 結束）';

  @override
  String get keywordClose => '關閉';

  @override
  String get keywordUndo => '退回';

  @override
  String get keywordYes => '是';

  @override
  String get keywordNo => '否';

  @override
  String get keywordRadius => '半徑';

  @override
  String get keywordCenter => '中心';

  @override
  String get keywordEdge => '邊';

  @override
  String get keywordInscribed => '內接於圓';

  @override
  String get keywordCircumscribed => '外切於圓';

  @override
  String get keywordHeight => '高度';

  @override
  String get keywordDistance => '距離';

  @override
  String get keywordFirst => '第一點';

  @override
  String get keywordSolid => '實體';

  @override
  String get keywordLines => '線';

  @override
  String get keywordCross => '交叉';

  @override
  String get noteOffsetNothing => '偏移該距離後物件已不存在。';

  @override
  String get noteNoBoundary => '該方向沒有邊界。';

  @override
  String get noteNoCuttingEdge => '物件未與切割邊相交。';

  @override
  String get noteFilletUnsupported => 'FILLET 適用於線、弧、圓和 2D 聚合線。';

  @override
  String get noteFilletFailed => '該半徑的圓角在此處放不下。';

  @override
  String get noteChamferFailed => '線是平行的，或對這些距離而言太短。';

  @override
  String get noteBreakUnsupported => 'BREAK 適用於線、弧、圓、橢圓和聚合線。';

  @override
  String get noteBreakFailed => '這兩點之間沒有可切斷的部分。';

  @override
  String get noteNothingExplodes => '選集中沒有可分解的物件。';

  @override
  String noteNotExploded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $countString 個物件無法分解。',
    );
    return '$_temp0';
  }

  @override
  String get noteHatchNeedsClosed => '所選物件未圍成封閉區域。';

  @override
  String get noteHatchNoArea => '該點周圍沒有封閉區域。';

  @override
  String noteHatchGap(int count, String size, String point) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '邊界有 $countString 處缺口，最寬 $size，位於 $point。',
    );
    return '$_temp0';
  }

  @override
  String get noteNothingJoins => '選集中沒有首尾相連的物件。';

  @override
  String noteJoined(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已將 $countString 個物件接合為一條聚合線。',
    );
    return '$_temp0';
  }

  @override
  String get noteBlockName => '該名稱不能用作圖塊名稱。';

  @override
  String noteBlockInItself(String name) {
    return '圖塊「$name」不能包含自身。';
  }

  @override
  String get noteNoBlocks => '此圖面中沒有圖塊。請用 BLOCK 建立。';

  @override
  String noteNoSuchBlock(String name) {
    return '沒有名為「$name」的圖塊。';
  }

  @override
  String noteAttributesUpdated(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已更新 $countString 個圖塊參考。',
      zero: '沒有可更新的內容。',
    );
    return '$_temp0';
  }

  @override
  String historyCommand(String name) {
    return '指令: $name';
  }

  @override
  String get historyCancel => '*取消*';

  @override
  String historyUndid(String label) {
    return '已復原 $label';
  }

  @override
  String historyUnknownCommand(String name) {
    return '未知的指令「$name」。';
  }

  @override
  String historyInvalidInput(String input) {
    return '無效的輸入「$input」。';
  }

  @override
  String get undoEdit => '編輯';

  @override
  String get undoAdd => '加入';

  @override
  String get undoProperties => '性質';

  @override
  String get undoGripEdit => '掣點編輯';

  @override
  String get promptAreaObject => '選取封閉物件';

  @override
  String get keywordObject => '物件';

  @override
  String noteArea(String area, String perimeter) {
    return '面積 $area，周長 $perimeter';
  }

  @override
  String noteAreaTotal(String area) {
    return '總面積 $area';
  }

  @override
  String get noteAreaNotClosed => '此物件未封閉，因此沒有面積。';

  @override
  String get helpArea => '測量面積和周長';

  @override
  String get helpFind => '在圖面中尋找文字';

  @override
  String get findHint => '尋找文字';

  @override
  String get findNoMatches => '沒有相符項目';

  @override
  String get findPrevious => '上一個相符項目 (Shift+Enter)';

  @override
  String get findNext => '下一個相符項目 (Enter)';

  @override
  String get findClose => '關閉 (Esc)';

  @override
  String get keywordAngle => '角度';

  @override
  String get keywordDiameter => '直徑';

  @override
  String get keywordDirection => '方向';

  @override
  String get keywordHalfwidth => '半寬';

  @override
  String get keywordLength => '長度';

  @override
  String get keywordPoints => '點';

  @override
  String get keywordReference => '參考';

  @override
  String get keywordSecond => '第二點';

  @override
  String get keywordWidth => '寬度';

  @override
  String get promptCircleFirst => '指定圓上的第一點';

  @override
  String get promptCircleSecond => '指定圓上的第二點';

  @override
  String get promptCircleThird => '指定圓上的第三點';

  @override
  String get promptDiameter => '指定直徑（輸入值或點選一點）';

  @override
  String get promptDiameterFirst => '指定直徑的第一個端點';

  @override
  String get promptDiameterSecond => '指定直徑的第二個端點';

  @override
  String promptWidthStart(String width) {
    return '指定起始寬度 <$width>';
  }

  @override
  String promptWidthEnd(String width) {
    return '指定結束寬度 <$width>';
  }

  @override
  String promptHalfwidthStart(String width) {
    return '指定起始半寬 <$width>';
  }

  @override
  String promptHalfwidthEnd(String width) {
    return '指定結束半寬 <$width>';
  }

  @override
  String get promptSegmentLength => '指定線段長度';

  @override
  String get promptArcAngle => '指定夾角';

  @override
  String get promptArcRadius => '指定弧的半徑';

  @override
  String get promptArcDirection => '指定弧的起始方向';

  @override
  String get promptChordLength => '指定弦長';

  @override
  String get promptChordDirection => '指定弦方向';

  @override
  String get promptReferenceAngle => '指定參考角度 <0>';

  @override
  String get promptReferenceLength => '指定參考長度 <1>';

  @override
  String get promptNewAngle => '指定新角度';

  @override
  String get promptNewLength => '指定新長度';

  @override
  String notePolylineWidth(String width) {
    return '目前的線寬為 $width';
  }

  @override
  String get keywordAll => '全部';

  @override
  String get keywordLast => '最後';

  @override
  String get keywordPrevious => '前次';

  @override
  String get keywordExtents => '實際範圍';

  @override
  String get promptZoom => '拖曳出方框，或輸入比例，例如 2x';

  @override
  String get keywordFence => '籬選';

  @override
  String get keywordBase => '基準點';

  @override
  String get keywordExit => '結束';

  @override
  String get promptStretchPoint => '指定拉伸點';

  @override
  String get promptRemoveObjects => '選取要從選集移除的物件';

  @override
  String get commandLengthen => '調整長度';

  @override
  String get commandDivide => '等分';

  @override
  String get commandMeasure => '等距';

  @override
  String get commandAlign => '對齊';

  @override
  String get helpLengthen => '變更線、弧和聚合線的長度';

  @override
  String get helpDivide => '在物件的等分處放置點';

  @override
  String get helpMeasure => '沿物件以相等距離放置點';

  @override
  String get helpAlign => '移動並旋轉物件使其與點對齊';

  @override
  String get keywordDelta => '差值';

  @override
  String get keywordDynamic => '動態';

  @override
  String get keywordPercent => '百分比';

  @override
  String get keywordTotal => '總計';

  @override
  String get promptLengthenFirst => '選擇變更長度的方式，或選取物件查看長度';

  @override
  String get promptLengthenSelect => '選取要變更的物件（按 Enter 結束）';

  @override
  String get promptLengthenEnd => '指定新端點';

  @override
  String get promptLengthenDelta => '輸入長度差值';

  @override
  String get promptLengthenDeltaAngle => '輸入角度差值';

  @override
  String get promptLengthenPercent => '輸入目前長度的百分比';

  @override
  String get promptLengthenTotal => '輸入總長度';

  @override
  String get promptLengthenTotalAngle => '輸入總角度';

  @override
  String noteLength(String length) {
    return '長度 $length';
  }

  @override
  String noteArcLength(String length, String angle) {
    return '長度 $length，夾角 $angle';
  }

  @override
  String get noteLengthenFailed => '物件無法達到該長度';

  @override
  String get noteLengthenUnsupported => '只能調整線、弧和開放聚合線的長度';

  @override
  String get noteLengthenArcsOnly => '只有弧可以依角度調整長度';

  @override
  String get promptDivideSelect => '選取要等分的物件';

  @override
  String get promptDivideCount => '輸入分段數目';

  @override
  String get promptMeasureSelect => '選取要等距的物件';

  @override
  String get promptMeasureStep => '輸入分段長度';

  @override
  String get noteDivideUnsupported => '無法沿該物件放置點';

  @override
  String notePointsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已加入的點：$countString';
  }

  @override
  String get promptAlignFrom1 => '指定第一個來源點';

  @override
  String get promptAlignTo1 => '指定第一個目標點';

  @override
  String get promptAlignFrom2 => '指定第二個來源點（按 Enter 僅移動）';

  @override
  String get promptAlignTo2 => '指定第二個目標點';

  @override
  String get promptAlignFrom3 => '指定第三個來源點（按 Enter 繼續）';

  @override
  String get promptAlignTo3 => '指定第三個目標點';

  @override
  String get promptAlignScale => '是否依對齊點縮放物件？<否>';

  @override
  String get helpMview => '在配置的視埠中顯示模型';

  @override
  String get keywordFit => '佈滿';

  @override
  String get noteViewportOnLayout => '視埠只能放在配置上。請先開啟一個配置。';

  @override
  String get commandSelectSimilar => '選取類似物件';

  @override
  String get commandIsolateObjects => '隔離物件';

  @override
  String get commandHideObjects => '隱藏物件';

  @override
  String get commandShowHidden => '顯示隱藏的物件';

  @override
  String get helpSelectSimilar => '選取與所選物件類似的物件';

  @override
  String get helpIsolateObjects => '隱藏所選物件以外的所有物件';

  @override
  String get helpLayiso => '僅顯示所選物件的圖層';

  @override
  String get helpLayuniso => '恢復被 LAYISO 隱藏或鎖定的圖層';

  @override
  String get helpLayoff => '關閉所選物件的圖層';

  @override
  String get keywordSettings => '設定';

  @override
  String get keywordOff => '關閉';

  @override
  String promptSimilarBy(String properties) {
    return '類型相同且：$properties';
  }

  @override
  String get promptLayisoOthers => '其他圖層';

  @override
  String get noteNothingHidden => '沒有隱藏的物件';

  @override
  String get noteNoIsolatedLayers => '沒有可恢復的圖層';

  @override
  String get keywordLayer => '圖層';

  @override
  String get keywordColor => '顏色';

  @override
  String get keywordLinetype => '線型';

  @override
  String get keywordLineweight => '線粗';

  @override
  String get keywordName => '名稱';

  @override
  String get keywordLock => '鎖住';

  @override
  String get commandDonut => '環';

  @override
  String get helpSpline => '通過點的平滑曲線';

  @override
  String get helpXline => '沒有端點的建構線';

  @override
  String get helpRay => '從一點開始且沒有終點的線';

  @override
  String get helpDonut => '填滿的環或圓盤';

  @override
  String get helpList => '顯示物件的圖層、位置和大小';

  @override
  String get helpId => '顯示點的座標';

  @override
  String get helpCal => '計算算式';

  @override
  String get promptExpression => '輸入算式';

  @override
  String get keywordHorizontal => '水平';

  @override
  String get keywordVertical => '垂直';

  @override
  String get keywordBisect => '二等分';

  @override
  String get keywordThrough => '通過';

  @override
  String get keywordMethod => '方法';

  @override
  String get keywordFitPoints => '擬合';

  @override
  String get keywordControl => '控制點';

  @override
  String get promptThroughPoint => '指定通過點';

  @override
  String get promptXlineAngle => '輸入線的角度 <0>';

  @override
  String get promptSelectLine => '選取一條直線';

  @override
  String get promptAngleVertex => '指定角的頂點';

  @override
  String get promptAngleStart => '指定角的起點';

  @override
  String get promptAngleEnd => '指定角的端點';

  @override
  String get promptOffsetOrThrough => '指定偏移距離 <通過>';

  @override
  String get noteNotALine => '該物件不是直線';

  @override
  String get promptSplineMethod => '通過擬合點繪製還是以控制點繪製？';

  @override
  String get promptFirstControlPoint => '指定第一個控制點';

  @override
  String get promptNextControlPoint => '指定下一個控制點';

  @override
  String get promptStartTangent => '指定起點切向（按 Enter 使用自然端點）';

  @override
  String get promptEndTangent => '指定端點切向（按 Enter 使用自然端點）';

  @override
  String promptDonutInner(String diameter) {
    return '指定環的內徑 <$diameter>';
  }

  @override
  String promptDonutOuter(String diameter) {
    return '指定環的外徑 <$diameter>';
  }

  @override
  String get promptDonutCenter => '指定環的中心點（按 Enter 結束）';

  @override
  String noteListTotal(int count, String length) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '物件：$countString，總長度 $length';
  }

  @override
  String get helpDimradius => '圓或弧的半徑';

  @override
  String get helpDimdiameter => '圓或弧的直徑';

  @override
  String get helpDimangular => '線之間、弧或頂點處的角度';

  @override
  String get helpDimordinate => '點的 X 或 Y 座標';

  @override
  String get helpDimcontinue => '從上一個標註開始的連續標註';

  @override
  String get helpDimbaseline => '與上一個標註同起點的標註';

  @override
  String get keywordAligned => '對齊';

  @override
  String get keywordAngular => '角度標註';

  @override
  String get keywordOrdinate => '座標';

  @override
  String get keywordContinue => '連續';

  @override
  String get keywordBaseline => '基線';

  @override
  String get keywordSelect => '選取';

  @override
  String get keywordXdatum => 'X 座標';

  @override
  String get keywordYdatum => 'Y 座標';

  @override
  String get promptDimArc => '選取弧或圓';

  @override
  String get promptDimAngle => '選取弧、圓或線（按 Enter 指定頂點）';

  @override
  String get promptDimSecondLine => '選取第二條線';

  @override
  String get promptDimVertex => '指定角的頂點';

  @override
  String get promptDimAngleFirst => '指定角的第一個端點';

  @override
  String get promptDimAngleSecond => '指定角的第二個端點';

  @override
  String get promptDimArcLocation => '指定標註弧線位置';

  @override
  String get promptDimFeature => '指定要測量的點';

  @override
  String get promptDimLeaderEnd => '指定引線端點';

  @override
  String get promptDimSelect => '在要使用的一端附近選取要繼續的標註';

  @override
  String get noteDimArc => '請選取弧或圓。';

  @override
  String get noteDimAngle => '請選取弧、圓或線。';

  @override
  String get noteDimLine => '請選取線。';

  @override
  String get noteDimParallel => '這些線平行，之間沒有角度。';

  @override
  String get noteDimNone => '還沒有可以繼續的標註。';

  @override
  String get noteDimContinue => '半徑標註和直徑標註無法繼續。';

  @override
  String get commandPedit => '編輯聚合線';

  @override
  String get helpPedit => '編輯聚合線：接合、寬度、頂點、曲線';

  @override
  String get keywordOpen => '打開';

  @override
  String get keywordDecurve => '拉直';

  @override
  String get keywordReverse => '反轉';

  @override
  String get keywordAddVertex => '加入頂點';

  @override
  String get keywordRemoveVertex => '移除頂點';

  @override
  String get keywordMultiple => '多條';

  @override
  String get promptPedit => '選取聚合線、直線或弧';

  @override
  String get promptPeditOption => '選擇要變更的內容（按 Enter 結束）';

  @override
  String get promptPeditWidth => '指定所有線段的新寬度';

  @override
  String get promptAddVertex => '在聚合線上按一下要加入頂點的位置（完成後按 Enter）';

  @override
  String get promptPlaceVertex => '指定新頂點的位置';

  @override
  String get promptRemoveVertex => '按一下要移除的頂點（完成後按 Enter）';

  @override
  String get notePeditUnsupported => '只有聚合線、直線和弧可以這樣編輯';

  @override
  String get notePeditNoCurve => '曲線至少需要三個點';

  @override
  String get noteVertexNeeded => '聚合線需要保留其餘頂點';

  @override
  String get osnapTangent => '切點';

  @override
  String get osnapNone => '無';

  @override
  String noteNoSnap(String snap) {
    return '此處找不到：$snap';
  }

  @override
  String get noteHeightIgnored => '已忽略 Z 值';

  @override
  String get helpMspace => '在配置的視埠中編輯模型';

  @override
  String get helpPspace => '從視埠返回配置';

  @override
  String get noteNoViewport => '此配置沒有可編輯的視埠。請用 MVIEW 繪製一個。';

  @override
  String get freezeInViewport => '在此視埠中凍結';

  @override
  String get thawInViewport => '在此視埠中解凍';

  @override
  String get keywordStyle => '型式';

  @override
  String get newLayout => '新增配置';

  @override
  String get copyLayout => '複製配置';

  @override
  String get renameLayout => '重新命名配置';

  @override
  String get deleteLayout => '刪除配置';

  @override
  String get pageSetup => '頁面設定';

  @override
  String get layoutMenu => '配置選項';

  @override
  String get layoutNameTaken => '已有同名的配置';

  @override
  String get layoutNameInvalid =>
      '名稱不能超過 255 個字元，也不能包含 < > / \\ \" : ; ? * | , = `';

  @override
  String get commandCloud => '修訂雲形';

  @override
  String get commandOverkill => '刪除重複物件';

  @override
  String get commandPurge => '清除';

  @override
  String get helpCloud => '圍繞變更處繪製修訂雲形';

  @override
  String get helpOverkill => '刪除重複和重疊的物件';

  @override
  String get helpPurge => '刪除未使用的圖塊、圖層和型式';

  @override
  String get keywordArcLength => '弧長';

  @override
  String get keywordRectangular => '矩形';

  @override
  String get keywordPolygonal => '多邊形';

  @override
  String get keywordBlocks => '圖塊';

  @override
  String get keywordLayers => '圖層';

  @override
  String get keywordLinetypes => '線型';

  @override
  String get keywordTextStyles => '文字型式';

  @override
  String get keywordDimStyles => '標註型式';

  @override
  String promptCloudArc(String length) {
    return '指定弧長 <$length>';
  }

  @override
  String get promptCloudObject => '選取要轉換為雲形的物件';

  @override
  String get promptPurge => '選擇要刪除的內容（按 Enter 結束）';

  @override
  String get noteCloudUnsupported => '該物件無法轉換為雲形';

  @override
  String get noteNoDuplicates => '找不到重複或重疊的物件';

  @override
  String noteOverkill(int duplicates, int joined) {
    final intl.NumberFormat duplicatesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String duplicatesString = duplicatesNumberFormat.format(duplicates);
    final intl.NumberFormat joinedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String joinedString = joinedNumberFormat.format(joined);

    return '已刪除重複項：$duplicatesString，已合併到其他物件：$joinedString';
  }

  @override
  String get noteNothingUnused => '沒有可刪除的未使用項目';

  @override
  String noteUnused(String list) {
    return '未使用：$list';
  }

  @override
  String notePurged(String list) {
    return '已刪除：$list';
  }

  @override
  String get promptBlocksAlong => '是否讓圖塊沿物件旋轉？<是>';

  @override
  String noteBlocksAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已加入圖塊：$countString';
  }

  @override
  String get commandClipViewport => '裁剪視埠';

  @override
  String get helpVpclip => '將視埠裁剪為其他形狀';

  @override
  String get promptViewport => '選取視埠';

  @override
  String get promptViewportShape => '選取封閉物件作為視埠邊界';

  @override
  String get noteViewportShape => '視埠可以裁剪為平放在圖紙上的封閉聚合線、圓、橢圓或封閉雲形線。';

  @override
  String get keywordDelete => '刪除';

  @override
  String get promptLeaderStart => '指定箭頭所指的點';

  @override
  String get promptLeaderNext => '指定下一點（按 Enter 輸入註解）';

  @override
  String get promptLeaderText => '輸入註解（按 Enter 表示無）';

  @override
  String get helpLeader => '帶註解的箭頭';

  @override
  String get promptPolyline2d => '選取 2D 聚合線';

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

    return '已變更的角：$doneString，維持不變：$leftString';
  }

  @override
  String get noteChamferUnsupported => 'CHAMFER 適用於線，以及同一條 2D 聚合線的兩個線段。';

  @override
  String get keywordArea => '面積';

  @override
  String get keywordDimensions => '尺寸';

  @override
  String promptLineWidth(String width) {
    return '指定線條寬度 <$width>';
  }

  @override
  String get promptRectArea => '輸入矩形的面積';

  @override
  String get promptRectWidth => '指定矩形的寬度';

  @override
  String get promptRectHeight => '指定矩形的高度';

  @override
  String get promptRectSide => '在角點的一側按一下以放置矩形';

  @override
  String get keywordTwoTangents => '兩個切點和半徑';

  @override
  String get keywordThreeTangents => '三個切點';

  @override
  String get promptTangentFirst => '選取與圓相切的第一個物件';

  @override
  String get promptTangentSecond => '選取與圓相切的第二個物件';

  @override
  String get promptTangentThird => '選取與圓相切的第三個物件';

  @override
  String promptTangentRadius(String radius) {
    return '指定圓的半徑 <$radius>';
  }

  @override
  String get noteTangentUnsupported => '圓可以與線、弧、圓和 2D 聚合線相切。';

  @override
  String get noteNoTangentCircle => '沒有這樣的圓與這些物件相切。';

  @override
  String get commandExtrude => '擠出';

  @override
  String get commandRevolve => '迴轉';

  @override
  String get commandSweep => '掃掠';

  @override
  String get commandLoft => '斷面混成';

  @override
  String get helpExtrude => '將輪廓向上擠出成實體';

  @override
  String get helpRevolve => '將輪廓繞軸迴轉成實體';

  @override
  String get helpSweep => '將輪廓沿路徑移動成實體';

  @override
  String get helpLoft => '在上下排列的輪廓之間建立實體';

  @override
  String get keywordTaper => '錐度';

  @override
  String promptExtrudeHeight(String height) {
    return '指定擠出高度 <$height>';
  }

  @override
  String promptTaperAngle(String angle) {
    return '指定錐度角 <$angle>';
  }

  @override
  String get promptAxisStart => '指定軸的起點';

  @override
  String get promptAxisEnd => '指定軸的終點';

  @override
  String get promptAxisObject => '選取一條線作為軸';

  @override
  String promptRevolveAngle(String angle) {
    return '指定繞軸迴轉的角度 <$angle>';
  }

  @override
  String get promptSweepPath => '選取掃掠路徑';

  @override
  String get notePathUnsupported => '路徑可以是線、曲線、螺旋或 2D 聚合線。3D 聚合線和傾斜的線尚不支援。';

  @override
  String get promptLoftSection => '由下往上選取封閉輪廓（完成後按 Enter）';

  @override
  String get promptLoftTip => '指定實體收尾的點';

  @override
  String promptLoftHeight(String number, String distance) {
    return '指定輪廓 $number 高出前一個輪廓的距離 <$distance>';
  }

  @override
  String get noteNeedsOutline => '需要封閉輪廓：圓、封閉聚合線，或首尾相接的線和弧。';

  @override
  String noteSolidFailed(String reason) {
    return '無法建立實體：$reason';
  }

  @override
  String get commandUnion => '聯集';

  @override
  String get commandSubtract => '差集';

  @override
  String get commandIntersect => '交集';

  @override
  String get helpUnion => '將實體合併為一個';

  @override
  String get helpSubtract => '從其他實體中減去實體';

  @override
  String get helpIntersect => '只保留實體的共同部分';

  @override
  String get promptSolidsToCombine => '選取要組合的實體（完成後按 Enter）';

  @override
  String get promptSolidsToCutAway => '選取要減去的實體（完成後按 Enter）';

  @override
  String get noteNeedsSolids => '選取的實體不足。';

  @override
  String noteNotSolids(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已略過：$countString。鈑金件、鏡射或拉伸變形的零件以及其他物件無法組合。';
  }

  @override
  String get noteSeenFromEdge => '請稍微旋轉視圖：目前從側邊看繪圖平面';

  @override
  String get showAllLayers => '顯示所有圖層';

  @override
  String get hideAllLayers => '隱藏所有圖層';

  @override
  String get promptPartsToCutFrom => '選取要從中減去的實體或一個鈑金件（完成後按 Enter）';

  @override
  String get noteSheetAlone => '鈑金件一次只能切割一個。其他零件已略過。';

  @override
  String get commandScanAlign => '對齊掃描';

  @override
  String get helpScanAlign => '將 3D 掃描調平、擺正並歸零';

  @override
  String get promptScanLevel => '按一下要調平的地面或其他表面，或按 Enter 略過';

  @override
  String get promptScanSquare => '按一下要與 X、Y 對正的牆或側面，或按 Enter 略過';

  @override
  String get promptScanZero => '按一下要放在 X 0, Y 0 的點，或按 Enter 結束';

  @override
  String get promptScanLooking => '正在尋找地面和牆…';

  @override
  String get keywordAutomatic => '自動';

  @override
  String get noteNeedsScan => '請在 3D 檢視中按一下 3D 掃描';

  @override
  String get noteScanNotFlat => '那裡找不到平面';

  @override
  String get noteScanNotUpright => '那是水平面。請按一下直立的物體。';

  @override
  String measureGap(String length) {
    return '表面間距 $length';
  }

  @override
  String get helpMove3d => '向任意方向移動物件，包括上下';

  @override
  String get helpRotate3d => '繞通過一點的軸旋轉物件';

  @override
  String get helpRotateAxis => '繞空間中的任意直線旋轉物件';

  @override
  String get helpScale3d => '以空間中的一點為基準縮放物件';

  @override
  String get helpMirror3d => '以任意平面鏡射物件';

  @override
  String get helpArray3d => '依列、行和層，或繞軸複製物件';

  @override
  String get promptAxisThrough => '指定軸上的一點';

  @override
  String get promptAxisCurve => '選取線、圓或弧';

  @override
  String get promptAxisDirection => '指定軸的方向';

  @override
  String get promptAngleOrStart => '指定旋轉角度或起點';

  @override
  String get promptPlaneFirst => '指定鏡射平面上的第一點';

  @override
  String get promptPlaneSecond => '指定鏡射平面上的第二點';

  @override
  String get promptPlaneThird => '指定鏡射平面上的第三點';

  @override
  String get promptPlaneThrough => '指定平面上的一點';

  @override
  String get promptPlaneFacing => '指定平面所朝向的點';

  @override
  String get promptPlaneObject => '選取圓、弧、平面聚合線或面';

  @override
  String get promptArrayType => '指定陣列類型';

  @override
  String get promptArrayLevels => '輸入層數 <1>';

  @override
  String get promptArrayLevelGap => '指定層之間的距離';

  @override
  String get promptArrayTurn => '是否旋轉副本？';

  @override
  String get noteNoAxis => '該物件沒有軸';

  @override
  String get noteNoPlane => '該物件不是平面的';

  @override
  String get keywordXaxis => 'X 軸';

  @override
  String get keywordYaxis => 'Y 軸';

  @override
  String get keywordZaxis => 'Z 軸';

  @override
  String get keywordFree => '自由';

  @override
  String get keywordView => '視圖';

  @override
  String get keywordPolar => '環形';

  @override
  String get commandScanSlice => '剖切掃描';

  @override
  String get helpScanSlice => '將 3D 掃描剖切成直線、圓弧和圓';

  @override
  String get promptScanSlice => '在要剖切的高度按一下掃描，或輸入高度';

  @override
  String get promptScanSliceFrom => '按一下垂直剖切面經過的點';

  @override
  String get promptScanSliceTo => '按一下垂直剖切面的第二點';

  @override
  String get promptScanThickness => '輸入所用點層的厚度，或按 Enter 自動選擇';

  @override
  String get promptScanCutting => '正在尋找直線和圓弧…';

  @override
  String get keywordUpright => '垂直';

  @override
  String get keywordLevel => '水平';

  @override
  String get keywordThickness => '厚度';

  @override
  String get noteScanNothingCut => '那裡找不到線條。請嘗試其他高度或位置。';

  @override
  String noteScanCut(int count) {
    return '已在圖層 Scan slice 上繪製 $count 個輪廓';
  }

  @override
  String get noteSheetMetalSize => '鈑金零件不會縮放：請改為修改其尺寸';

  @override
  String get noteDimUnsure =>
      '無法從此視圖得知這些點之間的真實尺寸，因此標註顯示紅色問號。請選取零件邊上的點，或使用正對零件的視圖。';

  @override
  String get noteDimAtAngle => '此視圖是傾斜的，因此尺寸為圖紙上的長度。請在模型的邊上選取兩個點以取得真實尺寸。';

  @override
  String get commandHelix => '螺旋';

  @override
  String get helpHelix => '繪製螺旋線,以便沿其掃掠彈簧或螺紋';

  @override
  String promptHelixTopRadius(String radius) {
    return '指定頂部半徑 <$radius>';
  }

  @override
  String promptHelixTopDiameter(String diameter) {
    return '指定頂部直徑 <$diameter>';
  }

  @override
  String promptHelixHeight(String height) {
    return '指定螺旋高度 <$height>';
  }

  @override
  String promptHelixTurns(String turns) {
    return '指定圈數 <$turns>';
  }

  @override
  String promptHelixPitch(String pitch) {
    return '指定每圈高度 <$pitch>';
  }

  @override
  String get noteHelixTurns => '螺旋最多可有 500 圈。';

  @override
  String get keywordTurns => '圈數';

  @override
  String get keywordPitch => '螺距';

  @override
  String get keywordLeftHand => '左旋';

  @override
  String get keywordRightHand => '右旋';

  @override
  String get noteFitsRefuse => '配合關係不允許，未移動任何物件';

  @override
  String get noteFitsShort => '配合關係使其無法完全到達該處';

  @override
  String noteFitsAlong(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '一起移動的配合零件：$countString';
  }

  @override
  String noteFitsLost(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '失去配合關係的零件：$countString';
  }

  @override
  String get commandViewportSettings => '視埠設定';

  @override
  String get helpVpset => '視埠的名稱、比例、視圖和鎖定';

  @override
  String get promptViewportSetting => '要變更的內容';

  @override
  String get promptViewportName => '視埠名稱';

  @override
  String get promptViewportScale => '比例，例如 1:50';

  @override
  String get promptViewportView => '從哪個方向檢視';

  @override
  String get noteViewportLocked => '視埠已鎖定。請解鎖後再變更比例或視圖。';

  @override
  String get keywordOn => '開';

  @override
  String get keywordUnlock => '解鎖';

  @override
  String get viewCurrent => '目前的 3D 視圖';

  @override
  String get viewTop => '上視';

  @override
  String get viewBottom => '仰視';

  @override
  String get viewFront => '前視';

  @override
  String get viewBack => '後視';

  @override
  String get viewLeft => '左視';

  @override
  String get viewRight => '右視';

  @override
  String get viewSouthwest => '西南等角';

  @override
  String get viewSoutheast => '東南等角';

  @override
  String get viewNortheast => '東北等角';

  @override
  String get viewNorthwest => '西北等角';

  @override
  String get commandViewBase => '2D 視圖';

  @override
  String get commandViewProj => '投影視圖';

  @override
  String get commandFlatshot => '平面線條';

  @override
  String get helpViewBase => '從一側繪製 3D 零件，再繪製相鄰各側';

  @override
  String get helpViewProj => '繪製 2D 視圖的相鄰各側';

  @override
  String get helpFlatshot => '依目前所見將 3D 零件繪製為一般線條';

  @override
  String get promptSelectParts => '選取 3D 零件，或按 Enter 選取整個模型';

  @override
  String get promptViewSide => '選擇觀看的一側';

  @override
  String promptViewScale(String scale) {
    return '指定視圖比例，例如 1:10 <$scale>';
  }

  @override
  String get promptSelectView => '選取 2D 視圖';

  @override
  String get promptViewPosition => '指定視圖位置';

  @override
  String get promptProjectedView => '指定投影視圖的位置，或按 Enter 結束';

  @override
  String get noteNoParts => '沒有可繪製的 3D 零件';

  @override
  String get noteHiddenLinesOn => '將顯示隱藏線';

  @override
  String get noteHiddenLinesOff => '不顯示隱藏線';

  @override
  String get noteTangentLinesOn => '將顯示相切線';

  @override
  String get noteTangentLinesOff => '不顯示相切線';

  @override
  String noteNotAScale(String text) {
    return '$text 不是比例';
  }

  @override
  String get keywordOrientation => '方向';

  @override
  String get keywordHidden => '隱藏線';

  @override
  String get keywordTangent => '相切線';

  @override
  String get keywordThirdAngle => '第三角';

  @override
  String get keywordFirstAngle => '第一角';

  @override
  String get keywordSwIso => '西南等角';

  @override
  String get keywordSeIso => '東南等角';

  @override
  String get keywordNeIso => '東北等角';

  @override
  String get keywordNwIso => '西北等角';

  @override
  String get promptExtrudeFrom => '指定一點,然後指定另一端向側面偏移多遠';

  @override
  String get promptExtrudeTo => '指定另一端從該點到哪裡';

  @override
  String get promptExtrudePath => '選取要沿其擠出的傾斜線或曲線';

  @override
  String get keywordPath => '路徑';

  @override
  String get keywordSmooth => '平滑';

  @override
  String get keywordStraight => '直紋';

  @override
  String get keywordNormal => '端部垂直';

  @override
  String noteDimsLost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '配置中有 $count 個標註不再與模型相符，已用紅色標出：請將其端點拖到正確位置。',
    );
    return '$_temp0';
  }

  @override
  String get commandViewSection => '剖視圖';

  @override
  String get helpViewSection => '沿 2D 視圖上的線剖切零件';

  @override
  String get promptSectionStart => '指定剖切線的起點';

  @override
  String get promptSectionNext => '指定剖切線的下一點';

  @override
  String get promptSectionMiddle => '指定剖切在零件中部的終點';

  @override
  String get promptSectionPosition => '指定剖視圖的位置';

  @override
  String get keywordFullSection => '全剖';

  @override
  String get keywordHalfSection => '半剖';

  @override
  String get keywordSteppedSection => '階梯剖';

  @override
  String get commandScanFit => '將零件擬合到掃描';

  @override
  String get helpScanFit => '將可編輯的鈑金零件擬合到其 3D 掃描';

  @override
  String get commandScanCompare => '將掃描與零件比較';

  @override
  String get helpScanCompare => '以顏色顯示 3D 掃描與零件的距離';

  @override
  String get keywordRound => '取整';

  @override
  String get keywordOtherside => '另一側';

  @override
  String promptScanFit(String size) {
    return '按 Enter 鍵將鈑金零件擬合到掃描，尺寸取整到 $size';
  }

  @override
  String promptScanFitPick(String size) {
    return '按一下要擬合鈑金零件的掃描，尺寸取整到 $size';
  }

  @override
  String get promptScanFitRound => '輸入尺寸取整的單位，或輸入 0 保留測量值';

  @override
  String get promptScanFitThickness => '輸入板厚，或按 Enter 鍵進行測量';

  @override
  String get promptScanFitting => '正在尋找平面、折彎和孔…';

  @override
  String get promptScanComparing => '正在測量掃描到零件的距離…';

  @override
  String noteScanFitted(
    String thickness,
    String measured,
    int bends,
    int holes,
  ) {
    return '鈑金厚 $thickness（測得 $measured），折彎：$bends，孔：$holes';
  }

  @override
  String noteScanFittedGiven(String thickness, int bends, int holes) {
    return '鈑金厚 $thickness，折彎：$bends，孔：$holes';
  }

  @override
  String noteScanDiffers(String half, String most) {
    return '掃描的一半距零件不超過 $half，95% 不超過 $most';
  }

  @override
  String get noteScanUnproven => '尚未在真實掃描上得到驗證。製作任何東西之前，請在實物上核對尺寸。';

  @override
  String get noteScanSideUnknown => '掃描無法顯示材料在哪一側。如果不對，請復原並使用「另一側」。';

  @override
  String get noteScanOtherSideOn => '材料放在掃描的另一側';

  @override
  String get noteScanOtherSideOff => '材料放在掃描的可能一側';

  @override
  String noteScanLeftOut(int count) {
    return '因未找到相連折彎而略去的平面塊：$count';
  }

  @override
  String noteScanGaps(int count) {
    return '已填補的掃描缺口：$count。請確認其中沒有孔。';
  }

  @override
  String get noteScanFewEdges => '掃描中幾乎沒有板的邊緣，因此輪廓不太確定';

  @override
  String get noteScanOneSide => '掃描中只有板的一面，因此無法測量厚度';

  @override
  String get noteScanNoSheet => '掃描中找不到平板';

  @override
  String get noteScanNoFit => '沒有與掃描相符的鈑金零件';

  @override
  String get noteScanNoPart => '掃描附近沒有零件';

  @override
  String get scanLegendInside => '內側';

  @override
  String get scanLegendOutside => '外側';

  @override
  String get scanLegendFar => '灰色表示不在零件附近';

  @override
  String get commandViewEdit => '編輯視圖';

  @override
  String get helpViewEdit => '變更 2D 視圖的線和比例';

  @override
  String get promptSelectViews => '選取 2D 視圖';

  @override
  String get promptEditView => '選擇要變更的內容，或按 Enter 鍵結束';

  @override
  String get noteNoViews => '這些物件中沒有 3D 零件的 2D 視圖';

  @override
  String get noteCenterLinesOn => '將顯示中心線';

  @override
  String get noteCenterLinesOff => '將不顯示中心線';

  @override
  String get keywordCenterLines => '中心線';

  @override
  String get commandFourViews => '四個視圖';

  @override
  String get helpVports => '在配置上顯示模型的前視、上視、側視和角視圖';

  @override
  String promptFourViews(String projection) {
    return '四個視圖的第一個角點（$projection）';
  }

  @override
  String get noteNothingToShow => '模型中沒有可顯示的內容，或沒有放置視圖的空間。';

  @override
  String get commandAlignViewport => '對齊視埠';

  @override
  String get helpVpalign => '將視埠顯示的內容與另一視埠對齊';

  @override
  String get promptAlignViewportTo => '作為對齊基準的視埠';

  @override
  String get promptAlignViewport => '要對齊的視埠';

  @override
  String get noteViewportsNotInLine => '這兩個視圖沒有可對齊的共同方向。';

  @override
  String get selectLayerObjects => '選取其中的物件';

  @override
  String get zoomToLayer => '縮放到圖層';

  @override
  String noteNothingOnLayer(String layer) {
    return '圖層 $layer 上沒有可在此顯示或選取的內容。';
  }

  @override
  String get commandLayerCurrent => '將圖層設為目前';

  @override
  String get commandToCurrentLayer => '移至目前圖層';

  @override
  String get commandThawLayers => '解凍所有圖層';

  @override
  String get commandTurnOnLayers => '開啟所有圖層';

  @override
  String get promptLayerObject => '選取該圖層上的物件';

  @override
  String noteCurrentLayer(String name) {
    return '目前圖層：$name';
  }

  @override
  String get noteCurrentLayerNotFrozen => '無法凍結目前圖層';

  @override
  String get commandViewportLayers => '視埠圖層';

  @override
  String get helpVplayer => '僅在一個視埠中隱藏圖層或變更顏色';

  @override
  String get promptViewportLayers => '按一下圖層上的物件，或輸入圖層名稱';

  @override
  String promptViewportLayer(String layers) {
    return '此視埠中的 $layers';
  }

  @override
  String get promptLayerColor => '顏色編號（1 到 255）或 紅,綠,藍';

  @override
  String noteNoSuchLayer(String name) {
    return '沒有名為 $name 的圖層';
  }

  @override
  String noteNoSuchColor(String name) {
    return '$name 不是顏色';
  }

  @override
  String get keywordReset => '重設';

  @override
  String onlyInViewport(String viewport) {
    return '僅 $viewport';
  }

  @override
  String get colorInViewport => '此視埠中的顏色';

  @override
  String get colorAsLayer => '與圖層相同';

  @override
  String get undoRenameBlock => '重新命名圖塊';

  @override
  String get undoDeleteBlock => '刪除圖塊';

  @override
  String get selectBlockCopies => '選取其副本';

  @override
  String get zoomToBlockCopies => '縮放至其副本';

  @override
  String noteBlockNotHere(String name) {
    return '此處沒有可顯示或選取的圖塊「$name」副本。';
  }

  @override
  String get commandViewDetail => '局部放大圖';

  @override
  String get helpViewDetail => '以較大比例繪製 2D 視圖的一部分';

  @override
  String get promptDetailCenter => '指定局部放大區域的中心';

  @override
  String get promptDetailRadius => '指定局部放大區域的半徑';

  @override
  String get promptDetailPosition => '指定局部放大圖的位置';

  @override
  String get commandViewBreak => '斷開視圖';

  @override
  String get helpViewBreak => '省略長 2D 視圖的中間部分';

  @override
  String get promptBreakStart => '指定斷開的起點';

  @override
  String get promptBreakEnd => '指定斷開的終點';

  @override
  String get noteBreakTooShort => '斷開長度太短，無法省略任何內容';

  @override
  String get keywordRestoreView => '還原';

  @override
  String get commandViewUpdate => '更新視圖';

  @override
  String get helpViewUpdate => '零件變更後重新繪製 2D 視圖';

  @override
  String get promptUpdateViews => '選取 2D 視圖，或按 Enter 鍵選取全部';

  @override
  String get noteViewsUpdated => '視圖已是最新';

  @override
  String get noteViewsKept => '已不存在的零件的視圖保持原樣，其他視圖已是最新。';

  @override
  String get commandRuledShell => '直紋殼';

  @override
  String get helpRuledShell => '在兩個輪廓之間折彎板材，例如風管';

  @override
  String get keywordInside => '內側';

  @override
  String get keywordOutside => '外側';

  @override
  String get promptRuledLower => '選取下方輪廓（封閉或開放）';

  @override
  String get promptRuledUpper => '選取上方輪廓';

  @override
  String promptRuledHeight(String distance) {
    return '指定上方輪廓高出下方輪廓的距離 <$distance>';
  }

  @override
  String promptRuledThickness(String distance) {
    return '指定板厚 <$distance>';
  }

  @override
  String promptRuledRadius(String distance) {
    return '指定內折彎半徑 <$distance>';
  }

  @override
  String get noteRuledOutline => '請選取圓、圓弧或不含自由曲線的聚合線。';

  @override
  String get noteRuledMixed => '兩個輪廓必須都封閉或都開放。';

  @override
  String get commandXattach => '貼附圖面';

  @override
  String get commandXref => '外部參考';

  @override
  String get helpXref => '重新載入、拆離或併入外部參考';

  @override
  String promptXrefPlace(String name) {
    return '指定 $name 的位置';
  }

  @override
  String get promptXrefName => '輸入參考名稱';

  @override
  String promptXrefAction(String name) {
    return '如何處理 $name？';
  }

  @override
  String get noteNoXrefs => '此圖面未顯示其他檔案。';

  @override
  String noteXrefNotRead(String name) {
    return '尚未讀取 $name 的檔案。';
  }

  @override
  String get keywordReload => '重新載入';

  @override
  String get keywordDetach => '拆離';

  @override
  String get keywordBind => '併入';

  @override
  String get noteSheetJoinAlone => '實體一次只能與一個鈑金件合併。其他零件已略過。';

  @override
  String get commandPull => '推拉';

  @override
  String get helpPull => '將實體的平面拉出或推入';

  @override
  String get promptPullFace => '選擇實體的一個平面';

  @override
  String get promptPullDistance => '指定拉出的距離,小於零則推入';

  @override
  String get notePullFlat => '只能推拉實體的平面。';

  @override
  String get notePullSheet => '鈑金件的面不能推拉。請改為修改其凸緣的長度。';

  @override
  String get notePullLinked => '該零件屬於另一個檔案。請在那裡修改。';

  @override
  String get notePullNone => '該點處沒有實體。';

  @override
  String get commandCutView => '剖開視圖';

  @override
  String get helpCutView => '用平面剖開 3D 視圖以查看內部';

  @override
  String get promptCutFace => '按一下一個面以沿其剖開,或按一下孔的內壁以從其中心剖開';

  @override
  String get promptCutAt => '按一下或輸入剖切位置';

  @override
  String get noteCutNothing => '3D 中沒有可剖開的內容。';

  @override
  String get keywordFlip => '翻轉';

  @override
  String get commandShell => '薄殼';

  @override
  String get helpShell => '將實體挖空,並讓某些面敞開';

  @override
  String get promptShellFaces => '按一下實體上要敞開的面';

  @override
  String promptShellWall(String thickness) {
    return '按一下更多要敞開的面,或輸入壁厚,小於零則壁在外側 <$thickness>';
  }

  @override
  String get noteShellOther => '所有面必須屬於同一個實體。';

  @override
  String get noteShellSheet => '鈑金零件不能挖空。';

  @override
  String get keywordClosed => '封閉';

  @override
  String get commandMaterial => '材料';

  @override
  String get helpMaterial => '指定零件的材料，用於外觀和重量';

  @override
  String get promptMaterialParts => '選擇零件';

  @override
  String promptMaterialNow(String material) {
    return '選擇材料，目前為 $material';
  }

  @override
  String get promptMaterial => '選擇材料';

  @override
  String get promptMaterialName => '輸入材料名稱';

  @override
  String promptMaterialDensity(String density) {
    return '輸入密度，單位 g/cm³ <$density>';
  }

  @override
  String get promptMaterialFinish => '選擇表面光澤';

  @override
  String get noteMaterialNone => '其中沒有可以指定材料的零件。';

  @override
  String get noteMaterialDensity => '密度必須大於零。';

  @override
  String noteMaterialMass(String mass) {
    return '重量：$mass kg';
  }

  @override
  String get keywordOther => '其他';

  @override
  String get keywordNone => '無';

  @override
  String get keywordFinish => '表面';

  @override
  String get materialSteel => '鋼';

  @override
  String get materialStainless => '不鏽鋼';

  @override
  String get materialGalvanized => '鍍鋅鋼';

  @override
  String get materialPainted => '烤漆鋼';

  @override
  String get materialAluminum => '鋁';

  @override
  String get materialBrass => '黃銅';

  @override
  String get materialCopper => '銅';

  @override
  String get materialPlastic => '塑膠';

  @override
  String get materialRubber => '橡膠';

  @override
  String get materialWood => '木材';

  @override
  String get finishPlain => '普通';

  @override
  String get finishMatte => '霧面';

  @override
  String get finishGlossy => '光亮';

  @override
  String get finishBrushed => '拉絲';

  @override
  String get finishPolished => '拋光';

  @override
  String get commandLight => '光源';

  @override
  String get helpLight => '選擇 3D 檢視中光線的來向';

  @override
  String get promptLight => '按一下光線的來向';

  @override
  String promptLightSide(String angle) {
    return '輸入光線從右側來的角度（度），左側小於零 <$angle>';
  }

  @override
  String promptLightPlan(String angle) {
    return '輸入光線在平面圖中的方向，從 X 軸起的度數 <$angle>';
  }

  @override
  String promptLightUp(String angle) {
    return '輸入光線從上方來的角度（度） <$angle>';
  }

  @override
  String promptLightBrightness(String percent) {
    return '輸入亮度百分比 <$percent>';
  }

  @override
  String get noteLightNoView => '請先在 3D 中旋轉圖面。';

  @override
  String get noteLightBrightness => '亮度必須在 20% 到 300% 之間。';

  @override
  String get keywordBrightness => '亮度';

  @override
  String get keywordViewer => '觀察者';

  @override
  String get keywordModel => '模型';
}
