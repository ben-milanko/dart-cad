// coverage:ignore-file
// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'DartCAD';

  @override
  String get appTagline => 'DWG, DXF और DGN ड्रॉइंग देखें और संपादित करें';

  @override
  String get openDrawing => 'ड्रॉइंग खोलें';

  @override
  String get newDrawing => 'नई ड्रॉइंग';

  @override
  String get sampleModel => 'नमूना मॉडल';

  @override
  String dropHint(String shortcut) {
    return 'या फ़ाइल यहाँ छोड़ें · $shortcut';
  }

  @override
  String get supportedFormats =>
      'DWG R13–2018, DXF, DGN V7 और V8, STEP, IGES, SAT, PDF';

  @override
  String get recentFiles => 'हाल की';

  @override
  String get clearRecent => 'साफ़ करें';

  @override
  String get removeFromList => 'सूची से हटाएँ';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get ok => 'ठीक है';

  @override
  String get close => 'बंद करें';

  @override
  String get discardTitle => 'बदलाव छोड़ें?';

  @override
  String discardBody(String name) {
    return '$name में ऐसे बदलाव हैं जो सहेजे नहीं गए हैं।';
  }

  @override
  String get discard => 'छोड़ें';

  @override
  String overwriteTitle(String name) {
    return '$name को अधिलेखित करें?';
  }

  @override
  String overwriteOmitted(String items) {
    return 'फ़ाइल से हटाया जाएगा: $items';
  }

  @override
  String overwriteSimplified(String items) {
    return 'सरल रूप में सहेजा जाएगा: $items';
  }

  @override
  String get overwriteUnreadable =>
      'इस फ़ाइल के कुछ हिस्से पढ़े नहीं जा सके और वे खो जाएँगे।';

  @override
  String dgnUnsaved(String items) {
    return 'जो बदलाव DGN के रूप में सहेजे नहीं जा सकते: $items';
  }

  @override
  String get dgnCheckFile =>
      'DGN के रूप में सहेजना नई सुविधा है। भरोसा करने से पहले सहेजी गई फ़ाइल को MicroStation में जाँच लें।';

  @override
  String get saveCopy => 'प्रतिलिपि सहेजें…';

  @override
  String get overwrite => 'अधिलेखित करें';

  @override
  String get untitled => 'शीर्षकहीन';

  @override
  String get drawing => 'ड्रॉइंग';

  @override
  String get dxfFileType => 'DXF ड्रॉइंग';

  @override
  String get dgnFileType => 'DGN ड्रॉइंग';

  @override
  String get drawingsFileType => 'ड्रॉइंग';

  @override
  String couldNotSave(String name, String error) {
    return '$name सहेजी नहीं जा सकी: $error';
  }

  @override
  String saved(String name) {
    return '$name सहेजी गई';
  }

  @override
  String couldNotOpenPicker(String error) {
    return 'फ़ाइल पिकर नहीं खुल सका: $error';
  }

  @override
  String couldNotReadMoved(String name) {
    return '$name पढ़ी नहीं जा सकी। हो सकता है वह हटा दी गई हो या कहीं और ले जाई गई हो।';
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
          'इस ड्रॉइंग के कुछ भाग पढ़े नहीं जा सके ($countString त्रुटियाँ)। ड्रॉइंग जानकारी देखें।',
      one:
          'इस ड्रॉइंग के कुछ भाग पढ़े नहीं जा सके ($countString त्रुटि)। ड्रॉइंग जानकारी देखें।',
    );
    return '$_temp0';
  }

  @override
  String openFailed(String name, String message) {
    return '$name: $message';
  }

  @override
  String get notADrawing =>
      'DWG, DXF, DGN, STEP, IGES, SAT या PDF फ़ाइल नहीं है';

  @override
  String couldNotRead(String name, String error) {
    return '$name पढ़ी नहीं जा सकी: $error';
  }

  @override
  String opening(String name) {
    return '$name खुल रही है…';
  }

  @override
  String get dropToOpen =>
      'खोलने के लिए DWG, DXF, DGN, STEP, IGES, SAT या PDF फ़ाइल छोड़ें';

  @override
  String get info => 'जानकारी';

  @override
  String get dismiss => 'हटाएँ';

  @override
  String repeatCommand(String command) {
    return '$command दोहराएँ';
  }

  @override
  String get undo => 'पूर्ववत करें';

  @override
  String undoNamed(String label) {
    return '$label पूर्ववत करें';
  }

  @override
  String get redo => 'फिर से करें';

  @override
  String redoNamed(String label) {
    return '$label फिर से करें';
  }

  @override
  String get deselectAll => 'सभी का चयन हटाएँ';

  @override
  String get selectAll => 'सभी चुनें';

  @override
  String get undoPaste => 'पेस्ट';

  @override
  String get propertiesTab => 'गुण';

  @override
  String get layersTab => 'लेयर';

  @override
  String get zoomOut => 'ज़ूम आउट (−)';

  @override
  String get zoomIn => 'ज़ूम इन (+)';

  @override
  String get zoomExtentsHome => 'ज़ूम एक्सटेंट्स (Home)';

  @override
  String get zoomExtents => 'ज़ूम एक्सटेंट्स';

  @override
  String get zoomSelection => 'चयन तक ज़ूम करें';

  @override
  String get propertiesAndLayers => 'गुण और लेयर';

  @override
  String get fileMenu => 'फ़ाइल';

  @override
  String get openFile => 'खोलें…';

  @override
  String get save => 'सहेजें';

  @override
  String get saveAsDxf => 'DXF के रूप में सहेजें…';

  @override
  String get saveAsDgn => 'DGN के रूप में सहेजें…';

  @override
  String get addShxFonts => 'फ़ॉन्ट जोड़ें…';

  @override
  String shxFontsAdded(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString फ़ॉन्ट जोड़े गए',
      one: '$countString फ़ॉन्ट जोड़ा गया',
    );
    return '$_temp0';
  }

  @override
  String get noShxFonts => 'इनमें से कोई भी फ़ाइल फ़ॉन्ट नहीं है';

  @override
  String get language => 'भाषा';

  @override
  String get languageSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get toolSelect => 'चुनें';

  @override
  String get toolPan => 'पैन';

  @override
  String get toolZoomWindow => 'बॉक्स तक ज़ूम (Z)';

  @override
  String get toolMeasure => 'मापें (DI)';

  @override
  String get showLineweights => 'लाइनवेट दिखाएँ';

  @override
  String get darkBackground => 'गहरी पृष्ठभूमि';

  @override
  String get backgroundColors => 'पृष्ठभूमि के रंग';

  @override
  String get colorTypedHint =>
      'कोई रंग चुनें या लिखें, जैसे #F5F0E1 या 245,240,225। ड्रॉइंग और प्रिंट नहीं बदलते।';

  @override
  String get colorBlack => 'काला';

  @override
  String get colorCream => 'क्रीम';

  @override
  String get displayMenu => 'डिस्प्ले';

  @override
  String get drawingInfo => 'ड्रॉइंग जानकारी';

  @override
  String drawingInfoMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ड्रॉइंग जानकारी ($countString रीडर संदेश)',
      one: 'ड्रॉइंग जानकारी ($countString रीडर संदेश)',
    );
    return '$_temp0';
  }

  @override
  String get drawAndModify => 'ड्रॉ और मॉडिफ़ाई';

  @override
  String get paletteDraw => 'ड्रॉ';

  @override
  String get paletteModify => 'मॉडिफ़ाई';

  @override
  String get hintDragZoomBox => 'ज़ूम करने के लिए बॉक्स खींचें';

  @override
  String get hintMeasureFirstClick =>
      'पहले बिंदु पर क्लिक करें · शीर्षों पर स्नैप होता है';

  @override
  String get hintMeasureFirstTap =>
      'पहले बिंदु पर टैप करें · शीर्षों पर स्नैप होता है';

  @override
  String get hintMeasureSecondClick => 'दूसरे बिंदु पर क्लिक करें';

  @override
  String get hintMeasureSecondTap => 'दूसरे बिंदु पर टैप करें';

  @override
  String get doneEsc => 'हो गया (Esc)';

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
      other: '$visibleString/$totalString लेयर',
      one: '$visibleString/$totalString लेयर',
    );
    return '$_temp0';
  }

  @override
  String statusSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString चयनित';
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
  String get statusGridTooltip => 'ग्रिड प्रदर्शन (F7)';

  @override
  String get statusSnapTooltip => 'ग्रिड पर स्नैप (F9)';

  @override
  String statusPolarTooltip(String angle) {
    return 'पोलर ट्रैकिंग, $angle (F10)';
  }

  @override
  String get statusOsnapTooltip => 'ऑब्जेक्ट स्नैप (F3)';

  @override
  String get statusOrthoTooltip => 'ऑर्थो मोड (F8)';

  @override
  String get typeACommand => 'कमांड टाइप करें';

  @override
  String get typeAValue => 'मान टाइप करें';

  @override
  String get valueHint => 'मान, x,y या @dx,dy';

  @override
  String get enterKey => 'Enter';

  @override
  String get infoFormat => 'फ़ॉर्मेट';

  @override
  String get infoVersion => 'संस्करण';

  @override
  String get infoUnits => 'इकाइयाँ';

  @override
  String get infoModelEntities => 'मॉडल ऑब्जेक्ट';

  @override
  String get infoLayers => 'लेयर';

  @override
  String get infoBlocks => 'ब्लॉक';

  @override
  String get infoLayouts => 'लेआउट';

  @override
  String get infoNone => 'कोई नहीं';

  @override
  String get unitsNotSet => 'सेट नहीं';

  @override
  String unitName(String unit) {
    String _temp0 = intl.Intl.selectLogic(unit, {
      'inches': 'इंच',
      'feet': 'फ़ुट',
      'miles': 'मील',
      'millimeters': 'मिलीमीटर',
      'centimeters': 'सेंटीमीटर',
      'meters': 'मीटर',
      'kilometers': 'किलोमीटर',
      'other': 'इकाई रहित',
    });
    return '$_temp0';
  }

  @override
  String get readWithoutProblems => 'बिना किसी समस्या के पढ़ी गई।';

  @override
  String readerMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'रीडर संदेश ($countString)';
  }

  @override
  String moreMessages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '…और $countString अन्य';
  }

  @override
  String get noSelection => 'कोई चयन नहीं';

  @override
  String get currentLayer => 'वर्तमान लेयर';

  @override
  String get selectionHelp =>
      'गुण देखने और बदलने के लिए ऑब्जेक्ट चुनें। चुनने के लिए क्लिक करें, विंडो चयन के लिए बाएँ से दाएँ या क्रॉसिंग चयन के लिए दाएँ से बाएँ खींचें।';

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

    return 'सभी ($countString)';
  }

  @override
  String typeCount(String type, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$type $countString';
  }

  @override
  String get sectionGeneral => 'सामान्य';

  @override
  String get sectionGeometry => 'ज्यामिति';

  @override
  String get sectionAttributes => 'एट्रिब्यूट';

  @override
  String get propLayer => 'लेयर';

  @override
  String get propColor => 'रंग';

  @override
  String get propLinetype => 'लाइनटाइप';

  @override
  String get propLineweight => 'लाइनवेट';

  @override
  String get varies => '*भिन्न*';

  @override
  String lineweightMm(String value) {
    return '$value मिमी';
  }

  @override
  String get propStartX => 'प्रारंभ X';

  @override
  String get propStartY => 'प्रारंभ Y';

  @override
  String get propEndX => 'अंत X';

  @override
  String get propEndY => 'अंत Y';

  @override
  String get propLength => 'लंबाई';

  @override
  String get propAngle => 'कोण';

  @override
  String get propCenterX => 'केंद्र X';

  @override
  String get propCenterY => 'केंद्र Y';

  @override
  String get propRadius => 'त्रिज्या';

  @override
  String get propDiameter => 'व्यास';

  @override
  String get propCircumference => 'परिधि';

  @override
  String get propArea => 'क्षेत्रफल';

  @override
  String get propStartAngle => 'प्रारंभ कोण';

  @override
  String get propEndAngle => 'अंत कोण';

  @override
  String get propArcLength => 'चाप की लंबाई';

  @override
  String get propVertices => 'शीर्ष';

  @override
  String get propClosed => 'बंद';

  @override
  String get propGlobalWidth => 'ग्लोबल चौड़ाई';

  @override
  String get propContents => 'सामग्री';

  @override
  String get propHeight => 'ऊँचाई';

  @override
  String get propRotation => 'घूर्णन';

  @override
  String get propPosition => 'स्थिति';

  @override
  String get propName => 'नाम';

  @override
  String get propScale => 'स्केल';

  @override
  String get propScaleX => 'स्केल X';

  @override
  String get propScaleY => 'स्केल Y';

  @override
  String get propAttribute => 'एट्रिब्यूट';

  @override
  String get propTag => 'टैग';

  @override
  String get propPrompt => 'प्रश्न';

  @override
  String get propDefault => 'डिफ़ॉल्ट मान';

  @override
  String get propInvisible => 'अदृश्य';

  @override
  String get propConstant => 'स्थिर';

  @override
  String get propPointX => 'X';

  @override
  String get propPointY => 'Y';

  @override
  String get propExtentsMin => 'न्यूनतम सीमा';

  @override
  String get propExtentsMax => 'अधिकतम सीमा';

  @override
  String get editText => 'टेक्स्ट संपादित करें';

  @override
  String get editAttributes => 'एट्रिब्यूट संपादित करें';

  @override
  String get editDefinition => 'एट्रिब्यूट परिभाषा संपादित करें';

  @override
  String hintEditingBlock(String name) {
    return 'ब्लॉक $name संपादित किया जा रहा है। बदलाव हर उस जगह दिखते हैं जहाँ वह रखा गया है।';
  }

  @override
  String get closeBlock => 'ब्लॉक बंद करें';

  @override
  String get attributesNeedBlock => 'पहले एट्रिब्यूट वाला कोई ब्लॉक चुनें।';

  @override
  String get editNeedsText => 'पहले कोई टेक्स्ट चुनें।';

  @override
  String get cut => 'काटें';

  @override
  String get sheetMetal => 'शीट मेटल';

  @override
  String get sheetNeedsOutline =>
      'पहले एक बंद रूपरेखा चुनें। उसके अंदर की बंद आकृतियाँ छेद बन जाती हैं।';

  @override
  String get sheetPart => 'पुर्ज़ा';

  @override
  String get sheetThickness => 'मोटाई';

  @override
  String get sheetBendRadius => 'मोड़ त्रिज्या';

  @override
  String get sheetKFactor => 'K-फ़ैक्टर';

  @override
  String get sheetAddFlange => 'फ़्लैंज जोड़ें';

  @override
  String sheetFlange(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'फ़्लैंज $numberString';
  }

  @override
  String get sheetDirection => 'दिशा';

  @override
  String get sheetUp => 'ऊपर';

  @override
  String get sheetDown => 'नीचे';

  @override
  String get sheetBendOutside => 'मोड़ बाहर';

  @override
  String get sheetMaterialOutside => 'सामग्री बाहर';

  @override
  String get sheetMaterialInside => 'सामग्री अंदर';

  @override
  String get sheetStartInset => 'आरंभ इनसेट';

  @override
  String get sheetEndInset => 'अंत इनसेट';

  @override
  String get sheetRelief => 'मोड़ रिलीफ़';

  @override
  String get sheetReliefNone => 'कोई नहीं';

  @override
  String get sheetReliefRectangular => 'आयताकार';

  @override
  String get sheetReliefRound => 'गोल';

  @override
  String get sheetUnbend => 'मोड़ खोलें';

  @override
  String get sheetFlat => 'सपाट';

  @override
  String get sheetFolded => 'मुड़ा हुआ';

  @override
  String get sheetFlatPattern => 'सपाट पैटर्न';

  @override
  String get sheetFlatSize => 'आकार';

  @override
  String get sheetBendTable => 'मोड़ तालिका';

  @override
  String get sheetAllowance => 'मोड़ छूट';

  @override
  String get sheetDeduction => 'मोड़ कटौती';

  @override
  String get sheetProblemOverlap =>
      'सपाट पैटर्न में फ़्लैंज एक-दूसरे पर आते हैं।';

  @override
  String get sheetProblemHoleOutside => 'एक छेद किनारे से बाहर जाता है।';

  @override
  String get sheetProblemHoleNearBend =>
      'एक छेद मोड़ के इतना पास है कि विकृत हो जाएगा।';

  @override
  String get sheetSquared =>
      'इस पार्ट की दीवारें शीट की मोटाई में तिरछे कट से मिलती हैं। यहाँ वे सीधी काटी गई हैं, अपनी भीतरी तरफ़ जितनी चौड़ी।';

  @override
  String sheetCantMake(String reason) {
    return 'यह नहीं बनाया जा सकता: $reason';
  }

  @override
  String get sheetView3d => '3D';

  @override
  String get sheetViewTop => 'शीर्ष';

  @override
  String get sheetViewFront => 'सामने';

  @override
  String get sheetViewRight => 'दायाँ';

  @override
  String get sheetOpenPart => 'पुर्ज़ा खोलें…';

  @override
  String get sheetPlaceFlat => 'सपाट पैटर्न ड्रॉइंग में रखें';

  @override
  String get sheetExportStl => 'मुड़ा पुर्ज़ा निर्यात करें (STL)…';

  @override
  String get sheetPartFileType => 'शीट मेटल पुर्ज़े';

  @override
  String get exportPdf => 'PDF के रूप में निर्यात करें…';

  @override
  String get print => 'प्रिंट करें…';

  @override
  String get exportPdfTitle => 'PDF के रूप में निर्यात करें';

  @override
  String get printTitle => 'प्रिंट करें';

  @override
  String get exportButton => 'निर्यात करें';

  @override
  String get printPreview => 'पूर्वावलोकन';

  @override
  String get pdfSheets => 'शीट';

  @override
  String get pdfPaper => 'काग़ज़ का आकार';

  @override
  String get pdfPaperFromDrawing => 'ड्रॉइंग के अनुसार';

  @override
  String get pdfPaperFit => 'ड्रॉइंग को काग़ज़ के आकार में फ़िट किया जाता है।';

  @override
  String get pdfColors => 'रंग';

  @override
  String get pdfColorsDrawn => 'जैसा ड्रॉइंग में है';

  @override
  String get pdfColorsGray => 'ग्रेस्केल';

  @override
  String get pdfColorsBlack => 'सब काला';

  @override
  String get pdfFileType => 'PDF दस्तावेज़';

  @override
  String get preparingPdf => 'PDF तैयार हो रहा है…';

  @override
  String pdfMissingCharacters(String characters) {
    return 'ये वर्ण शामिल नहीं किए जा सके और ? के रूप में दिखते हैं: $characters';
  }

  @override
  String pdfMissingImages(String files) {
    return 'छोड़ी गई छवियाँ: $files';
  }

  @override
  String couldNotPrint(String error) {
    return 'प्रिंट नहीं हो सका: $error';
  }

  @override
  String get sheetBase => 'आधार';

  @override
  String get sheetAddHem => 'हेम जोड़ें';

  @override
  String get sheetStartMiter => 'आरंभ माइटर';

  @override
  String get sheetEndMiter => 'अंत माइटर';

  @override
  String get sheetReliefWidth => 'रिलीफ़ चौड़ाई';

  @override
  String get sheetReliefDepth => 'रिलीफ़ गहराई';

  @override
  String get sheetMeasure => 'लंबाई कहाँ से';

  @override
  String get sheetMeasureOutside => 'बाहरी सतहें';

  @override
  String get sheetMeasureTangent => 'मोड़ का अंत';

  @override
  String get sheetMeasureInside => 'भीतरी सतहें';

  @override
  String get sheetBendOffset => 'ऑफ़सेट';

  @override
  String get sheetEdgeOptions => 'किनारे के विकल्प';

  @override
  String get sheetRadiusType => 'त्रिज्या का प्रकार';

  @override
  String get sheetRadiusInside => 'भीतरी';

  @override
  String get sheetRadiusOutside => 'बाहरी';

  @override
  String get sheetAngleType => 'कोण का प्रकार';

  @override
  String get sheetAngleBend => 'मोड़ कोण';

  @override
  String get sheetAngleIncluded => 'बीच का कोण';

  @override
  String get sheetBendTangent => 'मोड़ की स्पर्शरेखा पर';

  @override
  String get sheetStartExtension => 'आरंभ विस्तार';

  @override
  String get sheetEndExtension => 'अंत विस्तार';

  @override
  String get sheetAsPart => 'पुर्ज़े के अनुसार';

  @override
  String get sheetAddEdge => 'एक और किनारा मोड़ें';

  @override
  String sheetHole(int number) {
    return 'छेद $number';
  }

  @override
  String get sheetRoundHole => 'गोल छेद';

  @override
  String get sheetRectangularHole => 'आयताकार छेद';

  @override
  String get sheetWidth => 'चौड़ाई';

  @override
  String get sheetStartCorner => 'आरंभ कोना';

  @override
  String get sheetEndCorner => 'अंत कोना';

  @override
  String get sheetCornerOpen => 'खुला';

  @override
  String get sheetCornerMeet => 'किनारे मिलते हैं';

  @override
  String get sheetCornerCovers => 'दूसरे को ढकता है';

  @override
  String get sheetCornerCovered => 'दूसरे से ढका';

  @override
  String get sheetGap => 'अंतराल';

  @override
  String get sheetCloseCorners => 'कोने बंद करें';

  @override
  String get propWidth => 'चौड़ाई';

  @override
  String get propViewLocked => 'दृश्य लॉक';

  @override
  String get propViewOn => 'चालू';

  @override
  String get propFrozenLayers => 'फ़्रीज़ की गई लेयर';

  @override
  String statusHidden(int count) {
    return '$count छिपे';
  }

  @override
  String get solids => 'ठोस';

  @override
  String get solidAdd => 'जोड़ें';

  @override
  String get solidBox => 'बॉक्स';

  @override
  String get solidWedge => 'वेज';

  @override
  String get solidCylinder => 'बेलन';

  @override
  String get solidCone => 'शंकु';

  @override
  String get solidSphere => 'गोला';

  @override
  String get solidTorus => 'टोरस';

  @override
  String get solidExtrusion => 'एक्सट्रूज़न';

  @override
  String get solidRevolution => 'परिक्रमण';

  @override
  String get solidExtrude => 'रूपरेखा एक्सट्रूड करें';

  @override
  String get solidRevolve => 'रूपरेखा घुमाएँ';

  @override
  String get solidOutlineHint =>
      'एक्सट्रूड करने या घुमाने के लिए पहले ड्रॉइंग में बंद रूपरेखाएँ चुनें। उनके साथ चुनी गई एक अकेली रेखा घूमने की धुरी है।';

  @override
  String get solidTopRadius => 'ऊपरी त्रिज्या';

  @override
  String get solidTubeRadius => 'नली त्रिज्या';

  @override
  String get solidVolume => 'आयतन';

  @override
  String get solidDelete => 'ठोस हटाएँ';

  @override
  String get solidOpen => 'ठोस खोलें…';

  @override
  String get solidExportStep => 'STEP निर्यात करें…';

  @override
  String get solidExportStl => 'STL निर्यात करें…';

  @override
  String get solidNeedsOutline => 'पहले एक बंद रूपरेखा चुनें।';

  @override
  String get statusTrack => 'ट्रैक';

  @override
  String get statusTrackTooltip => 'ऑब्जेक्ट स्नैप ट्रैकिंग (F11)';

  @override
  String statusMenuTooltip(String mode) {
    return '$mode। सेटिंग के लिए राइट-क्लिक करें';
  }

  @override
  String get viewportLeave => 'शीट पर वापस जाएँ';

  @override
  String get textStyles => 'टेक्स्ट शैलियाँ';

  @override
  String get textStyle => 'टेक्स्ट शैली';

  @override
  String get textStyleEdit => 'टेक्स्ट शैलियाँ संपादित करें';

  @override
  String get propFont => 'फ़ॉन्ट';

  @override
  String get fontDefault => 'डिफ़ॉल्ट फ़ॉन्ट';

  @override
  String get fontsOfComputer => 'इस कंप्यूटर के फ़ॉन्ट इस्तेमाल करें…';

  @override
  String get fontBold => 'बोल्ड';

  @override
  String get fontItalic => 'इटैलिक';

  @override
  String get textFixedHeight => 'निश्चित ऊँचाई (0: पूछें)';

  @override
  String get textWidthFactor => 'चौड़ाई गुणक';

  @override
  String get textSlant => 'झुकाव (°)';

  @override
  String get dimStyles => 'डाइमेंशन शैलियाँ';

  @override
  String get dimStyle => 'डाइमेंशन शैली';

  @override
  String get dimStyleAuto => 'स्वचालित';

  @override
  String get dimStyleNew => 'नई शैली';

  @override
  String get dimStyleTaken => 'इस नाम की शैली पहले से मौजूद है।';

  @override
  String get dimStyleEdit => 'डाइमेंशन शैलियाँ संपादित करें';

  @override
  String get dimTextHeight => 'टेक्स्ट की ऊँचाई';

  @override
  String get dimArrowSize => 'तीर का आकार';

  @override
  String get dimDecimals => 'दशमलव स्थान';

  @override
  String get dimTrailingZeros => 'अंत के शून्य दिखाएँ';

  @override
  String get dimScale => 'कुल स्केल';

  @override
  String get dimFactor => 'माप गुणक';

  @override
  String get dimPrefix => 'उपसर्ग';

  @override
  String get dimSuffix => 'प्रत्यय';

  @override
  String get dimArrowheads => 'तीर के सिरे';

  @override
  String get dimArrow => 'तीर';

  @override
  String get dimTick => 'तिरछी रेखा';

  @override
  String get dimTextPlace => 'टेक्स्ट की स्थिति';

  @override
  String get dimTextAbove => 'रेखा के ऊपर';

  @override
  String get dimTextInLine => 'रेखा में';

  @override
  String get dimTextBelow => 'रेखा के नीचे';

  @override
  String get dimTextTurn => 'टेक्स्ट की दिशा';

  @override
  String get dimTextAlong => 'रेखा के साथ';

  @override
  String get dimTextLevel => 'क्षैतिज';

  @override
  String get dimLineGap => 'ऑब्जेक्ट से दूरी';

  @override
  String get dimLinePast => 'रेखा के आगे विस्तार';

  @override
  String get sheetAddJog => 'जॉग जोड़ें';

  @override
  String sheetJog(int number) {
    return 'जॉग $number';
  }

  @override
  String get sheetJogKeeps => 'पार्ट का आकार वही रहता है';

  @override
  String get sheetJogAdds => 'पार्ट में जुड़ता है';

  @override
  String get sheetRoundStamp => 'गोल स्टैम्प';

  @override
  String get sheetRectangularStamp => 'आयताकार स्टैम्प';

  @override
  String get sheetAddLouvre => 'लूवर';

  @override
  String sheetStamp(int number) {
    return 'स्टैम्प $number';
  }

  @override
  String sheetLouvre(int number) {
    return 'लूवर $number';
  }

  @override
  String get sheetDepth => 'गहराई';

  @override
  String get sheetCornerRadius => 'कोने की त्रिज्या';

  @override
  String get sheetOpenBottom => 'खुला तल';

  @override
  String get sheetMakeStamp => 'स्टैम्प बनाएँ';

  @override
  String get sheetDeleteForm => 'हटाएँ';

  @override
  String get sheetProblemFormNoRoom =>
      'कोई स्टैम्प, लूवर या बीड किसी किनारे, मोड़, छेद या दूसरे आकार के बहुत पास है।';

  @override
  String get paperPortrait => 'पोर्ट्रेट';

  @override
  String get paperLandscape => 'लैंडस्केप';

  @override
  String get solidUnion => 'संघ';

  @override
  String get solidSubtraction => 'घटाव';

  @override
  String get solidIntersection => 'प्रतिच्छेदन';

  @override
  String get solidPickOther => 'जिस ठोस के साथ जोड़ना है उस पर क्लिक करें।';

  @override
  String get solidPickTool => 'जिस ठोस को काटकर हटाना है उस पर क्लिक करें।';

  @override
  String get solidSeparate => 'अलग करें';

  @override
  String get solidPickEdges => 'पहले दृश्य में किनारों पर क्लिक करें।';

  @override
  String get solidRestoreEdges => 'किनारे पुनर्स्थापित करें';

  @override
  String get view3d => '3D दृश्य';

  @override
  String get backToPlan => 'प्लान पर वापस';

  @override
  String get viewFrom => 'यहाँ से देखें';

  @override
  String get viewSouthwest => 'दक्षिण-पश्चिम आइसोमेट्रिक';

  @override
  String get viewSoutheast => 'दक्षिण-पूर्व आइसोमेट्रिक';

  @override
  String get viewNortheast => 'उत्तर-पूर्व आइसोमेट्रिक';

  @override
  String get viewNorthwest => 'उत्तर-पश्चिम आइसोमेट्रिक';

  @override
  String get viewBottom => 'नीचे';

  @override
  String get viewBack => 'पीछे';

  @override
  String get viewLeft => 'बाएँ';

  @override
  String get styleWireframe => 'वायरफ़्रेम';

  @override
  String get styleHidden => 'छिपी रेखाएँ';

  @override
  String get styleShaded => 'छायांकित';

  @override
  String get styleShadedWithEdges => 'किनारों सहित छायांकित';

  @override
  String get importPdf => 'PDF आयात करें…';

  @override
  String get importPdfAsDrawing => 'ड्रॉइंग के रूप में आयात करें…';

  @override
  String get importPdfTitle => 'PDF आयात करें';

  @override
  String get importButton => 'आयात करें';

  @override
  String get importPdfPages => 'पृष्ठ';

  @override
  String importPdfThisPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'यह पृष्ठ ($pageString)';
  }

  @override
  String importPdfAllPages(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'सभी $countString पृष्ठ';
  }

  @override
  String get importPdfScale => 'स्केल';

  @override
  String get importPdfScaleHelp =>
      'शीट पर छपा स्केल, ताकि लंबाइयाँ वास्तविक आकार में आएँ।';

  @override
  String get importPdfScaleFound => 'PDF में मिला।';

  @override
  String get importPdfInto => 'इसमें आयात करें';

  @override
  String get importPdfInclude => 'शामिल करें';

  @override
  String get importPdfText => 'टेक्स्ट';

  @override
  String get importPdfFills => 'भरे हुए क्षेत्र';

  @override
  String get importPdfPictures => 'छवियाँ';

  @override
  String importPdfDone(int count, String name) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name से $countString ऑब्जेक्ट आयात किए गए',
      one: '$name से $countString ऑब्जेक्ट आयात किया गया',
    );
    return '$_temp0';
  }

  @override
  String get importPdfOnlyPictures =>
      'यह स्कैन या छवि है, इसलिए इसकी रेखाएँ अलग-अलग संपादित नहीं हो सकतीं।';

  @override
  String importPdfLeftOut(String items) {
    return 'छोड़ा गया: $items';
  }

  @override
  String importPdfNothing(String name) {
    return '$name में आयात करने के लिए कुछ नहीं मिला';
  }

  @override
  String pdfNeedsPassword(String name) {
    return '$name पासवर्ड से सुरक्षित है, इसलिए इसे खोला नहीं जा सकता';
  }

  @override
  String picturesNotSaved(String files) {
    return 'PDF की ये छवियाँ फ़ाइल में नहीं हैं: $files';
  }

  @override
  String get sketch => 'स्केच';

  @override
  String get sketchEdit => 'स्केच संपादित करें';

  @override
  String get sketchFinish => 'पूरा करें';

  @override
  String get sketchConflict =>
      'यह बाकी प्रतिबंधों और मापों के साथ संभव नहीं है।';

  @override
  String get sketchNeedless =>
      'स्केच में यह पहले से है, इसलिए इसकी ज़रूरत नहीं है।';

  @override
  String get sketchHintSelect =>
      'प्रतिबंध लगाने के लिए रेखाओं और बिंदुओं पर क्लिक करें, या उन्हें खींचें। Shift चयन में जोड़ता है।';

  @override
  String get sketchHintLine =>
      'हर रेखा के शुरू और अंत पर क्लिक करें। Esc से रुकें।';

  @override
  String get sketchHintRectangle => 'दो आमने-सामने के कोनों पर क्लिक करें।';

  @override
  String get sketchHintCircle =>
      'केंद्र पर, फिर वृत्त के एक बिंदु पर क्लिक करें।';

  @override
  String get sketchHintArc =>
      'चाप के दोनों सिरों पर, फिर उसके एक बिंदु पर क्लिक करें।';

  @override
  String get sketchHintFillet =>
      'दो रेखाओं के बीच के कोने को गोल करने के लिए उस पर क्लिक करें।';

  @override
  String get sketchHintDimension =>
      'एक रेखा, एक वृत्त या दो चीज़ों पर, फिर माप की जगह पर क्लिक करें।';

  @override
  String get sketchCoincident => 'संपाती';

  @override
  String get sketchParallel => 'समानांतर';

  @override
  String get sketchCollinear => 'संरेख';

  @override
  String get sketchEqual => 'बराबर';

  @override
  String get sketchSymmetric => 'सममित';

  @override
  String get sketchConcentric => 'संकेंद्रित';

  @override
  String get sketchFixed => 'स्थिर';

  @override
  String get sketchConstruction => 'निर्माण रेखा';

  @override
  String get sketchConstraints => 'प्रतिबंध';

  @override
  String get sketchPickFirst =>
      'प्रतिबंध लगाने के लिए रेखाएँ, वृत्त या बिंदु चुनें।';

  @override
  String get sketchDimensions => 'माप';

  @override
  String get sketchDefined => 'पूरी तरह निर्धारित';

  @override
  String sketchFree(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आकार या स्थितियाँ अभी खुली हैं',
      one: '$count आकार या स्थिति अभी खुली है',
    );
    return '$_temp0';
  }

  @override
  String get pdfScaleFit => 'काग़ज़ के अनुसार फ़िट करें';

  @override
  String get pdfScaleHelp => 'मॉडल के लिए। लेआउट अपना स्केल रखते हैं।';

  @override
  String get pdfCutOff =>
      'इस स्केल पर ड्रॉइंग काग़ज़ से बड़ी है, इसलिए किनारे कट गए हैं।';

  @override
  String get pdfArea => 'मॉडल का भाग';

  @override
  String get pdfAreaAll => 'सब कुछ';

  @override
  String get pdfAreaView => 'जो विंडो में दिख रहा है';

  @override
  String get workshopDrawing => 'वर्कशॉप ड्रॉइंग';

  @override
  String get workshopDrawingMenu => 'वर्कशॉप ड्रॉइंग बनाएँ…';

  @override
  String get workshopTitle => 'शीर्षक';

  @override
  String get workshopNumber => 'ड्रॉइंग संख्या';

  @override
  String get workshopRevision => 'संशोधन';

  @override
  String get workshopMaterial => 'सामग्री';

  @override
  String get workshopFinish => 'फ़िनिश';

  @override
  String get workshopDrawnBy => 'ड्रॉइंग बनाने वाला';

  @override
  String get workshopDate => 'दिनांक';

  @override
  String get workshopHidden => 'छिपी रेखाएँ';

  @override
  String get workshopTangent => 'मोड़ शुरू होने की रेखाएँ';

  @override
  String get workshopSection => 'अनुभाग दृश्य';

  @override
  String workshopSectionName(String letters) {
    return 'अनुभाग $letters';
  }

  @override
  String get workshopIsometric => 'आइसोमेट्रिक';

  @override
  String get workshopBend => 'मोड़';

  @override
  String get workshopSheet => 'शीट';

  @override
  String get sketchHintTrim =>
      'रेखा, चाप या वृत्त के उस हिस्से पर क्लिक करें जिसे काटकर हटाना है।';

  @override
  String get viewPerspective => 'परिप्रेक्ष्य';

  @override
  String get sketchHintNew =>
      'प्लेट के लिए बंद रूपरेखा बनाएँ, या मोड़कर पुर्ज़ा बनाने के लिए उसका खुला पार्श्व दृश्य।';

  @override
  String get sheetProfile => 'प्रोफ़ाइल';

  @override
  String get sheetEditProfile => 'प्रोफ़ाइल संपादित करें';

  @override
  String get sheetProfileFlip => 'शीट रेखा के दूसरी ओर';

  @override
  String get sheetProfileDrives => 'इसकी लंबाई और मोड़ प्रोफ़ाइल तय करती है।';

  @override
  String get assembly => 'असेंबली';

  @override
  String assemblyPart(int number) {
    return 'पुर्ज़ा $number';
  }

  @override
  String get assemblyNoParts => 'इस ड्रॉइंग में कोई 3D पुर्ज़ा नहीं है।';

  @override
  String assemblyParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पुर्ज़े',
      one: '$count पुर्ज़ा',
    );
    return '$_temp0';
  }

  @override
  String get assemblySelect => 'चुनें';

  @override
  String get assemblyDrag => 'खींचें';

  @override
  String get assemblyFit => 'बैठाएँ';

  @override
  String get assemblySelectHint =>
      'पुर्ज़ों को चुनने के लिए उन पर क्लिक करें। और जोड़ने के लिए Shift दबाए रखें।';

  @override
  String get assemblyDragHint =>
      'पुर्ज़े को जिस सतह से पकड़ें, उसी के साथ खिसकाने के लिए उसे खींचें।';

  @override
  String get assemblyFitFirst =>
      'जिस पुर्ज़े को हिलाना है, उसकी किसी सतह, छेद या किनारे पर क्लिक करें।';

  @override
  String assemblyFitSecond(String part) {
    return 'दूसरे पुर्ज़े पर वह जगह क्लिक करें जहाँ इसे जाना है। $part हिलेगा।';
  }

  @override
  String get assemblyRefused => 'यह पहले बैठाई गई जगहों के साथ संभव नहीं है।';

  @override
  String get assemblyDistance => 'बीच की दूरी';

  @override
  String get assemblyFlip => 'पलटें';

  @override
  String get assemblyNoneSelected => 'कोई पुर्ज़ा नहीं चुना गया';

  @override
  String assemblySelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पुर्ज़े चुने गए',
      one: '$count पुर्ज़ा चुना गया',
    );
    return '$_temp0';
  }

  @override
  String get assemblyMove => 'ले जाएँ';

  @override
  String get assemblyAngle => 'कोण';

  @override
  String assemblyTurn(String axis) {
    return '$axis के चारों ओर घुमाएँ';
  }

  @override
  String get assemblyTurned => 'घुमाएँ';

  @override
  String get assemblyCopies => 'कतार में प्रतियाँ';

  @override
  String get assemblyCount => 'प्रतियों की संख्या';

  @override
  String get assemblySpacing => 'अंतराल';

  @override
  String get assemblyCopy => 'कॉपी करें';

  @override
  String get assemblyCheck => 'जाँच';

  @override
  String get assemblyClashes => 'टकराव जाँचें';

  @override
  String get assemblyNoClash => 'कोई पुर्ज़ा एक-दूसरे में नहीं घुसता।';

  @override
  String assemblyClashCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पुर्ज़ों के $count जोड़े एक-दूसरे में घुसते हैं',
      one: 'पुर्ज़ों का $count जोड़ा एक-दूसरे में घुसता है',
    );
    return '$_temp0';
  }

  @override
  String assemblyUnsure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count पुर्ज़ों की सतह में खाली जगहें हैं, इसलिए उनके लिए जाँच पक्की नहीं है।',
      one:
          '$count पुर्ज़े की सतह में खाली जगहें हैं, इसलिए उसके लिए जाँच पक्की नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String assemblyDepth(String depth) {
    return 'कम से कम $depth गहरा';
  }

  @override
  String get assemblyPartsList => 'पुर्ज़ों की सूची';

  @override
  String get assemblyItem => 'क्रम';

  @override
  String get assemblyName => 'नाम';

  @override
  String get assemblyQuantity => 'मात्रा';

  @override
  String get assemblySize => 'कुल आकार';

  @override
  String get assemblyCopyList => 'टेक्स्ट के रूप में कॉपी करें';

  @override
  String get lasercutMenu => 'लेज़र कट फ़ाइल बनाएँ…';

  @override
  String get lasercutFile => 'लेज़र कट फ़ाइल';

  @override
  String get lasercutQuantity => 'मात्रा';

  @override
  String lasercutLeftOut(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ठोस छोड़े गए: वे एक ही शीट से मोड़े हुए नहीं हैं।',
      one: '$countString ठोस छोड़ा गया: वह एक ही शीट से मोड़ा हुआ नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String get lasercutNone =>
      'यहाँ काटने के लिए कोई शीट मेटल पुर्ज़ा नहीं है। कोई पुर्ज़ा चुनें या वह ड्रॉइंग खोलें जिसमें 3D पुर्ज़ा है।';

  @override
  String get visualStyle => 'दृश्य शैली';

  @override
  String get styleRealistic => 'यथार्थवादी';

  @override
  String get styleConceptual => 'संकल्पनात्मक';

  @override
  String get styleShadesOfGray => 'धूसर रंग';

  @override
  String get styleXRay => 'एक्स-रे';

  @override
  String get styleSketchy => 'रेखाचित्र';

  @override
  String get styleNeedsViewport => 'पहले एक व्यूपोर्ट चुनें।';

  @override
  String get editPart => 'पुर्ज़ा संपादित करें';

  @override
  String get turnOffLayer => 'बंद करें';

  @override
  String get sheetNewPart => 'नया पार्ट';

  @override
  String get sheetHistory => 'इतिहास';

  @override
  String get sheetExport => 'निर्यात करें';

  @override
  String get sheetClickEdge => 'पार्ट के किसी किनारे पर क्लिक करें।';

  @override
  String get sheetRename => 'नाम बदलें';

  @override
  String get sheetRollBack => 'यहाँ तक वापस जाएँ';

  @override
  String get sheetShowWhole => 'पूरा पार्ट दिखाएँ';

  @override
  String get sheetLeaveOut => 'दबाएँ';

  @override
  String get sheetPutBack => 'फिर से शामिल करें';

  @override
  String get sheetFeatureMenu => 'विकल्प';

  @override
  String get sheetOtherStep => 'यहाँ नहीं बदला जा सकता';

  @override
  String get snapNextPoint => 'अगले बिंदु के लिए स्नैप';

  @override
  String get copyHistory => 'इतिहास कॉपी करें';

  @override
  String get solidFaceAdd => 'फलक पर जोड़ें';

  @override
  String get solidFaceCut => 'फलक से काटें';

  @override
  String get solidPickFace => 'स्केच बनाने के लिए किसी समतल फलक पर क्लिक करें।';

  @override
  String get solidFaceGone =>
      'जिस फलक पर यह स्केच था वह अब नहीं है, इसलिए यह अपनी जगह पर ही रहेगा।';

  @override
  String get solidSketchHint => 'एक या अधिक बंद रूपरेखाएँ बनाएँ।';

  @override
  String get closeTab => 'टैब बंद करें';

  @override
  String get closeOtherTabs => 'अन्य बंद करें';

  @override
  String get closeTabsToRight => 'दाईं ओर के टैब बंद करें';

  @override
  String get closeAllTabs => 'सभी बंद करें';

  @override
  String get sortTabsByName => 'टैब को नाम से क्रमबद्ध करें';

  @override
  String get viewAllTabs => 'सभी टैब देखें';

  @override
  String get openTabs => 'खुले टैब';

  @override
  String get tabs => 'टैब';

  @override
  String get selectTabs => 'टैब चुनें';

  @override
  String get searchTabs => 'टैब खोजें';

  @override
  String get clearTabSearch => 'खोज साफ़ करें';

  @override
  String get noMatchingTabs => 'कोई मेल खाता टैब नहीं';

  @override
  String get closeSelectedTabs => 'चयनित बंद करें';

  @override
  String tabsOpenCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString खुले';
  }

  @override
  String get saveCopies => 'प्रतियाँ सहेजें';

  @override
  String get saveChangesTitle => 'परिवर्तन सहेजें?';

  @override
  String get dontSave => 'न सहेजें';

  @override
  String get saveAll => 'सभी सहेजें';

  @override
  String discardMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString दस्तावेज़ों में असहेजे बदलाव हैं।',
      one: 'एक दस्तावेज़ में असहेजे बदलाव हैं।',
    );
    return '$_temp0';
  }

  @override
  String get showInFolder => 'फ़ोल्डर में दिखाएँ';

  @override
  String get couldNotShowInFolder =>
      'फ़ाइल को उसके फ़ोल्डर में नहीं दिखाया जा सका।';

  @override
  String get sheetAddBend => 'मोड़ जोड़ें';

  @override
  String sheetBend(int number) {
    return 'मोड़ $number';
  }

  @override
  String get sheetFromEdge => 'किनारे से दूरी';

  @override
  String get partFinishTip => 'पुर्ज़े को ड्रॉइंग में रखें और वापस जाएँ';

  @override
  String get partSaveFile => 'पुर्ज़ा फ़ाइल में सहेजें…';

  @override
  String get dockLeft => 'बाईं ओर डॉक करें';

  @override
  String get dockRight => 'दाईं ओर डॉक करें';

  @override
  String get dockTop => 'ऊपर डॉक करें';

  @override
  String get dockBottom => 'नीचे डॉक करें';

  @override
  String get dockFloat => 'फ़्लोट करें';

  @override
  String get dockCollapse => 'संक्षिप्त करें';

  @override
  String get dockExpand => 'विस्तृत करें';

  @override
  String get dockReset => 'पैनल लेआउट रीसेट करें';

  @override
  String get panels => 'पैनल';

  @override
  String get commandLinePanel => 'कमांड लाइन';

  @override
  String get solidThroughAll => 'पूरे आर-पार';

  @override
  String get assemblyFits => 'बैठाए गए पुर्ज़े';

  @override
  String get assemblyRemoveFit => 'जोड़ हटाएँ';

  @override
  String get assemblyFixed => 'अपनी जगह स्थिर';

  @override
  String get photoTitle => 'फ़ोटो से रेखांकन';

  @override
  String get photoSheet => 'मार्कर शीट';

  @override
  String get photoFile => 'फ़ोटो';

  @override
  String get photoStepPrint => 'मार्कर शीट को पूरे आकार में प्रिंट करें।';

  @override
  String get photoStepLay =>
      'पार्ट को वर्गों के बीच सपाट रखें, रोशनी चारों ओर से नरम हो। गहरी छाया किनारों को खिसका देती है।';

  @override
  String get photoStepTake => 'फ़ोटो ऊपर से लें, जिसमें सभी वर्ग दिखें।';

  @override
  String get photoRulerAcross => 'स्केल, आड़ा';

  @override
  String get photoRulerDown => 'स्केल, खड़ा';

  @override
  String get photoRulerHelp =>
      'प्रिंटर अक्सर सही आकार नहीं रखते। छपी दोनों रेखाएँ नापें और स्केल का माप भरें।';

  @override
  String get photoEdge => 'किनारे का गहरापन';

  @override
  String get photoRound => 'माप पूर्णांकित करें';

  @override
  String get photoLeaveOut => 'किसी छेद को छोड़ने के लिए उस पर क्लिक करें।';

  @override
  String get photoMakePart => 'शीट मेटल पार्ट बनाएँ';

  @override
  String get photoPlace => 'ड्रॉइंग में जोड़ें';

  @override
  String get photoUnreadable =>
      'यह चित्र यहाँ नहीं खुल सकता। JPEG या PNG आज़माएँ।';

  @override
  String get photoNoSheet =>
      'मार्कर शीट नहीं मिली। कम से कम चार वर्ग साफ़ और पूरे दिखने चाहिए।';

  @override
  String get photoNotFlat =>
      'वर्ग मेल नहीं खाते। शीट को सपाट रखें और फिर से फ़ोटो लें।';

  @override
  String get photoNoPart =>
      'शीट पर कोई पार्ट नहीं मिला। किनारे का गहरापन बदलकर देखें।';

  @override
  String get photoCutOff =>
      'पार्ट वर्गों के ऊपर आ रहा है। बड़ी शीट लें या पार्ट को बीच में रखें।';

  @override
  String sheetCut(int number) {
    return 'कट $number';
  }

  @override
  String get scanOpen => 'खोलें';

  @override
  String get scanUnits => 'फ़ाइल की इकाइयाँ';

  @override
  String get scanUp => 'ऊपर';

  @override
  String scanSize(String size) {
    return 'आकार: $size';
  }

  @override
  String scanPoints(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString बिंदु',
      one: '$countString बिंदु',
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
      other: '$countString त्रिभुज',
      one: '$countString त्रिभुज',
    );
    return '$_temp0';
  }

  @override
  String scanThinned(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'बिंदु बहुत ज़्यादा हैं, इसलिए हर $countString में से 1 दिखाया गया है।';
  }

  @override
  String get scanCompressed =>
      'कंप्रेस किए गए LAZ स्कैन नहीं खुल सकते। इसे LAS के रूप में एक्सपोर्ट करें।';

  @override
  String get scanEmpty => 'इसमें कोई बिंदु नहीं है।';

  @override
  String get scanUnreadable =>
      'फ़ाइल खराब है या ऐसा स्कैन है जिसे DartCAD नहीं जानता।';

  @override
  String scanKeepBeside(String files) {
    return 'इस स्कैन को ड्रॉइंग वाले फ़ोल्डर में ही रखें: $files';
  }

  @override
  String get ribbonHome => 'होम';

  @override
  String get ribbonInsert => 'इन्सर्ट';

  @override
  String get ribbonAnnotate => 'एनोटेट';

  @override
  String get ribbonView => 'व्यू';

  @override
  String get ribbonOutput => 'आउटपुट';

  @override
  String get ribbonLayout => 'लेआउट';

  @override
  String get ribbonBlock => 'ब्लॉक एडिटर';

  @override
  String get ribbonCollapse => 'रिबन समेटें';

  @override
  String get ribbonExpand => 'रिबन फैलाएँ';

  @override
  String get ribbonSelection => 'चयन';

  @override
  String get ribbonUtilities => 'उपयोगिताएँ';

  @override
  String get ribbonClipboard => 'क्लिपबोर्ड';

  @override
  String get ribbonMarkup => 'मार्कअप';

  @override
  String get ribbonCombine => 'संयोजन';

  @override
  String get ribbonEdges => 'किनारे';

  @override
  String get ribbonNavigate => 'नेविगेट';

  @override
  String get ribbonViews2d => '2D दृश्य';

  @override
  String get ribbonViewports => 'व्यूपोर्ट';

  @override
  String get toolPolarArray => 'ध्रुवीय ऐरे';

  @override
  String get toolDimLinear => 'रैखिक';

  @override
  String get toolDimAligned => 'संरेखित';

  @override
  String get toolDimOrdinate => 'ऑर्डिनेट';

  @override
  String get toolDimContinue => 'जारी';

  @override
  String get toolDimBaseline => 'आधार रेखा';

  @override
  String get toolLayerIsolate => 'लेयर अलग दिखाएँ';

  @override
  String get toolLayerRestore => 'लेयर वापस लाएँ';

  @override
  String get toolLayerOff => 'लेयर बंद करें';

  @override
  String get toolCopyClip => 'क्लिपबोर्ड पर कॉपी करें';

  @override
  String get toolList => 'सूची';

  @override
  String get toolCoordinates => 'निर्देशांक';

  @override
  String get toolCalculator => 'कैलकुलेटर';

  @override
  String get toolFind => 'खोजें';

  @override
  String get toolNewLayout => 'नया लेआउट';

  @override
  String get toolModelSpace => 'व्यूपोर्ट में मॉडल';

  @override
  String get toolFilletEdge => 'किनारा गोल करें';

  @override
  String get toolChamferEdge => 'किनारा चैम्फर करें';

  @override
  String get ribbonBends => 'बेंड';

  @override
  String get ribbonCutouts => 'छेद और स्टैम्प';

  @override
  String get ribbonCustomize => 'रिबन कस्टमाइज़ करें';

  @override
  String get ribbonCustomizeHint =>
      'टूल और सेक्शन को जहाँ चाहें खींचें, या टूल जोड़ने के लिए उस पर डबल-क्लिक करें।';

  @override
  String get ribbonFindTool => 'टूल खोजें';

  @override
  String get ribbonAdd => 'रिबन में जोड़ें';

  @override
  String get ribbonRemove => 'रिबन से हटाएँ';

  @override
  String get ribbonLarge => 'बड़ा बटन';

  @override
  String get ribbonMoveUp => 'ऊपर ले जाएँ';

  @override
  String get ribbonMoveDown => 'नीचे ले जाएँ';

  @override
  String get ribbonNewTab => 'नया टैब';

  @override
  String get ribbonNewGroup => 'नया सेक्शन';

  @override
  String get ribbonShowTab => 'यह टैब दिखाएँ';

  @override
  String get ribbonHideTab => 'यह टैब छिपाएँ';

  @override
  String get ribbonReset => 'मानक पर रीसेट करें';

  @override
  String get theme => 'थीम';

  @override
  String get themeLight => 'हल्की';

  @override
  String get themeDark => 'गहरी';

  @override
  String get sheetAddBead => 'बीड';

  @override
  String sheetBead(int number) {
    return 'बीड $number';
  }

  @override
  String get sheetSection => 'अनुप्रस्थ काट';

  @override
  String get sheetSectionRound => 'गोल';

  @override
  String get sheetSectionFlat => 'सपाट तल';

  @override
  String get sheetSectionV => 'V आकार';

  @override
  String get moveToNewWindow => 'नई विंडो में ले जाएँ';

  @override
  String get newWindow => 'नई विंडो';

  @override
  String get newView => 'इस ड्रॉइंग का नया दृश्य';

  @override
  String partEditing(String name) {
    return '$name का संपादन';
  }

  @override
  String get paperTitle => 'ड्रॉइंग से रेखांकन';

  @override
  String get paperStepTake =>
      'स्कैन खोलें, या ऊपर से ली गई फ़ोटो जिसमें काग़ज़ के चारों कोने दिखें।';

  @override
  String get paperStepSize =>
      'काग़ज़ का आकार चुनें, या किसी एक रेखा की असली लंबाई भरें।';

  @override
  String get paperOther => 'अन्य';

  @override
  String get paperCorners => 'कोने खिसकाएँ';

  @override
  String get paperUseCorners => 'ये कोने इस्तेमाल करें';

  @override
  String get paperCornersHelp =>
      'हर हैंडल को काग़ज़ के कोने के पास खींचें। फिर वह काग़ज़ के किनारे पर आ जाता है।';

  @override
  String get paperSmooth => 'काँपती रेखाएँ सीधी करें';

  @override
  String get paperLetters => 'अक्षर रखें';

  @override
  String get paperLength => 'लंबाई';

  @override
  String get paperDiameter => 'व्यास';

  @override
  String get paperRadius => 'त्रिज्या';

  @override
  String get paperSizeHelp =>
      'पैमाना तय करने के लिए किसी रेखा पर क्लिक करें और उसकी असली लंबाई भरें।';

  @override
  String get paperNoLines =>
      'कोई रेखा नहीं मिली। किनारे का गहरापन बदलकर देखें।';

  @override
  String get sheetAddStiffener => 'स्टिफ़नर';

  @override
  String sheetStiffener(int number) {
    return 'स्टिफ़नर $number';
  }

  @override
  String get sheetAlongBend => 'मोड़ के साथ दूरी';

  @override
  String get sheetStiffenerLength => 'हर तरफ़ की लंबाई';

  @override
  String get ribbonModify3d => '3D में बदलें';

  @override
  String get ribbonRotateAxis => 'रेखा के चारों ओर घुमाएँ';

  @override
  String get namedSizes => 'नाम वाले माप';

  @override
  String get namedSizesHint =>
      'माप कोई संख्या, नाम या सूत्र हो सकता है, जैसे width / 2 - 1.5. इसे यहाँ बदलें और इसका उपयोग करने वाली हर चीज़ बदल जाएगी।';

  @override
  String get namedSizesFormula => 'माप या सूत्र';

  @override
  String get namedSizesValue => 'मान';

  @override
  String get sheetBendRule => 'खोलने का आधार';

  @override
  String get sheetOtherBends => 'दूसरे मोड़';

  @override
  String sheetEditBendTable(int count) {
    return 'मोड़ तालिका संपादित करें ($count)…';
  }

  @override
  String sheetBendsNotInTable(int count) {
    return 'तालिका में न मिलने वाले मोड़: $count';
  }

  @override
  String get sheetBendTableHelp =>
      'हर मोटाई, अंदरूनी त्रिज्या और कोण के लिए मापे गए मोड़। बीच की त्रिज्याएँ और कोण निकाले जाते हैं।';

  @override
  String get importCsv => 'CSV आयात करें…';

  @override
  String get exportCsv => 'CSV निर्यात करें…';

  @override
  String get sheetBendTableColumns =>
      'पहली पंक्ति में कॉलम के नाम होने चाहिए: Thickness, Radius, Angle, और K-factor, Allowance या Deduction।';

  @override
  String sheetBendTableLine(int line) {
    return 'पंक्ति $line कोई मोड़ नहीं है।';
  }

  @override
  String get history3d => 'पुर्ज़े और इतिहास';

  @override
  String get historyFilterHint => 'पुर्ज़े और चरण फ़िल्टर करें';

  @override
  String get historyNone => 'इस ड्रॉइंग में कोई 3D पुर्ज़ा नहीं है।';

  @override
  String get historyNoMatch => 'कोई पुर्ज़ा या चरण मेल नहीं खाता।';

  @override
  String get historyEditPart => 'पुर्ज़ा संपादित करें';

  @override
  String get historyHide => 'छिपाएँ';

  @override
  String get historyShow => 'दिखाएँ';

  @override
  String get scanAdd => '3D स्कैन जोड़ें';

  @override
  String get scanFileType => '3D स्कैन';

  @override
  String get ribbonScans => '3D स्कैन';

  @override
  String get agents => 'AI एजेंट (MCP)';

  @override
  String get agentsAllow =>
      'इस कंप्यूटर के एजेंटों को DartCAD इस्तेमाल करने दें';

  @override
  String get agentsAbout =>
      'केवल इस कंप्यूटर के वे प्रोग्राम जुड़ सकते हैं जिनके पास कुंजी है। किसी एजेंट के फ़ाइल बदलने से पहले DartCAD आपसे पूछता है।';

  @override
  String get agentsConnect =>
      'Claude Code जोड़ने के लिए, इसे टर्मिनल में एक बार चलाएँ:';

  @override
  String get agentsCopy => 'कमांड कॉपी करें';

  @override
  String get agentsNewKey => 'नई कुंजी';

  @override
  String agentsFailed(String error) {
    return 'एजेंट नहीं जुड़ सकते: $error';
  }

  @override
  String get agentsReplaceTitle => 'एजेंट को यह फ़ाइल बदलने दें?';

  @override
  String agentsReplaceBody(String path) {
    return 'एक एजेंट $path के ऊपर सहेजना चाहता है। फ़ाइल की मौजूदा सामग्री मिट जाएगी।';
  }

  @override
  String get viewportOtherView => 'अन्य दृश्य';

  @override
  String get viewportCurrentView => 'मौजूदा 3D दृश्य';

  @override
  String get viewportsFilter => 'व्यूपोर्ट खोजें';

  @override
  String get viewportsNone => 'इस लेआउट में अभी कोई व्यूपोर्ट नहीं है।';

  @override
  String get viewportsNoMatch => 'कोई व्यूपोर्ट मेल नहीं खाता।';

  @override
  String get viewportsOnLayout => 'व्यूपोर्ट देखने के लिए कोई लेआउट खोलें।';

  @override
  String get viewportShowAll => 'पूरा मॉडल दिखाएँ';

  @override
  String get viewportWorkInside => 'अंदर काम करें';

  @override
  String get solidSlant => 'झुकाव';

  @override
  String get solidSlantDirection => 'झुकाव की दिशा';

  @override
  String get solidSmooth => 'चिकनी भुजाएँ';

  @override
  String get solidSquareStart => 'नीचे लंबवत';

  @override
  String get solidSquareEnd => 'ऊपर लंबवत';

  @override
  String get stepAdd => 'STEP/IGES/SAT फ़ाइल जोड़ें';

  @override
  String get stepFileType => 'STEP/IGES/SAT फ़ाइलें';

  @override
  String get blockNameTaken => 'इस नाम का ब्लॉक पहले से है।';

  @override
  String get blocksFilter => 'ब्लॉक खोजें';

  @override
  String get blocksNoMatch => 'कोई ब्लॉक मेल नहीं खाता।';

  @override
  String get blockOptions => 'ब्लॉक के विकल्प';

  @override
  String blockPlaced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ड्रॉइंग में $count बार रखा गया',
      one: 'ड्रॉइंग में $count बार रखा गया',
      zero: 'ड्रॉइंग में उपयोग नहीं हुआ',
    );
    return '$_temp0';
  }

  @override
  String get sheetShellStep => 'चापों में प्रति मोड़ कोण (°)';

  @override
  String get sheetShellSeam => 'जोड़ की दिशा (°)';

  @override
  String get sheetShellOutside => 'रूपरेखाएँ बाहरी ओर हैं';

  @override
  String get linksTitle => 'बाहरी संदर्भ';

  @override
  String get linksReload => 'सभी फिर से लोड करें';

  @override
  String get linkOpen => 'फ़ाइल खोलें';

  @override
  String get linkFind => 'फ़ाइल ढूँढें…';

  @override
  String get linkBind => 'इस ड्रॉइंग में मिलाएँ';

  @override
  String get linkChanged => 'फ़ाइल बदल गई है';

  @override
  String get linkMissing => 'फ़ाइल नहीं मिली';

  @override
  String get linkOutside =>
      'ऐसे फ़ोल्डर में है जो पहले नहीं खोला गया: फ़ाइल ढूँढें का उपयोग करें';

  @override
  String get linkUnreadable => 'फ़ाइल पढ़ी नहीं जा सकती';

  @override
  String linksChanged(String names) {
    return 'बदली हुई फ़ाइलें: $names';
  }

  @override
  String linksReloaded(String names) {
    return 'फिर से लोड किया गया: $names';
  }

  @override
  String linksNotFound(String names) {
    return 'लोड न हुई संदर्भ फ़ाइलें: $names';
  }

  @override
  String get linksShow => 'दिखाएँ';

  @override
  String get linkSelf => 'ड्रॉइंग स्वयं को नहीं दिखा सकती।';

  @override
  String get chamferBy => 'आकार का आधार';

  @override
  String get chamferEqual => 'बराबर दूरियाँ';

  @override
  String get chamferTwo => 'दो दूरियाँ';

  @override
  String get chamferAngle => 'दूरी और कोण';

  @override
  String get chamferSwap => 'पक्ष बदलें';

  @override
  String get chamferSecond => 'दूसरी दूरी';

  @override
  String get toolThread => 'चूड़ी';

  @override
  String get threadSize => 'चूड़ी का आकार';

  @override
  String get threadPitch => 'पिच';

  @override
  String get threadWhole => 'पूरी लंबाई';

  @override
  String get threadRemove => 'चूड़ी हटाएँ';

  @override
  String get devTools => 'डेवलपर टूल';

  @override
  String sheetBody(int number) {
    return 'जुड़ा ठोस $number';
  }

  @override
  String get threadNone => 'कोई नहीं';

  @override
  String get solidPulled => 'खींचा गया फलक';

  @override
  String get solidPushed => 'धकेला गया फलक';

  @override
  String get cutViewOff => 'काटना बंद करें';

  @override
  String get shellRemove => 'फिर से भरें';

  @override
  String get propDensity => 'घनत्व (g/cm³)';

  @override
  String get propWeight => 'वज़न (kg)';

  @override
  String get crashTitle => 'पिछली बार DartCAD क्रैश हो गया था';

  @override
  String get crashQuestion =>
      'क्या समस्या ठीक करने में मदद के लिए यह रिपोर्ट भेजें? सिर्फ़ यही जानकारी भेजी जाएगी।';

  @override
  String get crashSend => 'भेजें';

  @override
  String get crashDecline => 'न भेजें';

  @override
  String get crashSent => 'क्रैश रिपोर्ट भेज दी गई';

  @override
  String get crashFailure =>
      'रिपोर्ट नहीं भेजी जा सकी। अपना कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get privacyPolicy => 'निजता नीति';

  @override
  String get crashWebTitle => 'पिछली बार DartCAD में कोई गड़बड़ी हुई थी';

  @override
  String get saveAsDwg => 'DWG के रूप में सहेजें…';

  @override
  String get dwgCheckFile =>
      'DWG के रूप में सहेजना नई सुविधा है। कॉपी पर भरोसा करने से पहले उसे उस CAD प्रोग्राम में जाँच लें जिसमें आप काम करेंगे।';

  @override
  String get dwgInUse => 'यह फ़ाइल खुली है';

  @override
  String get dwgChooseAnother => 'दूसरा नाम चुनें';

  @override
  String get dwgTransparency => 'ऑब्जेक्ट और लेयर जिनकी पारदर्शिता हट जाएगी';

  @override
  String get dwgClip => 'क्लिप की सीमाएँ';

  @override
  String get dwgLinks => 'ऑब्जेक्ट के बीच लिंक';

  @override
  String get dwgPartEdits => 'कॉपी में पुर्जे के सभी बदलाव शामिल नहीं होंगे।';

  @override
  String get dwgOtherData =>
      'दूसरे प्रोग्राम का सेव किया गया डेटा जो DartCAD नहीं दिखाता';

  @override
  String get dwgCopyTitle => 'DWG कॉपी सेव करें?';

  @override
  String get dwgNearestColor =>
      '255 मानक रंगों में से सबसे नज़दीकी रंग में बदले गए रंग';

  @override
  String get dwgRenamed => 'बदले गए नाम';

  @override
  String get dwgViewportLayers => 'व्यूपोर्ट की लेयर सेटिंग';

  @override
  String get dwgSolidEdges => '3D ठोस जिनके सिर्फ़ किनारे सेव होंगे';

  @override
  String get dwgSolidFaces => '3D ठोस के फलक';

  @override
  String dwgCheckLinks(String names) {
    return 'कॉपी में इन संदर्भ पथों की पुष्टि नहीं हो सकी\n$names';
  }
}
