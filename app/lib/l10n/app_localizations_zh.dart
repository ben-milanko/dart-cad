// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => '查看和编辑 DWG、DXF 和 DGN 图形';

  @override
  String get openDrawing => '打开图形';

  @override
  String get newDrawing => '新建图形';

  @override
  String get sampleModel => '示例模型';

  @override
  String dropHint(String shortcut) {
    return '或将文件拖放到此处 · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018、DXF、DGN V7 和 V8、STEP、IGES、SAT、PDF';

  @override
  String get recentFiles => '最近使用';

  @override
  String get clearRecent => '清除';

  @override
  String get removeFromList => '从列表中删除';

  @override
  String get cancel => '取消';

  @override
  String get ok => '确定';

  @override
  String get close => '关闭';

  @override
  String get discardTitle => '放弃更改？';

  @override
  String discardBody(String name) {
    return '$name 有尚未保存的更改。';
  }

  @override
  String get discard => '放弃';

  @override
  String overwriteTitle(String name) {
    return '覆盖 $name？';
  }

  @override
  String overwriteOmitted(String items) {
    return '将从文件中删除：$items';
  }

  @override
  String overwriteSimplified(String items) {
    return '将以简化形式保存：$items';
  }

  @override
  String get overwriteUnreadable => '此文件的部分内容无法读取，将会丢失。';

  @override
  String dgnUnsaved(String items) {
    return '无法保存为 DGN 的更改：$items';
  }

  @override
  String get dgnCheckFile => '保存为 DGN 是新功能。在正式使用之前，请先在 MicroStation 中检查保存的文件。';

  @override
  String get saveCopy => '保存副本…';

  @override
  String get overwrite => '覆盖';

  @override
  String get untitled => '未命名';

  @override
  String get drawing => '图形';

  @override
  String get dxfFileType => 'DXF 图形';

  @override
  String get dgnFileType => 'DGN 图形';

  @override
  String get drawingsFileType => '图形';

  @override
  String couldNotSave(String name, String error) {
    return '无法保存 $name：$error';
  }

  @override
  String saved(String name) {
    return '已保存 $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return '无法打开文件选择器：$error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '无法读取 $name。该文件可能已被移动或删除。';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此图形的部分内容无法读取（$countString 个错误）。请查看图形信息。',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name：$message';
  }

  @override
  String get notADrawing => '不是 DWG、DXF、DGN、STEP、IGES、SAT 或 PDF 文件';

  @override
  String couldNotRead(String name, String error) {
    return '无法读取 $name：$error';
  }

  @override
  String opening(String name) {
    return '正在打开 $name…';
  }

  @override
  String get dropToOpen => '拖放 DWG、DXF、DGN、STEP、IGES、SAT 或 PDF 文件以打开';

  @override
  String get info => '信息';

  @override
  String get dismiss => '关闭';

  @override
  String repeatCommand(String command) {
    return '重复 $command';
  }

  @override
  String get undo => '放弃';

  @override
  String undoNamed(String label) {
    return '放弃 $label';
  }

  @override
  String get redo => '重做';

  @override
  String redoNamed(String label) {
    return '重做 $label';
  }

  @override
  String get deselectAll => '全部取消选择';

  @override
  String get selectAll => '全部选择';

  @override
  String get undoPaste => '粘贴';

  @override
  String get propertiesTab => '特性';

  @override
  String get layersTab => '图层';

  @override
  String get zoomOut => '缩小（−）';

  @override
  String get zoomIn => '放大（+）';

  @override
  String get zoomExtentsHome => '范围缩放（Home）';

  @override
  String get zoomExtents => '范围缩放';

  @override
  String get zoomSelection => '缩放到所选对象';

  @override
  String get propertiesAndLayers => '特性和图层';

  @override
  String get fileMenu => '文件';

  @override
  String get openFile => '打开…';

  @override
  String get save => '保存';

  @override
  String get saveAsDxf => '另存为 DXF…';

  @override
  String get saveAsDgn => '另存为 DGN…';

  @override
  String get addShxFonts => '添加字体…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已添加 $countString 个字体',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => '所选文件中没有字体';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '系统默认';

  @override
  String get toolSelect => '选择';

  @override
  String get toolPan => '平移';

  @override
  String get toolZoomWindow => '窗口缩放（Z）';

  @override
  String get toolMeasure => '测量（DI）';

  @override
  String get showLineweights => '显示线宽';

  @override
  String get darkBackground => '深色背景';

  @override
  String get backgroundColors => '背景颜色';

  @override
  String get colorTypedHint =>
      '选择一种颜色，或输入 #F5F0E1、245,240,225 这样的颜色。图纸和打印不会改变。';

  @override
  String get colorBlack => '黑';

  @override
  String get colorCream => '米色';

  @override
  String get displayMenu => '显示';

  @override
  String get drawingInfo => '图形信息';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '图形信息（$countString 条读取消息）',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => '绘图和修改';

  @override
  String get paletteDraw => '绘图';

  @override
  String get paletteModify => '修改';

  @override
  String get hintDragZoomBox => '拖出一个框以缩放到该区域';

  @override
  String get hintMeasureFirstClick => '单击第一个点 · 捕捉到顶点';

  @override
  String get hintMeasureFirstTap => '点按第一个点 · 捕捉到顶点';

  @override
  String get hintMeasureSecondClick => '单击第二个点';

  @override
  String get hintMeasureSecondTap => '点按第二个点';

  @override
  String get doneEsc => '完成（Esc）';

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
      other: '$visibleString/$totalString 个图层',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已选择 $countString 个';
  }

  @override
  String get statusGrid => '栅格';

  @override
  String get statusSnap => '捕捉';

  @override
  String get statusPolar => '极轴';

  @override
  String get statusOsnap => '对象捕捉';

  @override
  String get statusOrtho => '正交';

  @override
  String get statusGridTooltip => '显示栅格（F7）';

  @override
  String get statusSnapTooltip => '捕捉到栅格（F9）';

  @override
  String statusPolarTooltip(String angle) {
    return '极轴追踪，$angle（F10）';
  }

  @override
  String get statusOsnapTooltip => '对象捕捉（F3）';

  @override
  String get statusOrthoTooltip => '正交模式（F8）';

  @override
  String get typeACommand => '输入命令';

  @override
  String get typeAValue => '输入值';

  @override
  String get valueHint => '值、x,y 或 @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => '格式';

  @override
  String get infoVersion => '版本';

  @override
  String get infoUnits => '单位';

  @override
  String get infoModelEntities => '模型对象';

  @override
  String get infoLayers => '图层';

  @override
  String get infoBlocks => '块';

  @override
  String get infoLayouts => '布局';

  @override
  String get infoNone => '无';

  @override
  String get unitsNotSet => '未设置';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': '英寸',
      'feet': '英尺',
      'miles': '英里',
      'millimeters': '毫米',
      'centimeters': '厘米',
      'meters': '米',
      'kilometers': '千米',
      'other': '无单位',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => '读取时未发现问题。';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '读取消息（$countString）';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…还有 $countString 条';
  }

  @override
  String get noSelection => '未选择';

  @override
  String get currentLayer => '当前图层';

  @override
  String get selectionHelp => '选择对象以查看和更改其特性。单击以拾取，从左向右拖动为窗口选择，从右向左拖动为窗交选择。';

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

    return '全部（$countString）';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => '常规';

  @override
  String get sectionGeometry => '几何图形';

  @override
  String get sectionAttributes => '属性';

  @override
  String get propLayer => '图层';

  @override
  String get propColor => '颜色';

  @override
  String get propLinetype => '线型';

  @override
  String get propLineweight => '线宽';

  @override
  String get varies => '*多种*';

  @override
  String lineweightMm(String value) {
    return '$value 毫米';
  }

  @override
  String get propStartX => '起点 X';

  @override
  String get propStartY => '起点 Y';

  @override
  String get propEndX => '端点 X';

  @override
  String get propEndY => '端点 Y';

  @override
  String get propLength => '长度';

  @override
  String get propAngle => '角度';

  @override
  String get propCenterX => '圆心 X';

  @override
  String get propCenterY => '圆心 Y';

  @override
  String get propRadius => '半径';

  @override
  String get propDiameter => '直径';

  @override
  String get propCircumference => '周长';

  @override
  String get propArea => '面积';

  @override
  String get propStartAngle => '起点角度';

  @override
  String get propEndAngle => '端点角度';

  @override
  String get propArcLength => '弧长';

  @override
  String get propVertices => '顶点';

  @override
  String get propClosed => '闭合';

  @override
  String get propGlobalWidth => '全局宽度';

  @override
  String get propContents => '内容';

  @override
  String get propHeight => '高度';

  @override
  String get propRotation => '旋转';

  @override
  String get propPosition => '位置';

  @override
  String get propName => '名称';

  @override
  String get propScale => '比例';

  @override
  String get propScaleX => 'X 比例';

  @override
  String get propScaleY => 'Y 比例';

  @override
  String get propAttribute => '属性';

  @override
  String get propTag => '标记';

  @override
  String get propPrompt => '提示';

  @override
  String get propDefault => '默认值';

  @override
  String get propInvisible => '不可见';

  @override
  String get propConstant => '固定';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => '范围最小值';

  @override
  String get propExtentsMax => '范围最大值';

  @override
  String get editText => '编辑文字';

  @override
  String get editAttributes => '编辑属性';

  @override
  String get editDefinition => '编辑属性定义';

  @override
  String hintEditingBlock(String name) {
    return '正在编辑块 $name。更改会显示在所有放置处。';
  }

  @override
  String get closeBlock => '关闭块';

  @override
  String get attributesNeedBlock => '请先选择带有属性的块。';

  @override
  String get editNeedsText => '请先选择文字。';

  @override
  String get cut => '剪切';

  @override
  String get sheetMetal => '钣金';

  @override
  String get sheetNeedsOutline => '请先选择一个闭合轮廓。其内部的闭合形状将成为孔。';

  @override
  String get sheetPart => '零件';

  @override
  String get sheetThickness => '厚度';

  @override
  String get sheetBendRadius => '折弯半径';

  @override
  String get sheetKFactor => 'K 因子';

  @override
  String get sheetAddFlange => '添加法兰';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '法兰 $numberString';
  }

  @override
  String get sheetDirection => '方向';

  @override
  String get sheetUp => '向上';

  @override
  String get sheetDown => '向下';

  @override
  String get sheetBendOutside => '折弯在外';

  @override
  String get sheetMaterialOutside => '材料在外';

  @override
  String get sheetMaterialInside => '材料在内';

  @override
  String get sheetStartInset => '起点缩进';

  @override
  String get sheetEndInset => '终点缩进';

  @override
  String get sheetRelief => '折弯止裂槽';

  @override
  String get sheetReliefNone => '无';

  @override
  String get sheetReliefRectangular => '矩形';

  @override
  String get sheetReliefRound => '圆形';

  @override
  String get sheetUnbend => '展平折弯';

  @override
  String get sheetFlat => '展平';

  @override
  String get sheetFolded => '折叠';

  @override
  String get sheetFlatPattern => '展开图';

  @override
  String get sheetFlatSize => '尺寸';

  @override
  String get sheetBendTable => '折弯表';

  @override
  String get sheetAllowance => '折弯余量';

  @override
  String get sheetDeduction => '折弯扣除';

  @override
  String get sheetProblemOverlap => '法兰在展开图中重叠。';

  @override
  String get sheetProblemHoleOutside => '有孔超出边缘。';

  @override
  String get sheetProblemHoleNearBend => '有孔离折弯太近，会变形。';

  @override
  String get sheetSquared => '此零件的侧壁在转角处沿板厚斜切相接。这里改为垂直切断，宽度与内侧相同。';

  @override
  String sheetCantMake(String reason) {
    return '无法制作：$reason';
  }

  @override
  String get sheetView3d => '三维';

  @override
  String get sheetViewTop => '俯视';

  @override
  String get sheetViewFront => '主视';

  @override
  String get sheetViewRight => '右视';

  @override
  String get sheetOpenPart => '打开零件…';

  @override
  String get sheetPlaceFlat => '将展开图放入图形';

  @override
  String get sheetExportStl => '导出折弯零件 (STL)…';

  @override
  String get sheetPartFileType => '钣金零件';

  @override
  String get exportPdf => '导出为 PDF…';

  @override
  String get print => '打印…';

  @override
  String get exportPdfTitle => '导出为 PDF';

  @override
  String get printTitle => '打印';

  @override
  String get exportButton => '导出';

  @override
  String get printPreview => '预览';

  @override
  String get pdfSheets => '图纸';

  @override
  String get pdfPaper => '图纸尺寸';

  @override
  String get pdfPaperFromDrawing => '按图形设置';

  @override
  String get pdfPaperFit => '图形会缩放以适合纸张。';

  @override
  String get pdfColors => '颜色';

  @override
  String get pdfColorsDrawn => '与图形一致';

  @override
  String get pdfColorsGray => '灰度';

  @override
  String get pdfColorsBlack => '全部黑色';

  @override
  String get pdfFileType => 'PDF 文档';

  @override
  String get preparingPdf => '正在准备 PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return '以下字符无法包含，显示为 ?：$characters';
  }

  @override
  String pdfMissingImages(String files) {
    return '未包含的图像：$files';
  }

  @override
  String couldNotPrint(String error) {
    return '无法打印：$error';
  }

  @override
  String get sheetBase => '基板';

  @override
  String get sheetAddHem => '添加褶边';

  @override
  String get sheetStartMiter => '起点斜接角';

  @override
  String get sheetEndMiter => '终点斜接角';

  @override
  String get sheetReliefWidth => '止裂槽宽度';

  @override
  String get sheetReliefDepth => '止裂槽深度';

  @override
  String get sheetMeasure => '长度起点';

  @override
  String get sheetMeasureOutside => '外侧面';

  @override
  String get sheetMeasureTangent => '折弯末端';

  @override
  String get sheetMeasureInside => '内侧面';

  @override
  String get sheetBendOffset => '偏移';

  @override
  String get sheetEdgeOptions => '边选项';

  @override
  String get sheetRadiusType => '半径类型';

  @override
  String get sheetRadiusInside => '内侧';

  @override
  String get sheetRadiusOutside => '外侧';

  @override
  String get sheetAngleType => '角度类型';

  @override
  String get sheetAngleBend => '折弯角度';

  @override
  String get sheetAngleIncluded => '夹角';

  @override
  String get sheetBendTangent => '与折弯相切';

  @override
  String get sheetStartExtension => '起点延伸';

  @override
  String get sheetEndExtension => '终点延伸';

  @override
  String get sheetAsPart => '与零件相同';

  @override
  String get sheetAddEdge => '再折弯一条边';

  @override
  String sheetHole(int number) {
    return '孔 $number';
  }

  @override
  String get sheetRoundHole => '圆孔';

  @override
  String get sheetRectangularHole => '矩形孔';

  @override
  String get sheetWidth => '宽度';

  @override
  String get sheetStartCorner => '起点角';

  @override
  String get sheetEndCorner => '终点角';

  @override
  String get sheetCornerOpen => '开放';

  @override
  String get sheetCornerMeet => '边缘相接';

  @override
  String get sheetCornerCovers => '盖住另一个';

  @override
  String get sheetCornerCovered => '被另一个盖住';

  @override
  String get sheetGap => '间隙';

  @override
  String get sheetCloseCorners => '闭合角';

  @override
  String get propWidth => '宽度';

  @override
  String get propViewLocked => '视图已锁定';

  @override
  String get propViewOn => '开';

  @override
  String get propFrozenLayers => '冻结的图层';

  @override
  String statusHidden(int count) {
    return '已隐藏 $count 个';
  }

  @override
  String get solids => '实体';

  @override
  String get solidAdd => '添加';

  @override
  String get solidBox => '长方体';

  @override
  String get solidWedge => '楔体';

  @override
  String get solidCylinder => '圆柱体';

  @override
  String get solidCone => '圆锥体';

  @override
  String get solidSphere => '球体';

  @override
  String get solidTorus => '圆环体';

  @override
  String get solidExtrusion => '拉伸体';

  @override
  String get solidRevolution => '旋转体';

  @override
  String get solidExtrude => '拉伸轮廓';

  @override
  String get solidRevolve => '旋转轮廓';

  @override
  String get solidOutlineHint => '要拉伸或旋转，请先在图形中选择闭合轮廓。一同选择的单条直线为旋转轴。';

  @override
  String get solidTopRadius => '顶面半径';

  @override
  String get solidTubeRadius => '管半径';

  @override
  String get solidVolume => '体积';

  @override
  String get solidDelete => '删除实体';

  @override
  String get solidOpen => '打开实体…';

  @override
  String get solidExportStep => '导出 STEP…';

  @override
  String get solidExportStl => '导出 STL…';

  @override
  String get solidNeedsOutline => '请先选择一个闭合轮廓。';

  @override
  String get statusTrack => '对象追踪';

  @override
  String get statusTrackTooltip => '对象捕捉追踪（F11）';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode。右键单击可进行设置';
  }

  @override
  String get viewportLeave => '返回图纸';

  @override
  String get textStyles => '文字样式';

  @override
  String get textStyle => '文字样式';

  @override
  String get textStyleEdit => '编辑文字样式';

  @override
  String get propFont => '字体';

  @override
  String get fontDefault => '默认字体';

  @override
  String get fontsOfComputer => '使用此计算机的字体…';

  @override
  String get fontBold => '粗体';

  @override
  String get fontItalic => '斜体';

  @override
  String get textFixedHeight => '固定高度（0：询问）';

  @override
  String get textWidthFactor => '宽度因子';

  @override
  String get textSlant => '倾斜角度 (°)';

  @override
  String get dimStyles => '标注样式';

  @override
  String get dimStyle => '标注样式';

  @override
  String get dimStyleAuto => '自动';

  @override
  String get dimStyleNew => '新建样式';

  @override
  String get dimStyleTaken => '已有同名样式。';

  @override
  String get dimStyleEdit => '编辑标注样式';

  @override
  String get dimTextHeight => '文字高度';

  @override
  String get dimArrowSize => '箭头大小';

  @override
  String get dimDecimals => '小数位数';

  @override
  String get dimTrailingZeros => '显示末尾的零';

  @override
  String get dimScale => '全局比例';

  @override
  String get dimFactor => '测量比例因子';

  @override
  String get dimPrefix => '前缀';

  @override
  String get dimSuffix => '后缀';

  @override
  String get dimArrowheads => '箭头样式';

  @override
  String get dimArrow => '箭头';

  @override
  String get dimTick => '斜线';

  @override
  String get dimTextPlace => '文字位置';

  @override
  String get dimTextAbove => '尺寸线上方';

  @override
  String get dimTextInLine => '尺寸线中';

  @override
  String get dimTextBelow => '尺寸线下方';

  @override
  String get dimTextTurn => '文字方向';

  @override
  String get dimTextAlong => '沿尺寸线';

  @override
  String get dimTextLevel => '水平';

  @override
  String get dimLineGap => '与对象的间距';

  @override
  String get dimLinePast => '超出尺寸线';

  @override
  String get sheetAddJog => '添加折弯台阶';

  @override
  String sheetJog(int number) {
    return '台阶 $number';
  }

  @override
  String get sheetJogKeeps => '零件保持尺寸';

  @override
  String get sheetJogAdds => '增加零件尺寸';

  @override
  String get sheetRoundStamp => '圆形冲压';

  @override
  String get sheetRectangularStamp => '矩形冲压';

  @override
  String get sheetAddLouvre => '百叶窗';

  @override
  String sheetStamp(int number) {
    return '冲压 $number';
  }

  @override
  String sheetLouvre(int number) {
    return '百叶窗 $number';
  }

  @override
  String get sheetDepth => '深度';

  @override
  String get sheetCornerRadius => '圆角半径';

  @override
  String get sheetOpenBottom => '底部开口';

  @override
  String get sheetMakeStamp => '转换为冲压';

  @override
  String get sheetDeleteForm => '删除';

  @override
  String get sheetProblemFormNoRoom => '冲压、百叶窗或压筋离边缘、折弯、孔或另一个特征太近。';

  @override
  String get paperPortrait => '纵向';

  @override
  String get paperLandscape => '横向';

  @override
  String get solidUnion => '并集';

  @override
  String get solidSubtraction => '差集';

  @override
  String get solidIntersection => '交集';

  @override
  String get solidPickOther => '单击要与之组合的实体。';

  @override
  String get solidPickTool => '单击要减去的实体。';

  @override
  String get solidSeparate => '分离';

  @override
  String get solidPickEdges => '请先在视图中单击边。';

  @override
  String get solidRestoreEdges => '恢复边';

  @override
  String get view3d => '三维视图';

  @override
  String get backToPlan => '返回平面图';

  @override
  String get viewFrom => '视图方向';

  @override
  String get viewSouthwest => '西南等轴测';

  @override
  String get viewSoutheast => '东南等轴测';

  @override
  String get viewNortheast => '东北等轴测';

  @override
  String get viewNorthwest => '西北等轴测';

  @override
  String get viewBottom => '仰视';

  @override
  String get viewBack => '后视';

  @override
  String get viewLeft => '左视';

  @override
  String get styleWireframe => '线框';

  @override
  String get styleHidden => '消隐';

  @override
  String get styleShaded => '着色';

  @override
  String get styleShadedWithEdges => '带边缘着色';

  @override
  String get importPdf => '导入 PDF…';

  @override
  String get importPdfAsDrawing => '导入为图形…';

  @override
  String get importPdfTitle => '导入 PDF';

  @override
  String get importButton => '导入';

  @override
  String get importPdfPages => '页面';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return '此页（$pageString）';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '全部 $countString 页';
  }

  @override
  String get importPdfScale => '比例';

  @override
  String get importPdfScaleHelp => '图纸上标注的比例，使长度为实际尺寸。';

  @override
  String get importPdfScaleFound => '从 PDF 中获取。';

  @override
  String get importPdfInto => '导入到';

  @override
  String get importPdfInclude => '包括';

  @override
  String get importPdfText => '文字';

  @override
  String get importPdfFills => '填充区域';

  @override
  String get importPdfPictures => '图像';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已从 $name 导入 $countString 个对象',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures => '这是扫描件或图像，因此无法逐条编辑其中的线。';

  @override
  String importPdfLeftOut(String items) {
    return '未包含：$items';
  }

  @override
  String importPdfNothing(String name) {
    return '在 $name 中未找到可导入的内容';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name 受密码保护，无法打开';
  }

  @override
  String picturesNotSaved(String files) {
    return '文件中不含 PDF 的以下图像：$files';
  }

  @override
  String get sketch => '草图';

  @override
  String get sketchEdit => '编辑草图';

  @override
  String get sketchFinish => '完成';

  @override
  String get sketchConflict => '这与其他约束和尺寸无法同时成立。';

  @override
  String get sketchNeedless => '草图已满足此条件，无需添加。';

  @override
  String get sketchHintSelect => '单击直线和点以添加约束，或拖动它们。按住 Shift 可添加到选择。';

  @override
  String get sketchHintLine => '单击每条直线的起点和终点。按 Esc 结束。';

  @override
  String get sketchHintRectangle => '单击两个对角点。';

  @override
  String get sketchHintCircle => '单击圆心，然后单击圆上一点。';

  @override
  String get sketchHintArc => '单击圆弧的两个端点，然后单击弧上一点。';

  @override
  String get sketchHintFillet => '单击两条直线之间的角以倒圆。';

  @override
  String get sketchHintDimension => '单击一条直线、一个圆或两个对象，然后单击尺寸位置。';

  @override
  String get sketchCoincident => '重合';

  @override
  String get sketchParallel => '平行';

  @override
  String get sketchCollinear => '共线';

  @override
  String get sketchEqual => '相等';

  @override
  String get sketchSymmetric => '对称';

  @override
  String get sketchConcentric => '同心';

  @override
  String get sketchFixed => '固定';

  @override
  String get sketchConstruction => '构造线';

  @override
  String get sketchConstraints => '约束';

  @override
  String get sketchPickFirst => '选择直线、圆或点以添加约束。';

  @override
  String get sketchDimensions => '尺寸';

  @override
  String get sketchDefined => '已完全定义';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 个尺寸或位置未确定',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => '布满图纸';

  @override
  String get pdfScaleHelp => '用于模型。布局保留各自的比例。';

  @override
  String get pdfCutOff => '按此比例图形大于图纸，因此边缘被裁掉。';

  @override
  String get pdfArea => '模型范围';

  @override
  String get pdfAreaAll => '全部';

  @override
  String get pdfAreaView => '窗口显示的部分';

  @override
  String get workshopDrawing => '加工图';

  @override
  String get workshopDrawingMenu => '创建加工图…';

  @override
  String get workshopTitle => '标题';

  @override
  String get workshopNumber => '图号';

  @override
  String get workshopRevision => '版本';

  @override
  String get workshopMaterial => '材料';

  @override
  String get workshopFinish => '表面处理';

  @override
  String get workshopDrawnBy => '绘图人';

  @override
  String get workshopDate => '日期';

  @override
  String get workshopHidden => '隐藏线';

  @override
  String get workshopTangent => '折弯起始线';

  @override
  String get workshopSection => '剖视图';

  @override
  String workshopSectionName(String letters) {
    return '剖面 $letters';
  }

  @override
  String get workshopIsometric => '等轴测';

  @override
  String get workshopBend => '折弯';

  @override
  String get workshopSheet => '图纸';

  @override
  String get sketchHintTrim => '单击直线、圆弧或圆上要剪掉的部分。';

  @override
  String get viewPerspective => '透视';

  @override
  String get sketchHintNew => '为平板绘制封闭轮廓，或绘制零件的开放侧视图以折弯成形。';

  @override
  String get sheetProfile => '轮廓线';

  @override
  String get sheetEditProfile => '编辑轮廓线';

  @override
  String get sheetProfileFlip => '板材在线的另一侧';

  @override
  String get sheetProfileDrives => '其长度和折弯由轮廓线决定。';

  @override
  String get assembly => '装配';

  @override
  String assemblyPart(int number) {
    return '零件 $number';
  }

  @override
  String get assemblyNoParts => '此图形中没有三维零件。';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个零件',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => '选择';

  @override
  String get assemblyDrag => '拖动';

  @override
  String get assemblyFit => '配合';

  @override
  String get assemblySelectHint => '单击零件以选择。按住 Shift 可添加更多。';

  @override
  String get assemblyDragHint => '拖动零件，使其沿您抓住的面滑动。';

  @override
  String get assemblyFitFirst => '单击要移动的零件上的面、孔或边。';

  @override
  String assemblyFitSecond(String part) {
    return '单击另一零件上的目标位置。$part 将移动。';
  }

  @override
  String get assemblyRefused => '无法与之前的配合同时满足。';

  @override
  String get assemblyDistance => '两者间距';

  @override
  String get assemblyFlip => '翻转';

  @override
  String get assemblyNoneSelected => '未选择零件';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 个零件',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => '移动';

  @override
  String get assemblyAngle => '角度';

  @override
  String assemblyTurn(String axis) {
    return '绕 $axis 轴旋转';
  }

  @override
  String get assemblyTurned => '旋转';

  @override
  String get assemblyCopies => '成行复制';

  @override
  String get assemblyCount => '副本数量';

  @override
  String get assemblySpacing => '间距';

  @override
  String get assemblyCopy => '复制';

  @override
  String get assemblyCheck => '检查';

  @override
  String get assemblyClashes => '检查干涉';

  @override
  String get assemblyNoClash => '没有零件重叠。';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 对零件重叠',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个零件的表面有缺口，因此其检查结果不确定。',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return '深度至少 $depth';
  }

  @override
  String get assemblyPartsList => '零件清单';

  @override
  String get assemblyItem => '序号';

  @override
  String get assemblyName => '名称';

  @override
  String get assemblyQuantity => '数量';

  @override
  String get assemblySize => '外形尺寸';

  @override
  String get assemblyCopyList => '复制为文本';

  @override
  String get lasercutMenu => '创建激光切割文件…';

  @override
  String get lasercutFile => '激光切割文件';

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
      other: '已略过 $countString 个实体：它们不是由一张板折弯而成的。',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone => '这里没有可切割的钣金零件。请选择一个零件，或打开包含三维零件的图纸。';

  @override
  String get visualStyle => '视觉样式';

  @override
  String get styleRealistic => '真实';

  @override
  String get styleConceptual => '概念';

  @override
  String get styleShadesOfGray => '灰度';

  @override
  String get styleXRay => 'X 射线';

  @override
  String get styleSketchy => '勾画';

  @override
  String get styleNeedsViewport => '请先选择一个视口。';

  @override
  String get editPart => '编辑零件';

  @override
  String get turnOffLayer => '关闭';

  @override
  String get sheetNewPart => '新建零件';

  @override
  String get sheetHistory => '历史记录';

  @override
  String get sheetExport => '导出';

  @override
  String get sheetClickEdge => '请单击零件的一条边。';

  @override
  String get sheetRename => '重命名';

  @override
  String get sheetRollBack => '回退到此处';

  @override
  String get sheetShowWhole => '显示整个零件';

  @override
  String get sheetLeaveOut => '抑制';

  @override
  String get sheetPutBack => '取消抑制';

  @override
  String get sheetFeatureMenu => '选项';

  @override
  String get sheetOtherStep => '无法在此更改';

  @override
  String get snapNextPoint => '下一点的捕捉';

  @override
  String get copyHistory => '复制历史记录';

  @override
  String get solidFaceAdd => '在面上添加';

  @override
  String get solidFaceCut => '从面上切除';

  @override
  String get solidPickFace => '单击一个平面以在其上绘制草图。';

  @override
  String get solidFaceGone => '绘制此草图的面已不存在，因此它保持在原来的位置。';

  @override
  String get solidSketchHint => '绘制一个或多个闭合轮廓。';

  @override
  String get closeTab => '关闭标签页';

  @override
  String get closeOtherTabs => '关闭其他';

  @override
  String get closeTabsToRight => '关闭右侧标签页';

  @override
  String get closeAllTabs => '全部关闭';

  @override
  String get sortTabsByName => '按名称排序标签页';

  @override
  String get viewAllTabs => '查看所有标签页';

  @override
  String get openTabs => '打开的标签页';

  @override
  String get tabs => '标签页';

  @override
  String get selectTabs => '选择标签页';

  @override
  String get searchTabs => '搜索标签页';

  @override
  String get clearTabSearch => '清除搜索';

  @override
  String get noMatchingTabs => '没有匹配的标签页';

  @override
  String get closeSelectedTabs => '关闭所选';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString 个已打开';
  }

  @override
  String get saveCopies => '保存副本';

  @override
  String get saveChangesTitle => '是否保存更改?';

  @override
  String get dontSave => '不保存';

  @override
  String get saveAll => '全部保存';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 个文档有未保存的更改。',
      one: '一个文档有未保存的更改。',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => '在文件夹中显示';

  @override
  String get couldNotShowInFolder => '无法在文件夹中显示该文件。';

  @override
  String get sheetAddBend => '添加折弯';

  @override
  String sheetBend(int number) {
    return '折弯 $number';
  }

  @override
  String get sheetFromEdge => '到边的距离';

  @override
  String get partFinishTip => '将零件放入图纸并返回';

  @override
  String get partSaveFile => '保存为零件文件…';

  @override
  String get dockLeft => '停靠到左侧';

  @override
  String get dockRight => '停靠到右侧';

  @override
  String get dockTop => '停靠到顶部';

  @override
  String get dockBottom => '停靠到底部';

  @override
  String get dockFloat => '浮动';

  @override
  String get dockCollapse => '折叠';

  @override
  String get dockExpand => '展开';

  @override
  String get dockReset => '重置面板布局';

  @override
  String get panels => '面板';

  @override
  String get commandLinePanel => '命令行';

  @override
  String get solidThroughAll => '完全贯穿';

  @override
  String get assemblyFits => '配合';

  @override
  String get assemblyRemoveFit => '删除配合';

  @override
  String get assemblyFixed => '固定位置';

  @override
  String get photoTitle => '描摹照片';

  @override
  String get photoSheet => '标记纸';

  @override
  String get photoFile => '照片';

  @override
  String get photoStepPrint => '按实际大小打印标记纸。';

  @override
  String get photoStepLay => '将零件平放在方块之间，使用来自四周的柔和光线。浓重的阴影会使边缘偏移。';

  @override
  String get photoStepTake => '从上方拍照，让所有方块都在画面中。';

  @override
  String get photoRulerAcross => '尺子，横向';

  @override
  String get photoRulerDown => '尺子，纵向';

  @override
  String get photoRulerHelp => '打印机很少完全保持尺寸。请测量两条打印的线，并输入尺子的读数。';

  @override
  String get photoEdge => '边缘深浅';

  @override
  String get photoRound => '尺寸取整到';

  @override
  String get photoLeaveOut => '单击孔可将其排除。';

  @override
  String get photoMakePart => '创建钣金零件';

  @override
  String get photoPlace => '添加到图形';

  @override
  String get photoUnreadable => '无法在此打开这张图片。请尝试 JPEG 或 PNG。';

  @override
  String get photoNoSheet => '未找到标记纸。至少要有四个方块清晰且完整可见。';

  @override
  String get photoNotFlat => '方块对不齐。请将纸放平后重新拍照。';

  @override
  String get photoNoPart => '纸上未找到零件。请尝试调整边缘深浅。';

  @override
  String get photoCutOff => '零件盖住了方块。请使用更大的纸，或将零件移到中间。';

  @override
  String sheetCut(int number) {
    return '切割 $number';
  }

  @override
  String get scanOpen => '打开';

  @override
  String get scanUnits => '文件中的单位';

  @override
  String get scanUp => '向上';

  @override
  String scanSize(String size) {
    return '尺寸：$size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 个点',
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
      other: '$countString 个三角形',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '点太多，因此每 $countString 个点显示 1 个。';
  }

  @override
  String get scanCompressed => '无法打开压缩的 LAZ 扫描。请导出为 LAS。';

  @override
  String get scanEmpty => '文件中没有点。';

  @override
  String get scanUnreadable => '文件已损坏，或不是 DartCAD 支持的扫描类型。';

  @override
  String scanKeepBeside(String files) {
    return '请将此扫描与图纸放在同一文件夹中：$files';
  }

  @override
  String get ribbonHome => '默认';

  @override
  String get ribbonInsert => '插入';

  @override
  String get ribbonAnnotate => '注释';

  @override
  String get ribbonView => '视图';

  @override
  String get ribbonOutput => '输出';

  @override
  String get ribbonLayout => '布局';

  @override
  String get ribbonBlock => '块编辑器';

  @override
  String get ribbonCollapse => '折叠功能区';

  @override
  String get ribbonExpand => '展开功能区';

  @override
  String get ribbonSelection => '选择';

  @override
  String get ribbonUtilities => '实用工具';

  @override
  String get ribbonClipboard => '剪贴板';

  @override
  String get ribbonMarkup => '标记';

  @override
  String get ribbonCombine => '组合';

  @override
  String get ribbonEdges => '边';

  @override
  String get ribbonNavigate => '导航';

  @override
  String get ribbonViews2d => '二维视图';

  @override
  String get ribbonViewports => '视口';

  @override
  String get toolPolarArray => '环形阵列';

  @override
  String get toolDimLinear => '线性';

  @override
  String get toolDimAligned => '对齐';

  @override
  String get toolDimOrdinate => '坐标标注';

  @override
  String get toolDimContinue => '连续';

  @override
  String get toolDimBaseline => '基线';

  @override
  String get toolLayerIsolate => '隔离图层';

  @override
  String get toolLayerRestore => '恢复图层';

  @override
  String get toolLayerOff => '关闭图层';

  @override
  String get toolCopyClip => '复制到剪贴板';

  @override
  String get toolList => '列表';

  @override
  String get toolCoordinates => '坐标';

  @override
  String get toolCalculator => '计算器';

  @override
  String get toolFind => '查找';

  @override
  String get toolNewLayout => '新建布局';

  @override
  String get toolModelSpace => '视口中的模型';

  @override
  String get toolFilletEdge => '圆角边';

  @override
  String get toolChamferEdge => '倒角边';

  @override
  String get ribbonBends => '折弯';

  @override
  String get ribbonCutouts => '孔和冲压';

  @override
  String get ribbonCustomize => '自定义功能区';

  @override
  String get ribbonCustomizeHint => '将工具和分组拖到所需位置，或双击工具以添加。';

  @override
  String get ribbonFindTool => '查找工具';

  @override
  String get ribbonAdd => '添加到功能区';

  @override
  String get ribbonRemove => '从功能区移除';

  @override
  String get ribbonLarge => '大按钮';

  @override
  String get ribbonMoveUp => '上移';

  @override
  String get ribbonMoveDown => '下移';

  @override
  String get ribbonNewTab => '新选项卡';

  @override
  String get ribbonNewGroup => '新分组';

  @override
  String get ribbonShowTab => '显示此选项卡';

  @override
  String get ribbonHideTab => '隐藏此选项卡';

  @override
  String get ribbonReset => '恢复标准设置';

  @override
  String get theme => '主题';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get sheetAddBead => '压筋';

  @override
  String sheetBead(int number) {
    return '压筋 $number';
  }

  @override
  String get sheetSection => '横截面';

  @override
  String get sheetSectionRound => '圆形';

  @override
  String get sheetSectionFlat => '平底';

  @override
  String get sheetSectionV => 'V 形';

  @override
  String get moveToNewWindow => '移至新窗口';

  @override
  String get newWindow => '新建窗口';

  @override
  String get newView => '此图纸的新视图';

  @override
  String partEditing(String name) {
    return '正在编辑 $name';
  }

  @override
  String get paperTitle => '描摹图纸';

  @override
  String get paperStepTake => '打开扫描件，或从上方拍摄且包含纸张四个角的照片。';

  @override
  String get paperStepSize => '选择纸张大小，或输入一条线的真实长度。';

  @override
  String get paperOther => '其他';

  @override
  String get paperCorners => '移动角点';

  @override
  String get paperUseCorners => '使用这些角点';

  @override
  String get paperCornersHelp => '将每个控点拖到纸张的一角附近，它随后会对齐到纸边。';

  @override
  String get paperSmooth => '平滑抖动的线条';

  @override
  String get paperLetters => '保留文字';

  @override
  String get paperLength => '长度';

  @override
  String get paperDiameter => '直径';

  @override
  String get paperRadius => '半径';

  @override
  String get paperSizeHelp => '单击一条线并输入其真实长度以设定比例。';

  @override
  String get paperNoLines => '未找到线条。请尝试调整边缘深浅。';

  @override
  String get sheetAddStiffener => '加强筋';

  @override
  String sheetStiffener(int number) {
    return '加强筋 $number';
  }

  @override
  String get sheetAlongBend => '沿折弯的距离';

  @override
  String get sheetStiffenerLength => '每侧长度';

  @override
  String get ribbonModify3d => '三维修改';

  @override
  String get ribbonRotateAxis => '绕直线旋转';

  @override
  String get namedSizes => '命名尺寸';

  @override
  String get namedSizesHint =>
      '尺寸可以是数字、名称或公式，例如 width / 2 - 1.5。在此处更改后，所有使用它的地方都会随之更改。';

  @override
  String get namedSizesFormula => '尺寸或公式';

  @override
  String get namedSizesValue => '值';

  @override
  String get sheetBendRule => '展开依据';

  @override
  String get sheetOtherBends => '其他折弯';

  @override
  String sheetEditBendTable(int count) {
    return '编辑折弯表 ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return '不在表中的折弯: $count';
  }

  @override
  String get sheetBendTableHelp => '针对每种厚度、内半径和角度测得的折弯。中间的半径和角度会自动计算。';

  @override
  String get importCsv => '导入 CSV…';

  @override
  String get exportCsv => '导出 CSV…';

  @override
  String get sheetBendTableColumns =>
      '第一行必须是列名: Thickness、Radius、Angle，以及 K-factor、Allowance 或 Deduction。';

  @override
  String sheetBendTableLine(int line) {
    return '第 $line 行不是折弯。';
  }

  @override
  String get history3d => '零件与历史';

  @override
  String get historyFilterHint => '筛选零件和步骤';

  @override
  String get historyNone => '此图纸没有三维零件。';

  @override
  String get historyNoMatch => '没有匹配的零件或步骤。';

  @override
  String get historyEditPart => '编辑零件';

  @override
  String get historyHide => '隐藏';

  @override
  String get historyShow => '显示';

  @override
  String get scanAdd => '添加三维扫描';

  @override
  String get scanFileType => '三维扫描';

  @override
  String get ribbonScans => '三维扫描';

  @override
  String get agents => 'AI 智能体 (MCP)';

  @override
  String get agentsAllow => '允许此计算机上的智能体使用 DartCAD';

  @override
  String get agentsAbout => '只有此计算机上持有密钥的程序才能连接。智能体替换文件之前，DartCAD 会先询问您。';

  @override
  String get agentsConnect => '要连接 Claude Code，请在终端中运行一次此命令：';

  @override
  String get agentsCopy => '复制命令';

  @override
  String get agentsNewKey => '新密钥';

  @override
  String agentsFailed(String error) {
    return '智能体无法连接：$error';
  }

  @override
  String get agentsReplaceTitle => '允许智能体替换此文件吗？';

  @override
  String agentsReplaceBody(String path) {
    return '智能体想要覆盖保存 $path。文件的当前内容将会丢失。';
  }

  @override
  String get viewportOtherView => '其他视图';

  @override
  String get viewportCurrentView => '当前三维视图';

  @override
  String get viewportsFilter => '查找视口';

  @override
  String get viewportsNone => '此布局还没有视口。';

  @override
  String get viewportsNoMatch => '没有匹配的视口。';

  @override
  String get viewportsOnLayout => '打开布局以查看其视口。';

  @override
  String get viewportShowAll => '显示整个模型';

  @override
  String get viewportWorkInside => '在其中工作';

  @override
  String get solidSlant => '倾斜';

  @override
  String get solidSlantDirection => '倾斜方向';

  @override
  String get solidSmooth => '平滑侧面';

  @override
  String get solidSquareStart => '底部垂直';

  @override
  String get solidSquareEnd => '顶部垂直';

  @override
  String get stepAdd => '添加 STEP/IGES/SAT 文件';

  @override
  String get stepFileType => 'STEP/IGES/SAT 文件';

  @override
  String get blockNameTaken => '已有同名的块。';

  @override
  String get blocksFilter => '查找块';

  @override
  String get blocksNoMatch => '没有匹配的块。';

  @override
  String get blockOptions => '块选项';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在图形中放置了 $count 次',
      zero: '图形中未使用',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => '圆弧处每次折弯角度 (°)';

  @override
  String get sheetShellSeam => '接缝朝向 (°)';

  @override
  String get sheetShellOutside => '轮廓为板材外侧';

  @override
  String get linksTitle => '外部参照';

  @override
  String get linksReload => '全部重新加载';

  @override
  String get linkOpen => '打开文件';

  @override
  String get linkFind => '查找文件…';

  @override
  String get linkBind => '并入此图形';

  @override
  String get linkChanged => '文件已更改';

  @override
  String get linkMissing => '未找到文件';

  @override
  String get linkOutside => '位于尚未打开过的文件夹中：请使用“查找文件”';

  @override
  String get linkUnreadable => '无法读取文件';

  @override
  String linksChanged(String names) {
    return '已更改的文件：$names';
  }

  @override
  String linksReloaded(String names) {
    return '已重新加载：$names';
  }

  @override
  String linksNotFound(String names) {
    return '未加载的参照文件：$names';
  }

  @override
  String get linksShow => '显示';

  @override
  String get linkSelf => '图形不能参照自身。';

  @override
  String get chamferBy => '尺寸方式';

  @override
  String get chamferEqual => '等距离';

  @override
  String get chamferTwo => '两个距离';

  @override
  String get chamferAngle => '距离和角度';

  @override
  String get chamferSwap => '交换两侧';

  @override
  String get chamferSecond => '第二距离';

  @override
  String get toolThread => '螺纹';

  @override
  String get threadSize => '螺纹规格';

  @override
  String get threadPitch => '螺距';

  @override
  String get threadWhole => '全长';

  @override
  String get threadRemove => '移除螺纹';

  @override
  String get devTools => '开发者工具';

  @override
  String sheetBody(int number) {
    return '合并实体 $number';
  }

  @override
  String get threadNone => '无';

  @override
  String get solidPulled => '拉出的面';

  @override
  String get solidPushed => '推入的面';

  @override
  String get cutViewOff => '停止剖开';

  @override
  String get shellRemove => '重新填实';

  @override
  String get propDensity => '密度 (g/cm³)';

  @override
  String get propWeight => '重量 (kg)';

  @override
  String get crashTitle => 'DartCAD 上次崩溃了';

  @override
  String get crashQuestion => '是否发送这份报告，帮助解决问题？只会发送以下内容。';

  @override
  String get crashSend => '发送';

  @override
  String get crashDecline => '不发送';

  @override
  String get crashSent => '已发送崩溃报告';

  @override
  String get crashFailure => '无法发送报告。请检查网络连接后重试。';

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get crashWebTitle => '上次使用 DartCAD 时发生了错误';

  @override
  String get saveAsDwg => '另存为 DWG…';

  @override
  String get dwgCheckFile => '另存为 DWG 是一项新功能。正式使用前，请在目标 CAD 软件中检查副本。';

  @override
  String get dwgInUse => '此文件已打开';

  @override
  String get dwgChooseAnother => '选择其他名称';

  @override
  String get dwgTransparency => '将失去透明度的对象和图层';

  @override
  String get dwgClip => '裁剪边界';

  @override
  String get dwgLinks => '对象间的关联';

  @override
  String get dwgPartEdits => '副本不会包含对零件的所有更改。';

  @override
  String get dwgOtherData => '其他程序保存但 DartCAD 不显示的数据';

  @override
  String get dwgCopyTitle => '保存 DWG 副本？';

  @override
  String get dwgNearestColor => '改为 255 种标准色中最接近的颜色';

  @override
  String get dwgRenamed => '重命名的项目';

  @override
  String get dwgViewportLayers => '视口图层设置';

  @override
  String get dwgSolidEdges => '仅保留边的三维实体';

  @override
  String get dwgSolidFaces => '三维实体的面';

  @override
  String dwgCheckLinks(String names) {
    return '无法验证副本中的以下参照路径\n$names';
  }
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => '檢視和編輯 DWG、DXF 和 DGN 圖面';

  @override
  String get openDrawing => '開啟圖面';

  @override
  String get newDrawing => '新圖面';

  @override
  String get sampleModel => '範例模型';

  @override
  String dropHint(String shortcut) {
    return '或將檔案拖放到這裡 · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018、DXF、DGN V7 和 V8、STEP、IGES、SAT、PDF';

  @override
  String get recentFiles => '最近使用';

  @override
  String get clearRecent => '清除';

  @override
  String get removeFromList => '從清單中移除';

  @override
  String get cancel => '取消';

  @override
  String get ok => '確定';

  @override
  String get close => '關閉';

  @override
  String get discardTitle => '捨棄變更？';

  @override
  String discardBody(String name) {
    return '$name 有尚未儲存的變更。';
  }

  @override
  String get discard => '捨棄';

  @override
  String overwriteTitle(String name) {
    return '覆寫 $name？';
  }

  @override
  String overwriteOmitted(String items) {
    return '將從檔案中移除：$items';
  }

  @override
  String overwriteSimplified(String items) {
    return '將以簡化形式儲存：$items';
  }

  @override
  String get overwriteUnreadable => '此檔案的部分內容無法讀取，將會遺失。';

  @override
  String dgnUnsaved(String items) {
    return '無法儲存為 DGN 的變更：$items';
  }

  @override
  String get dgnCheckFile => '儲存為 DGN 是新功能。正式使用前，請先在 MicroStation 中檢查儲存的檔案。';

  @override
  String get saveCopy => '儲存副本…';

  @override
  String get overwrite => '覆寫';

  @override
  String get untitled => '未命名';

  @override
  String get drawing => '圖面';

  @override
  String get dxfFileType => 'DXF 圖面';

  @override
  String get dgnFileType => 'DGN 圖面';

  @override
  String get drawingsFileType => '圖面';

  @override
  String couldNotSave(String name, String error) {
    return '無法儲存 $name：$error';
  }

  @override
  String saved(String name) {
    return '已儲存 $name';
  }

  @override
  String couldNotOpenPicker(String error) {
    return '無法開啟檔案選擇器：$error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '無法讀取 $name。檔案可能已被移動或刪除。';
  }

  @override
  String partsUnreadable(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '此圖面有部分內容無法讀取（$countString 個錯誤）。請參閱圖面資訊。',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name：$message';
  }

  @override
  String get notADrawing => '不是 DWG、DXF、DGN、STEP、IGES、SAT 或 PDF 檔案';

  @override
  String couldNotRead(String name, String error) {
    return '無法讀取 $name：$error';
  }

  @override
  String opening(String name) {
    return '正在開啟 $name…';
  }

  @override
  String get dropToOpen => '拖放 DWG、DXF、DGN、STEP、IGES、SAT 或 PDF 檔案以開啟';

  @override
  String get info => '資訊';

  @override
  String get dismiss => '關閉';

  @override
  String repeatCommand(String command) {
    return '重複 $command';
  }

  @override
  String get undo => '復原';

  @override
  String undoNamed(String label) {
    return '復原 $label';
  }

  @override
  String get redo => '重做';

  @override
  String redoNamed(String label) {
    return '重做 $label';
  }

  @override
  String get deselectAll => '全部取消選取';

  @override
  String get selectAll => '全選';

  @override
  String get undoPaste => '貼上';

  @override
  String get propertiesTab => '性質';

  @override
  String get layersTab => '圖層';

  @override
  String get zoomOut => '縮小（−）';

  @override
  String get zoomIn => '放大（+）';

  @override
  String get zoomExtentsHome => '實際範圍縮放（Home）';

  @override
  String get zoomExtents => '實際範圍縮放';

  @override
  String get zoomSelection => '縮放至所選物件';

  @override
  String get propertiesAndLayers => '性質和圖層';

  @override
  String get fileMenu => '檔案';

  @override
  String get openFile => '開啟…';

  @override
  String get save => '儲存';

  @override
  String get saveAsDxf => '另存為 DXF…';

  @override
  String get saveAsDgn => '另存為 DGN…';

  @override
  String get addShxFonts => '新增字型…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已新增 $countString 個字型',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => '所選檔案中沒有字型';

  @override
  String get language => '語言';

  @override
  String get languageSystem => '系統預設';

  @override
  String get toolSelect => '選取';

  @override
  String get toolPan => '平移';

  @override
  String get toolZoomWindow => '視窗縮放（Z）';

  @override
  String get toolMeasure => '量測（DI）';

  @override
  String get showLineweights => '顯示線粗';

  @override
  String get darkBackground => '深色背景';

  @override
  String get backgroundColors => '背景顏色';

  @override
  String get colorTypedHint =>
      '選擇一種顏色，或輸入 #F5F0E1、245,240,225 這樣的顏色。圖面和列印不會改變。';

  @override
  String get colorBlack => '黑';

  @override
  String get colorCream => '米色';

  @override
  String get displayMenu => '顯示';

  @override
  String get drawingInfo => '圖面資訊';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '圖面資訊（$countString 則讀取訊息）',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => '繪製和修改';

  @override
  String get paletteDraw => '繪製';

  @override
  String get paletteModify => '修改';

  @override
  String get hintDragZoomBox => '拖曳出方框以縮放至該處';

  @override
  String get hintMeasureFirstClick => '按一下第一點 · 鎖點至頂點';

  @override
  String get hintMeasureFirstTap => '點選第一點 · 鎖點至頂點';

  @override
  String get hintMeasureSecondClick => '按一下第二點';

  @override
  String get hintMeasureSecondTap => '點選第二點';

  @override
  String get doneEsc => '完成（Esc）';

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
      other: '$visibleString/$totalString 個圖層',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已選取 $countString 個';
  }

  @override
  String get statusGrid => '格線';

  @override
  String get statusSnap => '鎖點';

  @override
  String get statusPolar => '極座標';

  @override
  String get statusOsnap => '物件鎖點';

  @override
  String get statusOrtho => '正交';

  @override
  String get statusGridTooltip => '顯示格線（F7）';

  @override
  String get statusSnapTooltip => '鎖點至格線（F9）';

  @override
  String statusPolarTooltip(String angle) {
    return '極座標追蹤，$angle（F10）';
  }

  @override
  String get statusOsnapTooltip => '物件鎖點（F3）';

  @override
  String get statusOrthoTooltip => '正交模式（F8）';

  @override
  String get typeACommand => '輸入指令';

  @override
  String get typeAValue => '輸入值';

  @override
  String get valueHint => '值、x,y 或 @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => '格式';

  @override
  String get infoVersion => '版本';

  @override
  String get infoUnits => '單位';

  @override
  String get infoModelEntities => '模型物件';

  @override
  String get infoLayers => '圖層';

  @override
  String get infoBlocks => '圖塊';

  @override
  String get infoLayouts => '配置';

  @override
  String get infoNone => '無';

  @override
  String get unitsNotSet => '未設定';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': '英吋',
      'feet': '英呎',
      'miles': '英哩',
      'millimeters': '公釐',
      'centimeters': '公分',
      'meters': '公尺',
      'kilometers': '公里',
      'other': '無單位',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => '讀取時沒有問題。';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '讀取訊息（$countString）';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…還有 $countString 則';
  }

  @override
  String get noSelection => '未選取';

  @override
  String get currentLayer => '目前圖層';

  @override
  String get selectionHelp => '選取物件以檢視和變更其性質。按一下即可點選，從左向右拖曳為視窗選取，從右向左拖曳為框選。';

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

    return '全部（$countString）';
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
  String get sectionGeometry => '幾何圖形';

  @override
  String get sectionAttributes => '屬性';

  @override
  String get propLayer => '圖層';

  @override
  String get propColor => '顏色';

  @override
  String get propLinetype => '線型';

  @override
  String get propLineweight => '線粗';

  @override
  String get varies => '*多種*';

  @override
  String lineweightMm(String value) {
    return '$value mm';
  }

  @override
  String get propStartX => '起點 X';

  @override
  String get propStartY => '起點 Y';

  @override
  String get propEndX => '終點 X';

  @override
  String get propEndY => '終點 Y';

  @override
  String get propLength => '長度';

  @override
  String get propAngle => '角度';

  @override
  String get propCenterX => '中心點 X';

  @override
  String get propCenterY => '中心點 Y';

  @override
  String get propRadius => '半徑';

  @override
  String get propDiameter => '直徑';

  @override
  String get propCircumference => '圓周';

  @override
  String get propArea => '面積';

  @override
  String get propStartAngle => '起始角度';

  @override
  String get propEndAngle => '終止角度';

  @override
  String get propArcLength => '弧長';

  @override
  String get propVertices => '頂點';

  @override
  String get propClosed => '封閉';

  @override
  String get propGlobalWidth => '全域寬度';

  @override
  String get propContents => '內容';

  @override
  String get propHeight => '高度';

  @override
  String get propRotation => '旋轉';

  @override
  String get propPosition => '位置';

  @override
  String get propName => '名稱';

  @override
  String get propScale => '比例';

  @override
  String get propScaleX => 'X 比例';

  @override
  String get propScaleY => 'Y 比例';

  @override
  String get propAttribute => '屬性';

  @override
  String get propTag => '標籤';

  @override
  String get propPrompt => '提示';

  @override
  String get propDefault => '預設值';

  @override
  String get propInvisible => '不可見';

  @override
  String get propConstant => '固定';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => '範圍最小值';

  @override
  String get propExtentsMax => '範圍最大值';

  @override
  String get editText => '編輯文字';

  @override
  String get editAttributes => '編輯屬性';

  @override
  String get editDefinition => '編輯屬性定義';

  @override
  String hintEditingBlock(String name) {
    return '正在編輯圖塊 $name。變更會顯示在所有放置處。';
  }

  @override
  String get closeBlock => '關閉圖塊';

  @override
  String get attributesNeedBlock => '請先選取帶有屬性的圖塊。';

  @override
  String get editNeedsText => '請先選取文字。';

  @override
  String get cut => '剪下';

  @override
  String get sheetMetal => '鈑金';

  @override
  String get sheetNeedsOutline => '請先選取一個封閉輪廓。其內部的封閉形狀將成為孔。';

  @override
  String get sheetPart => '零件';

  @override
  String get sheetThickness => '厚度';

  @override
  String get sheetBendRadius => '折彎半徑';

  @override
  String get sheetKFactor => 'K 係數';

  @override
  String get sheetAddFlange => '新增凸緣';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '凸緣 $numberString';
  }

  @override
  String get sheetDirection => '方向';

  @override
  String get sheetUp => '向上';

  @override
  String get sheetDown => '向下';

  @override
  String get sheetBendOutside => '折彎在外';

  @override
  String get sheetMaterialOutside => '材料在外';

  @override
  String get sheetMaterialInside => '材料在內';

  @override
  String get sheetStartInset => '起點內縮';

  @override
  String get sheetEndInset => '終點內縮';

  @override
  String get sheetRelief => '折彎離隙';

  @override
  String get sheetReliefNone => '無';

  @override
  String get sheetReliefRectangular => '矩形';

  @override
  String get sheetReliefRound => '圓形';

  @override
  String get sheetUnbend => '展平折彎';

  @override
  String get sheetFlat => '展平';

  @override
  String get sheetFolded => '折疊';

  @override
  String get sheetFlatPattern => '展開圖';

  @override
  String get sheetFlatSize => '尺寸';

  @override
  String get sheetBendTable => '折彎表';

  @override
  String get sheetAllowance => '折彎裕度';

  @override
  String get sheetDeduction => '折彎扣除';

  @override
  String get sheetProblemOverlap => '凸緣在展開圖中重疊。';

  @override
  String get sheetProblemHoleOutside => '有孔超出邊緣。';

  @override
  String get sheetProblemHoleNearBend => '有孔離折彎太近，會變形。';

  @override
  String get sheetSquared => '此零件的側壁在轉角處沿板厚斜切相接。這裡改為垂直切斷，寬度與內側相同。';

  @override
  String sheetCantMake(String reason) {
    return '無法製作：$reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => '上視';

  @override
  String get sheetViewFront => '前視';

  @override
  String get sheetViewRight => '右視';

  @override
  String get sheetOpenPart => '開啟零件…';

  @override
  String get sheetPlaceFlat => '將展開圖放入圖面';

  @override
  String get sheetExportStl => '匯出折彎零件 (STL)…';

  @override
  String get sheetPartFileType => '鈑金零件';

  @override
  String get exportPdf => '匯出為 PDF…';

  @override
  String get print => '列印…';

  @override
  String get exportPdfTitle => '匯出為 PDF';

  @override
  String get printTitle => '列印';

  @override
  String get exportButton => '匯出';

  @override
  String get printPreview => '預覽';

  @override
  String get pdfSheets => '圖紙';

  @override
  String get pdfPaper => '圖紙大小';

  @override
  String get pdfPaperFromDrawing => '依圖面設定';

  @override
  String get pdfPaperFit => '圖面會縮放以符合紙張。';

  @override
  String get pdfColors => '顏色';

  @override
  String get pdfColorsDrawn => '與圖面相同';

  @override
  String get pdfColorsGray => '灰階';

  @override
  String get pdfColorsBlack => '全部黑色';

  @override
  String get pdfFileType => 'PDF 文件';

  @override
  String get preparingPdf => '正在準備 PDF…';

  @override
  String pdfMissingCharacters(String characters) {
    return '以下字元無法包含，顯示為 ?：$characters';
  }

  @override
  String pdfMissingImages(String files) {
    return '未包含的影像：$files';
  }

  @override
  String couldNotPrint(String error) {
    return '無法列印：$error';
  }

  @override
  String get sheetBase => '基板';

  @override
  String get sheetAddHem => '新增摺邊';

  @override
  String get sheetStartMiter => '起點斜接角';

  @override
  String get sheetEndMiter => '終點斜接角';

  @override
  String get sheetReliefWidth => '離隙寬度';

  @override
  String get sheetReliefDepth => '離隙深度';

  @override
  String get sheetMeasure => '長度起點';

  @override
  String get sheetMeasureOutside => '外側面';

  @override
  String get sheetMeasureTangent => '折彎末端';

  @override
  String get sheetMeasureInside => '內側面';

  @override
  String get sheetBendOffset => '偏移';

  @override
  String get sheetEdgeOptions => '邊選項';

  @override
  String get sheetRadiusType => '半徑類型';

  @override
  String get sheetRadiusInside => '內側';

  @override
  String get sheetRadiusOutside => '外側';

  @override
  String get sheetAngleType => '角度類型';

  @override
  String get sheetAngleBend => '折彎角度';

  @override
  String get sheetAngleIncluded => '夾角';

  @override
  String get sheetBendTangent => '與折彎相切';

  @override
  String get sheetStartExtension => '起點延伸';

  @override
  String get sheetEndExtension => '終點延伸';

  @override
  String get sheetAsPart => '與零件相同';

  @override
  String get sheetAddEdge => '再折彎一條邊';

  @override
  String sheetHole(int number) {
    return '孔 $number';
  }

  @override
  String get sheetRoundHole => '圓孔';

  @override
  String get sheetRectangularHole => '矩形孔';

  @override
  String get sheetWidth => '寬度';

  @override
  String get sheetStartCorner => '起點角';

  @override
  String get sheetEndCorner => '終點角';

  @override
  String get sheetCornerOpen => '開放';

  @override
  String get sheetCornerMeet => '邊緣相接';

  @override
  String get sheetCornerCovers => '蓋住另一個';

  @override
  String get sheetCornerCovered => '被另一個蓋住';

  @override
  String get sheetGap => '間隙';

  @override
  String get sheetCloseCorners => '閉合角';

  @override
  String get propWidth => '寬度';

  @override
  String get propViewLocked => '視圖已鎖定';

  @override
  String get propViewOn => '開';

  @override
  String get propFrozenLayers => '凍結的圖層';

  @override
  String statusHidden(int count) {
    return '已隱藏 $count 個';
  }

  @override
  String get solids => '實體';

  @override
  String get solidAdd => '新增';

  @override
  String get solidBox => '方塊';

  @override
  String get solidWedge => '楔形體';

  @override
  String get solidCylinder => '圓柱體';

  @override
  String get solidCone => '圓錐體';

  @override
  String get solidSphere => '球體';

  @override
  String get solidTorus => '圓環體';

  @override
  String get solidExtrusion => '擠出體';

  @override
  String get solidRevolution => '迴轉體';

  @override
  String get solidExtrude => '擠出輪廓';

  @override
  String get solidRevolve => '迴轉輪廓';

  @override
  String get solidOutlineHint => '若要擠出或迴轉，請先在圖面中選取封閉輪廓。一併選取的單一直線為迴轉軸。';

  @override
  String get solidTopRadius => '頂面半徑';

  @override
  String get solidTubeRadius => '管半徑';

  @override
  String get solidVolume => '體積';

  @override
  String get solidDelete => '刪除實體';

  @override
  String get solidOpen => '開啟實體…';

  @override
  String get solidExportStep => '匯出 STEP…';

  @override
  String get solidExportStl => '匯出 STL…';

  @override
  String get solidNeedsOutline => '請先選取一個封閉輪廓。';

  @override
  String get statusTrack => '物件追蹤';

  @override
  String get statusTrackTooltip => '物件鎖點追蹤（F11）';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode。按一下右鍵可進行設定';
  }

  @override
  String get viewportLeave => '返回圖紙';

  @override
  String get textStyles => '文字型式';

  @override
  String get textStyle => '文字型式';

  @override
  String get textStyleEdit => '編輯文字型式';

  @override
  String get propFont => '字型';

  @override
  String get fontDefault => '預設字型';

  @override
  String get fontsOfComputer => '使用此電腦的字型…';

  @override
  String get fontBold => '粗體';

  @override
  String get fontItalic => '斜體';

  @override
  String get textFixedHeight => '固定高度（0：詢問）';

  @override
  String get textWidthFactor => '寬度係數';

  @override
  String get textSlant => '傾斜角度 (°)';

  @override
  String get dimStyles => '標註型式';

  @override
  String get dimStyle => '標註型式';

  @override
  String get dimStyleAuto => '自動';

  @override
  String get dimStyleNew => '新增型式';

  @override
  String get dimStyleTaken => '已有同名的型式。';

  @override
  String get dimStyleEdit => '編輯標註型式';

  @override
  String get dimTextHeight => '文字高度';

  @override
  String get dimArrowSize => '箭頭大小';

  @override
  String get dimDecimals => '小數位數';

  @override
  String get dimTrailingZeros => '顯示尾端的零';

  @override
  String get dimScale => '整體比例';

  @override
  String get dimFactor => '測量比例係數';

  @override
  String get dimPrefix => '字首';

  @override
  String get dimSuffix => '字尾';

  @override
  String get dimArrowheads => '箭頭樣式';

  @override
  String get dimArrow => '箭頭';

  @override
  String get dimTick => '斜線';

  @override
  String get dimTextPlace => '文字位置';

  @override
  String get dimTextAbove => '尺寸線上方';

  @override
  String get dimTextInLine => '尺寸線中';

  @override
  String get dimTextBelow => '尺寸線下方';

  @override
  String get dimTextTurn => '文字方向';

  @override
  String get dimTextAlong => '沿尺寸線';

  @override
  String get dimTextLevel => '水平';

  @override
  String get dimLineGap => '與物件的間距';

  @override
  String get dimLinePast => '超出尺寸線';

  @override
  String get sheetAddJog => '新增段差';

  @override
  String sheetJog(int number) {
    return '段差 $number';
  }

  @override
  String get sheetJogKeeps => '零件保持尺寸';

  @override
  String get sheetJogAdds => '增加零件尺寸';

  @override
  String get sheetRoundStamp => '圓形沖壓';

  @override
  String get sheetRectangularStamp => '矩形沖壓';

  @override
  String get sheetAddLouvre => '百葉窗';

  @override
  String sheetStamp(int number) {
    return '沖壓 $number';
  }

  @override
  String sheetLouvre(int number) {
    return '百葉窗 $number';
  }

  @override
  String get sheetDepth => '深度';

  @override
  String get sheetCornerRadius => '圓角半徑';

  @override
  String get sheetOpenBottom => '底部開口';

  @override
  String get sheetMakeStamp => '轉換為沖壓';

  @override
  String get sheetDeleteForm => '刪除';

  @override
  String get sheetProblemFormNoRoom => '沖壓、百葉窗或壓筋離邊緣、折彎、孔或另一個特徵太近。';

  @override
  String get paperPortrait => '直向';

  @override
  String get paperLandscape => '橫向';

  @override
  String get solidUnion => '聯集';

  @override
  String get solidSubtraction => '差集';

  @override
  String get solidIntersection => '交集';

  @override
  String get solidPickOther => '按一下要與之組合的實體。';

  @override
  String get solidPickTool => '按一下要減去的實體。';

  @override
  String get solidSeparate => '分離';

  @override
  String get solidPickEdges => '請先在視圖中按一下邊。';

  @override
  String get solidRestoreEdges => '還原邊';

  @override
  String get view3d => '3D 視圖';

  @override
  String get backToPlan => '返回平面圖';

  @override
  String get viewFrom => '視圖方向';

  @override
  String get viewSouthwest => '西南等角';

  @override
  String get viewSoutheast => '東南等角';

  @override
  String get viewNortheast => '東北等角';

  @override
  String get viewNorthwest => '西北等角';

  @override
  String get viewBottom => '仰視';

  @override
  String get viewBack => '後視';

  @override
  String get viewLeft => '左視';

  @override
  String get styleWireframe => '線架構';

  @override
  String get styleHidden => '隱藏線';

  @override
  String get styleShaded => '描影';

  @override
  String get styleShadedWithEdges => '描影含邊緣';

  @override
  String get importPdf => '匯入 PDF…';

  @override
  String get importPdfAsDrawing => '匯入為圖面…';

  @override
  String get importPdfTitle => '匯入 PDF';

  @override
  String get importButton => '匯入';

  @override
  String get importPdfPages => '頁面';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return '此頁（$pageString）';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '全部 $countString 頁';
  }

  @override
  String get importPdfScale => '比例';

  @override
  String get importPdfScaleHelp => '圖紙上標註的比例，使長度為實際尺寸。';

  @override
  String get importPdfScaleFound => '從 PDF 中取得。';

  @override
  String get importPdfInto => '匯入到';

  @override
  String get importPdfInclude => '包括';

  @override
  String get importPdfText => '文字';

  @override
  String get importPdfFills => '填滿區域';

  @override
  String get importPdfPictures => '影像';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已從 $name 匯入 $countString 個物件',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures => '這是掃描件或影像，因此無法逐條編輯其中的線。';

  @override
  String importPdfLeftOut(String items) {
    return '未包含：$items';
  }

  @override
  String importPdfNothing(String name) {
    return '在 $name 中找不到可匯入的內容';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name 受密碼保護，無法開啟';
  }

  @override
  String picturesNotSaved(String files) {
    return '檔案中不含 PDF 的以下影像：$files';
  }

  @override
  String get sketch => '草圖';

  @override
  String get sketchEdit => '編輯草圖';

  @override
  String get sketchFinish => '完成';

  @override
  String get sketchConflict => '這與其他約束和尺寸無法同時成立。';

  @override
  String get sketchNeedless => '草圖已滿足此條件，不需要新增。';

  @override
  String get sketchHintSelect => '按一下直線和點以加上約束，或拖曳它們。按住 Shift 可加入選取。';

  @override
  String get sketchHintLine => '按一下每條直線的起點和終點。按 Esc 結束。';

  @override
  String get sketchHintRectangle => '按一下兩個對角點。';

  @override
  String get sketchHintCircle => '按一下圓心，再按一下圓上一點。';

  @override
  String get sketchHintArc => '按一下圓弧的兩個端點，再按一下弧上一點。';

  @override
  String get sketchHintFillet => '按一下兩條直線之間的角以倒圓角。';

  @override
  String get sketchHintDimension => '按一下一條直線、一個圓或兩個物件，再按一下尺寸位置。';

  @override
  String get sketchCoincident => '重合';

  @override
  String get sketchParallel => '平行';

  @override
  String get sketchCollinear => '共線';

  @override
  String get sketchEqual => '相等';

  @override
  String get sketchSymmetric => '對稱';

  @override
  String get sketchConcentric => '同心';

  @override
  String get sketchFixed => '固定';

  @override
  String get sketchConstruction => '建構線';

  @override
  String get sketchConstraints => '約束';

  @override
  String get sketchPickFirst => '選取直線、圓或點以加上約束。';

  @override
  String get sketchDimensions => '尺寸';

  @override
  String get sketchDefined => '已完全定義';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '還有 $count 個尺寸或位置未確定',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => '佈滿圖紙';

  @override
  String get pdfScaleHelp => '用於模型。配置保留各自的比例。';

  @override
  String get pdfCutOff => '依此比例圖面大於圖紙，因此邊緣被裁掉。';

  @override
  String get pdfArea => '模型範圍';

  @override
  String get pdfAreaAll => '全部';

  @override
  String get pdfAreaView => '視窗顯示的部分';

  @override
  String get workshopDrawing => '加工圖';

  @override
  String get workshopDrawingMenu => '建立加工圖…';

  @override
  String get workshopTitle => '標題';

  @override
  String get workshopNumber => '圖號';

  @override
  String get workshopRevision => '版次';

  @override
  String get workshopMaterial => '材料';

  @override
  String get workshopFinish => '表面處理';

  @override
  String get workshopDrawnBy => '繪圖者';

  @override
  String get workshopDate => '日期';

  @override
  String get workshopHidden => '隱藏線';

  @override
  String get workshopTangent => '折彎起始線';

  @override
  String get workshopSection => '剖視圖';

  @override
  String workshopSectionName(String letters) {
    return '剖面 $letters';
  }

  @override
  String get workshopIsometric => '等角視圖';

  @override
  String get workshopBend => '折彎';

  @override
  String get workshopSheet => '圖紙';

  @override
  String get sketchHintTrim => '按一下直線、圓弧或圓上要剪掉的部分。';

  @override
  String get viewPerspective => '透視';

  @override
  String get sketchHintNew => '為平板繪製封閉輪廓，或繪製零件的開放側視圖以折彎成形。';

  @override
  String get sheetProfile => '輪廓線';

  @override
  String get sheetEditProfile => '編輯輪廓線';

  @override
  String get sheetProfileFlip => '板材在線的另一側';

  @override
  String get sheetProfileDrives => '其長度和折彎由輪廓線決定。';

  @override
  String get assembly => '組裝';

  @override
  String assemblyPart(int number) {
    return '零件 $number';
  }

  @override
  String get assemblyNoParts => '此圖面中沒有 3D 零件。';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個零件',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => '選取';

  @override
  String get assemblyDrag => '拖曳';

  @override
  String get assemblyFit => '配合';

  @override
  String get assemblySelectHint => '按一下零件即可選取。按住 Shift 可加入更多。';

  @override
  String get assemblyDragHint => '拖曳零件，使其沿著您抓住的面滑動。';

  @override
  String get assemblyFitFirst => '按一下要移動的零件上的面、孔或邊。';

  @override
  String assemblyFitSecond(String part) {
    return '按一下另一個零件上的目標位置。$part 將會移動。';
  }

  @override
  String get assemblyRefused => '無法與先前的配合同時成立。';

  @override
  String get assemblyDistance => '兩者間距';

  @override
  String get assemblyFlip => '翻轉';

  @override
  String get assemblyNoneSelected => '未選取零件';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已選取 $count 個零件',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => '移動';

  @override
  String get assemblyAngle => '角度';

  @override
  String assemblyTurn(String axis) {
    return '繞 $axis 軸旋轉';
  }

  @override
  String get assemblyTurned => '旋轉';

  @override
  String get assemblyCopies => '成列複製';

  @override
  String get assemblyCount => '副本數量';

  @override
  String get assemblySpacing => '間距';

  @override
  String get assemblyCopy => '複製';

  @override
  String get assemblyCheck => '檢查';

  @override
  String get assemblyClashes => '檢查干涉';

  @override
  String get assemblyNoClash => '沒有零件重疊。';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 對零件重疊',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個零件的表面有缺口，因此其檢查結果不確定。',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return '深度至少 $depth';
  }

  @override
  String get assemblyPartsList => '零件清單';

  @override
  String get assemblyItem => '項次';

  @override
  String get assemblyName => '名稱';

  @override
  String get assemblyQuantity => '數量';

  @override
  String get assemblySize => '外形尺寸';

  @override
  String get assemblyCopyList => '複製為文字';

  @override
  String get lasercutMenu => '建立雷射切割檔案…';

  @override
  String get lasercutFile => '雷射切割檔案';

  @override
  String get lasercutQuantity => '數量';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已略過 $countString 個實體：它們不是由一張板折彎而成的。',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone => '這裡沒有可切割的鈑金零件。請選取一個零件，或開啟包含 3D 零件的圖面。';

  @override
  String get visualStyle => '視覺型式';

  @override
  String get styleRealistic => '擬真';

  @override
  String get styleConceptual => '概念';

  @override
  String get styleShadesOfGray => '灰階';

  @override
  String get styleXRay => 'X 射線';

  @override
  String get styleSketchy => '手繪';

  @override
  String get styleNeedsViewport => '請先選取一個視埠。';

  @override
  String get editPart => '編輯零件';

  @override
  String get turnOffLayer => '關閉';

  @override
  String get sheetNewPart => '新增零件';

  @override
  String get sheetHistory => '歷程記錄';

  @override
  String get sheetExport => '匯出';

  @override
  String get sheetClickEdge => '請按一下零件的一條邊。';

  @override
  String get sheetRename => '重新命名';

  @override
  String get sheetRollBack => '回溯到此處';

  @override
  String get sheetShowWhole => '顯示整個零件';

  @override
  String get sheetLeaveOut => '抑制';

  @override
  String get sheetPutBack => '取消抑制';

  @override
  String get sheetFeatureMenu => '選項';

  @override
  String get sheetOtherStep => '無法在此變更';

  @override
  String get snapNextPoint => '下一點的鎖點';

  @override
  String get copyHistory => '複製歷史記錄';

  @override
  String get solidFaceAdd => '在面上新增';

  @override
  String get solidFaceCut => '從面上切除';

  @override
  String get solidPickFace => '按一下平面即可在其上繪製草圖。';

  @override
  String get solidFaceGone => '繪製此草圖的面已不存在，因此它保持在原來的位置。';

  @override
  String get solidSketchHint => '繪製一個或多個封閉輪廓。';

  @override
  String get closeTab => '關閉分頁';

  @override
  String get closeOtherTabs => '關閉其他';

  @override
  String get closeTabsToRight => '關閉右側分頁';

  @override
  String get closeAllTabs => '全部關閉';

  @override
  String get sortTabsByName => '依名稱排序分頁';

  @override
  String get viewAllTabs => '檢視所有分頁';

  @override
  String get openTabs => '開啟的分頁';

  @override
  String get tabs => '分頁';

  @override
  String get selectTabs => '選取分頁';

  @override
  String get searchTabs => '搜尋分頁';

  @override
  String get clearTabSearch => '清除搜尋';

  @override
  String get noMatchingTabs => '沒有相符的分頁';

  @override
  String get closeSelectedTabs => '關閉所選';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '已開啟 $countString 個';
  }

  @override
  String get saveCopies => '儲存副本';

  @override
  String get saveChangesTitle => '是否儲存變更?';

  @override
  String get dontSave => '不儲存';

  @override
  String get saveAll => '全部儲存';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '有 $countString 份文件有未儲存的變更。',
      one: '有一份文件有未儲存的變更。',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => '在資料夾中顯示';

  @override
  String get couldNotShowInFolder => '無法在資料夾中顯示該檔案。';

  @override
  String get sheetAddBend => '新增折彎';

  @override
  String sheetBend(int number) {
    return '折彎 $number';
  }

  @override
  String get sheetFromEdge => '到邊的距離';

  @override
  String get partFinishTip => '將零件放入圖面並返回';

  @override
  String get partSaveFile => '儲存為零件檔案…';

  @override
  String get dockLeft => '停駐在左側';

  @override
  String get dockRight => '停駐在右側';

  @override
  String get dockTop => '停駐在頂端';

  @override
  String get dockBottom => '停駐在底部';

  @override
  String get dockFloat => '浮動';

  @override
  String get dockCollapse => '收合';

  @override
  String get dockExpand => '展開';

  @override
  String get dockReset => '重設面板配置';

  @override
  String get panels => '面板';

  @override
  String get commandLinePanel => '指令行';

  @override
  String get solidThroughAll => '完全貫穿';

  @override
  String get assemblyFits => '配合';

  @override
  String get assemblyRemoveFit => '移除配合';

  @override
  String get assemblyFixed => '固定位置';

  @override
  String get photoTitle => '描摹照片';

  @override
  String get photoSheet => '標記紙';

  @override
  String get photoFile => '照片';

  @override
  String get photoStepPrint => '按實際大小列印標記紙。';

  @override
  String get photoStepLay => '將零件平放在方塊之間，使用來自四周的柔和光線。濃重的陰影會使邊緣偏移。';

  @override
  String get photoStepTake => '從上方拍照，讓所有方塊都在畫面中。';

  @override
  String get photoRulerAcross => '尺，橫向';

  @override
  String get photoRulerDown => '尺，縱向';

  @override
  String get photoRulerHelp => '印表機很少完全保持尺寸。請測量兩條列印的線，並輸入尺的讀數。';

  @override
  String get photoEdge => '邊緣深淺';

  @override
  String get photoRound => '尺寸取整至';

  @override
  String get photoLeaveOut => '按一下孔可將其排除。';

  @override
  String get photoMakePart => '建立鈑金零件';

  @override
  String get photoPlace => '加入圖面';

  @override
  String get photoUnreadable => '無法在此開啟這張圖片。請嘗試 JPEG 或 PNG。';

  @override
  String get photoNoSheet => '找不到標記紙。至少要有四個方塊清晰且完整可見。';

  @override
  String get photoNotFlat => '方塊對不齊。請將紙放平後重新拍照。';

  @override
  String get photoNoPart => '紙上找不到零件。請嘗試調整邊緣深淺。';

  @override
  String get photoCutOff => '零件蓋住了方塊。請使用更大的紙，或將零件移到中間。';

  @override
  String sheetCut(int number) {
    return '切割 $number';
  }

  @override
  String get scanOpen => '開啟';

  @override
  String get scanUnits => '檔案中的單位';

  @override
  String get scanUp => '向上';

  @override
  String scanSize(String size) {
    return '尺寸：$size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString 個點',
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
      other: '$countString 個三角形',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '點太多，因此每 $countString 個點顯示 1 個。';
  }

  @override
  String get scanCompressed => '無法開啟壓縮的 LAZ 掃描。請匯出為 LAS。';

  @override
  String get scanEmpty => '檔案中沒有點。';

  @override
  String get scanUnreadable => '檔案已損毀，或不是 DartCAD 支援的掃描類型。';

  @override
  String scanKeepBeside(String files) {
    return '請將此掃描與圖面放在同一資料夾中：$files';
  }

  @override
  String get ribbonHome => '常用';

  @override
  String get ribbonInsert => '插入';

  @override
  String get ribbonAnnotate => '註解';

  @override
  String get ribbonView => '檢視';

  @override
  String get ribbonOutput => '輸出';

  @override
  String get ribbonLayout => '配置';

  @override
  String get ribbonBlock => '圖塊編輯器';

  @override
  String get ribbonCollapse => '收合功能區';

  @override
  String get ribbonExpand => '展開功能區';

  @override
  String get ribbonSelection => '選取';

  @override
  String get ribbonUtilities => '公用程式';

  @override
  String get ribbonClipboard => '剪貼簿';

  @override
  String get ribbonMarkup => '標記';

  @override
  String get ribbonCombine => '組合';

  @override
  String get ribbonEdges => '邊';

  @override
  String get ribbonNavigate => '導覽';

  @override
  String get ribbonViews2d => '2D 視圖';

  @override
  String get ribbonViewports => '視埠';

  @override
  String get toolPolarArray => '環形陣列';

  @override
  String get toolDimLinear => '線性';

  @override
  String get toolDimAligned => '對齊';

  @override
  String get toolDimOrdinate => '座標式標註';

  @override
  String get toolDimContinue => '連續式';

  @override
  String get toolDimBaseline => '基線式';

  @override
  String get toolLayerIsolate => '隔離圖層';

  @override
  String get toolLayerRestore => '還原圖層';

  @override
  String get toolLayerOff => '關閉圖層';

  @override
  String get toolCopyClip => '複製到剪貼簿';

  @override
  String get toolList => '清單';

  @override
  String get toolCoordinates => '座標';

  @override
  String get toolCalculator => '計算機';

  @override
  String get toolFind => '尋找';

  @override
  String get toolNewLayout => '新增配置';

  @override
  String get toolModelSpace => '視埠中的模型';

  @override
  String get toolFilletEdge => '圓角邊';

  @override
  String get toolChamferEdge => '倒角邊';

  @override
  String get ribbonBends => '折彎';

  @override
  String get ribbonCutouts => '孔與沖壓';

  @override
  String get ribbonCustomize => '自訂功能區';

  @override
  String get ribbonCustomizeHint => '將工具和區段拖到所需位置，或按兩下工具以加入。';

  @override
  String get ribbonFindTool => '尋找工具';

  @override
  String get ribbonAdd => '加入功能區';

  @override
  String get ribbonRemove => '從功能區移除';

  @override
  String get ribbonLarge => '大按鈕';

  @override
  String get ribbonMoveUp => '上移';

  @override
  String get ribbonMoveDown => '下移';

  @override
  String get ribbonNewTab => '新頁籤';

  @override
  String get ribbonNewGroup => '新區段';

  @override
  String get ribbonShowTab => '顯示此頁籤';

  @override
  String get ribbonHideTab => '隱藏此頁籤';

  @override
  String get ribbonReset => '還原為標準';

  @override
  String get theme => '主題';

  @override
  String get themeLight => '淺色';

  @override
  String get themeDark => '深色';

  @override
  String get sheetAddBead => '壓筋';

  @override
  String sheetBead(int number) {
    return '壓筋 $number';
  }

  @override
  String get sheetSection => '橫截面';

  @override
  String get sheetSectionRound => '圓形';

  @override
  String get sheetSectionFlat => '平底';

  @override
  String get sheetSectionV => 'V 形';

  @override
  String get moveToNewWindow => '移至新視窗';

  @override
  String get newWindow => '新增視窗';

  @override
  String get newView => '此圖面的新檢視';

  @override
  String partEditing(String name) {
    return '正在編輯 $name';
  }

  @override
  String get paperTitle => '描摹圖紙';

  @override
  String get paperStepTake => '開啟掃描檔，或從上方拍攝且包含紙張四個角的照片。';

  @override
  String get paperStepSize => '選擇紙張大小，或輸入一條線的真實長度。';

  @override
  String get paperOther => '其他';

  @override
  String get paperCorners => '移動角點';

  @override
  String get paperUseCorners => '使用這些角點';

  @override
  String get paperCornersHelp => '將每個控點拖到紙張的一角附近，它隨後會對齊到紙邊。';

  @override
  String get paperSmooth => '平滑抖動的線條';

  @override
  String get paperLetters => '保留文字';

  @override
  String get paperLength => '長度';

  @override
  String get paperDiameter => '直徑';

  @override
  String get paperRadius => '半徑';

  @override
  String get paperSizeHelp => '按一下一條線並輸入其真實長度以設定比例。';

  @override
  String get paperNoLines => '找不到線條。請嘗試調整邊緣深淺。';

  @override
  String get sheetAddStiffener => '加強筋';

  @override
  String sheetStiffener(int number) {
    return '加強筋 $number';
  }

  @override
  String get sheetAlongBend => '沿折彎的距離';

  @override
  String get sheetStiffenerLength => '每側長度';

  @override
  String get ribbonModify3d => '3D 修改';

  @override
  String get ribbonRotateAxis => '繞直線旋轉';

  @override
  String get namedSizes => '命名尺寸';

  @override
  String get namedSizesHint =>
      '尺寸可以是數字、名稱或公式，例如 width / 2 - 1.5。在此處變更後，所有使用它的地方都會隨之變更。';

  @override
  String get namedSizesFormula => '尺寸或公式';

  @override
  String get namedSizesValue => '值';

  @override
  String get sheetBendRule => '展開依據';

  @override
  String get sheetOtherBends => '其他折彎';

  @override
  String sheetEditBendTable(int count) {
    return '編輯折彎表 ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return '不在表中的折彎: $count';
  }

  @override
  String get sheetBendTableHelp => '針對每種厚度、內半徑和角度測得的折彎。中間的半徑和角度會自動計算。';

  @override
  String get importCsv => '匯入 CSV…';

  @override
  String get exportCsv => '匯出 CSV…';

  @override
  String get sheetBendTableColumns =>
      '第一行必須是欄名: Thickness、Radius、Angle，以及 K-factor、Allowance 或 Deduction。';

  @override
  String sheetBendTableLine(int line) {
    return '第 $line 行不是折彎。';
  }

  @override
  String get history3d => '零件與歷程';

  @override
  String get historyFilterHint => '篩選零件和步驟';

  @override
  String get historyNone => '此圖面沒有 3D 零件。';

  @override
  String get historyNoMatch => '沒有相符的零件或步驟。';

  @override
  String get historyEditPart => '編輯零件';

  @override
  String get historyHide => '隱藏';

  @override
  String get historyShow => '顯示';

  @override
  String get scanAdd => '加入 3D 掃描';

  @override
  String get scanFileType => '3D 掃描';

  @override
  String get ribbonScans => '3D 掃描';

  @override
  String get agents => 'AI 代理程式 (MCP)';

  @override
  String get agentsAllow => '允許這部電腦上的代理程式使用 DartCAD';

  @override
  String get agentsAbout => '只有這部電腦上持有金鑰的程式才能連線。代理程式取代檔案之前，DartCAD 會先詢問您。';

  @override
  String get agentsConnect => '若要連接 Claude Code，請在終端機中執行一次此指令：';

  @override
  String get agentsCopy => '複製指令';

  @override
  String get agentsNewKey => '新金鑰';

  @override
  String agentsFailed(String error) {
    return '代理程式無法連線：$error';
  }

  @override
  String get agentsReplaceTitle => '允許代理程式取代此檔案嗎？';

  @override
  String agentsReplaceBody(String path) {
    return '代理程式想要覆寫 $path。檔案目前的內容將會遺失。';
  }

  @override
  String get viewportOtherView => '其他視圖';

  @override
  String get viewportCurrentView => '目前的 3D 視圖';

  @override
  String get viewportsFilter => '尋找視埠';

  @override
  String get viewportsNone => '此配置還沒有視埠。';

  @override
  String get viewportsNoMatch => '沒有符合的視埠。';

  @override
  String get viewportsOnLayout => '開啟配置以檢視其視埠。';

  @override
  String get viewportShowAll => '顯示整個模型';

  @override
  String get viewportWorkInside => '在其中工作';

  @override
  String get solidSlant => '傾斜';

  @override
  String get solidSlantDirection => '傾斜方向';

  @override
  String get solidSmooth => '平滑側面';

  @override
  String get solidSquareStart => '底部垂直';

  @override
  String get solidSquareEnd => '頂部垂直';

  @override
  String get stepAdd => '加入 STEP/IGES/SAT 檔案';

  @override
  String get stepFileType => 'STEP/IGES/SAT 檔案';

  @override
  String get blockNameTaken => '已有同名的圖塊。';

  @override
  String get blocksFilter => '尋找圖塊';

  @override
  String get blocksNoMatch => '沒有相符的圖塊。';

  @override
  String get blockOptions => '圖塊選項';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '在圖面中放置了 $count 次',
      zero: '圖面中未使用',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => '圓弧處每次折彎角度 (°)';

  @override
  String get sheetShellSeam => '接縫朝向 (°)';

  @override
  String get sheetShellOutside => '輪廓為板材外側';

  @override
  String get linksTitle => '外部參考';

  @override
  String get linksReload => '全部重新載入';

  @override
  String get linkOpen => '開啟檔案';

  @override
  String get linkFind => '尋找檔案…';

  @override
  String get linkBind => '併入此圖面';

  @override
  String get linkChanged => '檔案已變更';

  @override
  String get linkMissing => '找不到檔案';

  @override
  String get linkOutside => '位於尚未開啟過的資料夾：請使用「尋找檔案」';

  @override
  String get linkUnreadable => '無法讀取檔案';

  @override
  String linksChanged(String names) {
    return '已變更的檔案：$names';
  }

  @override
  String linksReloaded(String names) {
    return '已重新載入：$names';
  }

  @override
  String linksNotFound(String names) {
    return '未載入的參考檔案：$names';
  }

  @override
  String get linksShow => '顯示';

  @override
  String get linkSelf => '圖面不能參考自身。';

  @override
  String get chamferBy => '尺寸方式';

  @override
  String get chamferEqual => '等距離';

  @override
  String get chamferTwo => '兩個距離';

  @override
  String get chamferAngle => '距離與角度';

  @override
  String get chamferSwap => '交換兩側';

  @override
  String get chamferSecond => '第二距離';

  @override
  String get toolThread => '螺紋';

  @override
  String get threadSize => '螺紋規格';

  @override
  String get threadPitch => '螺距';

  @override
  String get threadWhole => '全長';

  @override
  String get threadRemove => '移除螺紋';

  @override
  String get devTools => '開發人員工具';

  @override
  String sheetBody(int number) {
    return '合併實體 $number';
  }

  @override
  String get threadNone => '無';

  @override
  String get solidPulled => '拉出的面';

  @override
  String get solidPushed => '推入的面';

  @override
  String get cutViewOff => '停止剖開';

  @override
  String get shellRemove => '重新填實';

  @override
  String get propDensity => '密度 (g/cm³)';

  @override
  String get propWeight => '重量 (kg)';

  @override
  String get crashTitle => 'DartCAD 上次當機了';

  @override
  String get crashQuestion => '要傳送這份報告來協助解決問題嗎？只會傳送以下內容。';

  @override
  String get crashSend => '傳送';

  @override
  String get crashDecline => '不傳送';

  @override
  String get crashSent => '已傳送當機報告';

  @override
  String get crashFailure => '無法傳送報告。請檢查網路連線後再試一次。';

  @override
  String get privacyPolicy => '隱私權政策';

  @override
  String get crashWebTitle => '上次使用 DartCAD 時發生錯誤';

  @override
  String get saveAsDwg => '另存為 DWG…';

  @override
  String get dwgCheckFile => '另存為 DWG 是新功能。正式使用前，請在目標 CAD 軟體中檢查副本。';

  @override
  String get dwgInUse => '此檔案已開啟';

  @override
  String get dwgChooseAnother => '選擇其他名稱';

  @override
  String get dwgTransparency => '將失去透明度的物件和圖層';

  @override
  String get dwgClip => '裁剪邊界';

  @override
  String get dwgLinks => '物件之間的關聯';

  @override
  String get dwgPartEdits => '副本不會包含零件的所有變更。';

  @override
  String get dwgOtherData => '其他程式儲存但 DartCAD 未顯示的資料';

  @override
  String get dwgCopyTitle => '儲存 DWG 副本？';

  @override
  String get dwgNearestColor => '改為 255 種標準色中最接近的顏色';

  @override
  String get dwgRenamed => '重新命名的項目';

  @override
  String get dwgViewportLayers => '視埠圖層設定';

  @override
  String get dwgSolidEdges => '僅保留邊的 3D 實體';

  @override
  String get dwgSolidFaces => '3D 實體的面';

  @override
  String dwgCheckLinks(String names) {
    return '無法驗證副本中的下列參考路徑\n$names';
  }
}
